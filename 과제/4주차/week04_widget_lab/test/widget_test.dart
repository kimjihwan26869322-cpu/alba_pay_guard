import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week04_widget_lab/main.dart';

void main() {
  testWidgets('AC1: 첫 화면은 0시간, 빈 목록 안내, 15시간 남음', (tester) async {
    await tester.pumpWidget(const WidgetLabApp());

    expect(find.text('이번 주 근무'), findsOneWidget);
    expect(find.text('총 0시간'), findsOneWidget);
    expect(find.text('아직 근무 기록이 없어요.'), findsOneWidget);
    expect(find.text('주휴수당까지 15시간 남음'), findsOneWidget);
  });

  testWidgets('AC2: 버튼을 한 번 누르면 월요일 5시간이 목록과 합계에 보인다', (tester) async {
    await tester.pumpWidget(const WidgetLabApp());

    await tester.tap(find.byKey(const Key('addShift')));
    await tester.pump();

    expect(find.text('월요일 18:00 ~ 23:00'), findsOneWidget);
    expect(find.text('총 5시간'), findsOneWidget);
    expect(find.text('주휴수당까지 10시간 남음'), findsOneWidget);
  });

  testWidgets('AC3: 세 번 누르면 15시간이 되어 주휴수당 대상으로 바뀐다', (tester) async {
    await tester.pumpWidget(const WidgetLabApp());

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('addShift')));
      await tester.pump();
    }

    expect(find.text('총 15시간'), findsOneWidget);
    expect(find.text('주 15시간 이상 · 주휴수당 대상'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
