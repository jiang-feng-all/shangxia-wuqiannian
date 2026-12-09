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

  const BossReward({
    required this.threshold,
    required this.rank,
    required this.name,
    required this.points,
    required this.summonTickets,
  });

  String get thresholdLabel => '${(threshold * 100).round()}%';

  factory BossReward.fromJson(Map<String, dynamic> json) {
    return BossReward(
      threshold: (json['threshold'] as num?)?.toDouble() ?? 0,
      rank: json['rank'] as String? ?? '',
      name: json['name'] as String? ?? '',
      points: json['points'] as int? ?? 0,
      summonTickets: json['summonTickets'] as int? ?? 0,
    );
  }
}

class BossConfig {
  final String name;
  final String title;
  final String lore;
  final String attitudeNote;
  final String image;
  final int maxHp;
  final int attack;
  final int defense;
  final List<BossMove> moves;
  final int maxRounds;
  final List<double> randomRange;
  final Map<String, int> baseByTier;
  final int levelBonusPerLevel;
  final double starBonusPerStar;
  final double hpFactor;
  final List<BossReward> rewards;
  final int freeAttempts;
  final int extraAttemptCost;
  final int maxExtraAttempts;

  const BossConfig({
    required this.name,
    required this.title,
    required this.lore,
    required this.attitudeNote,
    required this.image,
    required this.maxHp,
    required this.attack,
    required this.defense,
    required this.moves,
    required this.maxRounds,
    required this.randomRange,
    required this.baseByTier,
    required this.levelBonusPerLevel,
    required this.starBonusPerStar,
    required this.hpFactor,
    required this.rewards,
    required this.freeAttempts,
    required this.extraAttemptCost,
    required this.maxExtraAttempts,
  });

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
      maxHp: boss['maxHp'] as int? ?? 8000,
      attack: boss['attack'] as int? ?? 40,
      defense: boss['defense'] as int? ?? 30,
      moves: (combat['moves'] as List<dynamic>? ?? const [])
          .map((e) => BossMove.fromJson(e as Map<String, dynamic>))
          .toList(),
      maxRounds: combat['maxRounds'] as int? ?? 10,
      randomRange: random.map((e) => (e as num).toDouble()).toList(),
      baseByTier: bases.map((k, v) => MapEntry(k, (v as num).toInt())),
      levelBonusPerLevel: stats['levelBonusPerLevel'] as int? ?? 10,
      starBonusPerStar: (stats['starBonusPerStar'] as num?)?.toDouble() ?? 0.1,
      hpFactor: (stats['hpFactor'] as num?)?.toDouble() ?? 1.5,
      rewards: (json['rewards'] as List<dynamic>? ?? const [])
          .map((e) => BossReward.fromJson(e as Map<String, dynamic>))
          .toList(),
      freeAttempts: daily['freeAttempts'] as int? ?? 1,
      extraAttemptCost: daily['extraAttemptCost'] as int? ?? 100,
      maxExtraAttempts: daily['maxExtraAttempts'] as int? ?? 2,
    );
  }
}
