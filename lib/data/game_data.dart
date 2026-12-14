/// 富甲天下4 复刻 —— 静态游戏内容数据
/// 三国武将、城池、主公、地图布局

import '../models/game.dart';

/// 三国武将池（属性参考原版：武力/智力/水战/陆战/林战/体力 + 兵种 + 计谋 + 相性 + 专属必杀）
final List<General> kGenerals = [
  General(name: '关羽', force: 97, intel: 78, water: 76, land: 82, forest: 78, stamina: 96, troop: TroopType.cavalry, faction: Faction.shu, ultimate: '飞龙在天', skills: [Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30), Skill(type: SkillType.rally, name: '鼓舞', desc: skillDesc(SkillType.rally), cost: 20)]),
  General(name: '张飞', force: 96, intel: 35, water: 50, land: 84, forest: 80, stamina: 94, troop: TroopType.infantry, faction: Faction.shu, ultimate: '燕人吼叫', skills: [Skill(type: SkillType.rally, name: '鼓舞', desc: skillDesc(SkillType.rally), cost: 20)]),
  General(name: '赵云', force: 95, intel: 84, water: 78, land: 90, forest: 86, stamina: 95, troop: TroopType.cavalry, faction: Faction.shu, ultimate: '七进七出', skills: [Skill(type: SkillType.volley, name: '齐射', desc: skillDesc(SkillType.volley), cost: 25), Skill(type: SkillType.heal, name: '治疗', desc: skillDesc(SkillType.heal), cost: 25)]),
  General(name: '马超', force: 94, intel: 50, water: 55, land: 92, forest: 88, stamina: 93, troop: TroopType.cavalry, faction: Faction.shu, ultimate: '西凉铁骑', skills: [Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30)]),
  General(name: '黄忠', force: 91, intel: 62, water: 60, land: 88, forest: 90, stamina: 88, troop: TroopType.archer, faction: Faction.shu, ultimate: '百步穿杨', skills: [Skill(type: SkillType.volley, name: '齐射', desc: skillDesc(SkillType.volley), cost: 25), Skill(type: SkillType.ambush, name: '埋伏', desc: skillDesc(SkillType.ambush), cost: 30)]),
  General(name: '典韦', force: 94, intel: 30, water: 40, land: 85, forest: 75, stamina: 92, troop: TroopType.infantry, faction: Faction.wei, ultimate: '古之恶来', skills: [Skill(type: SkillType.rally, name: '鼓舞', desc: skillDesc(SkillType.rally), cost: 20)]),
  General(name: '许褚', force: 92, intel: 30, water: 42, land: 84, forest: 72, stamina: 94, troop: TroopType.infantry, faction: Faction.wei, ultimate: '虎痴之力', skills: [Skill(type: SkillType.rock, name: '落石', desc: skillDesc(SkillType.rock), cost: 30)]),
  General(name: '吕布', force: 100, intel: 25, water: 48, land: 88, forest: 82, stamina: 95, troop: TroopType.cavalry, faction: Faction.neutral, ultimate: '辕门射戟', skills: [Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30)]),
  General(name: '周瑜', force: 72, intel: 96, water: 96, land: 68, forest: 70, stamina: 80, troop: TroopType.navy, faction: Faction.wu, ultimate: '火烧赤壁', skills: [Skill(type: SkillType.water, name: '水计', desc: skillDesc(SkillType.water), cost: 35), Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30)]),
  General(name: '陆逊', force: 68, intel: 94, water: 88, land: 82, forest: 78, stamina: 78, troop: TroopType.navy, faction: Faction.wu, ultimate: '火烧连营', skills: [Skill(type: SkillType.water, name: '水计', desc: skillDesc(SkillType.water), cost: 35)]),
  General(name: '诸葛亮', force: 60, intel: 100, water: 82, land: 80, forest: 84, stamina: 76, troop: TroopType.archer, faction: Faction.shu, ultimate: '神机妙算', skills: [Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30), Skill(type: SkillType.rock, name: '落石', desc: skillDesc(SkillType.rock), cost: 30)]),
  General(name: '司马懿', force: 62, intel: 97, water: 74, land: 84, forest: 80, stamina: 82, troop: TroopType.infantry, faction: Faction.wei, ultimate: '冢虎之谋', skills: [Skill(type: SkillType.ambush, name: '埋伏', desc: skillDesc(SkillType.ambush), cost: 30), Skill(type: SkillType.rock, name: '落石', desc: skillDesc(SkillType.rock), cost: 30)]),
  General(name: '孙策', force: 93, intel: 70, water: 90, land: 86, forest: 80, stamina: 90, troop: TroopType.cavalry, faction: Faction.wu, ultimate: '小霸王', skills: [Skill(type: SkillType.rally, name: '鼓舞', desc: skillDesc(SkillType.rally), cost: 20)]),
  General(name: '太史慈', force: 90, intel: 62, water: 82, land: 86, forest: 78, stamina: 88, troop: TroopType.archer, faction: Faction.wu, ultimate: '北海突围', skills: [Skill(type: SkillType.volley, name: '齐射', desc: skillDesc(SkillType.volley), cost: 25)]),
  General(name: '甘宁', force: 89, intel: 58, water: 95, land: 80, forest: 74, stamina: 86, troop: TroopType.navy, faction: Faction.wu, ultimate: '百骑劫营', skills: [Skill(type: SkillType.water, name: '水计', desc: skillDesc(SkillType.water), cost: 35)]),
  General(name: '张辽', force: 91, intel: 72, water: 64, land: 90, forest: 82, stamina: 90, troop: TroopType.cavalry, faction: Faction.wei, ultimate: '威震逍遥津', skills: [Skill(type: SkillType.ambush, name: '埋伏', desc: skillDesc(SkillType.ambush), cost: 30)]),
  General(name: '徐晃', force: 88, intel: 66, water: 60, land: 88, forest: 80, stamina: 86, troop: TroopType.infantry, faction: Faction.wei, ultimate: '周亚夫之风', skills: [Skill(type: SkillType.rock, name: '落石', desc: skillDesc(SkillType.rock), cost: 30)]),
  General(name: '夏侯惇', force: 89, intel: 55, water: 50, land: 86, forest: 76, stamina: 88, troop: TroopType.cavalry, faction: Faction.wei, ultimate: '独眼苍狼', skills: [Skill(type: SkillType.rally, name: '鼓舞', desc: skillDesc(SkillType.rally), cost: 20)]),
  General(name: '姜维', force: 86, intel: 90, water: 70, land: 84, forest: 78, stamina: 84, troop: TroopType.archer, faction: Faction.shu, ultimate: '天水麒麟', skills: [Skill(type: SkillType.fire, name: '火计', desc: skillDesc(SkillType.fire), cost: 30)]),
  General(name: '魏延', force: 88, intel: 62, water: 58, land: 86, forest: 82, stamina: 86, troop: TroopType.infantry, faction: Faction.shu, ultimate: '子午奇谋', skills: [Skill(type: SkillType.ambush, name: '埋伏', desc: skillDesc(SkillType.ambush), cost: 30)]),
];

