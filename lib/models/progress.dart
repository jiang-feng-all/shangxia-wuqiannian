/// V2 英雄养成状态：等级、经验、星级、同名碎片。
class HeroGrowth {
  final int level;
  final int exp;
  final int star;
  final int shards;

  const HeroGrowth({
    this.level = 1,
    this.exp = 0,
    this.star = 1,
    this.shards = 0,
  });

  static const maxLevel = 20;
  static const maxStar = 5;

  /// 升到下一级所需经验。
  int get expToNext => 60 + level * 20;

  /// 升星所需碎片（当前星 → 下一星）。
  int get shardsToNextStar => star * 10;

  bool get canLevelUp => level < maxLevel && exp >= expToNext;
  bool get canStarUp => star < maxStar && shards >= shardsToNextStar;

  HeroGrowth copyWith({int? level, int? exp, int? star, int? shards}) {
    return HeroGrowth(
      level: level ?? this.level,
      exp: exp ?? this.exp,
      star: star ?? this.star,
      shards: shards ?? this.shards,
    );
  }

  Map<String, dynamic> toJson() => {
        'level': level,
        'exp': exp,
        'star': star,
        'shards': shards,
      };

  factory HeroGrowth.fromJson(Map<String, dynamic> json) {
    return HeroGrowth(
      level: json['level'] as int? ?? 1,
      exp: json['exp'] as int? ?? 0,
      star: json['star'] as int? ?? 1,
      shards: json['shards'] as int? ?? 0,
    );
  }
}

/// 玩家进度模型：通关、积分、勋章、英雄卡 + V2 养成/收集/每日状态。
/// 字段全部带默认值，V1 旧存档缺字段时可平滑升级。
class ProgressData {
  final List<String> completedLevels;
  final int points;
  final int correctAnswers;
  final List<String> badges;
  final List<String> ownedCards;

  // V2 新增
  final Map<String, HeroGrowth> growth; // key 为英雄名
  final int summonTickets;
  final int pityEpic; // 连续未出史诗次数
  final int pityLegendary; // 连续未出传说次数
  final int strategyPoints; // 谋略值
  final List<String> checkinDates; // 签到日期 yyyy-MM-dd
  final int checkinStreak; // 连续签到天数
  final List<String> claimedTasks; // 今日已领任务 key
  final int bossAttempts; // 今日已用挑战次数
  final String bossAttemptDate; // 挑战次数对应日期
  final int bossBestRatio; // 历史最高伤害比例百分整数
  final String dailyResetDate; // 每日状态（任务/挑战次数）上次重置的日期

  // V3 新增
  final int heroFragments; // 通用英雄碎片：打蚩尤获得，包裹里兑换英雄

  const ProgressData({
    this.completedLevels = const [],
    this.points = 0,
    this.correctAnswers = 0,
    this.badges = const [],
    this.ownedCards = const [],
    this.growth = const {},
    this.summonTickets = 0,
    this.pityEpic = 0,
    this.pityLegendary = 0,
    this.strategyPoints = 0,
    this.checkinDates = const [],
    this.checkinStreak = 0,
    this.claimedTasks = const [],
    this.bossAttempts = 0,
    this.bossAttemptDate = '',
    this.bossBestRatio = 0,
    this.dailyResetDate = '',
    this.heroFragments = 0,
  });

  bool isCompleted(String levelId) => completedLevels.contains(levelId);

  /// 英雄是否收集（按英雄名）。
  bool ownsHero(String name) => growth.containsKey(name);

  HeroGrowth growthOf(String name) => growth[name] ?? const HeroGrowth();

  ProgressData copyWith({
    List<String>? completedLevels,
    int? points,
    int? correctAnswers,
    List<String>? badges,
    List<String>? ownedCards,
    Map<String, HeroGrowth>? growth,
    int? summonTickets,
    int? pityEpic,
    int? pityLegendary,
    int? strategyPoints,
    List<String>? checkinDates,
    int? checkinStreak,
    List<String>? claimedTasks,
    int? bossAttempts,
    String? bossAttemptDate,
    int? bossBestRatio,
    String? dailyResetDate,
    int? heroFragments,
  }) {
    return ProgressData(
      completedLevels: completedLevels ?? this.completedLevels,
      points: points ?? this.points,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      badges: badges ?? this.badges,
      ownedCards: ownedCards ?? this.ownedCards,
      growth: growth ?? this.growth,
      summonTickets: summonTickets ?? this.summonTickets,
      pityEpic: pityEpic ?? this.pityEpic,
      pityLegendary: pityLegendary ?? this.pityLegendary,
      strategyPoints: strategyPoints ?? this.strategyPoints,
      checkinDates: checkinDates ?? this.checkinDates,
      checkinStreak: checkinStreak ?? this.checkinStreak,
      claimedTasks: claimedTasks ?? this.claimedTasks,
      bossAttempts: bossAttempts ?? this.bossAttempts,
      bossAttemptDate: bossAttemptDate ?? this.bossAttemptDate,
      bossBestRatio: bossBestRatio ?? this.bossBestRatio,
      dailyResetDate: dailyResetDate ?? this.dailyResetDate,
      heroFragments: heroFragments ?? this.heroFragments,
    );
  }

  Map<String, dynamic> toJson() => {
        'completedLevels': completedLevels,
        'points': points,
        'correctAnswers': correctAnswers,
        'badges': badges,
        'ownedCards': ownedCards,
        'growth': growth.map((k, v) => MapEntry(k, v.toJson())),
        'summonTickets': summonTickets,
        'pityEpic': pityEpic,
        'pityLegendary': pityLegendary,
        'strategyPoints': strategyPoints,
        'checkinDates': checkinDates,
        'checkinStreak': checkinStreak,
        'claimedTasks': claimedTasks,
        'bossAttempts': bossAttempts,
        'bossAttemptDate': bossAttemptDate,
        'bossBestRatio': bossBestRatio,
        'dailyResetDate': dailyResetDate,
        'heroFragments': heroFragments,
      };

  factory ProgressData.fromJson(Map<String, dynamic> json) {
    final rawGrowth = json['growth'] as Map<String, dynamic>? ?? const {};
    return ProgressData(
      completedLevels: (json['completedLevels'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      points: json['points'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      badges: (json['badges'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      ownedCards: (json['ownedCards'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      growth: rawGrowth.map(
        (k, v) => MapEntry(k, HeroGrowth.fromJson(v as Map<String, dynamic>)),
      ),
      summonTickets: json['summonTickets'] as int? ?? 0,
      pityEpic: json['pityEpic'] as int? ?? 0,
      pityLegendary: json['pityLegendary'] as int? ?? 0,
      strategyPoints: json['strategyPoints'] as int? ?? 0,
      checkinDates: (json['checkinDates'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      checkinStreak: json['checkinStreak'] as int? ?? 0,
      claimedTasks: (json['claimedTasks'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      bossAttempts: json['bossAttempts'] as int? ?? 0,
      bossAttemptDate: json['bossAttemptDate'] as String? ?? '',
      bossBestRatio: json['bossBestRatio'] as int? ?? 0,
      dailyResetDate: json['dailyResetDate'] as String? ?? '',
      heroFragments: json['heroFragments'] as int? ?? 0,
    );
  }
}
