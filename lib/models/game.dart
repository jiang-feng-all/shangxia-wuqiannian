/// 富甲天下4 复刻 —— 核心数据模型
/// 主公、武将、城池、地图格子、游戏状态

/// 兵种：不同兵种之间相克
enum TroopType { infantry, cavalry, archer, navy }

/// 兵种相克表：key 克制 value（额外 +30% 伤害）
const Map<TroopType, TroopType> troopCounter = {
  TroopType.cavalry: TroopType.infantry, // 骑克步
  TroopType.infantry: TroopType.archer,  // 步克弓
  TroopType.archer: TroopType.cavalry,   // 弓克骑
  TroopType.navy: TroopType.navy,        // 水军水战强，互不克制
};

/// 兵种中文名
String troopName(TroopType t) {
  switch (t) {
    case TroopType.infantry: return '步兵';
    case TroopType.cavalry: return '骑兵';
    case TroopType.archer: return '弓兵';
    case TroopType.navy: return '水军';
  }
}

/// 计谋类型
enum SkillType { fire, water, rock, volley, rally, heal, ambush }

/// 计谋中文名
String skillName(SkillType t) {
  switch (t) {
    case SkillType.fire: return '火计';
    case SkillType.water: return '水计';
    case SkillType.rock: return '落石';
    case SkillType.volley: return '齐射';
    case SkillType.rally: return '鼓舞';
    case SkillType.heal: return '治疗';
    case SkillType.ambush: return '埋伏';
  }
}

/// 计谋说明
String skillDesc(SkillType t) {
  switch (t) {
    case SkillType.fire: return '火攻守军，造成大量伤害';
    case SkillType.water: return '水淹七军，水城伤害翻倍';
    case SkillType.rock: return '投石砸城，削减城墙耐久';
    case SkillType.volley: return '弓弩齐射，杀伤守军';
    case SkillType.rally: return '鼓舞士气，攻击提升 3 回合';
    case SkillType.heal: return '救治伤兵，恢复己方兵力';
    case SkillType.ambush: return '设下埋伏，守军反击减半 2 回合';
  }
}

/// 武将相性（阵营）：决定聚贤庄招募价格，相性近便宜、远贵
enum Faction { shu, wei, wu, neutral }

/// 相性中文名
String factionName(Faction f) {
  switch (f) {
    case Faction.shu: return '蜀';
    case Faction.wei: return '魏';
    case Faction.wu: return '吴';
    default: return '中立';
  }
}

/// 武将状态：全局唯一，同一武将只处于一种状态
enum GeneralStatus { wild, serving, guarding }
// wild 在野（未出仕，可被聚贤庄招募）
// serving 出仕（在某个主公麾下随行）
// guarding 驻守（被派去驻守某座城池，当守将）

/// 锦囊（计谋卡）类型：锦囊铺出售的一次性计谋道具
enum KitType { steal, control, earthquake, plague, teleport, shield }

/// 锦囊中文名
String kitName(KitType t) {
  switch (t) {
    case KitType.steal: return '顺手牵羊';
    case KitType.control: return '移花接木';
    case KitType.earthquake: return '地震';
    case KitType.plague: return '瘟疫';
    case KitType.teleport: return '缩地成寸';
    case KitType.shield: return '铜墙铁壁';
  }
}

/// 锦囊说明
String kitDesc(KitType t) {
  switch (t) {
    case KitType.steal: return '窃取目标主公 2000 两现金';
    case KitType.control: return '指定一名敌方武将倒戈加入己方';
    case KitType.earthquake: return '指定一座敌方城池税收减半 3 轮';
    case KitType.plague: return '指定敌方城池守军减半';
    case KitType.teleport: return '立即前进 6 步';
    case KitType.shield: return '本回合免缴过路费与机关伤害';
  }
}

/// 锦囊卡：一次性消耗品
class Kit {
  final KitType type;
  final String name;
  final String desc;
  final int price;

  const Kit({
    required this.type,
    required this.name,
    required this.desc,
    required this.price,
  });
}

/// 机关类型：机关房可布置的陷阱
enum TrapType { pitfall, fireTrap, arrowTrap, explosive }

/// 机关中文名
String trapName(TrapType t) {
  switch (t) {
    case TrapType.pitfall: return '陷坑';
    case TrapType.fireTrap: return '火雷';
    case TrapType.arrowTrap: return '弩阵';
    case TrapType.explosive: return '滚石';
  }
}

