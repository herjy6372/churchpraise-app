import 'package:churchpraise/widgets/seasonal_greeting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('seasonFor', () {
    test('12월 1일~25일은 성탄, 다가오는 새해는 다음 해', () {
      for (final d in [
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 6),
        DateTime(2026, 12, 25, 23, 59),
      ]) {
        final s = seasonFor(d)!;
        expect(s.kind, SeasonKind.christmas);
        expect(s.newYear, 2027);
        expect(s.messages, contains('Merry Christmas'));
      }
    });

    test('12월 26일~31일은 다음 해 새해 인사', () {
      final s = seasonFor(DateTime(2026, 12, 26))!;
      expect(s.kind, SeasonKind.yearEnd);
      expect(s.messages.first, 'Happy New Year!');
      expect(s.newYear, 2027);
      expect(
        seasonFor(DateTime(2026, 12, 31, 23, 59))!.kind,
        SeasonKind.yearEnd,
      );
    });

    test('1월 1일~9일은 그해 새해 인사', () {
      final s = seasonFor(DateTime(2027, 1, 1))!;
      expect(s.kind, SeasonKind.newYear);
      expect(s.messages, ['Happy New Year!', '새해 복 많이 받으세요']);
      expect(
        seasonFor(DateTime(2027, 1, 9, 23, 59))!.kind,
        SeasonKind.newYear,
      );
    });

    test('좁은 배지용 두 줄 나누기', () {
      expect(twoLines('Merry Christmas'), 'Merry\nChristmas');
      expect(twoLines('Happy New Year!'), 'Happy New\nYear!');
      expect(twoLines('한 해 동안 감사했어요'), '한 해 동안\n감사했어요');
      expect(twoLines('새해 복 많이 받으세요'), '새해 복 많이\n받으세요');
      expect(twoLines('기쁘다 구주 오셨네').split('\n').length, 2);
    });

    test('그 밖의 기간에는 보이지 않음', () {
      expect(seasonFor(DateTime(2027, 1, 10)), isNull);
      expect(seasonFor(DateTime(2027, 6, 1)), isNull);
      expect(seasonFor(DateTime(2027, 11, 30)), isNull);
    });
  });

  Future<void> pumpBadge(WidgetTester tester, DateTime now) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '성경&찬양',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: SeasonalGreeting(key: ValueKey(now), now: now),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('성탄 배지: 문구가 번갈아 바뀌고 누르면 말씀이 나온다', (tester) async {
    await pumpBadge(tester, DateTime(2026, 12, 6));
    expect(find.text('Merry Christmas'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('기쁘다 구주 오셨네'), findsOneWidget);

    await tester.tap(find.byType(SeasonalGreeting));
    await tester.pump();
    expect(find.textContaining('누가복음 2:11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('새해 배지와 기간 밖에는 아무것도 없음', (tester) async {
    await pumpBadge(tester, DateTime(2027, 1, 1));
    expect(find.text('Happy New Year!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));

    await pumpBadge(tester, DateTime(2027, 3, 1));
    expect(
      find.descendant(
        of: find.byType(SeasonalGreeting),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('휴대폰 폭에서는 그림과 문구가 번갈아 나오고 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3; // 360dp
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '성경&찬양',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                ),
                const SizedBox(width: 8),
                Flexible(child: SeasonalGreeting(now: DateTime(2026, 12, 6))),
              ],
            ),
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.dark_mode)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.login)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.settings)),
            ],
          ),
        ),
      ),
    );
    // 처음에는 그림만
    expect(find.text('Merry Christmas'), findsNothing);
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Merry\nChristmas'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Merry\nChristmas'), findsNothing);
    expect(tester.takeException(), isNull);

    // 배지가 제목 옆 공간 안에 들어간다
    final badge = tester.getRect(find.byType(SeasonalGreeting));
    final settings = tester.getRect(find.byIcon(Icons.dark_mode));
    expect(badge.right, lessThanOrEqualTo(settings.left));
  });
}
