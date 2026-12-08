import 'dart:async';

import 'package:churchpraise/data/hymn_data.dart';
import 'package:churchpraise/services/conti_service.dart';
import 'package:churchpraise/services/favorites_service.dart';
import 'package:churchpraise/services/local_backup_service.dart';
import 'package:churchpraise/services/sync_service.dart';
import 'package:churchpraise/services/tag_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('저장 데이터가 깨져도 시작되고 원본을 남긴다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites_v2': 'broken',
      'contis_v1': '{"a":1}',
      'song_tags_v2': '[1]',
      'song_tags_v2_init': true,
      'song_tags_ts_sync': HymnData.timeSignatures.length,
    });
    await FavoritesService.instance.init();
    await ContiService.instance.init();
    await TagService.instance.init();
    expect(FavoritesService.instance.favorites.value, isEmpty);
    expect(ContiService.instance.contis.value, isEmpty);
    expect(TagService.instance.getTag('h_1', '박자'), isNotNull); // 기본 태그 복구
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favorites_v2_corrupt'), 'broken');
    expect(prefs.getString('contis_v1_corrupt'), '{"a":1}');
    expect(prefs.getString('song_tags_v2_corrupt'), '[1]');
  });

  test('일부만 깨졌으면 읽을 수 있는 항목은 살린다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites_v2': '{"h_1":"2026-11-01T00:00:00.000","h_2":true}',
    });
    await FavoritesService.instance.init();
    expect(FavoritesService.instance.favorites.value.keys, ['h_1']);
  });

  test('복원에 실패하면 화면에 쓰는 값도 되돌린다', () async {
    SharedPreferences.setMockInitialValues({});
    await FavoritesService.instance.init();
    await expectLater(
      SyncService.applyBackupData({
        'favorites': '{"h_1":"2026-11-01T00:00:00.000"}',
        'contis': '{"bad":1}',
      }),
      throwsA(isA<InvalidBackupException>()),
    );
    expect(FavoritesService.instance.favorites.value, isEmpty);
  });

  test('서버가 응답하지 않거나 오프라인이면 연결 오류로 끝난다', () async {
    await expectLater(
      SyncService.withServer(() => Completer<void>().future,
          timeout: const Duration(milliseconds: 20)),
      throwsA(isA<ServerUnreachableException>()),
    );
    await expectLater(
      SyncService.withServer<void>(() async => throw FirebaseException(
          plugin: 'cloud_firestore', code: 'unavailable')),
      throwsA(isA<ServerUnreachableException>()),
    );
    await expectLater(
      SyncService.withServer<void>(() async => throw FirebaseException(
          plugin: 'cloud_firestore', code: 'permission-denied')),
      throwsA(isA<FirebaseException>()),
    );
  });
}
