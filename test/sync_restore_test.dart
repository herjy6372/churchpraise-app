import 'dart:convert';

import 'package:churchpraise/services/local_backup_service.dart';
import 'package:churchpraise/services/reading_plan_service.dart';
import 'package:churchpraise/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('서버 복원: 정해진 필드와 anno_v1_ 필기만 쓴다', () async {
    SharedPreferences.setMockInitialValues({'app_theme': 'dark'});
    await SyncService.applyBackupData({
      'favorites': '{"h_1":"2026-11-01T00:00:00.000"}',
      'unknownField': 'ignored',
      'annotations': jsonEncode({
        'anno_v1_h_1_p1': '[]',
        'app_theme': 'light', // 다른 설정을 덮어쓰려는 키
        'anno_v1_bad': 'not json',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favorites_v2'), '{"h_1":"2026-11-01T00:00:00.000"}');
    expect(prefs.getString('anno_v1_h_1_p1'), '[]');
    expect(prefs.getString('app_theme'), 'dark');
    expect(prefs.containsKey('anno_v1_bad'), isFalse);
    expect(prefs.containsKey('unknownField'), isFalse);
  });

  test('서버 복원: 앱이 읽을 수 없는 데이터면 원래 값을 유지', () async {
    SharedPreferences.setMockInitialValues(
        {'favorites_v2': '{"h_2":"2026-11-01T00:00:00.000"}'});
    await expectLater(
      SyncService.applyBackupData({
        'favorites': '{"h_1":true}',
        'readingPlan2027': '[5]',
        'annotations': jsonEncode({'anno_v1_x': '[]'}),
      }),
      throwsA(isA<InvalidBackupException>()),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favorites_v2'), '{"h_2":"2026-11-01T00:00:00.000"}');
    expect(prefs.getString(ReadingPlanService.prefKey), isNull);
    expect(prefs.containsKey('anno_v1_x'), isFalse);
  });

  test('서버 복원: 필기 필드가 JSON 객체가 아니면 아무것도 쓰지 않는다', () async {
    SharedPreferences.setMockInitialValues({});
    await expectLater(
      SyncService.applyBackupData({
        'favorites': '{}',
        'annotations': 'broken',
      }),
      throwsA(isA<InvalidBackupException>()),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('favorites_v2'), isFalse);
  });
}
