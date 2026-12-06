# AGENTS.md — 저장소 규칙

## 프로젝트
Flutter 앱 `알바 급여 지킴이`. 요구사항과 계산 규칙은 `PRD.md`가 기준이다.

## 구조
- `lib/logic/pay_calculator.dart`: 급여 계산 규칙 (화면과 분리, 테스트 대상)
- `lib/models/`: Shift, PaySettings
- `lib/state/app_state.dart`: 앱 상태(ChangeNotifier)
- `lib/data/local_store.dart`: shared_preferences 저장
- `lib/screens/`: 근무 기록 · 예상 급여 · 급여 검증 화면
- `lib/widgets/`: 공통 위젯과 입력 시트
- `test/pay_calculator_test.dart`: 계산 규칙 단위 테스트

## 작업 규칙
- 계산 규칙을 바꿀 때는 `PRD.md` 5번 항목을 먼저 확인하고, 바꾼 뒤 테스트를 함께 고친다.
- PRD에 없는 기준은 추측하지 말고 사용자에게 먼저 묻는다.
- 검사는 `flutter test`로 실행하고, 기대 결과·실제 결과·판정을 `검사기록.md`에 남긴다.
- 코드 수정은 검사 결과를 보여 준 뒤 사용자 확인을 받고 한다.
