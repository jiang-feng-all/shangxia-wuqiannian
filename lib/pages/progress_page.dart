import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';

/// 进度页：通关列表、答对数、勋章墙。
class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final content = await ContentRepository.I.loadAll();
    final progress = await ProgressService.I.load();
    if (!mounted) return;
    setState(() {
      _content = content;
      _progress = progress;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的进度')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _stat('已通关', '${_progress.completedLevels.length} 关'),
              _stat('总答对', '${_progress.correctAnswers} 题'),
              _stat('积 分', '${_progress.points}'),
              _stat('勋 章', '${_progress.badges.length} 枚'),
            ],
          ),
          const SizedBox(height: 20),
          Text('通关记录', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ..._progress.completedLevels.map((id) {
            final level = _content?.levelById(id);
            return ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: Text(level?.title ?? id),
              subtitle: Text(level?.heroName ?? ''),
            );
          }),
          const SizedBox(height: 12),
          Text('勋章墙', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _progress.badges
                .map((badge) => Chip(label: Text(badge)))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(label, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 6),
              Text(value,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
