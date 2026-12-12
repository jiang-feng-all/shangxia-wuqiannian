import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/hero_card.dart';
import '../models/hero_skill.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/tier_badge.dart';

/// 英雄养成页：等级 / 经验 / 三维属性 / 技能槽 / 升级升星。
/// 路由参数：HeroCard（从图鉴进入）。
class HeroGrowthPage extends StatefulWidget {
  const HeroGrowthPage({super.key});

  @override
  State<HeroGrowthPage> createState() => _HeroGrowthPageState();
}

class _HeroGrowthPageState extends State<HeroGrowthPage> {
  GameContent? _content;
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
    final content = await ContentRepository.I.loadAll();
    final progress = await ProgressService.I.load();
    if (!mounted) return;
    setState(() {
      _content = content;
      _progress = progress;
    });
  }

  int get _levelUpCost {
    final card = ModalRoute.of(context)!.settings.arguments as HeroCard;
    final g = _progress.growthOf(card.name);
    return 30 + g.level * 10;
  }

  Future<void> _onLevelUp(HeroCard card) async {
    final updated = await ProgressService.I.levelUp(
      current: _progress,
      heroName: card.name,
      cost: _levelUpCost,
    );
    if (mounted) setState(() => _progress = updated);
  }

  Future<void> _onStarUp(HeroCard card) async {
    final updated = await ProgressService.I.starUp(
      current: _progress,
      heroName: card.name,
    );
    if (mounted) setState(() => _progress = updated);
  }

  @override
  Widget build(BuildContext context) {
    final card = ModalRoute.of(context)!.settings.arguments as HeroCard;
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final content = _content!;
    final g = _progress.growthOf(card.name);
    final tier = content.tierOf(card.name);
    final attrs = ProgressService.I.attributesOf(
      heroName: card.name,
      tier: tier,
      progress: _progress,
      boss: content.boss,
      skills: content.skills,
    );
    final skills = content.skills.forHero(card.name);
    final cost = _levelUpCost;

    return Scaffold(
      appBar: AppBar(title: Text(card.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                HeroImage(assetPath: card.image, name: card.name, size: 96, framed: true, tier: card.tier),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(card.name, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(width: 8),
                        TierBadge(tier: tier),
                      ]),
                      const SizedBox(height: 4),
                      Text(card.title, style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 8),
                      Text('Lv ${g.level} · ${'★' * g.star}${'☆' * (HeroGrowth.maxStar - g.star)}',
                          style: const TextStyle(color: AppTheme.cinnabar)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildExpBar(g),
            const SizedBox(height: 20),
            Text('三维属性', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _attrCard('武力', attrs['武力'] ?? 0)),
                const SizedBox(width: 8),
                Expanded(child: _attrCard('谋略', attrs['谋略'] ?? 0)),
                const SizedBox(width: 8),
                Expanded(child: _attrCard('统率', attrs['统率'] ?? 0)),
              ],
            ),
            const SizedBox(height: 20),
            Text('技能（${skills.length} 个）', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...skills.map((s) => _skillTile(s, g.star)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: (g.level >= HeroGrowth.maxLevel || _progress.points < cost)
                        ? null
                        : () => _onLevelUp(card),
                    child: Text(g.level >= HeroGrowth.maxLevel ? '已满级' : '升级 · $cost 积分'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: g.canStarUp ? () => _onStarUp(card) : null,
                    child: Text(g.star >= HeroGrowth.maxStar
                        ? '已满星'
                        : '升星 · ${g.shardsToNextStar} 碎片'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('当前积分 ${_progress.points} · 碎片 ${g.shards}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildExpBar(HeroGrowth g) {
    final progress = g.level >= HeroGrowth.maxLevel
        ? 1.0
        : (g.exp / g.expToNext).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('经验', style: TextStyle(color: Colors.black54)),
            Text(g.level >= HeroGrowth.maxLevel
                ? 'MAX'
                : '${g.exp}/${g.expToNext}'),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: progress,
          color: AppTheme.cinnabar,
          backgroundColor: AppTheme.bamboo.withOpacity(0.15),
        ),
      ],
    );
  }

  Widget _attrCard(String label, int value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 4),
            Text('$value',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _skillTile(HeroSkill skill, int star) {
    final unlocked = star >= skill.unlockStar;
    return Card(
      color: unlocked ? null : Colors.grey.shade200,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: skill.isExclusive
              ? AppTheme.cinnabar.withOpacity(0.15)
              : AppTheme.bamboo.withOpacity(0.15),
          child: Text('${skill.slot}',
              style: TextStyle(color: skill.isExclusive ? AppTheme.cinnabar : AppTheme.bamboo)),
        ),
        title: Text(unlocked ? skill.name : '???'),
        subtitle: Text(
          unlocked
              ? '${skill.attr} ${skill.valueLabel} · ${skill.desc}'
              : '${skill.unlockStar} 星解锁',
        ),
        trailing: skill.isExclusive && unlocked ? const TierBadge(tier: '传说') : null,
        onTap: unlocked && skill.attribution != null
            ? () => _showAttribution(skill)
            : null,
      ),
    );
  }

  void _showAttribution(HeroSkill skill) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(skill.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('典故：${skill.attribution ?? ''}'),
              const SizedBox(height: 8),
              Text('效果：${skill.desc}'),
              if (skill.penalty != null && skill.penalty!.length >= 2)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('代价：${skill.penalty![0]} '
                      '${skill.penalty![1]}',
                      style: const TextStyle(color: AppTheme.cinnabar)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('知道了')),
        ],
      ),
    );
  }
}
