import 'package:churchpraise/services/app_open_ad_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final install = DateTime(2026, 12, 1, 9);

  bool show(DateTime now, [DateTime? last]) =>
      AppOpenAdService.shouldShow(now: now, firstRun: install, lastShown: last);

  test('설치한 첫날은 광고를 보여 주지 않는다', () {
    expect(show(install.add(const Duration(hours: 23))), isFalse);
    expect(show(install.add(const Duration(days: 1))), isTrue);
  });

  test('한 번 보여 주면 4시간 동안은 다시 보여 주지 않는다', () {
    final last = DateTime(2026, 12, 6, 10);
    expect(show(last.add(const Duration(hours: 3, minutes: 59)), last), isFalse);
    expect(show(last.add(const Duration(hours: 4)), last), isTrue);
  });
}
