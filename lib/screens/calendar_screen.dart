import 'package:flutter/material.dart';

import '../models/deduction.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/add_shift_sheet.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_card.dart';
import '../widgets/workplace_bar.dart';

/// 달력: 한 달 근무를 한눈에 보고, 날짜를 눌러 근무를 추가한다.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  void _moveMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = _month;
    });
  }

  String _hours(int minutes) => minutes % 60 == 0
      ? '${minutes ~/ 60}h'
      : '${(minutes / 60).toStringAsFixed(1)}h';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final byDay = state.minutesByDay(_month.year, _month.month);
    final totalMinutes = byDay.values.fold<int>(0, (a, b) => a + b);
    final gross = state.monthTotal(_month.year, _month.month);
    final deduction = state.currentWorkplace.deduction;
    final net = state.monthNet(_month.year, _month.month);

    final leading = _month.weekday - 1;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((leading + daysInMonth) / 7).ceil();
    final today = DateTime.now();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const ScreenTitle(
            title: '달력',
            subtitle: '한 달 근무를 한눈에 봐요',
          ),
          WorkplaceBar(state: state),
          Row(
            children: [
              IconButton(
                onPressed: () => _moveMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_month.year}년 ${_month.month}월',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _moveMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final name in const ['월', '화', '수', '목', '금', '토', '일'])
                Expanded(
                  child: Center(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < rows; row++)
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _buildCell(
                        row * 7 + col - leading + 1,
                        daysInMonth,
                        byDay,
                        today,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_month.month}월 근무 ${byDay.length}일 · ${formatDuration(totalMinutes)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '예상 급여 ${won(gross)}'
                  '${deduction == DeductionType.none ? '' : ' · 공제 후 ${won(net)}'}',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const Text(
                  '월요일이 이 달에 속하는 주를 합산해요',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _DayDetail(
            day: _selected,
            state: state,
            onAdd: () =>
                showAddShiftSheet(context, state, initialDate: _selected),
          ),
        ],
      ),
    );
  }

  Widget _buildCell(
    int day,
    int daysInMonth,
    Map<int, int> byDay,
    DateTime today,
  ) {
    if (day < 1 || day > daysInMonth) return const SizedBox.shrink();

    final date = DateTime(_month.year, _month.month, day);
    final minutes = byDay[day];
    final isSelected = date == _selected;
    final isToday = today.year == date.year &&
        today.month == date.month &&
        today.day == date.day;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _selected = date),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blueSoft : null,
          borderRadius: BorderRadius.circular(10),
          border: isToday ? Border.all(color: AppColors.green, width: 1.5) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: date.weekday == DateTime.sunday
                    ? AppColors.red
                    : null,
              ),
            ),
            const SizedBox(height: 2),
            if (minutes != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _hours(minutes),
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }
}

class _DayDetail extends StatelessWidget {
  const _DayDetail({
    required this.day,
    required this.state,
    required this.onAdd,
  });

  final DateTime day;
  final AppState state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final shifts = state.shiftsOnDay(day);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDate(day),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('이 날 근무 추가'),
              ),
            ],
          ),
          if (shifts.isEmpty)
            const Text(
              '이 날은 기록이 없어요.',
              style: TextStyle(color: AppColors.textMuted),
            )
          else
            for (final s in shifts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  '${formatTime(s.start)} ~ ${s.end.day != s.start.day ? '다음날 ' : ''}${formatTime(s.end)}  ·  ${formatDuration(s.minutes)}',
                  style: const TextStyle(fontSize: 15),
                ),
              ),
        ],
      ),
    );
  }
}
