import 'package:churchpraise/data/tag_definitions.dart';
import 'package:churchpraise/l10n.dart';
import 'package:churchpraise/main.dart';
import 'package:churchpraise/screens/conti_editor_screen.dart';
import 'package:churchpraise/screens/reading_plan_screen.dart';
import 'package:churchpraise/services/app_settings.dart';
import 'package:churchpraise/services/bible_service.dart';
import 'package:churchpraise/widgets/filter_sheet.dart';
import 'package:churchpraise/widgets/seasonal_greeting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면에 남아 있는 한글 문구
List<String> hangulTexts(WidgetTester t) => [
      for (final w in t.widgetList<RichText>(find.byType(RichText)))
        if (RegExp('[가-힣]').hasMatch(w.text.toPlainText()))
          w.text.toPlainText(),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => L10n.isEnglish = false);

  test('시스템 설정이면 기기 언어가 한국어일 때만 한국어', () {
    expect(L10n.resolveEnglish(AppLanguage.system, deviceLanguage: 'ko'), isFalse);
    expect(L10n.resolveEnglish(AppLanguage.system, deviceLanguage: 'en'), isTrue);
    expect(L10n.resolveEnglish(AppLanguage.korean, deviceLanguage: 'en'), isFalse);
    expect(L10n.resolveEnglish(AppLanguage.english, deviceLanguage: 'ko'), isTrue);
  });

  test('고른 언어를 저장하고 다시 불러온다', () async {
    final s = AppSettings.instance;
    await s.init();
    expect(s.language.value, AppLanguage.system);
    await s.setLanguage(AppLanguage.english);
    expect(L10n.isEnglish, isTrue);

    s.language.value = AppLanguage.system;
    L10n.isEnglish = false;
    await s.init();
    expect(s.language.value, AppLanguage.english);
    expect(L10n.isEnglish, isTrue);

    await s.setLanguage(AppLanguage.korean);
    expect(L10n.isEnglish, isFalse);
  });

  test('영어 화면에서도 저장·검색용 한글 값은 그대로다', () {
    L10n.isEnglish = true;
    expect(TagCategory.all.first, '박자');
    expect(tagLabel('박자'), 'Time');
    expect(tagLabel('4/4'), '4/4');
    for (final c in TagCategory.all) {
      for (final v in [c, ...TagDefinitions.optionsFor(c)]) {
        expect(tagLabel(v), isNot(matches('[가-힣]')), reason: v);
      }
    }

    const john = BibleBook(index: 42, name: '요한복음', shortName: '요', chapters: []);
    expect(john.name, '요한복음');
    expect(john.displayName, 'John');
    expect(john.displayShortName, 'John');
    const rev = BibleBook(index: 65, name: '요한계시록', shortName: '계', chapters: []);
    expect(rev.displayName, 'Revelation');
    expect(rev.displayShortName, 'Rev');
    expect(BibleService.shortNames, hasLength(66));
    expect(formatVerseRanges([1, 2, 3, 5]), '1–3, 5');

    L10n.isEnglish = false;
    expect(john.displayName, '요한복음');
    expect(BibleService.shortNames, hasLength(66));
    expect(formatVerseRanges([1, 2, 3, 5]), '1~3, 5');
  });

  testWidgets('영어 화면에 한글 문구가 남지 않는다', (t) async {
    L10n.isEnglish = true;
    final screens = <Widget>[
      const ReadingPlanScreen(),
      const ContiEditorScreen(),
      Scaffold(
        body: FilterSheet(
          activeFilters: const {'주제': '감사'},
          favoritesOnly: false,
          onApply: (_, _) {},
        ),
      ),
      Scaffold(body: SeasonalGreeting(now: DateTime(2027, 1, 3))),
    ];
    for (final s in screens) {
      await t.pumpWidget(MaterialApp(key: UniqueKey(), home: s));
      await t.pump(const Duration(seconds: 1));
      expect(hangulTexts(t), isEmpty, reason: '$s');
      expect(t.takeException(), isNull, reason: '$s');
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('언어를 바꾸면 열려 있는 화면의 const 위젯까지 바로 바뀐다', (t) async {
    await AppSettings.instance.init();
    await AppSettings.instance.setLanguage(AppLanguage.korean);
    await t.pumpWidget(const LanguageRebuilder(
      child: MaterialApp(home: Scaffold(body: _ConstLabel())),
    ));
    expect(find.text('설정'), findsOneWidget);
    await AppSettings.instance.setLanguage(AppLanguage.english);
    await t.pump();
    expect(find.text('Settings'), findsOneWidget);
  });
}

class _ConstLabel extends StatelessWidget {
  const _ConstLabel();
  @override
  Widget build(BuildContext context) => Text(tr('설정', 'Settings'));
}
