import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../logic/pay_calculator.dart';
import '../models/deduction.dart';
import '../models/pay_settings.dart';
import '../models/shift.dart';
import '../models/workplace.dart';
import '../utils/format.dart';

/// 앱 전체 상태. 모든 화면이 같은 "선택한 근무지"와 "선택한 주"를 공유한다.
class AppState extends ChangeNotifier {
  AppState(LocalStore store)
      : _store = store,
        _shifts = store.loadShifts(),
        _workplaces = store.loadWorkplaces(),
        _actualPays = store.loadActualPays(),
        _selectedWeek = PayCalculator.weekStartOf(DateTime.now()) {
    _workplaceId = _workplaces.first.id;
  }

  final LocalStore _store;
  final List<Shift> _shifts;
  final List<Workplace> _workplaces;
  final Map<String, int> _actualPays;
  late String _workplaceId;
  DateTime _selectedWeek;

  // ---- 근무지 ----

  List<Workplace> get workplaces => List.unmodifiable(_workplaces);

  Workplace get currentWorkplace => _workplaces.firstWhere(
        (w) => w.id == _workplaceId,
        orElse: () => _workplaces.first,
      );

  /// 지금 선택한 근무지의 시급·사업장 규모.
  PaySettings get settings => currentWorkplace.settings;

  void selectWorkplace(String id) {
    if (_workplaces.any((w) => w.id == id)) {
      _workplaceId = id;
      notifyListeners();
    }
  }

  void addWorkplace(Workplace workplace) {
    _workplaces.add(workplace);
    _workplaceId = workplace.id;
    _store.saveWorkplaces(_workplaces);
    notifyListeners();
  }

  void updateWorkplace(Workplace workplace) {
    final index = _workplaces.indexWhere((w) => w.id == workplace.id);
    if (index < 0) return;
    _workplaces[index] = workplace;
    _store.saveWorkplaces(_workplaces);
    notifyListeners();
  }

  /// 근무지를 지우면 그 근무지의 근무 기록과 실제 급여도 함께 지운다.
  /// 마지막 한 곳은 지울 수 없다.
  void removeWorkplace(String id) {
    if (_workplaces.length < 2) return;
    _workplaces.removeWhere((w) => w.id == id);
    _shifts.removeWhere((s) => s.workplaceId == id);
    _actualPays.removeWhere(
      (key, _) => id == Workplace.mainId
          ? !key.contains('|')
          : key.startsWith('$id|'),
    );
    if (_workplaceId == id) _workplaceId = _workplaces.first.id;
    _store.saveWorkplaces(_workplaces);
    _store.saveShifts(_shifts);
    _store.saveActualPays(_actualPays);
    notifyListeners();
  }

  /// 예전 데이터와 맞추기 위해 기본 근무지는 날짜만, 나머지는 "id|날짜"를 키로 쓴다.
  String _actualKey(String workplaceId, DateTime week) =>
      workplaceId == Workplace.mainId
          ? dateKey(week)
          : '$workplaceId|${dateKey(week)}';

  List<Shift> _shiftsOf(String workplaceId) =>
      _shifts.where((s) => s.workplaceId == workplaceId).toList();

  // ---- 주 ----

  DateTime get selectedWeek => _selectedWeek;

  WeekPay get weekPay => PayCalculator.calculateWeek(
        _shiftsOf(_workplaceId),
        _selectedWeek,
        settings,
      );

  List<Shift> get weekShifts =>
      PayCalculator.shiftsInWeek(_shiftsOf(_workplaceId), _selectedWeek);

  /// 선택한 주의 실제 받은 급여. 입력 전이면 null.
  int? get actualPay => _actualPays[_actualKey(_workplaceId, _selectedWeek)];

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

  // ---- 월 ----

  /// 선택한 근무지의 월 예상 급여(공제 전).
  int monthTotal(int year, int month) =>
      _monthTotalOf(currentWorkplace, year, month);

  /// 선택한 근무지의 월 예상 급여(공제 후).
  int monthNet(int year, int month) => Deductions.net(
        currentWorkplace.deduction,
        monthTotal(year, month),
      );

  /// 모든 근무지의 월 예상 급여 합계(공제 전).
  int monthTotalAll(int year, int month) => _workplaces.fold<int>(
        0,
        (sum, w) => sum + _monthTotalOf(w, year, month),
      );

  /// 모든 근무지의 월 예상 급여 합계(근무지별 공제 후).
  int monthNetAll(int year, int month) => _workplaces.fold<int>(
        0,
        (sum, w) =>
            sum +
            Deductions.net(w.deduction, _monthTotalOf(w, year, month)),
      );

  int _monthTotalOf(Workplace w, int year, int month) =>
      PayCalculator.monthTotal(_shiftsOf(w.id), w.settings, year, month);

  // ---- 달력 ----

  /// 선택한 근무지에서 그 달의 날짜(일) -> 그날 시작한 근무 분 합계.
  Map<int, int> minutesByDay(int year, int month) {
    final result = <int, int>{};
    for (final s in _shiftsOf(_workplaceId)) {
      if (s.start.year == year && s.start.month == month) {
        result[s.start.day] = (result[s.start.day] ?? 0) + s.minutes;
      }
    }
    return result;
  }

  List<Shift> shiftsOnDay(DateTime day) {
    final result = _shiftsOf(_workplaceId)
        .where((s) =>
            s.start.year == day.year &&
            s.start.month == day.month &&
            s.start.day == day.day)
        .toList();
    result.sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  // ---- 기록 ----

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
      workplaceId: _workplaceId,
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

  /// 선택한 근무지의 시급·사업장 규모를 바꾼다.
  void updateSettings(PaySettings settings) {
    updateWorkplace(currentWorkplace.copyWith(
      hourlyWage: settings.hourlyWage,
      fiveOrMore: settings.fiveOrMore,
    ));
  }

  void setActualPay(int? value) {
    final key = _actualKey(_workplaceId, _selectedWeek);
    if (value == null) {
      _actualPays.remove(key);
    } else {
      _actualPays[key] = value;
    }
    _store.saveActualPays(_actualPays);
    notifyListeners();
  }
}
