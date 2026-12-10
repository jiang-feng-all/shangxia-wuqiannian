import 'dart:math';

import '../models/boss_config.dart';

/// 一次战斗行动的结果。
class BattleStep {
  final int round;
  final String action;
  final int damage;
  final int bossHp;
  final int heroHp;
  final String log;
  final bool countered; // V3：本次伤害是否触发兵种克制
  final String bossUnit; // V3：本回合 Boss 兵种（轮换时逐回合变化）

  const BattleStep({
    required this.round,
    required this.action,
    required this.damage,
    required this.bossHp,
    required this.heroHp,
    required this.log,
    this.countered = false,
    this.bossUnit = '',
  });
}

/// 战斗最终结果。
class BattleOutcome {
  final List<BattleStep> steps;
  final int dealt;
  final int bossHp;
  final int heroHp;
  final double ratio;
  final BossReward? reward;

  const BattleOutcome({
    required this.steps,
    required this.dealt,
    required this.bossHp,
    required this.heroHp,
    required this.ratio,
    required this.reward,
  });
}

/// 回合制战斗引擎：普攻 / 英雄技能 / 防御，Boss 每 3 回合重击、半血狂暴。
/// 与 scripts/simulate_boss.py 的公式保持一致，保证数值平衡结论不变。
class BattleEngine {
  final BossConfig config;
  final Random _random = Random();

  /// [fixedRoll] 用于校验时固定随机浮动为 1.0，与 simulate_boss.py 对齐。
  final double? fixedRoll;

  BattleEngine(this.config, {this.fixedRoll});

  BattleOutcome fight({
    required int mainAttr,
    required int heroHp,
    required List<BattleStep> history,
    String heroUnitType = '',
  }) {
    // 克制在每回合内判定：Boss 兵种可逐回合轮换，克制方伤害 ×(1+bonus)，被克方不减伤。
    var bossHp = config.maxHp;
    var hp = heroHp;
    var dealt = 0;
    var cooldown = 0;
    final steps = <BattleStep>[...history];

    final normal = config.normalMove();
    final skill = config.skillMove();
    final guard = config.guardMove();

    for (var round = 1; round <= config.maxRounds; round++) {
      var action = '普攻';
      var damage = 0;
      var reducing = 1.0;
      final bossUnitThisRound =
          config.unitCounter.defenderForRound(round, config.unitType);
      final counterFactor = config.unitCounter
          .bonusFactorForRound(heroUnitType, round, config.unitType);
      final countered = counterFactor > 1.0;
      final counterTag = countered ? '（兵种克制 +20%）' : '';

      if (hp < heroHp * 0.3 && guard != null) {
        action = '防御';
        hp = min(heroHp, (hp * (1 + guard.selfHealRatio)).round());
        reducing = 1 - guard.damageReduction;
      } else if (cooldown <= 0 && skill != null) {
        action = '英雄技能';
        damage = max(1, _calcDamage(mainAttr, skill.multiplier, counterFactor));
        cooldown = skill.cooldown;
      } else if (normal != null) {
        damage = max(1, _calcDamage(mainAttr, normal.multiplier, counterFactor));
        cooldown -= 1;
      }

      dealt += damage;
      bossHp -= damage;

      final step = BattleStep(
        round: round,
        action: action,
        damage: damage,
        bossHp: bossHp < 0 ? 0 : bossHp,
        heroHp: hp,
        countered: countered && action != '防御',
        bossUnit: bossUnitThisRound,
        log: action == '防御'
            ? '第 $round 回合：防御，回复少量血量，本回合减伤。'
            : '第 $round 回合：$action，造成 $damage 点伤害$counterTag。',
      );
      steps.add(step);

      if (bossHp <= 0) break;

      // 与 simulate_boss.py 一致：每回合末尾统一递减冷却
      if (cooldown > 0) cooldown--;

      // Boss 反击
      var mult = round % 3 == 0 ? 1.5 : 1.0;
      if (bossHp <= config.maxHp / 2) mult *= 1.2;
      final bossDamage = (config.attack * mult * reducing).round();
      hp -= bossDamage;
      if (hp <= 0) {
        steps.add(BattleStep(
          round: round,
          action: '败退',
          damage: 0,
          bossHp: bossHp < 0 ? 0 : bossHp,
          heroHp: 0,
          bossUnit: bossUnitThisRound,
          log: '第 $round 回合：体力不支，战斗结束。',
        ));
        break;
      }
    }

    final ratio = (dealt / config.maxHp).clamp(0.0, 1.0);
    return BattleOutcome(
      steps: steps,
      dealt: dealt,
      bossHp: bossHp < 0 ? 0 : bossHp,
      heroHp: hp < 0 ? 0 : hp,
      ratio: ratio,
      reward: config.rewardFor(ratio),
    );
  }

  int _calcDamage(int mainAttr, double multiplier, double counterFactor) {
    if (fixedRoll != null) {
      return ((mainAttr * multiplier - config.defense) * fixedRoll! * counterFactor)
          .round();
    }
    final low = config.randomRange.isEmpty ? 0.9 : config.randomRange[0];
    final high = config.randomRange.length > 1 ? config.randomRange[1] : 1.1;
    final roll = low + _random.nextDouble() * (high - low);
    return ((mainAttr * multiplier - config.defense) * roll * counterFactor).round();
  }
}
