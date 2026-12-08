import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/conti.dart';
import '../utils/read_entries.dart';

class ContiService {
  static final instance = ContiService._();
  ContiService._();

  static const _key = 'contis_v1';
  late SharedPreferences _prefs;

  final contis = ValueNotifier<List<Conti>>([]);

  /// [strict]이면 읽을 수 없는 데이터에서 예외를 던진다 (복원 데이터 검사용).
  /// 아니면 읽을 수 있는 항목만 살리고, 원본은 '<키>_corrupt'에 남겨 앱이 항상 시작되게 한다.
  Future<void> init({bool strict = false}) async {
    _prefs = await SharedPreferences.getInstance();
    await _load(strict);
  }

  Future<void> _load(bool strict) async {
    final raw = _prefs.getString(_key);
    final result = <Conti>[];
    if (raw != null) {
      final damaged = !readEntries(strict, () => jsonDecode(raw) as List,
          (e) => result.add(Conti.fromJson(e as Map<String, dynamic>)));
      if (damaged) await _prefs.setString('${_key}_corrupt', raw);
    }
    contis.value = result;
  }

  Future<void> _save() async {
    await _prefs.setString(
      _key,
      jsonEncode(contis.value.map((c) => c.toJson()).toList()),
    );
  }

  Future<Conti> create(String title, List<String> songIds) async {
    final c = Conti(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      createdAt: DateTime.now(),
      songIds: List.from(songIds),
    );
    contis.value = [c, ...contis.value];
    await _save();
    return c;
  }

  Future<void> update(String id, {String? title, List<String>? songIds}) async {
    final list = contis.value.toList();
    final idx = list.indexWhere((c) => c.id == id);
    if (idx == -1) return;
    if (title != null) list[idx].title = title;
    if (songIds != null) list[idx].songIds = List.from(songIds);
    contis.value = List.from(list);
    await _save();
  }

  Future<void> delete(String id) async {
    contis.value = contis.value.where((c) => c.id != id).toList();
    await _save();
  }
}
