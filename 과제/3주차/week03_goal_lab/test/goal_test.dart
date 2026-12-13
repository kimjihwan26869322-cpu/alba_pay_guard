import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week03_goal_lab/main.dart';

void main() {
  testWidgets('AC1: 목표를 입력하고 추가하면 목록에 보이고 입력칸이 비워진다', (tester) async {
    // Given: 목표가 없는 첫 화면
    await tester.pumpWidget(const GoalLabApp());
    expect(find.text('아직 목표가 없어요.'), findsOneWidget);

    // When: "Flutter 3장 읽기"를 입력하고 추가
    await tester.enterText(find.byKey(const Key('goalInput')), '  Flutter 3장 읽기 ');
    await tester.tap(find.byKey(const Key('addButton')));
    await tester.pump();

    // Then: 앞뒤 공백 없이 목록에 1개, 요약은 0/1, 입력칸은 빈 값
    expect(find.text('Flutter 3장 읽기'), findsOneWidget);
    expect(find.text('완료 0 / 1'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const Key('goalInput')));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('AC2: 빈 값이나 공백만 넣으면 추가하지 않고 오류를 보여 준다', (tester) async {
    // Given: 목표가 없는 첫 화면
    await tester.pumpWidget(const GoalLabApp());

    // When: 공백만 입력하고 추가
    await tester.enterText(find.byKey(const Key('goalInput')), '   ');
    await tester.tap(find.byKey(const Key('addButton')));
    await tester.pump();

    // Then: 오류 문구가 보이고 목록은 그대로 비어 있다
    expect(find.text('목표를 입력해 주세요.'), findsOneWidget);
    expect(find.text('완료 0 / 0'), findsOneWidget);
    expect(find.text('아직 목표가 없어요.'), findsOneWidget);
  });

  testWidgets('AC3: 목표를 누르면 완료로, 다시 누르면 미완료로 바뀐다', (tester) async {
    // Given: 목표 2개
    await tester.pumpWidget(const GoalLabApp());
    for (final title in ['단어 20개', '문제 5개']) {
      await tester.enterText(find.byKey(const Key('goalInput')), title);
      await tester.tap(find.byKey(const Key('addButton')));
      await tester.pump();
    }
    expect(find.text('완료 0 / 2'), findsOneWidget);

    // When: 첫 번째 목표를 누름
    await tester.tap(find.byKey(const Key('goal_0')));
    await tester.pump();

    // Then: 첫 번째만 완료, 두 번째는 그대로
    expect(find.text('완료 1 / 2'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byKey(const Key('goal_0'))).value,
      isTrue,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byKey(const Key('goal_1'))).value,
      isFalse,
    );

    // When: 같은 목표를 다시 누름 → Then: 미완료로 돌아간다
    await tester.tap(find.byKey(const Key('goal_0')));
    await tester.pump();
    expect(find.text('완료 0 / 2'), findsOneWidget);
  });
}