/// 城池（名称+地形+人口+税收+过路费+守军强度，参考原版三国地图）
/// 守军按城池难度分级：越靠后（越富）的城守军越强，早期只能打小城
const List<City> kCities = [
  City(name: '洛阳', terrain: '陆', population: 100000, baseTax: 2200, baseToll: 1800, defense: 2400, wall: 2400),
  City(name: '长安', terrain: '陆', population: 90000, baseTax: 2000, baseToll: 1600, defense: 2200, wall: 2200),
  City(name: '许昌', terrain: '陆', population: 85000, baseTax: 1900, baseToll: 1500, defense: 2000, wall: 2000),
  City(name: '邺城', terrain: '陆', population: 80000, baseTax: 1800, baseToll: 1400, defense: 1800, wall: 1800),
  City(name: '成都', terrain: '陆', population: 75000, baseTax: 1700, baseToll: 1300, defense: 1600, wall: 1600),
  City(name: '建业', terrain: '水', population: 70000, baseTax: 1600, baseToll: 1200, defense: 1500, wall: 1500),
  City(name: '襄阳', terrain: '陆', population: 68000, baseTax: 1500, baseToll: 1100, defense: 1400, wall: 1400),
  City(name: '江陵', terrain: '水', population: 62000, baseTax: 1400, baseToll: 1000, defense: 1300, wall: 1300),
  City(name: '汉中', terrain: '林', population: 55000, baseTax: 1300, baseToll: 900, defense: 1200, wall: 1200),
  City(name: '天水', terrain: '陆', population: 48000, baseTax: 1200, baseToll: 800, defense: 1000, wall: 1000),
  City(name: '柴桑', terrain: '水', population: 45000, baseTax: 1100, baseToll: 800, defense: 900, wall: 900),
  City(name: '下邳', terrain: '陆', population: 50000, baseTax: 1200, baseToll: 850, defense: 900, wall: 900),
  City(name: '北海', terrain: '陆', population: 42000, baseTax: 1000, baseToll: 700, defense: 800, wall: 800),
  City(name: '长沙', terrain: '林', population: 46000, baseTax: 1100, baseToll: 750, defense: 800, wall: 800),
  City(name: '零陵', terrain: '林', population: 38000, baseTax: 900, baseToll: 600, defense: 600, wall: 600),
  City(name: '武陵', terrain: '林', population: 35000, baseTax: 850, baseToll: 550, defense: 500, wall: 500),
];

