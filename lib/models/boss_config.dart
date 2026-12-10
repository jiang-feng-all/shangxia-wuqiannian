/// V2 每日闯关 Boss 战配置：蚩尤 + 回合制招式 + 五档奖励。
class BossMove {
  final String id;
  final String name;
  final String desc;
  final double multiplier;
  final int cooldown;
  final double damageReduction;
  final double selfHealRatio;

  const BossMove({
    required this.id,
    required this.name,
    required this.desc,
    this.multiplier = 1.0,
    this.cooldown = 0,
    this.damageReduction = 0,
    this.selfHealRatio = 0,
  });

  factory BossMove.fromJson(Map<String, dynamic> json) {
    return BossMove(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      desc: json['desc'] as String? ?? '',
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1.0,
      cooldown: json['cooldown'] as int? ?? 0,
      damageReduction: (json['damageReduction'] as num?)?.toDouble() ?? 0,
      selfHealRatio: (json['selfHealRatio'] as num?)?.toDouble() ?? 0,
    );
  }
}

class BossReward {
  final double threshold;
  final String rank;
  final String name;
  final int points;
  final int summonTickets;
  final int shards; // V3：英雄碎片（包裹里兑换英雄用）

  const BossReward({
    required this.threshold,
    required this.rank,
    required this.name,
    required this.points,
    required this.summonTickets,
    this.shards = 0,
  });

  String get thresholdLabel => '${(threshold * 100).round()}%';

  factory BossReward.fromJson(Map<String, dynamic> json) {
    return BossReward(
      threshold: (json['threshold'] as num?)?.toDouble() ?? 0,
      rank: json['rank'] as String? ?? '',
      name: json['name'] as String? ?? '',
      points: json['points'] as int? ?? 0,
      summonTickets: json['summonTickets'] as int? ?? 0,
      shards: json['shards'] as int? ?? 0,
    );
  }
}

/// V3：英雄碎片兑换规则（按品质定价）。
class FragmentRules {
  final String name;
  final Map<String, int> exchangeByTier;
  final String note;

  const FragmentRules({
    this.name = '英雄碎片',
    this.exchangeByTier = const {},
    this.note = '',
  });

  int shardsFor(String tier) => exchangeByTier[tier] ?? 0;

  factory FragmentRules.fromJson(Map<String, dynamic> json) {
    final raw = json['exchangeByTier'] as Map<String, dynamic>? ?? const {};
    return FragmentRules(
      name: json['name'] as String? ?? '英雄碎片',
      exchangeByTier: raw.map((k, v) => MapEntry(k, (v as num).toInt())),
      note: json['note'] as String? ?? '',
    );
  }
}

/// Boss 兵种轮换：开启后第 N 回合取 order[(N-1) % 长度]，仅影响克制判定与动画高亮。
class UnitRotation {
  final bool enabled;
  final List<String> order;
  final String note;

  const UnitRotation({
    this.enabled = false,
    this.order = const ['骑兵', '步兵', '弓兵'],
    this.note = '',
  });

  String unitForRound(int round) =>
      order.isEmpty ? '步兵' : order[(round - 1) % order.length];

