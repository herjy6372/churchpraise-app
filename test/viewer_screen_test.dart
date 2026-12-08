import 'dart:io';

import 'package:churchpraise/models/song.dart';
import 'package:churchpraise/screens/viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final png = File('docs/icons/original/app_icon.png').absolute.path;
  const bAnno = '[{"pts":[{"x":1,"y":1}],"c":1,"w":4,"e":false}]';

  Song song(String id) => Song(
        id: id,
        title: '제목이 아주 긴 악보 $id',
        assetPath: png,
        isLocalFile: true,
        youtubeUrl: 'https://youtu.be/x',
      );

  // 악보 파일 읽기는 실제 시간이 걸리므로 runAsync 안에서 기다린다
  Future<void> settleLoad(WidgetTester t) => t.runAsync(() async {
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          await t.pump();
        }
      });

  Future<void> open(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'anno_v1_B': bAnno});
    final list = [song('A'), song('B'), song('C')];
    await t.pumpWidget(MaterialApp(
        home: ViewerScreen(initialSong: list[0], songList: list)));
    await settleLoad(t);
  }

  Future<void> drawOnA(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.draw).first);
    await t.pump();
    final g = await t.startGesture(const Offset(200, 300));
    await g.moveBy(const Offset(40, 40));
    await g.up();
    await t.pump();
  }

  Future<void> next(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.chevron_right));
    await t.pump();
    await t.pump();
  }

  testWidgets('빠르게 넘겨도 이전 곡의 필기가 다음 곡을 덮어쓰지 않는다', (t) async {
    await open(t, const Size(1000, 1200));
    await drawOnA(t);
    await next(t);
    await next(t); // B를 불러오기 전에 C로
    await settleLoad(t);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('anno_v1_A'), isNotNull);
    expect(prefs.getString('anno_v1_B'), bAnno);
    expect(prefs.getString('anno_v1_C'), isNull);
  });

  testWidgets('다음 곡을 불러오는 중에 닫아도 필기가 섞이지 않는다', (t) async {
    await open(t, const Size(1000, 1200));
    await drawOnA(t);
    await next(t);
    await t.pumpWidget(const SizedBox());
    await t.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('anno_v1_A'), isNotNull);
    expect(prefs.getString('anno_v1_B'), bAnno);
  });

  for (final width in [320.0, 360.0, 412.0, 540.0, 800.0]) {
    testWidgets('폭 ${width.toInt()}에서 도구 줄이 화면을 넘지 않는다', (t) async {
      await open(t, Size(width, 850));
      expect(t.takeException(), isNull);
      await drawOnA(t);
      expect(t.takeException(), isNull);
      for (final icon in [Icons.undo, Icons.redo, Icons.delete_outline, Icons.save]) {
        expect(t.getRect(find.byIcon(icon)).right, lessThanOrEqualTo(width));
      }
      // 필기 모드를 끄면 위쪽 막대에 저장 버튼이 나온다
      await t.tap(find.byIcon(Icons.draw).first);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byIcon(Icons.save), findsOneWidget);
    });
  }
}