/// 主公初始配置
List<Lord> buildInitialLords() {
  return [
    Lord(
      name: '刘备',
      isPlayer: true,
      money: 30000,
      position: 0,
      generals: [
        kGenerals[0],  // 关羽
        kGenerals[1],  // 张飞
        kGenerals[2],  // 赵云
        kGenerals[10], // 诸葛亮
        kGenerals[4],  // 黄忠
      ],
    ),
    Lord(
      name: '曹操',
      isPlayer: false,
      money: 30000,
      position: 0,
      generals: [
        kGenerals[5],  // 典韦
        kGenerals[6],  // 许褚
        kGenerals[11], // 司马懿
        kGenerals[17], // 夏侯惇
        kGenerals[15], // 张辽
      ],
    ),
    Lord(
      name: '孙权',
      isPlayer: false,
      money: 30000,
      position: 0,
      generals: [
        kGenerals[9],  // 陆逊
        kGenerals[13], // 太史慈
        kGenerals[14], // 甘宁
        kGenerals[12], // 孙策
        kGenerals[8],  // 周瑜
      ],
    ),
  ];
}

/// 开局在野武将（未出仕，可在聚贤庄招募）
/// 排除三位主公初始携带的武将
Set<String> buildInitialWildGenerals() {
  final taken = <String>{
    '关羽', '张飞', '赵云', '诸葛亮', '黄忠',
    '典韦', '许褚', '司马懿', '夏侯惇', '张辽',
    '陆逊', '太史慈', '甘宁', '孙策', '周瑜',
  };
  return kGenerals.map((g) => g.name).where((n) => !taken.contains(n)).toSet();
}

/// 构建环形地图：起点 + 城池/事件/设施交替
List<Tile> buildMap() {
  final tiles = <Tile>[];
  tiles.add(const Tile(type: TileType.start, label: '起点'));
  for (var i = 0; i < kCities.length; i++) {
    final city = kCities[i];
    tiles.add(Tile(type: TileType.city, cityName: city.name, label: city.name));
    // 城池之间穿插：设施（聚贤庄/商店）或事件
    tiles.add(_facilityOrEvent(i));
  }
  return tiles;
}

/// 根据城池序号决定两城之间放什么：设施（聚贤庄/商店）还是事件
Tile _facilityOrEvent(int i) {
  // 商店街设施名（A 批 6 种 + C 批锦囊铺/机关房 + D 批工匠屋 = 9 种商店）
  const shops = ['武器铺', '武馆', '私塾', '募兵处', '医馆', '钱庄', '锦囊铺', '机关房', '工匠屋'];
  // 聚贤庄放在固定位置
  if (i == 3 || i == 8 || i == 13) {
    return const Tile(type: TileType.facility, label: '聚贤庄');
  }
  // 商店：9 种商店各放置一次（避开聚贤庄的 3 个位置）
  // i 顺序映射：0武器铺 1武馆 2私塾 4募兵处 5医馆 6钱庄 7锦囊铺 9机关房 10工匠屋
  if (i == 0 || i == 1 || i == 2 || i == 4 || i == 5 || i == 6 || i == 7 || i == 9 || i == 10) {
    final idx = _shopIndex(i);
    return Tile(type: TileType.facility, label: shops[idx]);
  }
  // 其余放事件
  return const Tile(type: TileType.event, label: '事件');
}

