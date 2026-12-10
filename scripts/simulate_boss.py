# -*- coding: utf-8 -*-
"""战斗数值模拟：验证不同品质/等级英雄能打到第几档奖励。

策略：优先专属技能（可用时），否则普攻；血量低于 30% 时改防御回血。
随机浮动取中值 1.0，Boss 重击按每 3 回合计。

运行：python3 scripts/simulate_boss.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"
cfg = json.loads((DATA / "daily_boss.json").read_text(encoding="utf-8"))

BOSS = cfg["boss"]
HERO = cfg["heroStats"]
MOVES = {m["id"]: m for m in cfg["combat"]["moves"]}
MAX_ROUNDS = cfg["combat"]["maxRounds"]
COUNTER = cfg["combat"].get("unitCounter", {})
BEATS = COUNTER.get("beats", {"骑兵": "步兵", "步兵": "弓兵", "弓兵": "骑兵"})
BONUS = COUNTER.get("bonus", 0.2)
BOSS_UNIT = BOSS.get("unitType", "步兵")
ROTATION = COUNTER.get("rotation", {})
ROT_ENABLED = ROTATION.get("enabled", False)
ROT_ORDER = ROTATION.get("order", ["骑兵", "步兵", "弓兵"])


def boss_unit_for_round(round_no):
    """轮换开启时按 order 取本回合 Boss 兵种，否则用主将兵种。"""
    return ROT_ORDER[(round_no - 1) % len(ROT_ORDER)] if ROT_ENABLED else BOSS_UNIT


def counter_factor(unit, boss_unit):
    """我方兵种克制 Boss 当回合兵种时返回 1+bonus，否则 1.0（被克方不减伤）。"""
    return 1 + BONUS if BEATS.get(unit) == boss_unit else 1.0


def simulate(tier, level, star, unit="步兵"):
    """返回 (造成伤害, 伤害比例, 剩余血量, 达到档位, 克制回合数)。"""
    counter_hits = 0
    main_attr = (HERO["baseByTier"][tier] + level * HERO["levelBonusPerLevel"]) * (1 + star * HERO["starBonusPerStar"])
    hp = main_attr * 3 * HERO["hpFactor"]  # 三维相同，均取主属性值
    boss_hp = BOSS["maxHp"]
    dealt = 0
    cooldown = 0

    for round_no in range(1, MAX_ROUNDS + 1):
        factor = counter_factor(unit, boss_unit_for_round(round_no))
        if factor > 1:
            counter_hits += 1
        # 玩家行动
        if hp < main_attr * 3 * HERO["hpFactor"] * 0.3:
            guard = MOVES["M_GUARD"]
            damage = 0
            hp = min(hp * (1 + guard["selfHealRatio"]), main_attr * 3 * HERO["hpFactor"])
            reducing = 1 - guard["damageReduction"]
        elif cooldown <= 0:
            skill = MOVES["M_SKILL"]
            damage = max(1, round((main_attr * skill["multiplier"] - BOSS["defense"]) * factor))
            cooldown = skill["cooldown"]
            reducing = 1.0
        else:
            normal = MOVES["M_NORMAL"]
            damage = max(1, round((main_attr * normal["multiplier"] - BOSS["defense"]) * factor))
            cooldown -= 1
            reducing = 1.0

        dealt += damage
        boss_hp -= damage
        if boss_hp <= 0:
            break
        cooldown -= 1 if cooldown > 0 else 0

        # Boss 反击
        mult = 1.5 if round_no % 3 == 0 else 1.0
        if BOSS["maxHp"] / 2 >= boss_hp:  # 血量低于 50% 触发狂暴
            mult *= 1 + BOSS["skills"][2]["attackBuff"]
        boss_dmg = round(BOSS["attack"] * mult * reducing)
        hp -= boss_dmg
        if hp <= 0:
            break

    ratio = min(dealt / BOSS["maxHp"], 1.0)
    tier_reached = 0
    for r in cfg["rewards"]:
        if ratio >= r["threshold"]:
            tier_reached = r["rank"]
    return dealt, ratio, hp, tier_reached, counter_hits


def main():
    cases = [
        ("新手常见卡", "常见", 1, 1),
        ("常见满级", "常见", 20, 5),
        ("稀有中期", "稀有", 10, 3),
        ("史诗进阶", "史诗", 15, 4),
        ("传说满级满星", "传说", 20, 5),
    ]
    print(f"=== Boss 战数值模拟（蚩尤 HP {BOSS['maxHp']} / {MAX_ROUNDS} 回合，主将 {BOSS_UNIT}）===")
    mode = "逐回合轮换 " + "→".join(ROT_ORDER) if ROT_ENABLED else f"固定 {BOSS_UNIT}"
    print(f"克制规则：{BEATS}  加成 +{BONUS:.0%}（被克方不减伤）")
    print(f"Boss 兵种：{mode}\n")
    for unit in ("步兵", "弓兵", "骑兵"):
        tag = "轮换克制" if ROT_ENABLED else (
            "克制 +20%" if counter_factor(unit, BOSS_UNIT) > 1 else "无克制")
        print(f"--- 我方 {unit}（{tag}）---")
        for label, tier, level, star in cases:
            dealt, ratio, hp, reached, hits = simulate(tier, level, star, unit)
            print(f"{label:12s} 伤害 {dealt:5d} ({ratio:5.1%}) 剩余血 {hp:6.1f} 克制{hits}回合 → {reached or '无奖励'}")
        print()


if __name__ == "__main__":
    main()
