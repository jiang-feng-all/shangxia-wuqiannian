import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/level.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/progress_service.dart';

/// 结算页：展示成绩、写入本地进度，并提供下一关/地图/商店入口。
class ResultPage extends StatefulWidget {
  const ResultPage({super.key});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  ProgressData _progress = const ProgressData();
  Level? _nextLevel;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _saveProgress();
  }

  Future<void> _saveProgress() async {
    final args = ModalRoute.of(context)!.settings.arguments as ResultArgs;
    final content = await ContentRepository.I.loadAll();
    final current = await ProgressService.I.load();
    final updated = await ProgressService.I.completeLevel(
      current: current,
      levelId: args.level.id,
      points: args.points,
      correctAnswers: args.correctCount,
      badge: args.badge,
    );

    final index = content.levels.indexWhere((l) => l.id == args.level.id);
    final next = (index >= 0 && index + 1 < content.levels.length)
        ? content.levels[index + 1]
        : null;

    if (!mounted) return;
    setState(() {
      _progress = updated;
      _nextLevel = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as ResultArgs;

    return Scaffold(
      appBar: AppBar(title: const Text('本关结算')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.emoji_events, size: 64, color: Colors.amber),
              const SizedBox(height: 16),
              Text('${args.level.title} · 通关',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              _metric('答对题数', '${args.correctCount}/${args.questionCount}'),
              const SizedBox(height: 8),
              _metric('本关积分', '+${args.points}'),
              const SizedBox(height: 8),
              _metric('获得称号', args.badge),
              const SizedBox(height: 8),
              _metric('当前总积分', '${_progress.points}'),
              const SizedBox(height: 28),
              if (_nextLevel != null)
                FilledButton(
                  onPressed: () => Navigator.pushReplacementNamed(
                    context,
                    Routes.story,
                    arguments: _nextLevel,
                  ),
                  child: Text('下一关：${_nextLevel!.title}'),
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  Routes.map,
                  (route) => false,
                ),
                child: const Text('返回地图'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Routes.shop),
                child: const Text('去英雄卡商店'),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Routes.summon),
                child: const Text('去积分求贤'),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Routes.daily),
                child: const Text('每日任务与签到'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.black54)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
