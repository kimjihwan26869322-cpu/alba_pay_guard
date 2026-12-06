import '../models/pay_settings.dart';
import '../models/shift.dart';

/// 한 주(월~일)의 급여 계산 결과.
class WeekPay {
  const WeekPay({
    required this.weekStart,
    required this.totalMinutes,
    required this.nightMinutes,
    required this.basePay,
    required this.nightPay,
    required this.holidayPay,
    required this.holidayEligible,
    required this.nightApplied,
  });

  final DateTime weekStart;
  final int totalMinutes;
  final int nightMinutes;
  final int basePay;
  final int nightPay;
  final int holidayPay;

  /// 주 15시간 이상 근무했는가.
  final bool holidayEligible;

  /// 야간 가산이 적용되는 사업장(5인 이상)인가.
  final bool nightApplied;

  int get total => basePay + nightPay + holidayPay;
  bool get isEmpty => totalMinutes == 0;
}

/// 급여 계산 규칙. 화면과 분리되어 있어 단위 테스트로 검증한다.
///
/// 규칙은 PRD.md 5번 항목과 같다.
/// - 기본급 = 근무 시간 x 시급
/// - 야간수당 = 22:00~06:00 근무 시간 x 시급 x 0.5 (5인 이상 사업장만)
/// - 주휴수당 = 주 근무시간 / 40 x 8시간(최대 8시간) x 시급 (주 15시간 이상, 개근 가정)
class PayCalculator {
  const PayCalculator._();

  static const int nightStartHour = 22;
  static const int nightEndHour = 6;
  static const int holidayMinMinutes = 15 * 60;
  static const int holidayMaxMinutes = 40 * 60;

  /// 금액 차이가 이 값 이하면 같은 항목으로 본다(반올림 오차 허용).
  static const int tolerance = 10;

  /// 그 날짜가 속한 주의 월요일 00:00.
  static DateTime weekStartOf(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));

  /// 근무 기록 중 해당 주(월요일 기준)에 시작한 것만, 시작 시각 순으로.
  static List<Shift> shiftsInWeek(List<Shift> shifts, DateTime weekStart) {
    final result =
        shifts.where((s) => weekStartOf(s.start) == weekStart).toList();
    result.sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  /// [start, end) 구간 중 22:00~06:00에 걸치는 분.
  static int nightMinutes(DateTime start, DateTime end) {
    var total = 0;
    var day = DateTime(start.year, start.month, start.day - 1);
    final lastDay = DateTime(end.year, end.month, end.day);
    while (!day.isAfter(lastDay)) {
      final windowStart = DateTime(day.year, day.month, day.day, nightStartHour);
      final windowEnd =
          DateTime(day.year, day.month, day.day + 1, nightEndHour);
      total += _overlapMinutes(start, end, windowStart, windowEnd);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return total;
  }

  static int _overlapMinutes(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    final s = aStart.isAfter(bStart) ? aStart : bStart;
    final e = aEnd.isBefore(bEnd) ? aEnd : bEnd;
    return e.isAfter(s) ? e.difference(s).inMinutes : 0;
  }

  static WeekPay calculateWeek(
    List<Shift> shifts,
    DateTime weekStart,
    PaySettings settings,
  ) {
    var total = 0;
    var night = 0;
    for (final s in shiftsInWeek(shifts, weekStart)) {
      total += s.minutes;
      night += nightMinutes(s.start, s.end);
    }

    final wage = settings.hourlyWage;
    final basePay = (total * wage / 60).round();
    final nightPay = settings.fiveOrMore ? (night * wage / 120).round() : 0;

    final eligible = total >= holidayMinMinutes;
    final capped = total > holidayMaxMinutes ? holidayMaxMinutes : total;
    // 주 소정근로시간/40 x 8시간 = capped/5 분 -> 시급으로 환산
    final holidayPay = eligible ? (capped * wage / 300).round() : 0;

    return WeekPay(
      weekStart: weekStart,
      totalMinutes: total,
      nightMinutes: night,
      basePay: basePay,
      nightPay: nightPay,
      holidayPay: holidayPay,
      holidayEligible: eligible,
      nightApplied: settings.fiveOrMore,
    );
  }

  /// 월요일이 해당 월에 속하는 주들의 예상 급여 합계.
  static int monthTotal(
    List<Shift> shifts,
    PaySettings settings,
    int year,
    int month,
  ) {
    final weeks = <DateTime>{};
    for (final s in shifts) {
      final w = weekStartOf(s.start);
      if (w.year == year && w.month == month) weeks.add(w);
    }
    var sum = 0;
    for (final w in weeks) {
      sum += calculateWeek(shifts, w, settings).total;
    }
    return sum;
  }

  /// 실제 받은 급여가 예상보다 적을 때 어떤 항목이 빠졌는지 추정한다.
  /// 부족하지 않으면 null.
  static String? diagnose(WeekPay pay, int actual) {
    final diff = pay.total - actual;
    if (diff <= tolerance) return null;

    bool close(int a, int b) => (a - b).abs() <= tolerance;

    if (pay.holidayPay > 0 &&
        pay.nightPay > 0 &&
        close(diff, pay.holidayPay + pay.nightPay)) {
      return '주휴수당과 야간수당이 모두 빠졌을 수 있어요.';
    }
    if (pay.holidayPay > 0 && close(diff, pay.holidayPay)) {
      return '주휴수당이 빠졌을 수 있어요.';
    }
    if (pay.nightPay > 0 && close(diff, pay.nightPay)) {
      return '야간수당이 빠졌을 수 있어요.';
    }
    return '차액의 원인을 알 수 없어요. 근무 시간과 시급이 명세서와 같은지 확인해 보세요.';
  }
}
