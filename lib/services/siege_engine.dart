/// 富甲天下4 复刻 —— 攻城战引擎
/// 还原原版攻城战核心：城墙耐久、守城军、兵种相克、地形加成、掷骰伤害、武将单挑
library;

import 'dart:math';

import '../data/game_data.dart';
import '../models/game.dart';

/// 一场攻城战的实时状态
class SiegeBattle {
  final City city;               // 目标城池
  final General attacker;        // 进攻武将
  int wallHp;                    // 城墙剩余耐久
  int garrison;                  // 守城军剩余兵力
  int attackerTroops;            // 进攻方当前兵力
  final Random _rng;
  final List<String> log = [];   // 战斗日志

  SiegeBattle({
    required this.city,
    required this.attacker,
    Random? rng,
  })  : wallHp = city.wall,
        garrison = city.defense,
        attackerTroops = _initialTroops(city, attacker),
        _rng = rng ?? Random();

  /// 根据武将地形特长计算出战兵力：
  /// 地形适配度 >= 85（精通）兵力 +40%，>= 70（擅长）兵力 +15%
  /// 例如水战英雄（水战高）攻打水城时野战时带兵更多。
  static int _initialTroops(City city, General attacker) {
    final apt = attacker.terrainApt(city.terrain);
    final base = attacker.troops;
    if (apt >= 85) return (base * 1.4).round();
    if (apt >= 70) return (base * 1.15).round();
    return base;
  }

  bool get isOver =>
      (wallHp <= 0 && garrison <= 0) || attackerTroops <= 0;

  /// 守城方是否还有城墙（城墙未破前，守军受城墙保护，伤害减免）
  bool get wallIntact => wallHp > 0;

  /// 进攻方是否获胜（破城且灭守军）
  bool get attackerWon => wallHp <= 0 && garrison <= 0 && attackerTroops > 0;

  // —— 计谋相关状态 ——
  int rallyTurns = 0;   // 鼓舞剩余回合（攻击 +40%）
  int ambushTurns = 0;  // 埋伏剩余回合（守军反击减半）

  /// 释放计谋：返回描述；false 表示体力不足或不可用
  bool castSkill(Skill skill) {
    if (isOver) return false;
    if (attacker.stamina < skill.cost) return false;

    attacker.stamina -= skill.cost;
    final s = skill.type;
    switch (s) {
      case SkillType.fire:
        final dmg = 150 + _rng.nextInt(100);
        _damageGarrison(dmg);
        log.add('${attacker.name} 释放「${skill.name}」，火攻守军 -$dmg 人！');
        break;
      case SkillType.water:
        // 水城伤害翻倍
        final base = 100 + _rng.nextInt(80);
        final dmg = city.terrain == '水' ? base * 2 : base;
        _damageGarrison(dmg);
        log.add('${attacker.name} 释放「${skill.name}」，${city.terrain == '水' ? '水城威力翻倍，' : ''}淹没守军 -$dmg 人！');
        break;
      case SkillType.rock:
        final dmg = 200 + _rng.nextInt(100);
        wallHp -= dmg;
        if (wallHp < 0) wallHp = 0;
        log.add('${attacker.name} 释放「${skill.name}」，投石砸城，城墙 -$dmg（剩 $wallHp）！');
        break;
      case SkillType.volley:
        final dmg = 120 + _rng.nextInt(80);
        _damageGarrison(dmg);
        log.add('${attacker.name} 释放「${skill.name}」，弓弩齐射 -$dmg 人！');
        break;
      case SkillType.rally:
        rallyTurns = 3;
        log.add('${attacker.name} 释放「${skill.name}」，士气大振，攻击提升 3 回合！');
        break;
      case SkillType.heal:
        final heal = 150 + _rng.nextInt(100);
        attackerTroops += heal;
        log.add('${attacker.name} 释放「${skill.name}」，救治伤兵 +$heal（剩 $attackerTroops）！');
        break;
      case SkillType.ambush:
        ambushTurns = 2;
        log.add('${attacker.name} 释放「${skill.name}」，设下埋伏，守军反击减半 2 回合！');
        break;
    }
    _defend();
    return true;
  }

