import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pay_settings.dart';
import '../models/shift.dart';

/// 기기 안에 근무 기록·설정·실제 급여를 저장한다.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static const String _shiftsKey = 'shifts';
  static const String _settingsKey = 'settings';
  static const String _actualKey = 'actual_pays';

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
