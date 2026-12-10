import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/boss_config.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/battle_engine.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/battle_stage.dart';
import '../widgets/hero_image.dart';

/// 每日闯关：选英雄 → 动画对砍打蚩尤 → 按五档给英雄碎片。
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
  bool _animating = false;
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
    final skills = content.skills.forHero(card.name);
    final mainAttrName = skills.isEmpty ? '武力' : skills.first.attr;
    final mainAttr = attrs[mainAttrName] ?? attrs.values.reduce((a, b) => a > b ? a : b);
    final heroHp = (attrs.values.reduce((a, b) => a + b) * content.boss.hpFactor).round();

    final engine = BattleEngine(content.boss);
    final outcome = engine.fight(
      mainAttr: mainAttr,
      heroHp: heroHp,
      history: const [],
      heroUnitType: card.unitType,
    );
    // 先记录次数并结算奖励，动画播完后再展示结果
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
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _outcome = outcome;
      _animating = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final config = _content!.boss;
    final owned = _content!.heroCards.where((c) => _progress.ownsHero(c.name)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('每日闯关 · 蚩尤'),
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined),
            tooltip: '英雄包裹',
            onPressed: () => Navigator.pushNamed(context, Routes.bag),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bossCard(config),
            const SizedBox(height: 12),
            Card(
              color: AppTheme.cinnabar.withOpacity(0.06),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.extensions, color: AppTheme.cinnabar),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '英雄碎片 ${_progress.heroFragments} · 打蚩尤可得碎片，去包裹兑换任意英雄',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 4),
            const Text('兵种克制：骑克步/步克弓/弓克骑；Boss 每回合轮换兵种，克制时伤害 +20%',
                style: TextStyle(fontSize: 12, color: AppTheme.cinnabar)),
            const SizedBox(height: 8),
            if (owned.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('还没有英雄卡，先去「积分求贤」抽取或用碎片在包裹兑换。'),
                ),
              )
            else
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: owned.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _heroOption(owned[i], config.unitCounter),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _selected != null && _canFight && !_animating ? _startBattle : null,
              icon: const Icon(Icons.sports_martial_arts),
              label: Text(_animating ? '战斗演出中…' : '开始挑战'),
            ),
            if (_animating && _outcome != null && _selected != null) ...[
              const SizedBox(height: 16),
              BattleStage(
                heroImage: _selected!.image,
                heroName: _selected!.name,
                heroUnitType: _selected!.unitType,
                bossImage: config.image,
                bossName: config.name,
                bossUnitType: config.unitType,
                bossUnitComposition: config.unitComposition,
                heroMaxHp:
                    (ProgressService.I.attributesOf(
                          heroName: _selected!.name,
                          tier: _content!.tierOf(_selected!.name),
                          progress: _progress,
                          boss: config,
                          skills: _content!.skills,
                        ).values.reduce((a, b) => a + b) *
                        config.hpFactor).round(),
                bossMaxHp: config.maxHp,
                steps: _outcome!.steps,
                onFinished: () {
                  if (mounted) setState(() => _animating = false);
                },
              ),
            ],
            if (!_animating && _outcome != null) ...[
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
                    Text('动画演出：我方英雄率 20 名同兵种小兵列阵冲锋；蚩尤率 30 名混编小兵（骑兵10/步兵10/弓兵10）迎战，命中飘伤害'),
                    Text('兵种克制：蚩尤每回合轮换骑/步/弓；我方兵种克制当回合兵种时伤害 +20%'),
                    Text('普攻：以主属性攻击，无消耗'),
                    Text('英雄技能：放已解锁的最强技能，每 3 回合 1 次'),
                    Text('防御：举盾格挡，受击减伤 60%，回复 5% 血量'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, Routes.bag),
                    child: const Text('去包裹兑换英雄'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, Routes.summon),
                    child: const Text('去求贤抽英雄'),
                  ),
                ),
              ],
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
                  const SizedBox(height: 4),
                  Text('麾下 ${config.unitCount} 人：骑${config.unitComposition['骑兵'] ?? 0} · 步${config.unitComposition['步兵'] ?? 0} · 弓${config.unitComposition['弓兵'] ?? 0}',
                      style: const TextStyle(fontSize: 12)),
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

  Widget _heroOption(HeroCard card, UnitCounter counter) {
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
            Text('${card.unitIcon} ${card.name}', style: const TextStyle(fontSize: 11)),
            Text('克${counter.beats[card.unitType] ?? '-'} +20%',
                style: const TextStyle(fontSize: 9, color: AppTheme.cinnabar)),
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
              Text('获得英雄碎片 +${reward.shards}',
                  style: const TextStyle(
                      color: AppTheme.cinnabar, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...outcome.steps
                .map((s) => Text(s.log, style: const TextStyle(fontSize: 12)))
                .toList(),
            const SizedBox(height: 12),
            Text(config.fragmentRules.note,
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
