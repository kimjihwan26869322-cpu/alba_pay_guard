import 'package:flutter/material.dart';

void main() {
  runApp(const WidgetLabApp());
}

class WidgetLabApp extends StatelessWidget {
  const WidgetLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'week04_widget_lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const WeekShiftPage(),
    );
  }
}

/// 이번 주 근무를 버튼으로 쌓아 보고, 주 15시간(주휴수당 기준)에 얼마나 가까운지 보여 주는 화면.
class WeekShiftPage extends StatefulWidget {
  const WeekShiftPage({super.key});

  @override
  State<WeekShiftPage> createState() => _WeekShiftPageState();
}

class _WeekShiftPageState extends State<WeekShiftPage> {
  static const _days = ['월', '화', '수', '목', '금', '토', '일'];
  static const _hoursPerShift = 5;
  static const _goalHours = 15;

  final List<String> _shiftDays = [];

  int get _totalHours => _shiftDays.length * _hoursPerShift;

  void _addShift() {
    if (_shiftDays.length >= _days.length) return;
    setState(() => _shiftDays.add(_days[_shiftDays.length]));
  }

  @override
  Widget build(BuildContext context) {
    final reached = _totalHours >= _goalHours;
    final progress = (_totalHours / _goalHours).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: const Text('이번 주 근무')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 보여 주기: 요약 카드
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule),
                        const SizedBox(width: 8),
                        Text(
                          '총 $_totalHours시간',
                          key: const Key('total'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          reached ? Icons.check_circle : Icons.info_outline,
                          color: reached ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reached
                                ? '주 15시간 이상 · 주휴수당 대상'
                                : '주휴수당까지 ${_goalHours - _totalHours}시간 남음',
                            key: const Key('status'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 배치: 근무 목록
            Expanded(
              child: _shiftDays.isEmpty
                  ? const Center(child: Text('아직 근무 기록이 없어요.'))
                  : ListView.builder(
                      itemCount: _shiftDays.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: CircleAvatar(child: Text(_shiftDays[i])),
                        title: Text('${_shiftDays[i]}요일 18:00 ~ 23:00'),
                        trailing: const Text('$_hoursPerShift시간'),
                      ),
                    ),
            ),
            // 동작: 근무 추가 버튼
            FilledButton.icon(
              key: const Key('addShift'),
              onPressed: _shiftDays.length < _days.length ? _addShift : null,
              icon: const Icon(Icons.add),
              label: const Text('근무 5시간 추가'),
            ),
          ],
        ),
      ),
    );
  }
}
