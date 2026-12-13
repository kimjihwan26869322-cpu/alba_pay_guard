import 'package:flutter/material.dart';

void main() {
  runApp(const GoalLabApp());
}

/// 공부 목표 하나. 완료 여부만 바뀐다.
class StudyGoal {
  const StudyGoal({required this.title, this.done = false});

  final String title;
  final bool done;

  StudyGoal toggled() => StudyGoal(title: title, done: !done);
}

class GoalLabApp extends StatelessWidget {
  const GoalLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'week03_goal_lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const GoalPage(),
    );
  }
}

class GoalPage extends StatefulWidget {
  const GoalPage({super.key});

  @override
  State<GoalPage> createState() => _GoalPageState();
}

class _GoalPageState extends State<GoalPage> {
  final _controller = TextEditingController();
  final List<StudyGoal> _goals = [];
  String? _error;

  /// AC1·AC2: 앞뒤 공백을 지운 제목이 있으면 목록 끝에 추가하고 입력칸을 비운다.
  /// 비어 있으면 추가하지 않고 오류 문구를 보여 준다.
  void _addGoal() {
    final title = _controller.text.trim();
    setState(() {
      if (title.isEmpty) {
        _error = '목표를 입력해 주세요.';
        return;
      }
      _goals.add(StudyGoal(title: title));
      _error = null;
      _controller.clear();
    });
  }

  /// AC3: 누른 목표의 완료 여부만 반대로 바꾼다. 다른 목표는 그대로다.
  void _toggleGoal(int index) {
    setState(() {
      _goals[index] = _goals[index].toggled();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _goals.where((g) => g.done).length;

    return Scaffold(
      appBar: AppBar(title: const Text('오늘의 공부 목표')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('goalInput'),
                    controller: _controller,
                    decoration: InputDecoration(
                      labelText: '새 목표',
                      errorText: _error,
                    ),
                    onSubmitted: (_) => _addGoal(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('addButton'),
                  onPressed: _addGoal,
                  child: const Text('추가'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('완료 $doneCount / ${_goals.length}', key: const Key('summary')),
            const SizedBox(height: 8),
            Expanded(
              child: _goals.isEmpty
                  ? const Center(child: Text('아직 목표가 없어요.'))
                  : ListView.builder(
                      itemCount: _goals.length,
                      itemBuilder: (context, i) {
                        final goal = _goals[i];
                        return CheckboxListTile(
                          key: Key('goal_$i'),
                          value: goal.done,
                          onChanged: (_) => _toggleGoal(i),
                          title: Text(
                            goal.title,
                            style: TextStyle(
                              decoration:
                                  goal.done ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
