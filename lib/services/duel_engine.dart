/// 富甲天下4 复刻 —— 武将单挑引擎
/// 回合制招式对决：HP/SP、四招式、武力差修正、暴击/格挡、专属必杀
library;

import 'dart:math';

import '../models/game.dart';

/// 单挑招式
enum DuelMove { attack, ultimate, defend, charge }

/// 招式中文名
String duelMoveName(DuelMove m) {
  switch (m) {
    case DuelMove.attack: return '普攻';
    case DuelMove.ultimate: return '必杀技';
    case DuelMove.defend: return '防御';
    case DuelMove.charge: return '蓄气';
  }
}

/// 一场单挑的实时状态
class Duel {
  final General attacker; // 我方武将
  final General defender; // 敌方守将

  int attackerHp;
  int defenderHp;
  final int attackerMaxHp;
  final int defenderMaxHp;

  int attackerSp = 0;
  int defenderSp = 0;
  static const int maxSp = 100;

  bool defending = false;      // 我方本回合是否防御（减伤）
  bool nextAttackBoost = false; // 防御后下回合普攻加成
  bool defenderDefending = false;

  final Random _rng;
  final List<String> log = [];

  /// 战斗是否结束
  bool get isOver => attackerHp <= 0 || defenderHp <= 0;

  /// 我方是否获胜（敌方被击倒）
  bool get attackerWon => defenderHp <= 0 && attackerHp > 0;

  Duel({
    required this.attacker,
    required this.defender,
    Random? rng,
  })  : attackerMaxHp = attacker.stamina,
        defenderMaxHp = defender.stamina,
        attackerHp = attacker.stamina,
        defenderHp = defender.stamina,
        _rng = rng ?? Random();

  /// 我方执行招式
  void attackerMove(DuelMove move) {
    if (isOver) return;
    switch (move) {
      case DuelMove.attack:
        _dealDamage(from: attacker, to: 'defender', boosted: nextAttackBoost);
        nextAttackBoost = false;
        defending = false;
        break;
      case DuelMove.ultimate:
        if (attackerSp >= maxSp) {
          _ultimate(attacker);
          attackerSp = 0;
          defending = false;
          nextAttackBoost = false;
        }
        break;
      case DuelMove.defend:
        defending = true;
        nextAttackBoost = true;
        attackerSp += 15;
        _capSp();
        log.add('${attacker.name} 摆出防御姿态，减伤 50%，下回合普攻威力提升');
        break;
      case DuelMove.charge:
        defending = false;
        nextAttackBoost = false;
        attackerSp += 40;
        _capSp();
        log.add('${attacker.name} 蓄气，气力 +40（当前 $attackerSp）');
        break;
    }
    if (!isOver) _defenderTurn();
  }

  /// 我方普攻/必杀的伤害结算
  void _dealDamage({required General from, required String to, bool boosted = false}) {
    final force = from.force;
    final target = to == 'defender' ? defender : attacker;
    final forceDiff = to == 'defender' ? from.force - defender.force : from.force - attacker.force;

    var base = (force * 0.45).round();
    // 武力差修正
    base += (forceDiff * 0.3).round();
    if (base < 3) base = 3;

    // 骰子浮动 ±20%
    final variance = 0.8 + _rng.nextDouble() * 0.4;
    var dmg = (base * variance).round();

    // 防御后下回合普攻加成 +30%
    if (boosted) {
      dmg = (dmg * 1.3).round();
      log.add('${from.name} 蓄势而发，普攻威力提升！');
    }

    // 防御/格挡
    final targetDefending = to == 'defender' ? defenderDefending : defending;
    if (targetDefending) {
      dmg = (dmg * 0.5).round();
    } else if (_rng.nextInt(100) < 15) {
      dmg = (dmg * 0.5).round();
      log.add('${target.name} 格挡了这次攻击！');
    }

    // 暴击 10%
    final crit = _rng.nextInt(100) < 10;
    if (crit) dmg *= 2;

    if (to == 'defender') {
      defenderHp -= dmg;
      if (defenderHp < 0) defenderHp = 0;
      final critText = crit ? '【暴击】' : '';
      log.add('${from.name} 普攻$critText，造成 $dmg 伤害（${defender.name} 剩 $defenderHp HP）');
    } else {
      attackerHp -= dmg;
      if (attackerHp < 0) attackerHp = 0;
      final critText = crit ? '【暴击】' : '';
      log.add('${from.name} 普攻$critText，造成 $dmg 伤害（${attacker.name} 剩 $attackerHp HP）');
    }

    // 攒气
    _gainSp(from);
  }

