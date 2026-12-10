import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/boss_config.dart';
import '../models/hero_card.dart';
import '../models/hero_skill.dart';
import '../models/progress.dart';

/// 本地进度服务：通关、积分、养成、收集、每日状态全部存 App 私有目录。
/// V1 旧存档（progress_v1）自动迁移到 V2 key，字段缺失用默认值兜底。
class ProgressService {
  static final ProgressService I = ProgressService._();
  ProgressService._();

  static const _key = 'progress_v2';
  static const _legacyKey = 'progress_v1';

  Future<ProgressData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? prefs.getString(_legacyKey);
    if (raw == null) return const ProgressData();
    try {
      return ProgressData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ProgressData();
    }
  }

  Future<void> save(ProgressData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(data.toJson()));
  }

  /// 完成一关：重复通关不重复加分，只更新更好的成绩。
  Future<ProgressData> completeLevel({
    required ProgressData current,
    required String levelId,
    required int points,
    required int correctAnswers,
    required String badge,
  }) async {
    final already = current.isCompleted(levelId);
    final completed = already
        ? List<String>.from(current.completedLevels)
        : <String>[...current.completedLevels, levelId];
    final badges = current.badges.contains(badge)
        ? List<String>.from(current.badges)
        : <String>[...current.badges, badge];

    final updated = current.copyWith(
      completedLevels: completed,
      points: current.points + (already ? 0 : points),
      correctAnswers: current.correctAnswers + correctAnswers,
      badges: badges,
      strategyPoints: current.strategyPoints + correctAnswers + (already ? 0 : 2),
    );
    await save(updated);
    return updated;
  }

  /// 积分兑换英雄卡（V1 商店保留）。
  Future<ProgressData> buyCard({
    required ProgressData current,
    required HeroCard card,
  }) async {
    if (current.ownedCards.contains(card.id) || current.points < card.cost) {
      return current;
    }
    final updated = current.copyWith(
      points: current.points - card.cost,
      ownedCards: <String>[...current.ownedCards, card.id],
    );
    await save(updated);
    return updated;
  }

  // ---------------------------------------------------------------- 养成

  /// 英雄升级：消耗积分，增加经验；经验满自动升级。
  Future<ProgressData> levelUp({
    required ProgressData current,
    required String heroName,
    required int cost,
  }) async {
    final g = current.growthOf(heroName);
    if (g.level >= HeroGrowth.maxLevel || current.points < cost) return current;
    final nextExp = g.exp + 60;
    final newLevel = nextExp >= g.expToNext ? g.level + 1 : g.level;
    final remainExp = newLevel > g.level ? nextExp - g.expToNext : nextExp;
    final updatedGrowth = Map<String, HeroGrowth>.from(current.growth)
      ..[heroName] = g.copyWith(level: newLevel, exp: remainExp);
    final updated = current.copyWith(
      points: current.points - cost,
      growth: updatedGrowth,
    );
    await save(updated);
    return updated;
  }

  /// 英雄升星：消耗同名碎片。
  Future<ProgressData> starUp({
    required ProgressData current,
    required String heroName,
  }) async {
    final g = current.growthOf(heroName);
    if (!g.canStarUp) return current;
    final updatedGrowth = Map<String, HeroGrowth>.from(current.growth)
      ..[heroName] = g.copyWith(
        star: g.star + 1,
        shards: g.shards - g.shardsToNextStar,
      );
    final updated = current.copyWith(growth: updatedGrowth);
    await save(updated);
    return updated;
  }

  /// 三维属性：与 Boss 战公式一致（品质基础 + 等级×10）×（1 + 星×0.1）。
  Map<String, int> attributesOf({
    required String heroName,
    required String tier,
    required ProgressData progress,
    required BossConfig boss,
    required SkillCatalog skills,
  }) {
    final g = progress.growthOf(heroName);
    final base = boss.baseByTier[tier] ?? 100;
    final value = ((base + g.level * boss.levelBonusPerLevel) *
            (1 + g.star * boss.starBonusPerStar))
        .round();
    // 主属性取第 1 技能属性，其余两维略低以区分定位
    final mainAttr = skills.forHero(heroName).isEmpty
        ? '武力'
        : skills.forHero(heroName).first.attr;
    final result = <String, int>{'武力': value, '谋略': value, '统率': value};
    result[mainAttr] = (value * 1.1).round();
    return result;
  }

  /// 已解锁技能（按星级）。
  List<HeroSkill> unlockedSkills({
    required SkillCatalog skills,
    required String heroName,
    required int star,
  }) {
    return skills.forHero(heroName).where((s) => star >= s.unlockStar).toList();
  }

  // ---------------------------------------------------------------- 求贤

  /// 求贤抽卡：返回抽到的卡和是否已拥有（重复转碎片由调用方处理）。
  Future<({HeroCard card, bool isNew, ProgressData progress})> summon({
    required ProgressData current,
    required List<HeroCard> cards,
    required bool useTicket,
  }) async {
    final canPay = useTicket ? current.summonTickets >= 1 : current.points >= 100;
    if (!canPay) {
      return (card: cards.first, isNew: false, progress: current);
    }

    // 保底：连续 9 次未出史诗 → 第 10 次必出史诗；累计 50 次未出传说 → 必出传说
    final forceLegendary = current.pityLegendary >= 49;
    final forceEpic = !forceLegendary && current.pityEpic >= 9;

    // 品质权重
    final weights = <String, int>{
      '常见': 50,
      '稀有': 30,
      '史诗': 15,
      '传说': 5,
    };
    String tier;
    if (forceLegendary) {
      tier = '传说';
    } else if (forceEpic) {
      tier = '史诗';
    } else {
      tier = _rollTier(weights);
    }

    final pool = cards.where((c) => c.tier == tier).toList();
    if (pool.isEmpty) {
      return (card: cards.first, isNew: false, progress: current);
    }
    final picked = pool[DateTime.now().microsecondsSinceEpoch % pool.length];

    final isNew = !current.ownsHero(picked.name);
    final growth = Map<String, HeroGrowth>.from(current.growth);
    if (isNew) {
      growth[picked.name] = const HeroGrowth();
    } else {
      final g = growth[picked.name] ?? const HeroGrowth();
      growth[picked.name] = g.copyWith(shards: g.shards + 5);
    }

    final pityEpic = switch (tier) {
      '史诗' || '传说' => 0,
      _ => current.pityEpic + 1,
    };
    final pityLegendary = tier == '传说' ? 0 : current.pityLegendary + 1;

    final updated = current.copyWith(
      points: useTicket ? current.points : current.points - 100,
      summonTickets: useTicket ? current.summonTickets - 1 : current.summonTickets,
      ownedCards: isNew
          ? <String>[...current.ownedCards, picked.id]
          : List<String>.from(current.ownedCards),
      growth: growth,
      pityEpic: pityEpic,
      pityLegendary: pityLegendary,
    );
    await save(updated);
    return (card: picked, isNew: isNew, progress: updated);
  }

  String _rollTier(Map<String, int> weights) {
    final total = weights.values.reduce((a, b) => a + b);
    final seed = DateTime.now().microsecondsSinceEpoch % total;
    var acc = 0;
    for (final entry in weights.entries) {
      acc += entry.value;
      if (seed < acc) return entry.key;
    }
    return '常见';
  }

  // ---------------------------------------------------------------- 每日

  /// 签到：同一天只签一次，连续 7 天额外奖励由页面提示。
  Future<ProgressData> checkIn({required ProgressData current}) async {
    final today = _today;
    if (current.checkinDates.contains(today)) return current;
    final dates = <String>[...current.checkinDates, today];
    final streak = current.checkinStreak + 1;
    final bonus = streak % 7 == 0 ? 1 : 0; // 连续 7 天额外 1 张求贤令
    final updated = current.copyWith(
      checkinDates: dates,
      checkinStreak: streak,
      points: current.points + 20,
      summonTickets: current.summonTickets + bonus,
    );
    await save(updated);
    return updated;
  }

  /// 领取每日任务奖励。
  Future<ProgressData> claimTask({
    required ProgressData current,
    required String taskKey,
    required int points,
    required int tickets,
  }) async {
    if (current.claimedTasks.contains(taskKey)) return current;
    final updated = current.copyWith(
      claimedTasks: <String>[...current.claimedTasks, taskKey],
      points: current.points + points,
      summonTickets: current.summonTickets + tickets,
    );
    await save(updated);
    return updated;
  }

  /// 每日状态跨天重置：任务领取记录与 Boss 挑战次数。
  /// 用独立的 dailyResetDate 判断，避免用 bossAttemptDate 导致
  /// 未打 Boss 的当天反复进入页面时清空 claimedTasks、任务奖励被重复领取。
  ProgressData resetDailyIfNeeded(ProgressData current) {
    if (current.dailyResetDate == _today) return current;
    return current.copyWith(
      bossAttempts: 0,
      claimedTasks: const [],
      dailyResetDate: _today,
    );
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<ProgressData> recordBossAttempt({
    required ProgressData current,
    required int ratioPercent,
  }) async {
    final maxRatio = ratioPercent > current.bossBestRatio ? ratioPercent : current.bossBestRatio;
    final updated = current.copyWith(
      bossAttempts: current.bossAttempts + 1,
      bossAttemptDate: _today,
      bossBestRatio: maxRatio,
    );
    await save(updated);
    return updated;
  }

  /// 发放 Boss 战奖励（V3：碎片为主，积分/求贤令保留兼容旧字段）。
  Future<ProgressData> grantBossReward({
    required ProgressData current,
    required BossReward reward,
  }) async {
    final updated = current.copyWith(
      points: current.points + reward.points,
      summonTickets: current.summonTickets + reward.summonTickets,
      heroFragments: current.heroFragments + reward.shards,
    );
    await save(updated);
    return updated;
  }

  /// V3：用通用英雄碎片兑换英雄（按品质定价），兑换后英雄直接进入收藏。
  Future<ProgressData> exchangeHeroByFragments({
    required ProgressData current,
    required HeroCard card,
    required int cost,
  }) async {
    if (current.heroFragments < cost) return current;
    final alreadyOwned = current.ownsHero(card.name);
    final growth = Map<String, HeroGrowth>.from(current.growth);
    // 已拥有则碎片转为该英雄升星碎片，不重复占一个英雄位
    if (alreadyOwned) {
      final g = growth[card.name] ?? const HeroGrowth();
      growth[card.name] = g.copyWith(shards: g.shards + 5);
    } else {
      growth[card.name] = const HeroGrowth();
    }
    final updated = current.copyWith(
      heroFragments: current.heroFragments - cost,
      growth: growth,
      ownedCards: alreadyOwned || current.ownedCards.contains(card.id)
          ? List<String>.from(current.ownedCards)
          : <String>[...current.ownedCards, card.id],
    );
    await save(updated);
    return updated;
  }

  /// 谋略值：答对 +1，每关首次答对额外 +2（由 completeLevel 处理）。
  Future<ProgressData> addStrategyPoints({
    required ProgressData current,
    required int amount,
  }) async {
    final updated = current.copyWith(strategyPoints: current.strategyPoints + amount);
    await save(updated);
    return updated;
  }

  /// 谋士提示消耗谋略值。
  Future<ProgressData> spendStrategyPoints({
    required ProgressData current,
    required int amount,
  }) async {
    if (current.strategyPoints < amount) return current;
    final updated = current.copyWith(strategyPoints: current.strategyPoints - amount);
    await save(updated);
    return updated;
  }
}
