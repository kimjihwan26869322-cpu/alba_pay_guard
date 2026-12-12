import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/pay_calculator.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_card.dart';
import '../widgets/rights_kit_sheet.dart';
import '../widgets/week_selector.dart';
import '../widgets/workplace_bar.dart';

/// 화면 3 · 권리 보호: 예상 급여와 실제 받은 급여의 차이를 한눈에 보여 준다.
class VerifyScreen extends StatelessWidget {
  const VerifyScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final pay = state.weekPay;
    final actual = state.actualPay;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const ScreenTitle(
            title: '급여 검증',
            subtitle: '일한 만큼 받았는지 확인해요',
          ),
          WorkplaceBar(state: state),
          WeekSelector(state: state),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CompareRow(label: '예상 급여', value: won(pay.total)),
                const SizedBox(height: 14),
                // 주가 바뀌면 입력칸을 새로 만들어 그 주의 값으로 시작한다.
                _ActualPayField(
                  key: ValueKey(dateKey(state.selectedWeek)),
                  initial: actual,
                  onChanged: state.setActualPay,
                ),
                const SizedBox(height: 6),
                const Text(
                  '급여명세서의 세금·보험 공제 전 총 지급액을 입력하세요. 공제 후 입금액을 넣으면 덜 받은 것으로 보일 수 있어요.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ResultCard(
            pay: pay,
            actual: actual,
            onKit: () => showRightsKitSheet(context, state),
          ),
          const SizedBox(height: 12),
          _Checklist(pay: pay),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _ActualPayField extends StatefulWidget {
  const _ActualPayField({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  final int? initial;
  final ValueChanged<int?> onChanged;

  @override
  State<_ActualPayField> createState() => _ActualPayFieldState();
}

class _ActualPayFieldState extends State<_ActualPayField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial?.toString() ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (text) => widget.onChanged(int.tryParse(text.trim())),
      decoration: const InputDecoration(
        labelText: '실제 받은 급여',
        suffixText: '원',
        border: OutlineInputBorder(),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.pay,
    required this.actual,
    required this.onKit,
  });

  final WeekPay pay;
  final int? actual;

  /// 덜 받았을 때 "권리 보호 키트"를 여는 동작.
  final VoidCallback onKit;

  @override
  Widget build(BuildContext context) {
    if (pay.isEmpty) {
      return const _Notice(
        icon: Icons.info_outline,
        color: AppColors.textMuted,
        background: AppColors.graySoft,
        title: '이 주에는 근무 기록이 없어요',
        body: '근무 기록 탭에서 먼저 출퇴근 시간을 입력해 주세요.',
      );
    }
    final received = actual;
    if (received == null) {
      return const _Notice(
        icon: Icons.edit_note,
        color: AppColors.textMuted,
        background: AppColors.graySoft,
        title: '실제 받은 급여를 입력해 주세요',
        body: '입력하면 예상 급여와 바로 비교해 드려요.',
      );
    }

    final diff = received - pay.total;
    if (diff >= -PayCalculator.tolerance) {
      return _Notice(
        icon: Icons.check_circle_outline,
        color: AppColors.green,
        background: AppColors.greenSoft,
        title: diff > PayCalculator.tolerance
            ? '예상보다 ${won(diff)} 더 받았어요'
            : '예상 급여와 같아요',
        body: '일한 만큼 정당하게 받았어요.',
      );
    }

    final reason = PayCalculator.diagnose(pay, received);
    return _Notice(
      icon: Icons.warning_amber_rounded,
      color: AppColors.red,
      background: AppColors.redSoft,
      title: '${won(-diff)} 덜 받았어요',
      body:
          '${reason ?? ''}\n사업주에게 명세서 확인을 요청해 보세요. 해결이 어려우면 고용노동부 상담센터(국번 없이 1350)에 문의할 수 있어요.',
      action: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onKit,
          icon: const Icon(Icons.shield_outlined),
          label: const Text('확인 요청 문자 만들기'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.red),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body.trim(),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 명세서와 항목별로 맞춰 볼 수 있게 예상 금액을 나열한다.
class _Checklist extends StatelessWidget {
  const _Checklist({required this.pay});

  final WeekPay pay;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '명세서와 맞춰 볼 항목',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _CheckRow(label: '기본급', amount: pay.basePay),
          _CheckRow(label: '야간수당', amount: pay.nightPay),
          if (pay.overtimeMinutes > 0)
            _CheckRow(label: '연장수당', amount: pay.overtimePay),
          _CheckRow(label: '주휴수당', amount: pay.holidayPay),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            amount > 0 ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            size: 18,
            color: amount > 0 ? AppColors.orange : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(won(amount), style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
