import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/boss_config.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/battle_engine.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';

/// 每日闯关：选自己收集的英雄，回合制打蚩尤，按伤害五档给奖励。
class BossBattlePage extends StatefulWidget {
  const BossBattlePage({super.key});

  @override
  State<BossBattlePage> createState() => _BossBattlePageState();
}

class _BossBattlePageState extends State<BossBattlePage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  HeroCard? _selected;
  BattleOutcome? _outcome;
  bool _fighting = false;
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
    final raw = await ProgressService.I.load();
    final progress = ProgressService.I.resetDailyIfNeeded(raw);
    if (progress.bossAttemptDate != raw.bossAttemptDate) {
      await ProgressService.I.save(progress);
    }
    if (!mounted) return;
    setState(() {
      _content = content;
      _progress = progress;
    });
  }

  bool get _canFight {
    final config = _content?.boss;
    if (config == null) return false;
    final maxAttempts = config.freeAttempts + config.maxExtraAttempts;
    return _progress.bossAttempts < maxAttempts;
  }

  Future<void> _startBattle() async {
    if (_selected == null || _content == null || !_canFight) return;
    final content = _content!;
    final card = _selected!;
    final tier = content.tierOf(card.name);
    final attrs = ProgressService.I.attributesOf(
      heroName: card.name,
      tier: tier,
      progress: _progress,
      boss: content.boss,
      skills: content.skills,
    );
    // 主属性取第 1 技能属性，无技能时取三维最大
    final skills = content.skills.forHero(card.name);
    final mainAttrName = skills.isEmpty ? '武力' : skills.first.attr;
    final mainAttr = attrs[mainAttrName] ?? attrs.values.reduce((a, b) => a > b ? a : b);
    final g = _progress.growthOf(card.name);
    final heroHp = (attrs.values.reduce((a, b) => a + b) * content.boss.hpFactor).round();

    setState(() => _fighting = true);
    final engine = BattleEngine(content.boss);
    final outcome = engine.fight(
      mainAttr: mainAttr,
      heroHp: heroHp,
      history: const [],
    );
    var progress = await ProgressService.I.recordBossAttempt(
      current: _progress,
      ratioPercent: (outcome.ratio * 100).round(),
    );
    if (outcome.reward != null) {
      progress = await ProgressService.I.grantBossReward(
        current: progress,
        reward: outcome.reward!,
      );
    }
    if (mounted) {
      setState(() {
        _outcome = outcome;
        _progress = progress;
        _fighting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final config = _content!.boss;
    final owned = _content!.heroCards.where((c) => _progress.ownsHero(c.name)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('每日闯关 · 蚩尤')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bossCard(config),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('今日剩余 ${config.freeAttempts + config.maxExtraAttempts - _progress.bossAttempts} 次'),
                Text('历史最佳 ${_progress.bossBestRatio}%',
                    style: const TextStyle(color: Colors.black54)),
              ],
            ),
            const SizedBox(height: 12),
            Text('出战英雄', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (owned.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('还没有英雄卡，先去「积分求贤」抽取吧。'),
                ),
              )
            else
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: owned.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _heroOption(owned[i]),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _selected != null && _canFight && !_fighting ? _startBattle : null,
              child: Text(_fighting ? '战斗中…' : '开始挑战'),
            ),
            if (_outcome != null) ...[
              const SizedBox(height: 16),
              _resultCard(config),
            ],
            const SizedBox(height: 24),
            Text('招式说明', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('普攻：以主属性攻击，无消耗'),
                    Text('英雄技能：放已解锁的最强技能，每 3 回合 1 次'),
                    Text('防御：受击减伤 60%，回复 5% 血量'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, Routes.summon),
              child: const Text('去求贤抽英雄'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bossCard(BossConfig config) {
    return Card(
      color: AppTheme.cinnabar.withOpacity(0.06),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            HeroImage(assetPath: config.image, name: config.name, size: 80),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${config.name} · ${config.title}',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('HP ${config.maxHp} · 攻击 ${config.attack} · 防御 ${config.defense}'),
                  const SizedBox(height: 6),
                  Text(config.attitudeNote,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroOption(HeroCard card) {
    final selected = _selected?.id == card.id;
    return SizedBox(
      width: 80,
      child: GestureDetector(
        onTap: () => setState(() => _selected = card),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? AppTheme.cinnabar : Colors.transparent,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: HeroImage(assetPath: card.image, name: card.name, size: 64),
            ),
            const SizedBox(height: 4),
            Text(card.name, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _resultCard(BossConfig config) {
    final outcome = _outcome!;
    final ratio = (outcome.ratio * 100).round();
    final reward = outcome.reward;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('战斗结果', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('造成伤害 ${outcome.dealt} · 打掉 ${ratio}%'),
            Text('达到档位 ${reward?.rank ?? '未达一档'} ${reward?.name ?? ''}'),
            if (reward != null)
              Text('获得积分 ${reward.points} · 求贤令 ${reward.summonTickets}',
                  style: const TextStyle(color: AppTheme.cinnabar)),
            const SizedBox(height: 8),
            ...outcome.steps
                .map((s) => Text(s.log, style: const TextStyle(fontSize: 12)))
                .toList(),
            const SizedBox(height: 12),
            Text('五档：10% / 30% / 60% / 85% / 95%',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
