import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/deduction.dart';
import '../models/pay_settings.dart';
import '../models/workplace.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// [create]가 true면 새 근무지를 만들고, 아니면 지금 근무지의 설정을 고친다.
Future<void> showSettingsSheet(
  BuildContext context,
  AppState state, {
  bool create = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SettingsSheet(state: state, create: create),
  );
}

/// 근무지 이름·시급·사업장 규모(5인 이상 여부)·공제 방식 설정.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.state, this.create = false});

  final AppState state;
  final bool create;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _wageController;
  late bool _fiveOrMore;
  late DeductionType _deduction;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.create) {
      _nameController = TextEditingController(
        text: '알바 ${widget.state.workplaces.length + 1}',
      );
      _wageController =
          TextEditingController(text: PaySettings.defaultWage.toString());
      _fiveOrMore = true;
      _deduction = DeductionType.none;
    } else {
      final w = widget.state.currentWorkplace;
      _nameController = TextEditingController(text: w.name);
      _wageController = TextEditingController(text: w.hourlyWage.toString());
      _fiveOrMore = w.fiveOrMore;
      _deduction = w.deduction;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _wageController.dispose();
    super.dispose();
  }

  void _save() {
    final wage = int.tryParse(_wageController.text.trim());
    if (wage == null || wage <= 0) {
      setState(() => _error = '시급을 숫자로 입력해 주세요.');
      return;
    }
    final name = _nameController.text.trim();
    final label = name.isEmpty ? '내 알바' : name;

    if (widget.create) {
      widget.state.addWorkplace(Workplace(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: label,
        hourlyWage: wage,
        fiveOrMore: _fiveOrMore,
        deduction: _deduction,
      ));
    } else {
      widget.state.updateWorkplace(widget.state.currentWorkplace.copyWith(
        name: label,
        hourlyWage: wage,
        fiveOrMore: _fiveOrMore,
        deduction: _deduction,
      ));
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('이 근무지를 삭제할까요?'),
        content: const Text('이 근무지의 근무 기록과 입력한 실제 급여가 모두 사라져요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('삭제', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.state.removeWorkplace(widget.state.currentWorkplace.id);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canDelete = !widget.create && widget.state.workplaces.length > 1;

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
            widget.create ? '근무지 추가' : '계산 설정',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: '근무지 이름',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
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
              '켜면 22시~06시 근무와 연장근로에 50%를 더해 계산해요.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          const SizedBox(height: 8),
          const Text('월 급여에서 빼는 공제',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final type in DeductionType.values)
                ChoiceChip(
                  label: Text(type.label),
                  selected: _deduction == type,
                  onSelected: (_) => setState(() => _deduction = type),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _deduction.description,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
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
          if (canDelete)
            Center(
              child: TextButton(
                onPressed: _delete,
                child: const Text(
                  '이 근무지 삭제',
                  style: TextStyle(color: AppColors.red),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
