import 'package:alba_pay_guard/logic/pay_calculator.dart';
import 'package:alba_pay_guard/models/pay_settings.dart';
import 'package:alba_pay_guard/models/shift.dart';
import 'package:flutter_test/flutter_test.dart';

/// 퇴근 시각이 출근보다 이르거나 같으면 다음 날 퇴근으로 본다.
Shift shift(String id, int y, int m, int d, int sh, int sm, int eh, int em) {
  final start = DateTime(y, m, d, sh, sm);
  var end = DateTime(y, m, d, eh, em);
  if (!end.isAfter(start)) end = DateTime(y, m, d + 1, eh, em);
  return Shift(id: id, start: start, end: end);
}

void main() {
  // 2026-11-30 은 월요일
  final week = DateTime(2026, 11, 30);
  const settings = PaySettings(hourlyWage: 10000, fiveOrMore: true);

  group('주휴수당 15시간 요건 (PRD FR-3)', () {
    test('사례 1: 정확히 15시간이면 주휴수당 30,000원, 예상 급여 195,000원', () {
      final shifts = [
        shift('a', 2026, 11, 30, 18, 0, 23, 0),
        shift('b', 2026, 12, 2, 18, 0, 23, 0),
        shift('c', 2026, 12, 4, 18, 0, 23, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);

      expect(pay.totalMinutes, 900);
      expect(pay.holidayEligible, isTrue);
      expect(pay.basePay, 150000);
      expect(pay.nightPay, 15000);
      expect(pay.holidayPay, 30000);
      expect(pay.total, 195000);
    });

    test('사례 2: 14시간이면 주휴수당 0원, 예상 급여 150,000원', () {
      final shifts = [
        shift('a', 2026, 11, 30, 18, 0, 22, 0),
        shift('b', 2026, 12, 2, 18, 0, 23, 0),
        shift('c', 2026, 12, 4, 18, 0, 23, 0),
      ];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);

      expect(pay.totalMinutes, 840);
      expect(pay.holidayEligible, isFalse);
      expect(pay.basePay, 140000);
      expect(pay.nightPay, 10000);
      expect(pay.holidayPay, 0);
      expect(pay.total, 150000);
    });

    test('주 40시간 이상이어도 주휴수당은 8시간분까지만', () {
      final fortyHours = [
        for (var i = 0; i < 5; i++) shift('d$i', 2026, 11, 30 + i, 9, 0, 17, 0),
      ];
      final forty = PayCalculator.calculateWeek(fortyHours, week, settings);
      expect(forty.totalMinutes, 2400);
      expect(forty.holidayPay, 80000);

      final fiftyHours = [
        ...fortyHours,
        shift('sat', 2026, 12, 5, 9, 0, 19, 0),
      ];
      final fifty = PayCalculator.calculateWeek(fiftyHours, week, settings);
      expect(fifty.totalMinutes, 3000);
      expect(fifty.holidayPay, 80000);
    });
  });

  group('야간수당 (PRD FR-4)', () {
    test('4인 이하 사업장은 야간 가산이 없다', () {
      final shifts = [shift('a', 2026, 11, 30, 18, 0, 23, 0)];
      final pay = PayCalculator.calculateWeek(
        shifts,
        week,
        const PaySettings(hourlyWage: 10000, fiveOrMore: false),
      );
      expect(pay.nightMinutes, 60);
      expect(pay.nightPay, 0);
      expect(pay.nightApplied, isFalse);
    });

    test('22:00~06:00 전체 구간은 480분', () {
      final minutes = PayCalculator.nightMinutes(
        DateTime(2026, 12, 1, 22, 0),
        DateTime(2026, 12, 2, 6, 0),
      );
      expect(minutes, 480);
    });

    test('이른 아침 05:00~07:00은 야간 60분', () {
      final minutes = PayCalculator.nightMinutes(
        DateTime(2026, 12, 1, 5, 0),
        DateTime(2026, 12, 1, 7, 0),
      );
      expect(minutes, 60);
    });

    test('자정을 넘기는 근무: 금요일 20:00~토요일 02:00 은 금요일 주에 속하고 야간 4시간', () {
      final shifts = [shift('a', 2026, 12, 4, 20, 0, 2, 0)];
      final pay = PayCalculator.calculateWeek(shifts, week, settings);

      expect(pay.totalMinutes, 360);
      expect(pay.nightMinutes, 240);
      expect(pay.basePay, 60000);
      expect(pay.nightPay, 20000);
    });
  });

  group('주 계산 경계', () {
    test('일요일 날짜의 주 시작은 같은 주 월요일', () {
      expect(PayCalculator.weekStartOf(DateTime(2026, 12, 6)), week);
      expect(PayCalculator.weekStartOf(DateTime(2026, 11, 30)), week);
    });

    test('근무 기록이 없는 주는 모두 0원', () {
      final pay = PayCalculator.calculateWeek(const [], week, settings);
      expect(pay.isEmpty, isTrue);
      expect(pay.total, 0);
    });

    test('월 합계는 월요일이 그 달에 속하는 주만 더한다', () {
      final shifts = [
        shift('a', 2026, 11, 30, 18, 0, 23, 0),
        shift('b', 2026, 12, 2, 18, 0, 23, 0),
        shift('c', 2026, 12, 4, 18, 0, 23, 0),
      ];
      expect(PayCalculator.monthTotal(shifts, settings, 2026, 11), 195000);
      expect(PayCalculator.monthTotal(shifts, settings, 2026, 12), 0);
    });
  });

  group('급여 검증 (PRD FR-5)', () {
    final shifts = [
      shift('a', 2026, 11, 30, 18, 0, 23, 0),
      shift('b', 2026, 12, 2, 18, 0, 23, 0),
      shift('c', 2026, 12, 4, 18, 0, 23, 0),
    ];
    final pay = PayCalculator.calculateWeek(shifts, week, settings);

    test('예상 급여와 같거나 더 받았으면 진단 없음', () {
      expect(PayCalculator.diagnose(pay, 195000), isNull);
      expect(PayCalculator.diagnose(pay, 200000), isNull);
    });

    test('주휴수당만큼 부족하면 주휴수당 누락으로 진단', () {
      final message = PayCalculator.diagnose(pay, 195000 - 30000);
      expect(message, contains('주휴수당'));
      expect(message, isNot(contains('야간수당')));
    });

    test('야간수당만큼 부족하면 야간수당 누락으로 진단', () {
      final message = PayCalculator.diagnose(pay, 195000 - 15000);
      expect(message, contains('야간수당'));
    });

    test('둘 다 빠졌으면 두 항목을 모두 언급', () {
      final message = PayCalculator.diagnose(pay, 195000 - 45000);
      expect(message, contains('주휴수당'));
      expect(message, contains('야간수당'));
    });
  });
}
