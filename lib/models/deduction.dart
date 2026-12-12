/// 월 급여에서 빠지는 공제 방식.
enum DeductionType {
  none('공제 안 함', '세금·보험을 빼지 않고 총액만 보여 줘요.'),
  freelance('3.3% 공제', '소득세 3% + 지방소득세 0.3% (프리랜서·일용직 방식)'),
  insurance('4대보험', '국민연금 4.75% · 건강보험 3.595% · 장기요양 · 고용보험 0.9% (약 9.7%)');

  const DeductionType(this.label, this.description);

  final String label;
  final String description;

  static DeductionType fromName(String? name) {
    for (final type in DeductionType.values) {
      if (type.name == name) return type;
    }
    return DeductionType.none;
  }
}

/// 공제 항목 한 줄.
class DeductionLine {
  const DeductionLine(this.label, this.amount);

  final String label;
  final int amount;
}

/// 공제액 계산. 2026년 근로자 부담 요율 기준의 단순 계산이다.
/// 실제 금액은 기준소득월액·상·하한·정산에 따라 달라질 수 있다.
class Deductions {
  const Deductions._();

  static List<DeductionLine> lines(DeductionType type, int gross) {
    if (gross <= 0 || type == DeductionType.none) return const [];

    if (type == DeductionType.freelance) {
      final tax = gross * 3 ~/ 100;
      final local = tax ~/ 10;
      return [
        DeductionLine('소득세 3%', tax),
        DeductionLine('지방소득세 0.3%', local),
      ];
    }

    final pension = gross * 475 ~/ 10000;
    final health = gross * 3595 ~/ 100000;
    final care = health * 1314 ~/ 10000;
    final employment = gross * 9 ~/ 1000;
    return [
      DeductionLine('국민연금 4.75%', pension),
      DeductionLine('건강보험 3.595%', health),
      DeductionLine('장기요양(건강보험료의 13.14%)', care),
      DeductionLine('고용보험 0.9%', employment),
    ];
  }

  static int total(DeductionType type, int gross) =>
      lines(type, gross).fold<int>(0, (sum, line) => sum + line.amount);

  static int net(DeductionType type, int gross) => gross - total(type, gross);
}
