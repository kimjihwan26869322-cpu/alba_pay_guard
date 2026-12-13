// 5주차 상태 계약 확인용 테스트. 저장소 루트에서 실행한다.
//   flutter test 과제/5주차/state_contract_test.dart
import 'package:alba_pay_guard/data/local_store.dart';
import 'package:alba_pay_guard/models/pay_settings.dart';
import 'package:alba_pay_guard/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> newState() async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(LocalStore(await SharedPreferences.getInstance()));
    state.updateSettings(const PaySettings(hourlyWage: 10000, fiveOrMore: true));
    return state;
  }

  test('AC1: 기록이 없으면 이번 주 근무 0분, 예상 급여 0원', () async {
    final state = await newState();

    expect(state.weekShifts, isEmpty);
    expect(state.weekPay.totalMinutes, 0);
    expect(state.weekPay.total, 0);
  });

  test('AC2: 근무 한 번 추가하면 기록과 계산값이 함께 바뀐다', () async {
    final state = await newState();
    var notified = 0;
    state.addListener(() => notified++);

    // 2026-11-30(월) 18:00~23:00 → 5시간, 그중 야간 1시간
    final error = state.addShift(
      DateTime(2026, 11, 30, 18),
      DateTime(2026, 11, 30, 23),
    );

    expect(error, isNull);
    expect(notified, 1); // 화면이 다시 그려지도록 한 번 알림
    expect(state.weekShifts.length, 1);
    expect(state.weekPay.totalMinutes, 300);
    expect(state.weekPay.total, 55000); // 기본급 50,000 + 야간 5,000
  });

  test('AC3: 삭제하면 처음 값으로, 되돌리기하면 다시 추가 상태로', () async {
    final state = await newState();
    state.addShift(DateTime(2026, 11, 30, 18), DateTime(2026, 11, 30, 23));
    final added = state.weekShifts.single;

    state.removeShift(added.id);
    expect(state.weekShifts, isEmpty);
    expect(state.weekPay.total, 0);

    state.restoreShift(added);
    expect(state.weekShifts.single.id, added.id);
    expect(state.weekPay.total, 55000);
  });

  test('입력 오류: 퇴근이 출근보다 빠르면 저장하지 않고 상태도 그대로', () async {
    final state = await newState();
    final error = state.addShift(
      DateTime(2026, 11, 30, 23),
      DateTime(2026, 11, 30, 18),
    );

    expect(error, '퇴근 시간이 출근 시간보다 늦어야 해요.');
    expect(state.weekShifts, isEmpty);
  });
}
