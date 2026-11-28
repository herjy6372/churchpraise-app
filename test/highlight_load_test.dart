import 'dart:convert';

import 'package:churchpraise/services/highlight_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final h = HighlightService.instance;

  Future<Map<String, dynamic>> saved() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString(HighlightService.prefKey)!)
        as Map<String, dynamic>;
  }

  test('불러오기 전에 칠해도 저장된 형광펜이 지워지지 않음', () async {
    SharedPreferences.setMockInitialValues({
      HighlightService.prefKey: jsonEncode({'0:1:1': 0, '42:3:16': 2}),
    });
    // 앱 시작 직후처럼 아직 아무것도 불러오지 않은 상태
    h.highlights.value = {};
    HighlightService.resetForTest();

    await h.setColor(0, 1, [2], 1);
    expect(await saved(), {'0:1:1': 0, '42:3:16': 2, '0:1:2': 1});
    expect(h.colorOf(42, 3, 16), 2);
  });

  test('불러오기 전에 지워도 다른 절의 형광펜은 남음', () async {
    SharedPreferences.setMockInitialValues({
      HighlightService.prefKey: jsonEncode({'0:1:1': 0, '0:1:2': 1}),
    });
    h.highlights.value = {};
    HighlightService.resetForTest();

    await h.clear(0, 1, [2]);
    expect(await saved(), {'0:1:1': 0});
  });

  test('동시에 여러 번 불러와도 결과가 같음', () async {
    SharedPreferences.setMockInitialValues({
      HighlightService.prefKey: jsonEncode({'1:2:3': 3}),
    });
    HighlightService.resetForTest();
    await Future.wait([h.ensureLoaded(), h.ensureLoaded(), h.ensureLoaded()]);
    expect(h.colorOf(1, 2, 3), 3);
  });
}
