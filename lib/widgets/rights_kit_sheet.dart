import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/rights_kit.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// 덜 받았을 때 열리는 "권리 보호 키트". 확인 요청 문자를 만들어 복사할 수 있다.
Future<void> showRightsKitSheet(BuildContext context, AppState state) {
  final actual = state.actualPay;
  if (actual == null) return Future<void>.value();
  final message = RightsKit.buildMessage(
    pay: state.weekPay,
    hourlyWage: state.settings.hourlyWage,
    shifts: state.weekShifts,
    actual: actual,
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => RightsKitSheet(message: message),
  );
}

class RightsKitSheet extends StatefulWidget {
  const RightsKitSheet({super.key, required this.message});

  final String message;

  @override
  State<RightsKitSheet> createState() => _RightsKitSheetState();
}

class _RightsKitSheetState extends State<RightsKitSheet> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.message));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '사장님께 보낼 확인 요청 문자',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '내 근무 기록과 계산 내역으로 만들었어요. 비난 없이 사실만 적었어요.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.graySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              widget.message,
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _copy,
              icon: Icon(_copied ? Icons.check : Icons.copy),
              label: Text(_copied ? '복사했어요' : '문자 복사하기'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '그다음에 할 수 있는 일',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < RightsKit.steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '${i + 1}. ${RightsKit.steps[i]}',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          const SizedBox(height: 10),
          const Text(
            '이 앱의 계산은 참고용이에요. 법적 판단은 노동청 상담으로 확인하세요.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
