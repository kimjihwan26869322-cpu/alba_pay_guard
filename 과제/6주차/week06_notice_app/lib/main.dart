import 'package:flutter/material.dart';

void main() {
  runApp(NoticeApp(service: NoticeService()));
}

class Notice {
  const Notice(this.title, this.date);

  final String title;
  final String date;
}

/// 서버 대신 쓰는 모의 서비스. 지연 뒤 공지를 돌려주거나 실패한다.
class NoticeService {
  NoticeService({
    this.delay = const Duration(seconds: 1),
    this.failTimes = 0,
  });

  final Duration delay;

  /// 앞에서부터 몇 번의 요청을 실패시킬지 (실패·재시도 확인용).
  int failTimes;

  /// 지금까지 받은 요청 수. 중복 클릭 확인에 쓴다.
  int requestCount = 0;

  Future<List<Notice>> fetchNotices() async {
    requestCount++;
    await Future<void>.delayed(delay);
    if (failTimes > 0) {
      failTimes--;
      throw Exception('네트워크 오류');
    }
    return const [
      Notice('기말고사 일정 안내', '2026-12-01'),
      Notice('15주차 개인 앱 발표 순서', '2026-12-08'),
      Notice('과제 제출 경로 안내', '2026-12-10'),
    ];
  }
}

enum LoadStatus { loading, success, failure }

class NoticeApp extends StatelessWidget {
  const NoticeApp({super.key, required this.service});

  final NoticeService service;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'week06_notice_app',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: NoticePage(service: service),
    );
  }
}

class NoticePage extends StatefulWidget {
  const NoticePage({super.key, required this.service});

  final NoticeService service;

  @override
  State<NoticePage> createState() => _NoticePageState();
}

class _NoticePageState extends State<NoticePage> {
  LoadStatus _status = LoadStatus.loading;
  List<Notice> _notices = const [];
  String? _error;

  /// 요청이 진행 중인지. 버튼이 눌려도 이 값이 true면 새 요청을 보내지 않는다.
  bool _inFlight = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_inFlight) return; // 중복 클릭 방지
    _inFlight = true;

    // await 전: 로딩 상태로 바꿔 화면에 표시
    setState(() {
      _status = LoadStatus.loading;
      _error = null;
    });

    try {
      final result = await widget.service.fetchNotices();
      // await 뒤: 그사이 화면이 닫혔으면 상태를 건드리지 않는다.
      if (!mounted) return;
      setState(() {
        _notices = result;
        _status = LoadStatus.success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '공지를 불러오지 못했어요. 다시 시도해 주세요.';
        _status = LoadStatus.failure;
      });
    } finally {
      _inFlight = false;
    }
  }

  bool get _loading => _status == LoadStatus.loading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('공지사항'),
        actions: [
          IconButton(
            key: const Key('refresh'),
            tooltip: '새로고침',
            // 로딩 중에는 버튼을 막아 같은 요청이 겹치지 않게 한다.
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              '요청 횟수: ${widget.service.requestCount}',
              key: const Key('requestCount'),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_status) {
      case LoadStatus.loading:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('불러오는 중…'),
            ],
          ),
        );
      case LoadStatus.failure:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              Text(_error ?? ''),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('retry'),
                onPressed: _load,
                child: const Text('다시 시도'),
              ),
            ],
          ),
        );
      case LoadStatus.success:
        if (_notices.isEmpty) {
          return const Center(child: Text('공지가 없어요.'));
        }
        return ListView.builder(
          itemCount: _notices.length,
          itemBuilder: (context, i) => ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: Text(_notices[i].title),
            subtitle: Text(_notices[i].date),
          ),
        );
    }
  }
}
