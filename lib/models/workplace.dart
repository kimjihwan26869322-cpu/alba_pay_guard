import 'deduction.dart';
import 'pay_settings.dart';

/// 근무지(알바 한 곳). 근무지마다 시급·사업장 규모·공제 방식이 다르다.
class Workplace {
  const Workplace({
    required this.id,
    required this.name,
    this.hourlyWage = PaySettings.defaultWage,
    this.fiveOrMore = true,
    this.deduction = DeductionType.none,
  });

  /// 처음부터 있던 근무지의 id. 예전 기록은 모두 이 근무지에 속한다.
  static const String mainId = 'main';

  final String id;
  final String name;
  final int hourlyWage;
  final bool fiveOrMore;
  final DeductionType deduction;

  PaySettings get settings =>
      PaySettings(hourlyWage: hourlyWage, fiveOrMore: fiveOrMore);

  Workplace copyWith({
    String? name,
    int? hourlyWage,
    bool? fiveOrMore,
    DeductionType? deduction,
  }) =>
      Workplace(
        id: id,
        name: name ?? this.name,
        hourlyWage: hourlyWage ?? this.hourlyWage,
        fiveOrMore: fiveOrMore ?? this.fiveOrMore,
        deduction: deduction ?? this.deduction,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'hourlyWage': hourlyWage,
        'fiveOrMore': fiveOrMore,
        'deduction': deduction.name,
      };

  factory Workplace.fromJson(Map<String, dynamic> json) => Workplace(
        id: json['id'] as String,
        name: json['name'] as String? ?? '내 알바',
        hourlyWage: (json['hourlyWage'] as num?)?.toInt() ??
            PaySettings.defaultWage,
        fiveOrMore: json['fiveOrMore'] as bool? ?? true,
        deduction: DeductionType.fromName(json['deduction'] as String?),
      );
}
