import 'package:flutter/material.dart';

import '../logic/pay_calculator.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';

/// [initialDate]를 주면 그 날짜로 시작한다(달력에서 날짜를 눌러 추가할 때).
Future<void> showAddShiftSheet(
  BuildContext context,
  AppState state, {
  DateTime? initialDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AddShiftSheet(state: state, initialDate: initialDate),
  );
}

/// 날짜와 출퇴근 시간만 고르면 저장되는 입력 시트.
class AddShiftSheet extends StatefulWidget {
  const AddShiftSheet({super.key, required this.state, this.initialDate});

  final AppState state;
  final DateTime? initialDate;

  @override
  State<AddShiftSheet> createState() => _AddShiftSheetState();
}

class _AddShiftSheetState extends State<AddShiftSheet> {
  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 23, minute: 0);
  String? _error;

  @override
  void initState() {
    super.initState();
    final picked = widget.initialDate;
    if (picked != null) {
      _date = DateTime(picked.year, picked.month, picked.day);
      return;
    }
    final today = DateTime.now();
    final week = widget.state.selectedWeek;
    final todayInWeek = PayCalculator.weekStartOf(today) == week;
    _date = todayInWeek ? DateTime(today.year, today.month, today.day) : week;
  }

  bool get _sameTime => _start.hour == _end.hour && _start.minute == _end.minute;

  DateTime get _startAt =>
      DateTime(_date.year, _date.month, _date.day, _start.hour, _start.minute);

  /// 퇴근 시각이 출근보다 이르면 다음 날 퇴근(야간 근무)으로 본다.
  DateTime get _endAt {
    final sameDay =
        DateTime(_date.year, _date.month, _date.day, _end.hour, _end.minute);
    if (sameDay.isAfter(_startAt)) return sameDay;
    return DateTime(_date.year, _date.month, _date.day + 1, _end.hour, _end.minute);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _error = null;
      });
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
        _error = null;
      });
    }
  }

  void _save() {
    if (_sameTime) {
      setState(() => _error = '출근과 퇴근 시간이 같아요.');
      return;
    }
    final error = widget.state.addShift(_startAt, _endAt);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  String get _preview {
    if (_sameTime) return '출근과 퇴근 시간을 다르게 골라 주세요.';
    final start = _startAt;
    final end = _endAt;
    final minutes = end.difference(start).inMinutes;
    final night = PayCalculator.nightMinutes(start, end);
    final parts = <String>['근무 ${formatDuration(minutes)}'];
    if (night > 0) parts.add('야간 ${formatDuration(night)}');
    if (end.day != start.day) parts.add('다음 날 퇴근');
    return parts.join(' · ');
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
            '근무 기록 추가',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (widget.state.workplaces.length > 1) ...[
            const SizedBox(height: 4),
            Text(
              '근무지 · ${widget.state.currentWorkplace.name}',
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 16),
          _PickerTile(
            icon: Icons.event,
            label: '날짜',
            value: formatDate(_date),
            onTap: _pickDate,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PickerTile(
                  icon: Icons.login,
                  label: '출근',
                  value: formatClock(_start.hour, _start.minute),
                  onTap: () => _pickTime(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PickerTile(
                  icon: Icons.logout,
                  label: '퇴근',
                  value: formatClock(_end.hour, _end.minute),
                  onTap: () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _preview,
              style: const TextStyle(
                color: AppColors.blue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.red)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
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

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
