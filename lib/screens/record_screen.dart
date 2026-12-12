import 'package:flutter/material.dart';

import '../logic/pay_calculator.dart';
import '../models/shift.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/add_shift_sheet.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_card.dart';
import '../widgets/week_selector.dart';
import '../widgets/workplace_bar.dart';

/// 화면 1 · 간편함: 출퇴근 시간만 입력하면 이번 주 근무 시간이 정리된다.
class RecordScreen extends StatelessWidget {
  const RecordScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final pay = state.weekPay;
    final shifts = state.weekShifts;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddShiftSheet(context, state),
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('근무 추가'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            const ScreenTitle(
              title: '근무 기록',
              subtitle: '출퇴근 시간만 입력하세요',
            ),
            WorkplaceBar(state: state),
            WeekSelector(state: state),
            const SizedBox(height: 12),
            _WeekSummaryCard(pay: pay),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '근무 내역',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            if (shifts.isEmpty)
              const _EmptyShifts()
            else
              for (final shift in shifts) _ShiftTile(shift: shift, state: state),
          ],
        ),
      ),
    );
  }
}

class _WeekSummaryCard extends StatelessWidget {
  const _WeekSummaryCard({required this.pay});

  final WeekPay pay;

  @override
  Widget build(BuildContext context) {
    final progress =
        (pay.totalMinutes / PayCalculator.holidayMinMinutes).clamp(0.0, 1.0).toDouble();
    final String message;
    if (pay.holidayEligible) {
      message = '주 15시간을 채웠어요. 주휴수당 대상이에요.';
    } else if (pay.isEmpty) {
      message = '근무를 기록하면 주휴수당 조건을 알려 드려요.';
    } else {
      final left = PayCalculator.holidayMinMinutes - pay.totalMinutes;
      message = '주휴수당까지 ${formatDuration(left)} 남았어요.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '이 주의 근무 시간',
            style: TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatDuration(pay.totalMinutes),
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white,
              color: pay.holidayEligible ? AppColors.green : AppColors.blue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 13,
              color: pay.holidayEligible
                  ? AppColors.green
                  : AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyShifts extends StatelessWidget {
  const _EmptyShifts();

  @override
  Widget build(BuildContext context) {
    return const SectionCard(
      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        children: [
          Icon(Icons.schedule, size: 32, color: AppColors.textMuted),
          SizedBox(height: 8),
          Text(
            '이 주에는 기록이 없어요',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            '아래 근무 추가 버튼으로 출퇴근 시간을 넣어 보세요.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ShiftTile extends StatelessWidget {
  const _ShiftTile({required this.shift, required this.state});

  final Shift shift;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final night = PayCalculator.nightMinutes(shift.start, shift.end);
    final nextDay = shift.end.day != shift.start.day;

    return Dismissible(
      key: ValueKey(shift.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: AppColors.redSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: AppColors.red),
      ),
      onDismissed: (_) {
        final messenger = ScaffoldMessenger.of(context);
        state.removeShift(shift.id);
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: const Text('근무 기록을 삭제했어요'),
              action: SnackBarAction(
                label: '되돌리기',
                onPressed: () => state.restoreShift(shift),
              ),
            ),
          );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    weekdayName(shift.start),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${shift.start.day}',
                    style: const TextStyle(
                      fontSize: 18,
                      color: AppColors.blue,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatTime(shift.start)} ~ ${nextDay ? '다음날 ' : ''}${formatTime(shift.end)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '근무 ${formatDuration(shift.minutes)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (night > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orangeSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '야간 ${formatDuration(night)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.orange,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
