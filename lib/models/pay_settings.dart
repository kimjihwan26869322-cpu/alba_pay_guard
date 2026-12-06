/// 급여 계산에 쓰는 사용자 설정.
class PaySettings {
  const PaySettings({this.hourlyWage = defaultWage, this.fiveOrMore = true});

  /// 2026년 최저시급 기준 기본값. 사용자가 자기 시급으로 바꿔 쓴다.
  static const int defaultWage = 10320;

  final int hourlyWage;

  /// 상시 근로자 5인 이상 사업장이면 야간 가산(50%)이 적용된다.
  final bool fiveOrMore;

  PaySettings copyWith({int? hourlyWage, bool? fiveOrMore}) => PaySettings(
        hourlyWage: hourlyWage ?? this.hourlyWage,
        fiveOrMore: fiveOrMore ?? this.fiveOrMore,
      );

  Map<String, dynamic> toJson() => {
        'hourlyWage': hourlyWage,
        'fiveOrMore': fiveOrMore,
      };

  factory PaySettings.fromJson(Map<String, dynamic> json) => PaySettings(
        hourlyWage: (json['hourlyWage'] as num?)?.toInt() ?? defaultWage,
        fiveOrMore: json['fiveOrMore'] as bool? ?? true,
      );
}