  factory UnitRotation.fromJson(Map<String, dynamic> json) {
    return UnitRotation(
      enabled: json['enabled'] as bool? ?? false,
      order: (json['order'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      note: json['note'] as String? ?? '',
    );
  }
}

/// V3：兵种克制（骑克步 / 步克弓 / 弓克骑），克制方伤害 +20%，被克方不减伤。
class UnitCounter {
  final Map<String, String> beats;
  final double bonus;
  final String target; // 判定对象：boss = 按 Boss 兵种（主将或轮换）
  final UnitRotation rotation;
  final String note;

  const UnitCounter({
    this.beats = const {'骑兵': '步兵', '步兵': '弓兵', '弓兵': '骑兵'},
    this.bonus = 0.2,
    this.target = 'boss',
    this.rotation = const UnitRotation(),
    this.note = '',
  });

  bool counters(String attackerUnit, String defenderUnit) =>
      beats[attackerUnit] == defenderUnit;

  /// 伤害倍率：克制时 1 + bonus，否则 1.0。
  double bonusFactor(String attackerUnit, String defenderUnit) =>
      counters(attackerUnit, defenderUnit) ? 1.0 + bonus : 1.0;

  /// 指定回合 Boss 的兵种：轮换开启时按 order 取，否则用主将兵种。
  String defenderForRound(int round, String bossUnitType) =>
      rotation.enabled ? rotation.unitForRound(round) : bossUnitType;

  /// 指定回合的伤害倍率。
  double bonusFactorForRound(
          String attackerUnit, int round, String bossUnitType) =>
      bonusFactor(attackerUnit, defenderForRound(round, bossUnitType));

  factory UnitCounter.fromJson(Map<String, dynamic> json) {
    final raw = json['beats'] as Map<String, dynamic>? ?? const {};
    return UnitCounter(
      beats: raw.map((k, v) => MapEntry(k, v as String)),
      bonus: (json['bonus'] as num?)?.toDouble() ?? 0.2,
      target: json['target'] as String? ?? 'boss',
      rotation: json['rotation'] is Map<String, dynamic>
          ? UnitRotation.fromJson(json['rotation'] as Map<String, dynamic>)
          : const UnitRotation(),
      note: json['note'] as String? ?? '',
    );
  }
}

class BossConfig {
  final String name;
  final String title;
  final String lore;
  final String attitudeNote;
  final String image;
  final String unitType; // 主将兵种：步兵 / 骑兵 / 弓兵（仅展示，不参与数值）
  final Map<String, int> unitComposition; // V3：Boss 混编小兵 {骑兵:10, 步兵:10, 弓兵:10}
  final int maxHp;
  final int attack;
  final int defense;
  final List<BossMove> moves;
  final UnitCounter unitCounter; // V3：兵种克制，仅展示与伤害加成
  final int maxRounds;
  final List<double> randomRange;
  final Map<String, int> baseByTier;
  final int levelBonusPerLevel;
  final double starBonusPerStar;
  final double hpFactor;
  final List<BossReward> rewards;
  final FragmentRules fragmentRules; // V3：碎片兑换规则
  final int freeAttempts;
  final int extraAttemptCost;
  final int maxExtraAttempts;

  const BossConfig({
    required this.name,
    required this.title,
    required this.lore,
    required this.attitudeNote,
    required this.image,
    this.unitType = '步兵',
    this.unitComposition = const {'骑兵': 10, '步兵': 10, '弓兵': 10},
    required this.maxHp,
    required this.attack,
    required this.defense,
    required this.moves,
    this.unitCounter = const UnitCounter(),
    required this.maxRounds,
    required this.randomRange,
    required this.baseByTier,
    required this.levelBonusPerLevel,
    required this.starBonusPerStar,
    required this.hpFactor,
    required this.rewards,
    this.fragmentRules = const FragmentRules(),
    required this.freeAttempts,
    required this.extraAttemptCost,
    required this.maxExtraAttempts,
  });

  /// 混编小兵总数（仅展示用）。
  int get unitCount => unitComposition.values.fold(0, (sum, n) => sum + n);

  BossMove? normalMove() => _moveById('M_NORMAL');
  BossMove? skillMove() => _moveById('M_SKILL');
  BossMove? guardMove() => _moveById('M_GUARD');

  BossMove? _moveById(String id) {
    for (final m in moves) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// 按伤害比例取达到的最高档，未达最低档返回 null。
  BossReward? rewardFor(double ratio) {
    BossReward? result;
    for (final r in rewards) {
      if (ratio >= r.threshold) result = r;
    }
    return result;
  }

  factory BossConfig.fromJson(Map<String, dynamic> json) {
    final boss = json['boss'] as Map<String, dynamic>? ?? const {};
    final combat = json['combat'] as Map<String, dynamic>? ?? const {};
    final stats = json['heroStats'] as Map<String, dynamic>? ?? const {};
    final daily = json['dailyRules'] as Map<String, dynamic>? ?? const {};
    final random = combat['randomRange'] as List<dynamic>? ?? const [0.9, 1.1];
    final bases = stats['baseByTier'] as Map<String, dynamic>? ?? const {};

    return BossConfig(
      name: boss['name'] as String? ?? '蚩尤',
      title: boss['title'] as String? ?? '上古兵主',
      lore: boss['lore'] as String? ?? '',
      attitudeNote: boss['attitudeNote'] as String? ?? '',
      image: boss['image'] as String? ?? '',
      unitType: boss['unitType'] as String? ?? '步兵',
      unitComposition: boss['unitComposition'] is Map<String, dynamic>
          ? (boss['unitComposition'] as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toInt()))
          : const {'骑兵': 10, '步兵': 10, '弓兵': 10},
      maxHp: boss['maxHp'] as int? ?? 8000,
      attack: boss['attack'] as int? ?? 40,
      defense: boss['defense'] as int? ?? 30,
      moves: (combat['moves'] as List<dynamic>? ?? const [])
          .map((e) => BossMove.fromJson(e as Map<String, dynamic>))
          .toList(),
      unitCounter: combat['unitCounter'] is Map<String, dynamic>
          ? UnitCounter.fromJson(combat['unitCounter'] as Map<String, dynamic>)
          : const UnitCounter(),
      maxRounds: combat['maxRounds'] as int? ?? 10,
      randomRange: random.map((e) => (e as num).toDouble()).toList(),
      baseByTier: bases.map((k, v) => MapEntry(k, (v as num).toInt())),
      levelBonusPerLevel: stats['levelBonusPerLevel'] as int? ?? 10,
      starBonusPerStar: (stats['starBonusPerStar'] as num?)?.toDouble() ?? 0.1,
      hpFactor: (stats['hpFactor'] as num?)?.toDouble() ?? 1.5,
      rewards: (json['rewards'] as List<dynamic>? ?? const [])
          .map((e) => BossReward.fromJson(e as Map<String, dynamic>))
          .toList(),
      fragmentRules: json['fragmentRules'] is Map<String, dynamic>
          ? FragmentRules.fromJson(json['fragmentRules'] as Map<String, dynamic>)
          : const FragmentRules(),
      freeAttempts: daily['freeAttempts'] as int? ?? 1,
      extraAttemptCost: daily['extraAttemptCost'] as int? ?? 100,
      maxExtraAttempts: daily['maxExtraAttempts'] as int? ?? 2,
    );
  }
}
