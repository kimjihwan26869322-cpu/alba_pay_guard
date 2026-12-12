import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pay_settings.dart';
import '../models/shift.dart';
import '../models/workplace.dart';

/// 기기 안에 근무 기록·설정·실제 급여를 저장한다.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static const String _shiftsKey = 'shifts';
  static const String _settingsKey = 'settings';
  static const String _actualKey = 'actual_pays';
  static const String _workplacesKey = 'workplaces';

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  List<Shift> loadShifts() {
    final raw = _prefs.getString(_shiftsKey);
    if (raw == null) return <Shift>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Shift.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <Shift>[];
    }
  }

  Future<void> saveShifts(List<Shift> shifts) => _prefs.setString(
        _shiftsKey,
        jsonEncode(shifts.map((s) => s.toJson()).toList()),
      );

  PaySettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const PaySettings();
    try {
      return PaySettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PaySettings();
    }
  }

  Future<void> saveSettings(PaySettings settings) =>
      _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));

  /// 근무지 목록. 저장된 것이 없으면 예전 설정으로 기본 근무지 하나를 만든다.
  List<Workplace> loadWorkplaces() {
    final raw = _prefs.getString(_workplacesKey);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        final result = list
            .map((e) => Workplace.fromJson(e as Map<String, dynamic>))
            .toList();
        if (result.isNotEmpty) return result;
      } catch (_) {
        // 읽을 수 없으면 아래 기본값으로 시작한다.
      }
    }
    final legacy = loadSettings();
    return [
      Workplace(
        id: Workplace.mainId,
        name: '내 알바',
        hourlyWage: legacy.hourlyWage,
        fiveOrMore: legacy.fiveOrMore,
      ),
    ];
  }

  Future<void> saveWorkplaces(List<Workplace> workplaces) => _prefs.setString(
        _workplacesKey,
        jsonEncode(workplaces.map((w) => w.toJson()).toList()),
      );

  /// 주(월요일 날짜 키) -> 실제 받은 급여
  Map<String, int> loadActualPays() {
    final raw = _prefs.getString(_actualKey);
    if (raw == null) return <String, int>{};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return <String, int>{};
    }
  }

  Future<void> saveActualPays(Map<String, int> pays) =>
      _prefs.setString(_actualKey, jsonEncode(pays));
}
