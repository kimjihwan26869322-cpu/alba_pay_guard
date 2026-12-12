import 'package:flutter/material.dart';

import '../logic/pay_calculator.dart';
import '../models/deduction.dart';
import '../models/pay_settings.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_card.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/week_selector.dart';
import '../widgets/workplace_bar.dart';

/// 화면 2 · 정확성: 기본급·야간수당·주휴수당을 항목별로 계산해 보여 준다.
class PayScreen extends StatelessWidget {
  const PayScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final pay = state.weekPay;
    final settings = state.settings;
    final month = state.selectedWeek;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const ScreenTitle(
            title: '예상 급여',
            subtitle: '근로기준법 기준으로 자동 계산해요',
          ),
          WorkplaceBar(state: state),
          WeekSelector(state: state),
          const SizedBox(height: 12),
          _HeroCard(pay: pay),
          const SizedBox(height: 12),
          _HolidayBadge(
            pay: pay,
            nudge: PayCalculator.holidayNudge(pay, settings),
          ),
          const SizedBox(height: 12),
          _Breakdown(pay: pay, settings: settings),
          const SizedBox(height: 12),
          _SettingsTile(state: state),
          if (state.workplaces.length == 1)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    showSettingsSheet(context, state, create: true),
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: const Text('근무지 추가 (알바가 여러 곳이라면)'),
              ),
            ),
          const SizedBox(height: 12),
          _MonthCard(state: state, year: month.year, month: month.month),
          if (state.workplaces.length > 1) ...[
            const SizedBox(height: 12),
            _AllWorkplacesCard(
              state: state,
              year: month.year,
              month: month.month,
            ),
          ],
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '개근했다고 가정하고 계산한 예상 금액이에요. 위의 주간 금액은 세금·보험 공제 전이며, 실제 지급액은 사업장 규정에 따라 다를 수 있어요.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.pay});

  final WeekPay pay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '이 주의 예상 급여',
            style: TextStyle(
              color: AppColors.green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            won(pay.total),
            style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w900,
              color: AppColors.green,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            pay.isEmpty
                ? '근무 기록이 없어요'
                : '근무 ${formatDuration(pay.totalMinutes)}',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _HolidayBadge extends StatelessWidget {
  const _HolidayBadge({required this.pay, this.nudge});

  final WeekPay pay;

  /// 15시간 경계 알림. 15시간 미만인 주에만 값이 있다.
  final HolidayNudge? nudge;

  @override
  Widget build(BuildContext context) {
    final eligible = pay.holidayEligible;
    final color = eligible ? AppColors.green : AppColors.orange;
    final soft = eligible ? AppColors.greenSoft : AppColors.orangeSoft;
    final String text;
    if (eligible) {
      text = '주 15시간 이상 ✓ 주휴수당 적용';
    } else if (pay.isEmpty) {
      text = '주 15시간 이상 근무하면 주휴수당이 붙어요';
    } else {
      final left = PayCalculator.holidayMinMinutes - pay.totalMinutes;
      text = '주 15시간 미만 · ${formatDuration(left)} 더 일하면 주휴수당이 붙어요';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          if (nudge != null) ...[
            const SizedBox(height: 4),
            Text(
              '15시간을 채우면 이번 주 급여가 약 ${won(nudge!.gain)} 늘어나요 (추가 기본급 + 주휴수당)',
              style: TextStyle(color: color, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.pay, required this.settings});

  final WeekPay pay;
  final PaySettings settings;

  @override
  Widget build(BuildContext context) {
    final String nightCaption;
    if (!settings.fiveOrMore) {
      nightCaption = '4인 이하 사업장이라 야간 가산이 없어요';
    } else if (pay.nightMinutes == 0) {
      nightCaption = '22시~06시 근무가 없어요';
    } else {
      nightCaption = '22시~06시 ${formatDuration(pay.nightMinutes)} × 50% 가산';
    }

    final String holidayCaption = pay.holidayEligible
        ? '주 근무시간 ÷ 40 × 8시간 (최대 8시간) × 시급'
        : '주 15시간 미만이라 해당 없어요';

    return SectionCard(
      child: Column(
        children: [
          _LineItem(
            label: '기본급',
            caption: '${formatDuration(pay.totalMinutes)} × 시급 ${won(settings.hourlyWage)}',
            amount: pay.basePay,
          ),
          const Divider(height: 24),
          _LineItem(
            label: '야간수당',
            caption: nightCaption,
            amount: pay.nightPay,
          ),
          if (pay.overtimeMinutes > 0) ...[
            const Divider(height: 24),
            _LineItem(
              label: '연장수당',
              caption: settings.fiveOrMore
                  ? '연장 ${formatDuration(pay.overtimeMinutes)} × 50% 가산 (하루 8시간·주 40시간 초과)'
                  : '4인 이하 사업장이라 연장 가산이 없어요',
              amount: pay.overtimePay,
            ),
          ],
          const Divider(height: 24),
          _LineItem(
            label: '주휴수당',
            caption: holidayCaption,
            amount: pay.holidayPay,
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '합계',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                won(pay.total),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineItem extends StatelessWidget {
  const _LineItem({
    required this.label,
    required this.caption,
    required this.amount,
  });

  final String label;
  final String caption;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          won(amount),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final settings = state.settings;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => showSettingsSheet(context, state),
      child: SectionCard(
        child: Row(
          children: [
            const Icon(Icons.tune, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '계산 설정',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '시급 ${won(settings.hourlyWage)} · ${settings.fiveOrMore ? '5인 이상 사업장' : '4인 이하 사업장'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.state,
    required this.year,
    required this.month,
  });

  final AppState state;
  final int year;
  final int month;

  @override
  Widget build(BuildContext context) {
    final total = state.monthTotal(year, month);
    final type = state.currentWorkplace.deduction;
    final lines = Deductions.lines(type, total);

    return SectionCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$month월 예상 급여',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Text(
                      '월요일이 이 달에 속하는 주를 합산했어요',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Text(
                won(total),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (lines.isNotEmpty) ...[
            const Divider(height: 24),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        line.label,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      '- ${won(line.amount)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '공제 후 예상 입금액',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  won(state.monthNet(year, month)),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '단순 계산이라 실제 공제액과 다를 수 있어요.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 근무지가 여러 곳일 때 한 달 합계를 모아 보여 준다.
class _AllWorkplacesCard extends StatelessWidget {
  const _AllWorkplacesCard({
    required this.state,
    required this.year,
    required this.month,
  });

  final AppState state;
  final int year;
  final int month;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$month월 전체 근무지 합계',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(child: Text('공제 전')),
              Text(
                won(state.monthTotalAll(year, month)),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(child: Text('공제 후 예상 입금액')),
              Text(
                won(state.monthNetAll(year, month)),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
