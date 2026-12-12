import '../models/shift.dart';
import '../utils/format.dart';
import 'pay_calculator.dart';

/// 권리 보호 키트: 덜 받았을 때 사장님께 보낼 확인 요청 문자를 만든다.
///
/// 비난하지 않고 사실(근무 기록·계산 내역·차액)만 적는다.
/// 같은 계산 규칙으로 만든 근거라서 앱의 급여 검증 결과와 항상 일치한다.
class RightsKit {
  const RightsKit._();

  /// 문자를 보낸 뒤 할 수 있는 일.
  static const List<String> steps = [
    '위 문자를 보내 급여명세서(항목별 내역)를 요청하세요.',
    '근무 기록 화면을 캡처해 두면 근무 시간의 증거가 돼요.',
    '해결되지 않으면 고용노동부 상담센터 1350(국번 없이)에 상담할 수 있어요.',
    '임금채권은 3년이 지나면 청구하기 어려워져요(근로기준법 제49조).',
  ];

  static String buildMessage({
    required WeekPay pay,
    required int hourlyWage,
    required List<Shift> shifts,
    required int actual,
  }) {
    final diff = pay.total - actual;
    final missing = PayCalculator.missingItems(pay, actual);
    final weekEnd = DateTime(
      pay.weekStart.year,
      pay.weekStart.month,
      pay.weekStart.day + 6,
    );

    final b = StringBuffer();
    b.writeln('안녕하세요, 사장님.');
    b.writeln(
      '${formatWeekRange(pay.weekStart, weekEnd)} 근무분 급여를 확인하다가 여쭤볼 것이 있어 연락드립니다.',
    );
    b.writeln();
    b.writeln('[제 근무 기록]');
    for (final s in shifts) {
      b.writeln(
        '- ${formatDate(s.start)} ${formatTime(s.start)}~${formatTime(s.end)} (${formatDuration(s.minutes)})',
      );
    }
    b.writeln();
    b.writeln('[제가 계산한 금액] 시급 ${won(hourlyWage)} 기준');
    b.writeln('- 기본급 ${won(pay.basePay)}');
    if (pay.nightPay > 0) b.writeln('- 야간수당 ${won(pay.nightPay)}');
    if (pay.overtimePay > 0) b.writeln('- 연장수당 ${won(pay.overtimePay)}');
    if (pay.holidayPay > 0) b.writeln('- 주휴수당 ${won(pay.holidayPay)}');
    b.writeln('- 합계 ${won(pay.total)} (세금·보험 공제 전)');
    b.writeln();
    b.writeln('받은 금액은 ${won(actual)}이라서 ${won(diff)} 차이가 있습니다.');
    if (missing.isNotEmpty) {
      b.writeln(
        '${missing.join(', ')} 금액과 차이가 같아서, 해당 항목이 지급에 포함되었는지 확인하고 싶습니다.',
      );
    }
    b.writeln();
    b.writeln('가능하시면 급여명세서(항목별 내역)를 보내 주실 수 있을까요?');
    b.write('제 계산에 잘못이 있으면 알려 주세요. 감사합니다.');
    return b.toString();
  }
}
