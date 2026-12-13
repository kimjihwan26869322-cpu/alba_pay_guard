import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week2_first_app/main.dart';

void main() {
  testWidgets('바꾼 문구가 보이고 버튼을 누르면 횟수가 1 늘어난다', (tester) async {
    await tester.pumpWidget(const FirstApp());

    expect(find.text('안녕하세요, 2주차 첫 실행 확인 중입니다!'), findsOneWidget);
    expect(find.text('버튼을 누른 횟수: 0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('버튼을 누른 횟수: 1'), findsOneWidget);
  });
}