/// 把城池序号映射到 9 商店的索引
int _shopIndex(int i) {
  switch (i) {
    case 0: return 0; // 武器铺
    case 1: return 1; // 武馆
    case 2: return 2; // 私塾
    case 4: return 3; // 募兵处
    case 5: return 4; // 医馆
    case 6: return 5; // 钱庄
    case 7: return 6; // 锦囊铺
    case 9: return 7; // 机关房
    case 10: return 8; // 工匠屋
    default: return 0;
  }
}

/// 按名称查找城池
City? cityByName(String name) {
  for (final c in kCities) {
    if (c.name == name) return c;
  }
  return null;
}

/// 按名称查找武将
General? generalByName(String name) {
  for (final g in kGenerals) {
    if (g.name == name) return g;
  }
  return null;
}

/// ============ 武器铺（36 普通武器 + 6 神兵） ============

/// 36 件普通武器：按价格 6 档，每档 6 件，分别侧重不同六维加成
/// 价格档位（原版参考）：600 / 1440 / 2520 / 3840 / 5400 / 7200
const List<Weapon> kWeapons = [
  // 第一档 600 两（入门）
  Weapon(name: '青铜剑', price: 600, force: 3),
  Weapon(name: '铁枪', price: 600, force: 2, land: 1),
  Weapon(name: '竹简', price: 600, intel: 3),
  Weapon(name: '短弓', price: 600, forest: 3),
  Weapon(name: '皮甲', price: 600, stamina: 4),
  Weapon(name: '木浆', price: 600, water: 3),

  // 第二档 1440 两
  Weapon(name: '环首刀', price: 1440, force: 5, land: 1),
  Weapon(name: '长矛', price: 1440, force: 4, land: 2),
  Weapon(name: '帛书', price: 1440, intel: 5),
  Weapon(name: '角弓', price: 1440, forest: 5),
  Weapon(name: '藤甲', price: 1440, stamina: 6),
  Weapon(name: '艨艟', price: 1440, water: 5),

  // 第三档 2520 两
  Weapon(name: '百炼钢刀', price: 2520, force: 8, land: 1),
  Weapon(name: '钩镰枪', price: 2520, force: 7, land: 2),
  Weapon(name: '兵书', price: 2520, intel: 8),
  Weapon(name: '强弓', price: 2520, forest: 8),
  Weapon(name: '锁子甲', price: 2520, stamina: 9),
  Weapon(name: '走舸', price: 2520, water: 8),

  // 第四档 3840 两
  Weapon(name: '青龙刀', price: 3840, force: 11, land: 2),
  Weapon(name: '丈八蛇矛', price: 3840, force: 10, land: 3),
  Weapon(name: '孙子兵法', price: 3840, intel: 11),
  Weapon(name: '落日弓', price: 3840, forest: 11),
  Weapon(name: '明光铠', price: 3840, stamina: 12),
  Weapon(name: '楼船', price: 3840, water: 11),

  // 第五档 5400 两
  Weapon(name: '青釭剑', price: 5400, force: 14, land: 2),
  Weapon(name: '方天画戟', price: 5400, force: 13, land: 3),
  Weapon(name: '六韬', price: 5400, intel: 14),
  Weapon(name: '神臂弓', price: 5400, forest: 14),
  Weapon(name: '鱼鳞铠', price: 5400, stamina: 15),
  Weapon(name: '斗舰', price: 5400, water: 14),

  // 第六档 7200 两
  Weapon(name: '倚天剑', price: 7200, force: 17, land: 3),
  Weapon(name: '龙胆亮银枪', price: 7200, force: 16, land: 4),
  Weapon(name: '太平要术', price: 7200, intel: 17),
  Weapon(name: '射日神弓', price: 7200, forest: 17),
  Weapon(name: '玄铁重甲', price: 7200, stamina: 18),
  Weapon(name: '五牙战船', price: 7200, water: 17),
];

