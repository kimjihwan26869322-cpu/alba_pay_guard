import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../logic/pay_calculator.dart';
import '../models/pay_settings.dart';
import '../models/shift.dart';
import '../utils/format.dart';

/// 앱 전체 상태. 세 화면이 같은 "선택한 주"를 공유한다.
class AppState extends ChangeNotifier {
  AppState(LocalStore store)
      : _store = store,
        _shifts = store.loadShifts(),
        _settings = store.loadSettings(),
        _actualPays = store.loadActualPays(),
        _selectedWeek = PayCalculator.weekStartOf(DateTime.now());

  final LocalStore _store;
  final List<Shift> _shifts;
  final Map<String, int> _actualPays;
  PaySettings _settings;
  DateTime _selectedWeek;

  PaySettings get settings => _settings;
  DateTime get selectedWeek => _selectedWeek;

  WeekPay get weekPay =>
      PayCalculator.calculateWeek(_shifts, _selectedWeek, _settings);

  List<Shift> get weekShifts =>
      PayCalculator.shiftsInWeek(_shifts, _selectedWeek);

  int monthTotal(int year, int month) =>
      PayCalculator.monthTotal(_shifts, _settings, year, month);

  /// 선택한 주의 실제 받은 급여. 입력 전이면 null.
  int? get actualPay => _actualPays[dateKey(_selectedWeek)];

  String get weekLabel {
    final current = PayCalculator.weekStartOf(DateTime.now());
    final diff = ((_selectedWeek.difference(current).inHours / 24) / 7).round();
    if (diff == 0) return '이번 주';
    if (diff == -1) return '지난 주';
    if (diff == 1) return '다음 주';
    return diff < 0 ? '${-diff}주 전' : '$diff주 후';
  }

  void moveWeek(int delta) {
    _selectedWeek = DateTime(
      _selectedWeek.year,
      _selectedWeek.month,
      _selectedWeek.day + 7 * delta,
    );
    notifyListeners();
  }

  void goToThisWeek() {
    _selectedWeek = PayCalculator.weekStartOf(DateTime.now());
    notifyListeners();
  }

  /// 입력이 올바르지 않으면 안내 문구를, 저장했으면 null을 돌려준다.
  String? addShift(DateTime start, DateTime end) {
    if (!end.isAfter(start)) return '퇴근 시간이 출근 시간보다 늦어야 해요.';
    if (end.difference(start).inHours >= 24) return '한 번에 24시간 이상은 기록할 수 없어요.';
    for (final s in _shifts) {
      if (start.isBefore(s.end) && end.isAfter(s.start)) {
        return '이미 기록된 근무와 시간이 겹쳐요.';
      }
    }
    _shifts.add(Shift(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: start,
      end: end,
    ));
    _selectedWeek = PayCalculator.weekStartOf(start);
    _store.saveShifts(_shifts);
    notifyListeners();
    return null;
  }

  void removeShift(String id) {
    _shifts.removeWhere((s) => s.id == id);
    _store.saveShifts(_shifts);
    notifyListeners();
  }

  /// 삭제 되돌리기용.
  void restoreShift(Shift shift) {
    _shifts.add(shift);
    _store.saveShifts(_shifts);
    notifyListeners();
  }

  void updateSettings(PaySettings settings) {
    _settings = settings;
    _store.saveSettings(settings);
    notifyListeners();
  }

  void setActualPay(int? value) {
    final key = dateKey(_selectedWeek);
    if (value == null) {
      _actualPays.remove(key);
    } else {
      _actualPays[key] = value;
    }
    _store.saveActualPays(_actualPays);
    notifyListeners();
  }
}
