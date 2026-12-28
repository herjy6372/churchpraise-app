import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/read_entries.dart';
import '../l10n.dart';

class FavoritesService {
  static final instance = FavoritesService._();
  FavoritesService._();

  static const _key = 'favorites_v2';

  late SharedPreferences _prefs;

  // Map<songId (e.g. "h_45" or "c_1"), DateTime>
  final favorites = ValueNotifier<Map<String, DateTime>>({});

  /// [strict]이면 읽을 수 없는 데이터에서 예외를 던진다 (복원 데이터 검사용).
  /// 아니면 읽을 수 있는 항목만 살리고, 원본은 '<키>_corrupt'에 남겨 앱이 항상 시작되게 한다.
  Future<void> init({bool strict = false}) async {
    _prefs = await SharedPreferences.getInstance();
    await _load(strict);
    await _migrateOldFormat();
  }

  Future<void> _load(bool strict) async {
    final raw = _prefs.getString(_key);
    final result = <String, DateTime>{};
    if (raw != null) {
      final damaged = !readEntries(strict, () {
        return (jsonDecode(raw) as Map<String, dynamic>).entries;
      }, (e) => result[e.key] = DateTime.parse(e.value as String));
      if (damaged) await _prefs.setString('${_key}_corrupt', raw);
    }
    favorites.value = result;
  }

  // Migrate old format: bare int keys "45" → "h_45"
  Future<void> _migrateOldFormat() async {
    final oldRaw = _prefs.getString('favorites');
    if (oldRaw == null) return;
    try {
      final old = jsonDecode(oldRaw) as Map<String, dynamic>;
      if (old.isEmpty) return;
      final current = Map<String, DateTime>.from(favorites.value);
      for (final entry in old.entries) {
        final newKey = 'h_${entry.key}';
        current.putIfAbsent(newKey, () => DateTime.parse(entry.value as String));
      }
      favorites.value = current;
      await _save();
      await _prefs.remove('favorites');
    } catch (_) {}
  }

  Future<void> toggle(String songId) async {
    final current = Map<String, DateTime>.from(favorites.value);
    if (current.containsKey(songId)) {
      current.remove(songId);
    } else {
      current[songId] = DateTime.now();
    }
    favorites.value = current;
    await _save();
  }

  Future<void> _save() async {
    await _prefs.setString(
      _key,
      jsonEncode(favorites.value.map((k, v) => MapEntry(k, v.toIso8601String()))),
    );
  }

  bool isFavorite(String songId) => favorites.value.containsKey(songId);

  DateTime? addedDate(String songId) => favorites.value[songId];

  String formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return tr('오늘', 'Today');
    if (diff.inDays == 1) return tr('어제', 'Yesterday');
    if (diff.inDays < 7) return tr('${diff.inDays}일 전', '${diff.inDays} days ago');
    return L10n.monthDay(date);
  }

  List<String> sortedByDate({String? prefix}) {
    var entries = favorites.value.entries.toList();
    if (prefix != null) entries = entries.where((e) => e.key.startsWith(prefix)).toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) => e.key).toList();
  }
}
