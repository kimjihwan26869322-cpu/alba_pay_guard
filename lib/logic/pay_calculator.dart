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
    this.overtimeMinutes = 0,
    this.overtimePay = 0,
  });

  final DateTime weekStart;
  final int totalMinutes;
  final int nightMinutes;
  final int basePay;
  final int nightPay;
  final int holidayPay;

  /// 연장근로(하루 8시간·주 40시간 초과) 시간과 가산 수당.
  final int overtimeMinutes;
  final int overtimePay;

  /// 주 15시간 이상 근무했는가.
  final bool holidayEligible;

  /// 야간·연장 가산이 적용되는 사업장(5인 이상)인가.
  final bool nightApplied;

  int get total => basePay + nightPay + overtimePay + holidayPay;
  bool get isEmpty => totalMinutes == 0;
}

/// 주휴수당 15시간 경계까지 남은 시간과, 그 시간을 채우면 늘어나는 금액.
class HolidayNudge {
  const HolidayNudge({required this.minutesLeft, required this.gain});

  final int minutesLeft;
  final int gain;
}

/// 급여 계산 규칙. 화면과 분리되어 있어 단위 테스트로 검증한다.
///
/// 규칙은 PRD.md 5번 항목과 같다.
/// - 기본급 = 근무 시간 x 시급
/// - 야간수당 = 22:00~06:00 근무 시간 x 시급 x 0.5 (5인 이상 사업장만)
/// - 연장수당 = 연장근로 시간 x 시급 x 0.5 (5인 이상 사업장만)
/// - 주휴수당 = 주 근무시간 / 40 x 8시간(최대 8시간) x 시급 (주 15시간 이상, 개근 가정)
class PayCalculator {
  const PayCalculator._();

  static const int nightStartHour = 22;
  static const int nightEndHour = 6;
  static const int holidayMinMinutes = 15 * 60;
  static const int holidayMaxMinutes = 40 * 60;
  static const int dailyRegularMinutes = 8 * 60;
  static const int weeklyRegularMinutes = 40 * 60;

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

  /// 한 주의 연장근로 분.
  /// = 하루 8시간 초과분의 합 + (하루 8시간까지만 센 합계 중) 주 40시간 초과분.
  /// 근무가 자정을 넘겨도 시작한 날의 근무로 센다.
  static int overtimeMinutes(List<Shift> weekShifts) {
    final perDay = <DateTime, int>{};
    for (final s in weekShifts) {
      final day = DateTime(s.start.year, s.start.month, s.start.day);
      perDay[day] = (perDay[day] ?? 0) + s.minutes;
    }
    var dailyOver = 0;
    var regular = 0;
    for (final minutes in perDay.values) {
      if (minutes > dailyRegularMinutes) {
        dailyOver += minutes - dailyRegularMinutes;
        regular += dailyRegularMinutes;
      } else {
        regular += minutes;
      }
    }
    final weeklyOver =
        regular > weeklyRegularMinutes ? regular - weeklyRegularMinutes : 0;
    return dailyOver + weeklyOver;
  }

  static WeekPay calculateWeek(
    List<Shift> shifts,
    DateTime weekStart,
    PaySettings settings,
  ) {
    final weekShifts = shiftsInWeek(shifts, weekStart);
    var total = 0;
    var night = 0;
    for (final s in weekShifts) {
      total += s.minutes;
      night += nightMinutes(s.start, s.end);
    }
    final overtime = overtimeMinutes(weekShifts);

    final wage = settings.hourlyWage;
    final basePay = (total * wage / 60).round();
    final nightPay = settings.fiveOrMore ? (night * wage / 120).round() : 0;
    final overtimePay =
        settings.fiveOrMore ? (overtime * wage / 120).round() : 0;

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
      overtimeMinutes: overtime,
      overtimePay: overtimePay,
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

  /// 15시간이 안 되는 주에, 몇 분 더 일하면 주휴수당이 붙고 얼마가 늘어나는지.
  /// 기록이 없거나 이미 15시간 이상이면 null. 늘어나는 금액 = 추가 기본급 + 주휴수당.
  static HolidayNudge? holidayNudge(WeekPay pay, PaySettings settings) {
    if (pay.isEmpty || pay.holidayEligible) return null;
    final left = holidayMinMinutes - pay.totalMinutes;
    final wage = settings.hourlyWage;
    final extraBase = (left * wage / 60).round();
    final holiday = (holidayMinMinutes * wage / 300).round();
    return HolidayNudge(minutesLeft: left, gain: extraBase + holiday);
  }

  /// 예상보다 [actual]이 적을 때, 차액과 같은 금액의 항목 조합을 찾는다.
  /// 항목 수가 적은 조합을 먼저 찾고, 맞는 조합이 없거나 부족하지 않으면 빈 목록.
  static List<String> missingItems(WeekPay pay, int actual) {
    final diff = pay.total - actual;
    if (diff <= tolerance) return const [];

    final names = <String>[];
    final amounts = <int>[];
    void add(String name, int amount) {
      if (amount > 0) {
        names.add(name);
        amounts.add(amount);
      }
    }

    add('주휴수당', pay.holidayPay);
    add('야간수당', pay.nightPay);
    add('연장수당', pay.overtimePay);

    for (var size = 1; size <= names.length; size++) {
      for (var mask = 1; mask < (1 << names.length); mask++) {
        if (_bitCount(mask) != size) continue;
        var sum = 0;
        final picked = <String>[];
        for (var i = 0; i < names.length; i++) {
          if (mask & (1 << i) != 0) {
            sum += amounts[i];
            picked.add(names[i]);
          }
        }
        if ((diff - sum).abs() <= tolerance) return picked;
      }
    }
    return const [];
  }

  static int _bitCount(int value) {
    var count = 0;
    var v = value;
    while (v > 0) {
      count += v & 1;
      v >>= 1;
    }
    return count;
  }

  /// 실제 받은 급여가 예상보다 적을 때 어떤 항목이 빠졌는지 추정한다.
  /// 부족하지 않으면 null.
  static String? diagnose(WeekPay pay, int actual) {
    final diff = pay.total - actual;
    if (diff <= tolerance) return null;

    final missing = missingItems(pay, actual);
    if (missing.length == 1) {
      return '${missing[0]}이 빠졌을 수 있어요.';
    }
    if (missing.length == 2) {
      return '${missing[0]}과 ${missing[1]}이 모두 빠졌을 수 있어요.';
    }
    if (missing.length > 2) {
      return '${missing.join(', ')}이 모두 빠졌을 수 있어요.';
    }
    return '차액의 원인을 알 수 없어요. 근무 시간과 시급이 명세서와 같은지 확인해 보세요.';
  }
}
