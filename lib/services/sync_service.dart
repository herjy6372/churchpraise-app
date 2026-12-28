import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'favorites_service.dart';
import 'conti_service.dart';
import 'tag_service.dart';
import 'highlight_service.dart';
import 'reading_plan_service.dart';
import 'local_backup_service.dart' show InvalidBackupException;
import '../l10n.dart';

/// 서버 백업 데이터가 Firestore 문서 한 개의 크기 한도를 넘을 때
class BackupTooLargeException implements Exception {
  final int bytes;
  const BackupTooLargeException(this.bytes);
  @override
  String toString() =>
      tr(
        '백업 데이터가 너무 커서 서버에 저장할 수 없습니다 (약 ${(bytes / 1024 / 1024).toStringAsFixed(1)}MB). '
            '설정의 \'파일로 백업\'을 이용해 주세요.',
        'The backup is too large to save on the server (about ${(bytes / 1024 / 1024).toStringAsFixed(1)}MB). '
            'Please use "Back up to file" in Settings.',
      );
}

/// 인터넷이 끊겼거나 서버가 제때 응답하지 않을 때
class ServerUnreachableException implements Exception {
  const ServerUnreachableException();
  @override
  String toString() => tr('서버에 연결할 수 없습니다. 인터넷 연결을 확인한 뒤 다시 시도해 주세요.', 'Could not reach the server. Check your internet connection and try again.');
}

class SyncService {
  static final instance = SyncService._();
  SyncService._();

  final currentUser = ValueNotifier<User?>(null);
  final syncing = ValueNotifier<bool>(false);

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  static const _annoPrefix = 'anno_v1_';

  /// Firestore 문서 한 개의 한도는 1MiB(1,048,576바이트). 필드 이름·메타데이터 몫을 남겨 두고 이보다 크면 미리 막는다.
  static const maxServerBackupBytes = 1000 * 1000;

  /// 서버에 올릴 문서 크기를 대략 계산 (필드 이름 + 값의 UTF-8 바이트 수)
  static int estimateBackupBytes(Map<String, String> fields) {
    var total = 0;
    for (final e in fields.entries) {
      total += utf8.encode(e.key).length + utf8.encode(e.value).length + 1;
    }
    return total;
  }

  /// Google 로그인 초기화가 끝나야 authenticate 등을 부를 수 있다
  late final Future<void> _googleReady;

  void init() {
    _googleReady = GoogleSignIn.instance.initialize(
      clientId: '870682092391-e4aiclj6e17tcgdf4scbb6jce4sfm9o0.apps.googleusercontent.com',
      serverClientId: '870682092391-8a5u87o9h666tukgrpe8co1ipi9r56oh.apps.googleusercontent.com',
    );
    // 앱 시작을 막지 않도록 기다리지 않는다. 실패하면 로그인할 때 그 오류를 보여 준다.
    _googleReady.ignore();
    _auth.authStateChanges().listen((user) {
      currentUser.value = user;
    });
  }

