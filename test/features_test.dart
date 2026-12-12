import 'dart:convert';

import 'package:alba_pay_guard/data/local_store.dart';
import 'package:alba_pay_guard/logic/pay_calculator.dart';
import 'package:alba_pay_guard/logic/rights_kit.dart';
import 'package:alba_pay_guard/models/deduction.dart';
import 'package:alba_pay_guard/models/pay_settings.dart';
import 'package:alba_pay_guard/models/shift.dart';
import 'package:alba_pay_guard/models/workplace.dart';
import 'package:alba_pay_guard/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 퇴근 시각이 출근보다 이르거나 같으면 다음 날 퇴근으로 본다.
Shift shift(String id, int y, int m, int d, int sh, int sm, int eh, int em) {
  final start = DateTime(y, m, d, sh, sm);
  var end = DateTime(y, m, d, eh, em);
  if (!end.isAfter(start)) end = DateTime(y, m, d + 1, eh, em);
  return Shift(id: id, start: start, end: end);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 2026-11-30 은 월요일
  final week = DateTime(2026, 11, 30);
  const settings = PaySettings(hourlyWage: 10000, fiveOrMore: true);

  group('연장수당 (PRD FR-6)', () {
    test('하루 10시간이면 8시간 초과 2시간에 50% 가산 10,000원', () {
      final pay = PayCalculator.calculateWeek(
        [shift('a', 2026, 11, 30, 9, 0, 19, 0)],
        week,
        settings,
      );
      expect(pay.totalMinutes, 600);
      expect(pay.overtimeMinutes, 120);
      expect(pay.basePay, 100000);
      expect(pay.overtimePay, 10000);
      expect(pay.total, 110000);
    });

    test('주 40시간, 하루 8시간 이하면 연장근로 없음', () {
      final shifts = [
        for (var i = 0; i < 5; i++) shift('d$i', 2026, 11, 30 + i, 9, 0, 17, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);
      expect(pay.overtimeMinutes, 0);
      expect(pay.overtimePay, 0);
    });

    test('하루 9시간씩 5일(45시간)은 하루 초과분 5시간 = 25,000원', () {
      final shifts = [
        for (var i = 0; i < 5; i++) shift('d$i', 2026, 11, 30 + i, 9, 0, 18, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);
      expect(pay.totalMinutes, 2700);
      expect(pay.overtimeMinutes, 300);
      expect(pay.overtimePay, 25000);
      expect(pay.holidayPay, 80000);
      expect(pay.total, 450000 + 25000 + 80000);
    });

    test('하루 8시간씩 6일(48시간)은 주 40시간 초과분 8시간 = 40,000원', () {
      final shifts = [
        for (var i = 0; i < 6; i++) shift('d$i', 2026, 11, 30 + i, 9, 0, 17, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);
      expect(pay.totalMinutes, 2880);
      expect(pay.overtimeMinutes, 480);
      expect(pay.overtimePay, 40000);
    });

    test('자정을 넘기는 근무는 시작한 날의 근무로 센다', () {
      final pay = PayCalculator.calculateWeek(
        [shift('a', 2026, 12, 4, 20, 0, 6, 0)],
        week,
        settings,
      );
      expect(pay.totalMinutes, 600);
      expect(pay.overtimeMinutes, 120);
    });

    test('4인 이하 사업장은 연장 가산이 없다', () {
      final pay = PayCalculator.calculateWeek(
        [shift('a', 2026, 11, 30, 9, 0, 19, 0)],
        week,
        const PaySettings(hourlyWage: 10000, fiveOrMore: false),
      );
      expect(pay.overtimeMinutes, 120);
      expect(pay.overtimePay, 0);
    });

    test('연장수당만큼 부족하면 연장수당 누락으로 진단', () {
      final pay = PayCalculator.calculateWeek(
        [shift('a', 2026, 11, 30, 9, 0, 19, 0)],
        week,
        settings,
      );
      expect(PayCalculator.diagnose(pay, 100000), '연장수당이 빠졌을 수 있어요.');
    });

    test('주휴수당과 연장수당이 함께 빠진 경우도 찾는다', () {
      final shifts = [
        for (var i = 0; i < 5; i++) shift('d$i', 2026, 11, 30 + i, 9, 0, 18, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);
      final message = PayCalculator.diagnose(pay, pay.total - 105000);
      expect(message, contains('주휴수당'));
      expect(message, contains('연장수당'));
      expect(message, isNot(contains('야간수당')));
    });
  });

  group('세금·4대보험 공제 (PRD FR-7)', () {
    test('공제 안 함이면 그대로', () {
      expect(Deductions.net(DeductionType.none, 195000), 195000);
      expect(Deductions.lines(DeductionType.none, 195000), isEmpty);
    });

    test('3.3%: 195,000원이면 소득세 5,850 + 지방소득세 585 = 6,435원', () {
      final lines = Deductions.lines(DeductionType.freelance, 195000);
      expect(lines.map((l) => l.amount).toList(), [5850, 585]);
      expect(Deductions.total(DeductionType.freelance, 195000), 6435);
      expect(Deductions.net(DeductionType.freelance, 195000), 188565);
    });

    test('4대보험: 1,000,000원이면 47,500 + 35,950 + 4,723 + 9,000 = 97,173원', () {
      final lines = Deductions.lines(DeductionType.insurance, 1000000);
      expect(lines.map((l) => l.amount).toList(), [47500, 35950, 4723, 9000]);
      expect(Deductions.net(DeductionType.insurance, 1000000), 902827);
    });

    test('금액이 0이면 공제도 없다', () {
      expect(Deductions.lines(DeductionType.insurance, 0), isEmpty);
    });
  });

  group('주휴수당 15시간 경계 알림', () {
    test('14시간이면 60분 남고, 채우면 추가 기본급 + 주휴수당 = 40,000원', () {
      final shifts = [
        shift('a', 2026, 11, 30, 18, 0, 22, 0),
        shift('b', 2026, 12, 2, 18, 0, 23, 0),
        shift('c', 2026, 12, 4, 18, 0, 23, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);
      final nudge = PayCalculator.holidayNudge(pay, settings);
      expect(nudge, isNotNull);
      expect(nudge!.minutesLeft, 60);
      expect(nudge.gain, 40000);
    });

    test('15시간 이상이거나 기록이 없으면 알림 없음', () {
      final enough = PayCalculator.calculateWeek(
        [
          shift('a', 2026, 11, 30, 18, 0, 23, 0),
          shift('b', 2026, 12, 2, 18, 0, 23, 0),
          shift('c', 2026, 12, 4, 18, 0, 23, 0),
        ],
        week,
        settings,
      );
      expect(PayCalculator.holidayNudge(enough, settings), isNull);

      final empty = PayCalculator.calculateWeek(const [], week, settings);
      expect(PayCalculator.holidayNudge(empty, settings), isNull);
    });
  });

  group('권리 보호 키트 문자', () {
    final shifts = [
      shift('a', 2026, 11, 30, 18, 0, 23, 0),
      shift('b', 2026, 12, 2, 18, 0, 23, 0),
      shift('c', 2026, 12, 4, 18, 0, 23, 0),
    ];
    final pay = PayCalculator.calculateWeek(shifts, week, settings);

    test('주휴수당이 빠진 경우 근거와 항목을 담는다', () {
      final message = RightsKit.buildMessage(
        pay: pay,
        hourlyWage: 10000,
        shifts: shifts,
        actual: 165000,
      );
      expect(message, contains('안녕하세요, 사장님'));
      expect(message, contains('11.30 ~ 12.6'));
      expect(message, contains('11월 30일 (월) 18:00~23:00 (5시간)'));
      expect(message, contains('- 주휴수당 30,000원'));
      expect(message, contains('합계 195,000원'));
      expect(message, contains('받은 금액은 165,000원이라서 30,000원 차이'));
      expect(message, contains('주휴수당 금액과 차이가 같아서'));
    });

    test('원인을 찾지 못하면 항목 추정 문장은 빠진다', () {
      final message = RightsKit.buildMessage(
        pay: pay,
        hourlyWage: 10000,
        shifts: shifts,
        actual: 190000,
      );
      expect(message, contains('5,000원 차이'));
      expect(message, isNot(contains('차이가 같아서')));
    });

    test('문자를 보낸 뒤 할 일에 1350 안내가 있다', () {
      expect(RightsKit.steps.any((s) => s.contains('1350')), isTrue);
    });
  });

  group('근무지 모델과 저장', () {
    test('예전 근무 기록(workplaceId 없음)은 기본 근무지로 읽는다', () {
      final shift = Shift.fromJson({
        'id': 'x',
        'start': DateTime(2026, 11, 30, 18).toIso8601String(),
        'end': DateTime(2026, 11, 30, 23).toIso8601String(),
      });
      expect(shift.workplaceId, Workplace.mainId);
    });

    test('근무지 JSON 왕복', () {
      const w = Workplace(
        id: 'w1',
        name: '카페',
        hourlyWage: 11000,
        fiveOrMore: false,
        deduction: DeductionType.insurance,
      );
      final back = Workplace.fromJson(
        jsonDecode(jsonEncode(w.toJson())) as Map<String, dynamic>,
      );
      expect(back.name, '카페');
      expect(back.hourlyWage, 11000);
      expect(back.fiveOrMore, isFalse);
      expect(back.deduction, DeductionType.insurance);
    });

    test('예전 설정만 있으면 기본 근무지로 옮겨 온다', () async {
      SharedPreferences.setMockInitialValues({
        'settings': jsonEncode({'hourlyWage': 11000, 'fiveOrMore': false}),
      });
      final store = LocalStore(await SharedPreferences.getInstance());
      final list = store.loadWorkplaces();
      expect(list, hasLength(1));
      expect(list.single.id, Workplace.mainId);
      expect(list.single.hourlyWage, 11000);
      expect(list.single.fiveOrMore, isFalse);
    });
  });

  group('여러 근무지 (PRD FR-8)', () {
    Future<AppState> newState() async {
      SharedPreferences.setMockInitialValues({});
      return AppState(LocalStore(await SharedPreferences.getInstance()));
    }

    test('근무지별로 따로 계산하고 합계를 낸다', () async {
      final state = await newState();
      state.updateSettings(
        const PaySettings(hourlyWage: 10000, fiveOrMore: true),
      );
      expect(
        state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23)),
        isNull,
      );

      state.addWorkplace(const Workplace(
        id: 'w2',
        name: '카페',
        hourlyWage: 12000,
        fiveOrMore: false,
      ));
      expect(state.currentWorkplace.id, 'w2');
      expect(
        state.addShift(DateTime(2026, 12, 1, 18), DateTime(2026, 12, 1, 20)),
        isNull,
      );

      // 카페: 2시간 x 12,000원 = 24,000원 / 내 알바: 기본 50,000 + 야간 5,000 = 55,000원
      expect(state.monthTotal(2026, 11), 24000);
      state.selectWorkplace(Workplace.mainId);
      expect(state.monthTotal(2026, 11), 55000);
      expect(state.monthTotalAll(2026, 11), 79000);
    });

    test('근무지마다 공제 방식이 달라도 합계는 근무지별 공제 후 금액을 더한다', () async {
      final state = await newState();
      state.updateSettings(
        const PaySettings(hourlyWage: 10000, fiveOrMore: true),
      );
      state.updateWorkplace(
        state.currentWorkplace.copyWith(deduction: DeductionType.freelance),
      );
      state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23));
      state.addWorkplace(const Workplace(
        id: 'w2',
        name: '카페',
        hourlyWage: 12000,
        fiveOrMore: false,
      ));
      state.addShift(DateTime(2026, 12, 1, 18), DateTime(2026, 12, 1, 20));

      // 55,000원 - (1,650 + 165) = 53,185원, 카페 24,000원(공제 없음)
      expect(state.monthNetAll(2026, 11), 53185 + 24000);
    });

    test('다른 근무지와 시간이 겹치는 기록은 저장하지 않는다', () async {
      final state = await newState();
      state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23));
      state.addWorkplace(const Workplace(id: 'w2', name: '카페'));
      final error = state.addShift(
        DateTime(2026, 11, 30, 20),
        DateTime(2026, 11, 30, 22),
      );
      expect(error, isNotNull);
    });

    test('근무지를 지우면 그 근무 기록도 사라지고, 마지막 한 곳은 못 지운다', () async {
      final state = await newState();
      state.updateSettings(
        const PaySettings(hourlyWage: 10000, fiveOrMore: true),
      );
      state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23));
      state.addWorkplace(const Workplace(
        id: 'w2',
        name: '카페',
        hourlyWage: 12000,
        fiveOrMore: false,
      ));
      state.addShift(DateTime(2026, 12, 1, 18), DateTime(2026, 12, 1, 20));

      state.removeWorkplace('w2');
      expect(state.workplaces, hasLength(1));
      expect(state.monthTotalAll(2026, 11), 55000);

      state.removeWorkplace(Workplace.mainId);
      expect(state.workplaces, hasLength(1));
    });

    test('달력용: 그 달의 날짜별 근무 분', () async {
      final state = await newState();
      state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23));
      state.addShift(DateTime(2026, 12, 2, 18), DateTime(2026, 12, 2, 22));
      expect(state.minutesByDay(2026, 12), {2: 240});
      expect(state.minutesByDay(2026, 11), {30: 300});
      expect(state.shiftsOnDay(DateTime(2026, 12, 2)), hasLength(1));
    });
  });
}
