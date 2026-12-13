import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week06_notice_app/main.dart';

void main() {
  const wait = Duration(seconds: 1);

  testWidgets('AC1: 시작하면 로딩을 보여 주고, 끝나면 공지 목록을 보여 준다', (tester) async {
    final service = NoticeService(delay: wait);
    await tester.pumpWidget(NoticeApp(service: service));

    expect(find.text('불러오는 중…'), findsOneWidget);

    await tester.pump(wait);
    expect(find.text('기말고사 일정 안내'), findsOneWidget);
    expect(find.text('불러오는 중…'), findsNothing);
    expect(service.requestCount, 1);
  });

  testWidgets('AC2: 요청이 실패하면 오류 문구와 다시 시도 버튼을 보여 준다', (tester) async {
    final service = NoticeService(delay: wait, failTimes: 1);
    await tester.pumpWidget(NoticeApp(service: service));
    await tester.pump(wait);

    expect(find.text('공지를 불러오지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    expect(find.byKey(const Key('retry')), findsOneWidget);
  });

  testWidgets('AC3: 실패 뒤 다시 시도하면 로딩을 거쳐 목록으로 복구된다', (tester) async {
    final service = NoticeService(delay: wait, failTimes: 1);
    await tester.pumpWidget(NoticeApp(service: service));
    await tester.pump(wait);

    await tester.tap(find.byKey(const Key('retry')));
    await tester.pump();
    expect(find.text('불러오는 중…'), findsOneWidget);

    await tester.pump(wait);
    expect(find.text('기말고사 일정 안내'), findsOneWidget);
    expect(service.requestCount, 2);
  });

  testWidgets('AC4: 로딩 중에는 새로고침이 막히고, 빠르게 두 번 눌러도 요청은 한 번', (tester) async {
    final service = NoticeService(delay: wait);
    await tester.pumpWidget(NoticeApp(service: service));

    // 첫 로딩 중: 새로고침 버튼 비활성
    final button = tester.widget<IconButton>(find.byKey(const Key('refresh')));
    expect(button.onPressed, isNull);
    await tester.pump(wait);
    expect(service.requestCount, 1);

    // 성공 뒤: 화면이 다시 그려지기 전에 두 번 연속으로 누름
    await tester.tap(find.byKey(const Key('refresh')));
    await tester.tap(find.byKey(const Key('refresh')));
    await tester.pump();
    expect(service.requestCount, 2); // 3이 아니라 2

    await tester.pump(wait);
    expect(find.text('요청 횟수: 2'), findsOneWidget);
  });

  testWidgets('AC5: 응답이 오기 전에 화면이 닫혀도 오류 없이 끝난다', (tester) async {
    final service = NoticeService(delay: wait);
    await tester.pumpWidget(NoticeApp(service: service));

    // 로딩 중에 다른 화면으로 교체 → NoticePage가 dispose됨
    await tester.pumpWidget(const MaterialApp(home: Text('다른 화면')));
    await tester.pump(wait);

    expect(tester.takeException(), isNull);
    expect(find.text('다른 화면'), findsOneWidget);
  });
}
