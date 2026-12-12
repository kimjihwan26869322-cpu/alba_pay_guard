import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'settings_sheet.dart';

/// 근무지가 둘 이상일 때 화면 위쪽에 나타나는 근무지 선택 줄.
/// 근무지가 하나뿐이면 아무것도 그리지 않아 화면이 그대로다.
class WorkplaceBar extends StatelessWidget {
  const WorkplaceBar({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.workplaces.length < 2) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final w in state.workplaces)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(w.name),
                  selected: w.id == state.currentWorkplace.id,
                  onSelected: (_) => state.selectWorkplace(w.id),
                ),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('근무지'),
              onPressed: () => showSettingsSheet(context, state, create: true),
            ),
          ],
        ),
      ),
    );
  }
}
