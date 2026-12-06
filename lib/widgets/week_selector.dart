import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'section_card.dart';

/// 세 화면이 함께 쓰는 주 선택 막대. 가운데를 누르면 이번 주로 돌아온다.
class WeekSelector extends StatelessWidget {
  const WeekSelector({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final start = state.selectedWeek;
    final end = DateTime(start.year, start.month, start.day + 6);
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: '이전 주',
            onPressed: () => state.moveWeek(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: state.goToThisWeek,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatWeekRange(start, end),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      state.weekLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '다음 주',
            onPressed: () => state.moveWeek(1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}