  /// Google 계정을 고르게 하고 Firebase에 쓸 인증 정보를 만든다
  Future<AuthCredential> _googleCredential() async {
    await _googleReady;
    final googleUser = await GoogleSignIn.instance.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: tr('Google 인증 정보를 받지 못했습니다. 다시 시도해 주세요.', 'Could not get Google sign-in information. Please try again.'),
      );
    }
    return GoogleAuthProvider.credential(idToken: idToken);
  }

  Future<User?> signInWithGoogle() async {
    final result = await _auth.signInWithCredential(await _googleCredential());
    return result.user;
  }

  /// Google 연결 해제가 실패해도(네트워크 등) Firebase 로그아웃은 반드시 한다
  Future<void> signOut() async {
    try {
      await _googleReady;
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      // 연결 해제 실패는 무시
    } finally {
      await _auth.signOut();
    }
  }

  /// 계정 삭제: 서버의 백업 문서와 Firebase 계정을 지운다. 기기에 저장된 데이터는 그대로 둔다.
  ///
  /// Firebase는 계정 삭제에 최근 로그인을 요구하므로, 먼저 Google로 다시 인증한 뒤
  /// 백업 문서 → 계정 순서로 지운다. (재인증이 실패하면 아무것도 지우지 않는다)
  /// 다른 Google 계정으로 재인증하면 FirebaseAuthException(user-mismatch)이 난다.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    syncing.value = true;
    try {
      await user.reauthenticateWithCredential(await _googleCredential());

      final doc = _userDoc();
      await _writeToServer((tx) => tx.delete(doc));
      await user.delete();
      try {
        await GoogleSignIn.instance.disconnect();
      } catch (_) {
        // 계정은 이미 지워졌으므로 연결 해제 실패는 무시
      }
    } finally {
      syncing.value = false;
    }
  }

  static const _serverTimeout = Duration(seconds: 20);

  /// 서버 작업을 정해진 시간 안에 끝내고, 연결 문제는 [ServerUnreachableException]으로 바꾼다
  @visibleForTesting
  static Future<T> withServer<T>(Future<T> Function() work,
      {Duration timeout = _serverTimeout}) async {
    try {
      return await work().timeout(timeout);
    } on TimeoutException {
      throw const ServerUnreachableException();
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const ServerUnreachableException();
      }
      rethrow;
    }
  }

  /// 서버에 바로 쓴다. 일반 쓰기(set·delete)는 오프라인이면 기기에 쌓여 연결될 때까지 끝나지 않고
  /// 나중에 더 새로운 백업을 덮어쓸 수 있어서, 오프라인이면 바로 실패하는 트랜잭션을 쓴다.
  Future<void> _writeToServer(void Function(Transaction tx) write) =>
      withServer(() => _firestore.runTransaction<void>(
            (tx) async => write(tx),
            timeout: _serverTimeout,
          ));

  DocumentReference _userDoc() {
    final uid = _auth.currentUser!.uid;
    return _firestore.collection('users').doc(uid);
  }

  Future<void> backup() async {
    if (_auth.currentUser == null) return;
    syncing.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();

      // 즐겨찾기
      final favRaw = prefs.getString('favorites_v2') ?? '{}';

      // 콘티
      final contiRaw = prefs.getString('contis_v1') ?? '[]';

      // 태그
      final tagRaw = prefs.getString('song_tags_v2') ?? '{}';

      // 필기 데이터
      final annoMap = <String, String>{};
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_annoPrefix)) {
          final val = prefs.getString(key);
          if (val != null) annoMap[key] = val;
        }
      }

      // 성경 형광펜, 성경읽기표 진도
      final highlightRaw = prefs.getString(HighlightService.prefKey) ?? '{}';
      final readingRaw = prefs.getString(ReadingPlanService.prefKey) ?? '[]';

      final email = _auth.currentUser!.email ?? '';
      final fields = <String, String>{
        'favorites': favRaw,
        'contis': contiRaw,
        'tags': tagRaw,
        'bibleHighlights': highlightRaw,
        'readingPlan2027': readingRaw,
        'annotations': jsonEncode(annoMap),
        'email': email,
      };
      final size = estimateBackupBytes(fields);
      if (size > maxServerBackupBytes) throw BackupTooLargeException(size);

      try {
        final doc = _userDoc();
        await _writeToServer((tx) => tx.set(doc, {
              ...fields,
              'updatedAt': FieldValue.serverTimestamp(),
            }));
      } on FirebaseException catch (e) {
        // 계산보다 실제 문서가 커서 서버가 거절한 경우도 같은 안내로
        if (e.code == 'invalid-argument' &&
            (e.message ?? '').toLowerCase().contains('exceeds')) {
          throw BackupTooLargeException(size);
        }
        rethrow;
      }
    } finally {
      syncing.value = false;
    }
  }

  /// 서버 백업으로 복원한다. 서버에 백업이 없으면 아무것도 바꾸지 않고 false.
  Future<bool> restore() async {
    if (_auth.currentUser == null) return false;
    syncing.value = true;
    try {
      // 기기에 남은 예전 사본이 아니라 서버의 최신 백업을 읽는다
      final snap = await withServer(
          () => _userDoc().get(const GetOptions(source: Source.server)));
      if (!snap.exists) return false;
      final data = snap.data();
      if (data is! Map<String, dynamic>) {
        throw InvalidBackupException(tr('서버 백업 데이터의 형식이 올바르지 않아 복원하지 않았습니다.', 'The server backup data is not valid, so nothing was restored.'));
      }
      await applyBackupData(data);
      return true;
    } finally {
      syncing.value = false;
    }
  }

  /// 서버 백업 필드 이름 → 기기 저장 키
  static final Map<String, String> _fieldToPrefKey = {
    'favorites': 'favorites_v2',
    'contis': 'contis_v1',
    'tags': 'song_tags_v2',
    'bibleHighlights': HighlightService.prefKey,
    'readingPlan2027': ReadingPlanService.prefKey,
  };

  /// 서버 백업 문서를 기기에 반영한다. (파일 복원과 같은 기준으로 검증)
  ///
  /// - 정해진 필드의 문자열 값만 쓰고, 그 밖의 필드는 무시한다.
  /// - 쓴 뒤 앱이 읽지 못하는 형식이면 원래 값으로 되돌리고 [InvalidBackupException]을 던진다.
  /// - 필기는 `anno_v1_`로 시작하는 키이면서 JSON인 값만 쓴다. (다른 설정을 덮어쓰지 못하게)
  @visibleForTesting
  static Future<void> applyBackupData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();

    // 1) 필기 먼저 검사 (형식이 틀리면 아무것도 쓰지 않는다)
    final annoWrites = <String, String>{};
    final annoRaw = data['annotations'];
    if (annoRaw != null) {
      Object? decoded;
      try {
        decoded = annoRaw is String ? jsonDecode(annoRaw) : null;
      } catch (_) {
        decoded = null;
      }
      if (decoded is! Map) {
        throw InvalidBackupException(tr('서버 백업 데이터의 형식이 올바르지 않아 복원하지 않았습니다.', 'The server backup data is not valid, so nothing was restored.'));
      }
      for (final e in decoded.entries) {
        final k = e.key;
        final v = e.value;
        if (k is String && k.startsWith(_annoPrefix) && v is String && _isJson(v)) {
          annoWrites[k] = v;
        }
      }
    }

    // 2) 설정 데이터: 바꾸기 전 값을 남겨 두고 쓴다
    final keys = _fieldToPrefKey.values.toList();
    final snapshot = {for (final k in keys) k: prefs.getString(k)};
    for (final e in _fieldToPrefKey.entries) {
      final v = data[e.key];
      if (v is String) await prefs.setString(e.value, v);
    }
    try {
      await _reloadServices(strict: true);
    } catch (_) {
      for (final e in snapshot.entries) {
        if (e.value == null) {
          await prefs.remove(e.key);
        } else {
          await prefs.setString(e.key, e.value!);
        }
      }
      await _reloadServices(strict: false);
      throw InvalidBackupException(tr('서버 백업 데이터의 형식이 올바르지 않아 복원하지 않았습니다.', 'The server backup data is not valid, so nothing was restored.'));
    }

    // 3) 필기
    for (final e in annoWrites.entries) {
      await prefs.setString(e.key, e.value);
    }
  }

  static bool _isJson(String v) {
    try {
      jsonDecode(v);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _reloadServices({required bool strict}) async {
    await FavoritesService.instance.init(strict: strict);
    await ContiService.instance.init(strict: strict);
    await TagService.instance.init(strict: strict);
    await HighlightService.instance.init();
    await ReadingPlanService.instance.init();
  }

  Future<DateTime?> lastBackupTime() async {
    if (_auth.currentUser == null) return null;
    try {
      final snap = await _userDoc().get();
      if (!snap.exists) return null;
      final data = snap.data() as Map<String, dynamic>;
      final ts = data['updatedAt'] as Timestamp?;
      return ts?.toDate();
    } catch (_) {
      return null;
    }
  }
}
