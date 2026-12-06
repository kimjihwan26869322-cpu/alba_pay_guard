const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 12345678 -> "12,345,678원"
String won(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$buffer원';
}

/// 330 -> "5시간 30분"
String formatDuration(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m분';
  if (m == 0) return '$h시간';
  return '$h시간 $m분';
}

String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

/// "12월 3일 (목)"
String formatDate(DateTime d) => '${d.month}월 ${d.day}일 (${weekdayName(d)})';

/// "18:00"
String formatClock(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

String formatTime(DateTime d) => formatClock(d.hour, d.minute);

/// "11.30 ~ 12.06"
String formatWeekRange(DateTime start, DateTime end) =>
    '${start.month}.${start.day} ~ ${end.month}.${end.day}';

/// 저장용 키: "2026-11-30"
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
