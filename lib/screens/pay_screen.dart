import 'package:flutter/material.dart';

import '../logic/pay_calculator.dart';
import '../models/pay_settings.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_card.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/week_selector.dart';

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
          WeekSelector(state: state),
          const SizedBox(height: 12),
          _HeroCard(pay: pay),
          const SizedBox(height: 12),
          _HolidayBadge(pay: pay),
          const SizedBox(height: 12),
          _Breakdown(pay: pay, settings: settings),
          const SizedBox(height: 12),
          _SettingsTile(state: state),
          const SizedBox(height: 12),
          _MonthCard(
            month: month.month,
            total: state.monthTotal(month.year, month.month),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '개근했다고 가정하고 계산한 예상 금액이에요. 세금·보험 공제 전 금액이며, 실제 지급액은 사업장 규정에 따라 다를 수 있어요.',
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
  const _HolidayBadge({required this.pay});

  final WeekPay pay;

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
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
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
  const _MonthCard({required this.month, required this.total});

  final int month;
  final int total;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Row(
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
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            won(total),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