  /// 对守军造成伤害（城墙破后才能打守军）
  void _damageGarrison(int dmg) {
    if (wallIntact) {
      // 城墙未破时，伤害打在城墙上
      wallHp -= dmg;
      if (wallHp < 0) wallHp = 0;
      log.add('城墙承受了 $dmg 伤害（剩 $wallHp）');
      if (wallHp <= 0) log.add('城墙攻破！');
    } else {
      garrison -= dmg;
      if (garrison < 0) garrison = 0;
    }
  }

  /// 进攻方单次攻击：掷骰 + 武力 + 地形 + 兵种相克，对城墙/守军造成伤害
  /// 返回本回合描述
  String attack() {
    if (isOver) return '战斗已结束';

    final dice = 1 + _rng.nextInt(6);
    final aptitude = attacker.terrainApt(city.terrain);
    // 基础攻击 = 武力 * 掷骰系数 + 地形适应加成
    var dmg = (attacker.force * dice / 3).round() + (aptitude ~/ 4);

    // 鼓舞加成
    if (rallyTurns > 0) {
      dmg = (dmg * 1.4).round();
    }

    // 兵种相克：若守城地形对应兵种被克制，伤害 +30%
    final defenderTroop = _garrisonTroop(city.terrain);
    if (troopCounter[attacker.troop] == defenderTroop) {
      dmg = (dmg * 1.3).round();
      log.add('${attacker.name} 的${troopName(attacker.troop)}克制守城${troopName(defenderTroop)}，伤害 +30%！');
    }

    // 城墙未破：先打城墙
    if (wallIntact) {
      wallHp -= dmg;
      if (wallHp < 0) wallHp = 0;
      log.add('${attacker.name} 掷出 $dice 点，对城墙造成 $dmg 伤害（城墙剩 $wallHp）');
      if (wallHp <= 0) {
        log.add('城墙攻破！守军失去屏障，开始白刃战！');
      }
    } else {
      // 城墙已破：打守军
      garrison -= dmg;
      if (garrison < 0) garrison = 0;
      log.add('${attacker.name} 掷出 $dice 点，歼敌 $dmg 人（守军剩 $garrison）');
    }

    _defend();
    _tickBuffs();
    return log.last;
  }

  /// 守城方反击
  void _defend() {
    if (isOver) return;
    final dice = 1 + _rng.nextInt(6);
    // 守军反击：随剩余兵力递减，受城墙保护时更猛
    final base = (garrison * dice / 400).round() + 2;
    var dmg = wallIntact ? (base * 1.2).round() : base; // 城墙内守军有地形优势
    if (ambushTurns > 0) {
      dmg = (dmg / 2).round(); // 埋伏：守军反击减半
    }
    attackerTroops -= dmg;
    if (attackerTroops < 0) attackerTroops = 0;
    log.add('守军反击，${attacker.name} 兵力损失 $dmg（剩 $attackerTroops）');
  }

  /// buff 回合递减
  void _tickBuffs() {
    if (rallyTurns > 0) rallyTurns--;
    if (ambushTurns > 0) ambushTurns--;
  }

  /// 守城兵种（按城池地形推断）
  TroopType _garrisonTroop(String terrain) {
    switch (terrain) {
      case '水': return TroopType.navy;
      case '林': return TroopType.archer;
      default: return TroopType.infantry;
    }
  }

  /// 攻城战结果描述
  String result() {
    if (attackerWon) {
      return '${attacker.name} 攻破「${city.name}」，成功占领！';
    }
    if (attackerTroops <= 0) {
      return '${attacker.name} 兵败「${city.name}」，未能占领。';
    }
    return '';
  }

  /// 战斗结束后，把剩余兵力回写到武将身上（持久化兵力消耗）
  void commitTroops() {
    attacker.troops = attackerTroops;
    if (attacker.troops < 0) attacker.troops = 0;
  }
}

/// 根据城池难度估算守军强度（辅助显示用）
int garrisonByCity(City city) => city.defense;
