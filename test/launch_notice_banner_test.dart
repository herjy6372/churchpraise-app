import 'package:churchpraise/widgets/launch_notice_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Widget app() =>
      const MaterialApp(home: Scaffold(body: LaunchNoticeBanner()));

  testWidgets('닫으면 사라지고 다시 열어도 보이지 않는다', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(app());
    await t.pump();
    expect(find.textContaining('정식 출시'), findsOneWidget);

    await t.tap(find.byTooltip('닫기'));
    await t.pump();
    expect(find.textContaining('정식 출시'), findsNothing);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app());
    await t.pump();
    expect(find.textContaining('정식 출시'), findsNothing);
  });
}
