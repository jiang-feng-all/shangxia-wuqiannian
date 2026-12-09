import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

class _Achievement {
  final String name;
  final String desc;
  final bool unlocked;

  const _Achievement(this.name, this.desc, this.unlocked);
}

/// 成就徽章墙：由本地进度派生，无需额外存档。
class AchievementPage extends StatefulWidget {
  const AchievementPage({super.key});

  @override
  State<AchievementPage> createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  ProgressData _progress = const ProgressData();
  GameContent? _content;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _load();
  }

  Future<void> _load() async {
    final progress = await ProgressService.I.load();
    final content = await ContentRepository.I.loadAll();
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _content = content;
    });
  }

  List<_Achievement> _buildAchievements() {
    final p = _progress;
    final owned = p.growth.length;
    final legendary = p.growth.entries.where((e) => _content?.tierOf(e.key) == '传说').length;
    return [
      _Achievement('初出茅庐', '通关 1 关', p.completedLevels.length >= 1),
      _Achievement('小试牛刀', '通关 10 关', p.completedLevels.length >= 10),
      _Achievement('博古通今', '通关 50 关', p.completedLevels.length >= 50),
      _Achievement('上下五千年', '通关全部 97 关', p.completedLevels.length >= 97),
      _Achievement('百发百中', '累计答对 100 题', p.correctAnswers >= 100),
      _Achievement('求贤若渴', '收集 10 位英雄', owned >= 10),
      _Achievement('图鉴达人', '收集 50 位英雄', owned >= 50),
      _Achievement('女将收藏家', '收集 30 位英雄', owned >= 30),
      _Achievement('传说收藏家', '收集 5 位传说英雄', legendary >= 5),
      _Achievement('七日连签', '连续签到 7 天', p.checkinStreak >= 7),
      _Achievement('兵主逊色', 'Boss 战打掉 60% 血量', p.bossBestRatio >= 60),
      _Achievement('辕门凯歌', 'Boss 战打掉 95% 血量', p.bossBestRatio >= 95),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final list = _buildAchievements();
    final unlocked = list.where((a) => a.unlocked).length;
    return Scaffold(
      appBar: AppBar(title: const Text('成就徽章')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('已点亮成就'),
                Text('$unlocked / ${list.length}',
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
              ),
              itemCount: list.length,
              itemBuilder: (_, i) => _badge(list[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(_Achievement a) {
    return Card(
      color: a.unlocked ? AppTheme.cinnabar.withOpacity(0.06) : Colors.grey.shade200,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.military_tech,
                size: 32,
                color: a.unlocked ? Colors.amber.shade700 : Colors.grey),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(a.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: a.unlocked ? null : Colors.grey,
                      )),
                  const SizedBox(height: 2),
                  Text(a.desc,
                      style: TextStyle(fontSize: 11, color: a.unlocked ? Colors.black54 : Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