/// 6 件神兵：价格 10 两但隐藏（多次进出武器铺刷新出现）
const List<Weapon> kDivineWeapons = [
  Weapon(name: '金箍棒', price: 10, force: 30, divine: true),
  Weapon(name: '楼兰刀', price: 10, force: 22, land: 10, divine: true),
  Weapon(name: '芭蕉扇', price: 10, intel: 20, water: 8, divine: true),
  Weapon(name: '干将剑', price: 10, force: 25, intel: 5, divine: true),
  Weapon(name: '后羿弓', price: 10, forest: 28, divine: true),
  Weapon(name: '夸父斧', price: 10, force: 26, stamina: 8, divine: true),
];

/// ============ 锦囊铺（计谋卡） ============

/// 6 种锦囊：一次性计谋道具
const List<Kit> kKits = [
  Kit(type: KitType.steal, name: '顺手牵羊', desc: '窃取目标主公 2000 两现金', price: 1500),
  Kit(type: KitType.control, name: '移花接木', desc: '指定一名敌方武将倒戈加入己方', price: 4000),
  Kit(type: KitType.earthquake, name: '地震', desc: '指定一座敌方城池税收减半 3 轮', price: 2500),
  Kit(type: KitType.plague, name: '瘟疫', desc: '指定敌方城池守军减半', price: 3000),
  Kit(type: KitType.teleport, name: '缩地成寸', desc: '立即前进 6 步', price: 1000),
  Kit(type: KitType.shield, name: '铜墙铁壁', desc: '本回合免缴过路费与机关伤害', price: 1200),
];

/// ============ 机关房（陷阱） ============

/// 4 种机关
const List<Trap> kTrapTypes = [
  Trap(type: TrapType.pitfall, name: '陷坑', desc: '损失 1000 两', cost: 1000, damage: 1000, owner: ''),
  Trap(type: TrapType.fireTrap, name: '火雷', desc: '损失 1500 两', cost: 1500, damage: 1500, owner: ''),
  Trap(type: TrapType.arrowTrap, name: '弩阵', desc: '损失 2000 两', cost: 2000, damage: 2000, owner: ''),
  Trap(type: TrapType.explosive, name: '滚石', desc: '损失 3000 两', cost: 3000, damage: 3000, owner: ''),
];

