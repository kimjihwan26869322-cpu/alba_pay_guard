import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'pay_screen.dart';
import 'record_screen.dart';
import 'verify_screen.dart';

/// 하단 탭 세 개: 근무 기록(간편함) · 예상 급여(정확성) · 급여 검증(권리 보호)
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final Widget body;
        switch (_index) {
          case 0:
            body = RecordScreen(state: widget.state);
          case 1:
            body = PayScreen(state: widget.state);
          default:
            body = VerifyScreen(state: widget.state);
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.schedule),
                label: '근무 기록',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                label: '예상 급여',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                label: '급여 검증',
              ),
            ],
          ),
        );
      },
    );
  }
}
