# CONTEXT_PACKET — 근무 기록 추가·삭제·되돌리기

## 목표
근무 기록을 추가하면 이번 주 총 근무 시간과 예상 급여가 바로 바뀌고, 밀어서 삭제하면 원래 값으로 돌아가며, 스낵바 [되돌리기]로 같은 기록을 되살린다.

## 현재 코드
| 파일 | 관련 부분 |
|---|---|
| `lib/state/app_state.dart` | `_shifts`(원본), `addShift`(검사 후 추가·저장·알림), `removeShift`, `restoreShift`, `weekPay`·`weekShifts`(getter) |
| `lib/screens/record_screen.dart` | `Dismissible`(endToStart) → `removeShift`, `SnackBarAction('되돌리기')` → `restoreShift` |
| `lib/widgets/add_shift_sheet.dart` | 저장 버튼 → `addShift`, 반환된 오류 문구 표시 |
| `lib/logic/pay_calculator.dart` | `calculateWeek`, `shiftsInWeek` |

## 근거
- `PRD.md` FR-1: 출근·퇴근 시간을 입력하면 근무 기록이 저장되고 이번 주 총 근무 시간이 표시된다.
- `PRD.md` 5절: 한 주는 월~일, 자정을 넘기는 근무는 출근한 날의 주.

## 제약
- 계산 규칙(`pay_calculator.dart`)은 바꾸지 않는다. (AGENTS.md)
- 총 근무 시간·예상 급여를 필드로 저장하지 않는다. (AC4)
- 외부 상태관리 패키지, 서버, 비동기 기능을 추가하지 않는다.
- 코드 수정은 검사 결과를 보여 준 뒤 확인을 받고 한다. (AGENTS.md)

## 인수 조건
- AC1 기록 없는 주: 0분, 0원.
- AC2 월 18:00~23:00 추가(시급 10,000원, 5인 이상): 300분, 55,000원, 목록 1건.
- AC3 그 기록 삭제: 0원 / 되돌리기: 55,000원, 같은 id.
- 입력 오류(퇴근 ≤ 출근): `퇴근 시간이 출근 시간보다 늦어야 해요.`, 상태 변화 없음.

## 검증
- 자동: `flutter test 과제/5주차/state_contract_test.dart`
- 수동: 앱에서 AC1→AC2→AC3 순서로 화면 캡처
- 분석: `flutter analyze`

## 자료표
| 자료 | 위치 | 제공한 이유 | 확인 여부 |
|---|---|---|---|
| PRD FR-1, 5절 | `PRD.md` | 기능이 만족해야 할 기준 | 저장소에서 확인 |
| 저장소 규칙 | `AGENTS.md` | 바꾸면 안 되는 범위 | 저장소에서 확인 |
| 상태 코드 | `lib/state/app_state.dart` | 원본·계산값 구분의 근거 | 저장소에서 확인 |
| 화면 코드 | `lib/screens/record_screen.dart` | 삭제·되돌리기 이벤트 위치 | 저장소에서 확인 |
| 테스트 | `과제/5주차/state_contract_test.dart` | AC1~AC3 자동 확인 | 작성함, 실행은 미실행 |