/// ============ 工匠屋（47 种建筑） ============
/// 建筑影响范围：radius=0 仅本城，radius=1 含邻接城
/// 同城多建筑效果叠加
const List<Building> kBuildings = [
  // —— 农业类（税收） ——
  Building(name: '农田', cost: 800, desc: '开垦农田，增加粮食', taxBonus: 150),
  Building(name: '桑田', cost: 1000, desc: '种桑养蚕，增加税收', taxBonus: 200),
  Building(name: '水车', cost: 1500, desc: '灌溉农田，税收提升', taxBonus: 300),
  Building(name: '粮仓', cost: 2000, desc: '囤积粮食，税收稳定增长', taxBonus: 400),
  Building(name: '梯田', cost: 2500, desc: '开山造田', taxBonus: 500),
  Building(name: '果园', cost: 1800, desc: '种植果树', taxBonus: 350),

  // —— 商业类（税收/过路费） ——
  Building(name: '集市', cost: 1200, desc: '开放集市贸易', taxBonus: 200, tollBonus: 100),
  Building(name: '商铺', cost: 1800, desc: '建造商铺', taxBonus: 300, tollBonus: 150),
  Building(name: '酒楼', cost: 2200, desc: '开设酒楼', taxBonus: 400, tollBonus: 200),
  Building(name: '钱号', cost: 3000, desc: '设立钱号', taxBonus: 500, tollBonus: 300),
  Building(name: '镖局', cost: 2800, desc: '开设镖局，过路费大增', tollBonus: 600),
  Building(name: '驿站', cost: 1600, desc: '设立驿站，商旅往来', taxBonus: 250, tollBonus: 200),

  // —— 军事类（守军/城墙） ——
  Building(name: '兵营', cost: 1500, desc: '建立兵营', defenseBonus: 300),
  Building(name: '校场', cost: 2200, desc: '练兵校场', defenseBonus: 500),
  Building(name: '箭塔', cost: 2000, desc: '建造箭塔', defenseBonus: 300, wallBonus: 300),
  Building(name: '城墙', cost: 3500, desc: '加固城墙', wallBonus: 800),
  Building(name: '瓮城', cost: 4200, desc: '修建瓮城，防守森严', wallBonus: 1000, defenseBonus: 300),
  Building(name: '烽火台', cost: 1800, desc: '烽火报警，守军加强', defenseBonus: 400),

  // —— 文化类（智力/税收） ——
  Building(name: '书院', cost: 2000, desc: '兴办书院', taxBonus: 300),
  Building(name: '太学', cost: 3500, desc: '设立太学，人才辈出', taxBonus: 600),
  Building(name: '祠堂', cost: 1200, desc: '修建祠堂，民心所向', taxBonus: 200),
  Building(name: '寺庙', cost: 2500, desc: '修建寺庙', taxBonus: 400),
  Building(name: '道观', cost: 2200, desc: '修建道观', taxBonus: 350),

  // —— 民生类（税收） ——
  Building(name: '医庐', cost: 1000, desc: '开设医庐', taxBonus: 180),
  Building(name: '义庄', cost: 800, desc: '设立义庄', taxBonus: 150),
  Building(name: '水井', cost: 600, desc: '挖凿水井', taxBonus: 100),
  Building(name: '磨坊', cost: 900, desc: '建造磨坊', taxBonus: 160),
  Building(name: '染坊', cost: 1300, desc: '开设染坊', taxBonus: 220),
  Building(name: '酒坊', cost: 1600, desc: '开设酒坊', taxBonus: 280),

  // —— 高级经济类 ——
  Building(name: '铸币坊', cost: 4000, desc: '铸造钱币，税收大增', taxBonus: 800),
  Building(name: '盐场', cost: 3800, desc: '经营盐场', taxBonus: 750),
  Building(name: '铁矿', cost: 3200, desc: '开采铁矿', taxBonus: 600),
  Building(name: '铜矿', cost: 3000, desc: '开采铜矿', taxBonus: 550),
  Building(name: '银矿', cost: 3600, desc: '开采银矿', taxBonus: 700),
  Building(name: '金矿', cost: 4500, desc: '开采金矿', taxBonus: 900),

  // —— 军事高级类 ——
  Building(name: '军械库', cost: 3000, desc: '储存军械', defenseBonus: 600),
  Building(name: '马场', cost: 3500, desc: '养马备战', defenseBonus: 700),
  Building(name: '水寨', cost: 3200, desc: '建造水寨', defenseBonus: 650),
  Building(name: '关隘', cost: 4000, desc: '扼守关隘', wallBonus: 900, defenseBonus: 400),

  // —— 范围建筑（radius=1 影响邻接城） ——
  Building(name: '运河', cost: 5000, desc: '开凿运河，惠及周边', taxBonus: 500, radius: 1),
  Building(name: '驰道', cost: 4500, desc: '修筑驰道，四方通达', taxBonus: 400, tollBonus: 200, radius: 1),
  Building(name: '学宫', cost: 5500, desc: '兴建学宫，教化四方', taxBonus: 600, radius: 1),
  Building(name: '武库', cost: 5200, desc: '广建武库，邻城受益', defenseBonus: 500, radius: 1),
  Building(name: '长城', cost: 6000, desc: '修筑长城，拱卫周边', wallBonus: 600, radius: 1),
  Building(name: '商道', cost: 4800, desc: '开辟商道，邻城繁荣', taxBonus: 450, tollBonus: 250, radius: 1),
  Building(name: '天坛', cost: 6500, desc: '设坛祭天，福泽四方', taxBonus: 800, radius: 1),
];

/// 城池邻接关系：用于建筑 radius=1 的影响范围
/// key 城池名 -> 相邻城池名列表
const Map<String, List<String>> kCityAdjacency = {
  '洛阳': ['长安', '许昌'],
  '长安': ['洛阳', '天水'],
  '许昌': ['洛阳', '邺城', '襄阳'],
  '邺城': ['许昌', '北海'],
  '成都': ['汉中', '长沙'],
  '建业': ['柴桑', '长沙'],
  '襄阳': ['许昌', '江陵'],
  '江陵': ['襄阳', '零陵'],
  '汉中': ['成都', '天水'],
  '天水': ['长安', '汉中'],
  '柴桑': ['建业', '长沙'],
  '下邳': ['北海', '许昌'],
  '北海': ['下邳', '邺城'],
  '长沙': ['建业', '成都', '柴桑'],
  '零陵': ['江陵', '武陵'],
  '武陵': ['零陵', '长沙'],
};
