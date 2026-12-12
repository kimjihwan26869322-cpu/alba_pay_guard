import 'workplace.dart';

/// 하루의 근무 기록 한 건. 자정을 넘기면 end가 다음 날 날짜가 된다.
class Shift {
  const Shift({
    required this.id,
    required this.start,
    required this.end,
    this.workplaceId = Workplace.mainId,
  });

  final String id;
  final DateTime start;
  final DateTime end;

  /// 어느 근무지의 기록인지. 예전 기록에는 값이 없어 기본 근무지로 본다.
  final String workplaceId;

  int get minutes => end.difference(start).inMinutes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'workplaceId': workplaceId,
      };

  factory Shift.fromJson(Map<String, dynamic> json) => Shift(
        id: json['id'] as String,
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        workplaceId: json['workplaceId'] as String? ?? Workplace.mainId,
      );
}