/// 机关说明
String trapDesc(TrapType t) {
  switch (t) {
    case TrapType.pitfall: return '损失 1000 两';
    case TrapType.fireTrap: return '损失 1500 两';
    case TrapType.arrowTrap: return '损失 2000 两';
    case TrapType.explosive: return '损失 3000 两';
  }
}

/// 机关：布置在某格，敌人踩中触发（一次性）
class Trap {
  final TrapType type;
  final String name;
  final String desc;
  final int cost;   // 布置成本
  final int damage; // 造成的银两损失
  final String owner; // 布置者主公名

  const Trap({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
    required this.damage,
    required this.owner,
  });
}

/// 建筑效果：影响城池经济/军事，可叠加
class Building {
  final String name;
  final int cost;           // 建造成本
  final String desc;        // 说明
  final int taxBonus;       // 税收加成（绝对值）
  final double taxRate;     // 税收倍率（1.0 为基础）
  final int tollBonus;      // 过路费加成
  final double tollRate;    // 过路费倍率
  final int defenseBonus;   // 守军加成
  final int wallBonus;      // 城墙耐久加成
  final int radius;         // 影响范围：0=仅本城 1=含邻接城

  const Building({
    required this.name,
    required this.cost,
    required this.desc,
    this.taxBonus = 0,
    this.taxRate = 1.0,
    this.tollBonus = 0,
    this.tollRate = 1.0,
    this.defenseBonus = 0,
    this.wallBonus = 0,
    this.radius = 0,
  });

  /// 加成描述
  String get bonusText {
    final parts = <String>[];
    if (taxBonus > 0) parts.add('税收+$taxBonus');
    if (taxRate > 1.0) parts.add('税收×${taxRate}');
    if (tollBonus > 0) parts.add('过路费+$tollBonus');
    if (tollRate > 1.0) parts.add('过路费×${tollRate}');
    if (defenseBonus > 0) parts.add('守军+$defenseBonus');
    if (wallBonus > 0) parts.add('城墙+$wallBonus');
    if (radius > 0) parts.add('影响邻接城');
    return parts.isEmpty ? '无加成' : parts.join('、');
  }
}

/// 计谋：武将掌握的技能，攻城战中消耗体力释放
class Skill {
  final SkillType type;
  final String name;
  final String desc;
  final int cost; // 消耗体力

  const Skill({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
  });
}

/// 武器：买来给武将装备，永久提升六维
class Weapon {
  final String name;
  final int price;
  final int force;   // +武力
  final int intel;   // +智力
  final int water;   // +水战
  final int land;    // +陆战
  final int forest;  // +林战
  final int stamina; // +体力
  final bool divine; // 是否神兵（隐藏，刷新出现）

  const Weapon({
    required this.name,
    required this.price,
    this.force = 0,
    this.intel = 0,
    this.water = 0,
    this.land = 0,
    this.forest = 0,
    this.stamina = 0,
    this.divine = false,
  });

  /// 加成描述（用于展示）
  String get bonusText {
    final parts = <String>[];
    if (force > 0) parts.add('武力+$force');
    if (intel > 0) parts.add('智力+$intel');
    if (water > 0) parts.add('水战+$water');
    if (land > 0) parts.add('陆战+$land');
    if (forest > 0) parts.add('林战+$forest');
    if (stamina > 0) parts.add('体力+$stamina');
    return parts.isEmpty ? '无加成' : parts.join('、');
  }
}

/// 武将：有武力/智力/水战/陆战/林战/体力 六维属性 + 兵种 + 计谋
class General {
  final String name;
  int force;    // 武力（武器可加成，可变）
  int intel;    // 智力
  int water;    // 水战
  int land;     // 陆战
  int forest;   // 林战
  int stamina;  // 体力（释放计谋消耗，可变）
  int maxStamina; // 体力上限（用于医馆/阵亡判定）
  final TroopType troop; // 所带兵种
  int troops;         // 当前兵力（可增减）
  List<Skill> skills; // 掌握的计谋
  final Faction faction; // 相性（阵营），影响招募价格
  final String ultimate; // 专属必杀名（单挑必杀技）
  Weapon? weapon;     // 装备的武器（可空）

  General({
    required this.name,
    required this.force,
    required this.intel,
    required this.water,
    required this.land,
    required this.forest,
    required this.stamina,
    this.troop = TroopType.infantry,
    this.troops = 1000,
    this.skills = const [],
    this.faction = Faction.neutral,
    this.ultimate = '必杀一击',
    this.weapon,
  }) : maxStamina = stamina;

  /// 综合战斗力（单挑用，武力为主）
  int get power => force;

