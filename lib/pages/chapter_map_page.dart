import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/chapter.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

/// 章节地图页：10 章不等量关卡，逐关解锁。
class ChapterMapPage extends StatefulWidget {
  const ChapterMapPage({super.key});

  @override
  State<ChapterMapPage> createState() => _ChapterMapPageState();
}

class _ChapterMapPageState extends State<ChapterMapPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  bool _loading = true;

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
      _loading = false;
    });
  }

  bool _unlocked(Chapter chapter, int index) {
    if (index == 0) return true;
    return _progress.isCompleted(chapter.levelIds[index - 1]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('朝代地图')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _content!.chapters.length + 1,
              itemBuilder: (context, chapterIndex) {
                if (chapterIndex == 0) {
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context, Routes.newQuestion, arguments: 'timeline'),
                            icon: const Icon(Icons.timeline),
                            label: const Text('时间线排序'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context, Routes.newQuestion, arguments: 'relic'),
                            icon: const Icon(Icons.museum),
                            label: const Text('文物配对'),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final chapter = _content!.chapters[chapterIndex - 1];
                return ExpansionTile(
                  title: Text('第 $chapterIndex 章 · ${chapter.title}'),
                  subtitle: Text('${chapter.era} · ${chapter.levelIds.length} 关'),
                  children: chapter.levelIds.asMap().entries.map((entry) {
                    final index = entry.key;
                    final levelId = entry.value;
                    final level = _content!.levelById(levelId);
                    final enabled = _unlocked(chapter, index);
                    return ListTile(
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(level?.title ?? levelId),
                      subtitle: Text(level?.heroName ?? ''),
                      trailing: _progress.isCompleted(levelId)
                          ? const Icon(Icons.check_circle, color: AppTheme.bamboo)
                          : (enabled ? null : const Icon(Icons.lock_outline)),
                      enabled: enabled,
                      onTap: level == null
                          ? null
                          : () => Navigator.pushNamed(context, Routes.story, arguments: level),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }
}