  /// 我方释放必杀
  void _ultimate(General from) {
    final force = from.force;
    var dmg = (force * 0.9).round();
    // 武力差修正
    dmg += ((from.force - defender.force) * 0.4).round();
    if (dmg < 10) dmg = 10;
    // 20% 暴击
    final crit = _rng.nextInt(100) < 20;
    if (crit) dmg *= 2;

    if (defenderDefending) {
      dmg = (dmg * 0.5).round();
      log.add('${defender.name} 防御抵消了部分伤害！');
    }

    defenderHp -= dmg;
    if (defenderHp < 0) defenderHp = 0;
    final critText = crit ? '【暴击】' : '';
    log.add('${from.name} 释放必杀技「${from.ultimate}」$critText，造成 $dmg 伤害（${defender.name} 剩 $defenderHp HP）');
  }

  /// 我方攒气（普攻命中后）
  void _gainSp(General from) {
    if (from.name == attacker.name) {
      attackerSp += 20;
    } else {
      defenderSp += 20;
    }
    _capSp();
  }

  void _capSp() {
    if (attackerSp > maxSp) attackerSp = maxSp;
    if (defenderSp > maxSp) defenderSp = maxSp;
  }

  /// 敌方（守将）回合：AI 决策
  void _defenderTurn() {
    defenderDefending = false;

    // 敌方 SP 满 100，80% 概率放必杀
    if (defenderSp >= maxSp && _rng.nextInt(100) < 80) {
      defenderSp = 0;
      _defenderUltimate();
      return;
    }

    // 简单 AI：血量低则防御，否则普攻/蓄气
    final r = _rng.nextInt(100);
    if (defenderHp < defenderMaxHp * 0.3 && r < 40) {
      defenderDefending = true;
      defenderSp += 15;
      _capSp();
      log.add('${defender.name} 摆出防御姿态');
      return;
    }

    if (defenderSp < 50 && r < 30) {
      defenderSp += 40;
      _capSp();
      log.add('${defender.name} 蓄气，气力 +40（当前 $defenderSp）');
      return;
    }

    // 普攻
    _dealDamage(from: defender, to: 'attacker');
  }

  /// 敌方必杀
  void _defenderUltimate() {
    final force = defender.force;
    var dmg = (force * 0.9).round();
    dmg += ((defender.force - attacker.force) * 0.4).round();
    if (dmg < 10) dmg = 10;
    final crit = _rng.nextInt(100) < 20;
    if (crit) dmg *= 2;

    if (defending) {
      dmg = (dmg * 0.5).round();
      log.add('${attacker.name} 防御抵消了部分伤害！');
    }

    attackerHp -= dmg;
    if (attackerHp < 0) attackerHp = 0;
    final critText = crit ? '【暴击】' : '';
    log.add('${defender.name} 释放必杀技「${defender.ultimate}」$critText，造成 $dmg 伤害（${attacker.name} 剩 $attackerHp HP）');
  }

  /// 我方 SP 是否满（用于 UI 弹必杀提示）
  bool get attackerSpFull => attackerSp >= maxSp;

  /// 结果描述
  String result() {
    if (attackerWon) {
      return '${attacker.name} 单挑击败 ${defender.name}！';
    }
    if (attackerHp <= 0) {
      return '${attacker.name} 单挑不敌 ${defender.name}，败下阵来。';
    }
    return '';
  }

  /// 战斗结束后，把 HP 回写到武将体力（体力归零即阵亡）
  void commitStamina() {
    attacker.stamina = attackerHp;
    defender.stamina = defenderHp;
    if (attacker.stamina < 0) attacker.stamina = 0;
    if (defender.stamina < 0) defender.stamina = 0;
  }
}