  /// 按地形返回地形适应力（0~100）
  int terrainApt(String terrain) {
    switch (terrain) {
      case '水': return water;
      case '林': return forest;
      default: return land;
    }
  }

  /// 装备武器：永久提升六维
  void equipWeapon(Weapon w) {
    if (weapon != null) {
      // 先卸下旧武器（退回加成）
      force -= weapon!.force;
      intel -= weapon!.intel;
      water -= weapon!.water;
      land -= weapon!.land;
      forest -= weapon!.forest;
      stamina -= weapon!.stamina;
    }
    weapon = w;
    force += w.force;
    intel += w.intel;
    water += w.water;
    land += w.land;
    forest += w.forest;
    stamina += w.stamina;
    maxStamina += w.stamina;
  }
}

/// 城池：占据后提供税收，敌人经过缴过路费
class City {
  final String name;
  final String terrain; // 陆/水/林
  final int population; // 人口（影响税收规模）
  final int baseTax;    // 基础税收
  final int baseToll;   // 基础过路费
  final int defense;    // 守军强度（无主城的守城兵力）
  final int wall;       // 城墙耐久度（HP）

  const City({
    required this.name,
    required this.terrain,
    required this.population,
    required this.baseTax,
    required this.baseToll,
    this.defense = 500,
    this.wall = 1000,
  });
}

/// 地图格子类型
enum TileType { start, city, event, facility, empty }

/// 地图格子
class Tile {
  final TileType type;
  final String? cityName; // type==city 时的城池名
  final String label;     // 显示标签（事件名/设施名）

  const Tile({
    required this.type,
    this.cityName,
    this.label = '',
  });
}

/// 主公：玩家或 AI 对手
class Lord {
  final String name;
  final bool isPlayer;
  int money;         // 银两（随身现金）
  int deposit;       // 钱庄存款
  int position;      // 当前位置（格子索引）
  List<General> generals; // 随行武将
  final Set<String> ownedCities; // 占据的城池名
  List<Kit> kits;    // 随身锦囊（计谋卡）
  int shieldTurns;   // 铜墙铁壁剩余回合数（免过路费/机关）

  Lord({
    required this.name,
    required this.isPlayer,
    required this.money,
    required this.position,
    required this.generals,
    Set<String>? ownedCities,
    this.deposit = 0,
    List<Kit>? kits,
    this.shieldTurns = 0,
  })  : ownedCities = ownedCities ?? {},
        kits = kits ?? [];

  int get totalForce => generals.fold(0, (s, g) => s + g.force);
  int get totalIntel => generals.fold(0, (s, g) => s + g.intel);
}

/// 游戏状态
class GameState {
  final List<Lord> lords;
  final List<Tile> tiles;
  final Map<String, String> cityOwner; // 城池名 -> 主公名
  int currentLordIndex;   // 当前行动的主公索引
  int day;                // 当前天数
  int round;              // 当前轮数
  bool isOver;
  String? winner;

  // —— 武将唯一性相关 ——
  final Set<String> wildGenerals;    // 在野武将名（未出仕，可在聚贤庄招募）
  final Map<String, String> cityGuard; // 城池名 -> 驻守守将名
  final Set<String> deadGenerals;    // 阵亡武将名（医馆可复活）

  // —— 机关房 ——
  final Map<int, Trap> traps;        // 格子索引 -> 机关（敌人踩中触发）

  // —— 工匠屋建筑 ——
  // 城池名 -> 建筑列表（同城可叠加多建筑）
  final Map<String, List<Building>> cityBuildings;
  // 城池名 -> 受地震影响剩余轮数（税收减半）
  final Map<String, int> earthquakeTurns;
  // 城池名 -> 受瘟疫影响剩余轮数（守军减半）
  final Map<String, int> plagueTurns;

  GameState({
    required this.lords,
    required this.tiles,
    required this.cityOwner,
    required this.currentLordIndex,
    required this.day,
    required this.round,
    this.isOver = false,
    this.winner,
    Set<String>? wildGenerals,
    Map<String, String>? cityGuard,
    Set<String>? deadGenerals,
    Map<int, Trap>? traps,
    Map<String, List<Building>>? cityBuildings,
    Map<String, int>? earthquakeTurns,
    Map<String, int>? plagueTurns,
  })  : wildGenerals = wildGenerals ?? {},
        cityGuard = cityGuard ?? {},
        deadGenerals = deadGenerals ?? {},
        traps = traps ?? {},
        cityBuildings = cityBuildings ?? {},
        earthquakeTurns = earthquakeTurns ?? {},
        plagueTurns = plagueTurns ?? {};

  Lord get currentLord => lords[currentLordIndex];
}
