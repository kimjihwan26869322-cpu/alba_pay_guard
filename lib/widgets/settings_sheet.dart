import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/pay_settings.dart';
import '../state/app_state.dart';
import '../theme.dart';

Future<void> showSettingsSheet(BuildContext context, AppState state) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SettingsSheet(state: state),
  );
}

/// 시급과 사업장 규모(5인 이상 여부) 설정.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late final TextEditingController _wageController;
  late bool _fiveOrMore;
  String? _error;

  @override
  void initState() {
    super.initState();
    final settings = widget.state.settings;
    _wageController =
        TextEditingController(text: settings.hourlyWage.toString());
    _fiveOrMore = settings.fiveOrMore;
  }

  @override
  void dispose() {
    _wageController.dispose();
    super.dispose();
  }

  void _save() {
    final wage = int.tryParse(_wageController.text.trim());
    if (wage == null || wage <= 0) {
      setState(() => _error = '시급을 숫자로 입력해 주세요.');
      return;
    }
    widget.state.updateSettings(
      widget.state.settings.copyWith(hourlyWage: wage, fiveOrMore: _fiveOrMore),
    );
    Navigator.of(context).pop();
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '계산 설정',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _wageController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: '시급',
              suffixText: '원',
              helperText:
                  '기본값 ${PaySettings.defaultWage}원은 2026년 최저시급이에요. 내 시급으로 바꿔 주세요.',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _fiveOrMore,
            onChanged: (v) => setState(() => _fiveOrMore = v),
            title: const Text('상시 근로자 5인 이상 사업장'),
            subtitle: const Text(
              '켜면 22시~06시 근무에 50%를 더해 계산해요.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.green,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('저장', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
