import 'package:flutter/material.dart';

import '../models/progress.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

/// 每日任务与签到页：7 天日历 + 今日任务。
class DailyTaskPage extends StatefulWidget {
  const DailyTaskPage({super.key});

  @override
  State<DailyTaskPage> createState() => _DailyTaskPageState();
}

class _DailyTaskPageState extends State<DailyTaskPage> {
  ProgressData _progress = const ProgressData();
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _load();
  }

  Future<void> _load() async {
    final raw = await ProgressService.I.load();
    final reset = ProgressService.I.resetDailyIfNeeded(raw);
    if (reset.bossAttemptDate != raw.bossAttemptDate) {
      await ProgressService.I.save(reset);
    }
    if (mounted) setState(() => _progress = reset);
  }

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  bool get _signedToday => _progress.checkinDates.contains(_todayKey);

  final List<Map<String, dynamic>> _tasks = const [
    {'key': 'quiz10', 'title': '答对 10 题', 'points': 30, 'tickets': 0},
    {'key': 'clear1', 'title': '通关 1 关', 'points': 20, 'tickets': 0},
    {'key': 'summon1', 'title': '求贤 1 次', 'points': 10, 'tickets': 1},
    {'key': 'boss1', 'title': '完成 1 次每日闯关', 'points': 20, 'tickets': 0},
  ];

  Future<void> _onCheckIn() async {
    final updated = await ProgressService.I.checkIn(current: _progress);
    if (mounted) {
      setState(() => _progress = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(updated.checkinStreak % 7 == 0
            ? '连续 7 天！额外获得求贤令 1 张'
            : '签到成功，积分 +20')),
      );
    }
  }

  Future<void> _onClaim(Map<String, dynamic> task) async {
    final updated = await ProgressService.I.claimTask(
      current: _progress,
      taskKey: task['key'] as String,
      points: task['points'] as int,
      tickets: task['tickets'] as int,
    );
    if (mounted) setState(() => _progress = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('每日任务 · 签到')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('连续签到 ${_progress.checkinStreak} 天',
                            style: Theme.of(context).textTheme.titleMedium),
                        const TierHint(text: '满 7 天额外求贤令'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final done = i < _progress.checkinStreak % 7 ||
                            (_progress.checkinStreak > 0 && _progress.checkinStreak % 7 == 0);
                        return _dayCircle(i + 1, done);
                      }),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _signedToday ? null : _onCheckIn,
                      child: Text(_signedToday ? '今日已签到' : '签到 · 积分 +20'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('今日任务', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._tasks.map((t) => _taskTile(t)),
            const SizedBox(height: 16),
            Text('当前积分 ${_progress.points} · 求贤令 ${_progress.summonTickets}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _dayCircle(int day, bool done) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: done ? AppTheme.cinnabar : Colors.grey.shade200,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text('$day',
              style: TextStyle(color: done ? Colors.white : Colors.black54)),
        ),
        const SizedBox(height: 4),
        Text('第 $day 天', style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ],
    );
  }

  Widget _taskTile(Map<String, dynamic> task) {
    final claimed = _progress.claimedTasks.contains(task['key']);
    return Card(
      child: ListTile(
        title: Text(task['title'] as String),
        subtitle: Text('积分 +${task['points']}'
            '${task['tickets'] > 0 ? ' · 求贤令 +${task['tickets']}' : ''}'),
        trailing: FilledButton.tonal(
          onPressed: claimed ? null : () => _onClaim(task),
          child: Text(claimed ? '已领取' : '领取'),
        ),
      ),
    );
  }
}

class TierHint extends StatelessWidget {
  final String text;
  const TierHint({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 11, color: Colors.black54));
  }
}
