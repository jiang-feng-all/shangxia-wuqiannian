import 'package:flutter/material.dart';

import '../models/level.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/task_card.dart';

/// 关卡故事页：英雄插画 + 身份标签 + 逐段故事 + 任务卡入口。
class StoryPage extends StatefulWidget {
  const StoryPage({super.key});

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  int _shown = 1;

  @override
  Widget build(BuildContext context) {
    final level = ModalRoute.of(context)!.settings.arguments as Level;
    final tagColor = identityColor(level.identityTag);

    return Scaffold(
      appBar: AppBar(title: Text(level.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HeroImage(assetPath: level.heroImage, name: level.heroName),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(level.heroName, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(level.heroTitle, style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(level.identityTag),
                        backgroundColor: tagColor.withOpacity(0.14),
                        labelStyle: TextStyle(color: tagColor),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(level.era, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            ...level.story.take(_shown).map(
                  (paragraph) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(paragraph, style: const TextStyle(height: 1.6)),
                  ),
                ),
            if (_shown < level.story.length)
              OutlinedButton(
                onPressed: () => setState(() => _shown++),
                child: const Text('继续阅读'),
              ),
            const SizedBox(height: 20),
            Text('本关任务', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TaskCard(
              icon: Icons.menu_book,
              title: '卷轴 · 答题',
              subtitle: '${level.questionIds.length} 道单选题',
              accent: AppTheme.bamboo,
              onTap: () => Navigator.pushNamed(context, Routes.quiz, arguments: level),
            ),
            const SizedBox(height: 8),
            TaskCard(
              icon: Icons.flag,
              title: '战旗 · 战役抉择',
              subtitle: '1 场战役 · 谋士提示 1 次',
              accent: AppTheme.cinnabar,
              onTap: () => Navigator.pushNamed(context, Routes.battle, arguments: level),
            ),
          ],
        ),
      ),
    );
  }
}
