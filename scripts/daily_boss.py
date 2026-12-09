# -*- coding: utf-8 -*-
"""V2 每日闯关 Boss 战数据：蚩尤，回合制选招，按伤害分档奖励。

出战英雄来自玩家自己抽取/收集的卡牌，属性由品质 + 等级 + 星级算出。
三招：普攻 / 英雄技能（传说放第 4 专属技，其余放已解锁通用技）/ 防御。
技能数量按品质递增：常见 1 / 稀有 2 / 史诗 3 / 传说 4，详见 hero_skills.json。

运行：python3 scripts/daily_boss.py
输出：assets/data/daily_boss.json
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

DATA = {
    "boss": {
        "id": "BOSS_CHIYOU",
        "name": "蚩尤",
        "title": "上古兵主",
        "identityTag": "传说人物",
        "image": "assets/images/heroes/L004.png",
        "lore": "上古九黎部族首领，勇武善战，与炎黄联盟争夺中原。后世尊其为兵主、战神，"
                "不少地方奉为祖先。本作将其作为强大对手登场，不丑化、不妖魔化。",
        "attitudeNote": "对峙的是上古传说中的强敌，比拼的是谋略与勇气；胜败皆致敬对手。",
        "maxHp": 8000,
        "attack": 40,
        "defense": 30,
        "skills": [
            {
                "id": "B_NORMAL",
                "name": "挥钺突击",
                "desc": "每回合常规攻击。",
                "interval": 1,
                "multiplier": 1.0,
            },
            {
                "id": "B_HEAVY",
                "name": "兵主重击",
                "desc": "每 3 回合一次重击，伤害提升 50%。",
                "interval": 3,
                "multiplier": 1.5,
            },
            {
                "id": "B_RAGE",
                "name": "战神之怒",
                "desc": "自身血量低于 50% 时攻击力提升 20%。",
                "triggerHpRatio": 0.5,
                "attackBuff": 0.2,
            },
        ],
    },
    "combat": {
        "maxRounds": 10,
        "randomRange": [0.9, 1.1],
        "moves": [
            {
                "id": "M_NORMAL",
                "name": "普攻",
                "desc": "以主属性攻击，无消耗。",
                "attr": "main",
                "multiplier": 1.0,
                "cooldown": 0,
            },
            {
                "id": "M_SKILL",
                "name": "英雄技能",
                "desc": "释放英雄当前已解锁的最强技能：传说放第 4 专属技（源自典故），其余放通用技能。伤害更高，每 3 回合可用 1 次。",
                "attr": "main",
                "multiplier": 2.0,
                "cooldown": 3,
            },
            {
                "id": "M_GUARD",
                "name": "防御",
                "desc": "本回合受击伤害降低 60%，并回复自身 5% 血量。",
                "damageReduction": 0.6,
                "selfHealRatio": 0.05,
                "cooldown": 0,
            },
        ],
        "formulas": {
            "heroAttack": "主属性 = 该英雄第 1 技能对应的属性（见 hero_skills.json 的 heroSkills）；传说专属技主属性与之相同",
            "damage": "伤害 = round((主属性 × 招式倍率 - Boss防御) × 随机浮动)",
            "defend": "受击伤害 = round(Boss攻击 × Boss招式倍率 × (1 - 防御减伤))",
            "defeat": "玩家血量 <= 0 时战斗结束，按已造成伤害比例结算奖励",
        },
    },
    "heroStats": {
        "baseByTier": {"常见": 100, "稀有": 150, "史诗": 200, "传说": 250},
        "levelBonusPerLevel": 10,
        "maxLevel": 20,
        "starBonusPerStar": 0.1,
        "maxStar": 5,
        "hpFactor": 1.5,
        "note": "英雄三维 = (品质基础值 + 等级×10) × (1 + 星级×0.1)；血量 = 三维之和 × 1.5。技能数量按品质 1/2/3/4 递增（见 hero_skills.json），Boss 战招式倍率统一，技能加成不叠加到伤害公式，保持数值平衡。",
    },
    "rewards": [
        {"threshold": 0.10, "rank": "一档", "name": "初露锋芒", "points": 20, "summonTickets": 0},
        {"threshold": 0.30, "rank": "二档", "name": "锋芒毕露", "points": 50, "summonTickets": 1},
        {"threshold": 0.60, "rank": "三档", "name": "兵主逊色", "points": 100, "summonTickets": 2},
        {"threshold": 0.85, "rank": "四档", "name": "勇冠三军", "points": 150, "summonTickets": 3},
        {"threshold": 0.95, "rank": "五档", "name": "辕门凯歌", "points": 200, "summonTickets": 4},
    ],
    "rewardRule": "按本次战斗达到的最高档发放一次，不叠加；未达 10% 不发奖。",
    "dailyRules": {
        "freeAttempts": 1,
        "resetAtHour": 0,
        "extraAttemptCost": 100,
        "maxExtraAttempts": 2,
        "note": "每天免费 1 次，零点重置；可用积分购买额外次数，每天最多 2 次。",
    },
}


def main():
    out = ROOT / "assets" / "data" / "daily_boss.json"
    out.write_text(json.dumps(DATA, ensure_ascii=False, indent=2), encoding="utf-8")

    b = DATA["boss"]
    r = DATA["rewards"]
    assert b["maxHp"] > 0 and b["attack"] > 0
    assert len(DATA["combat"]["moves"]) == 3
    assert [x["threshold"] for x in r] == [0.10, 0.30, 0.60, 0.85, 0.95]
    assert all(x["points"] > 0 for x in r)
    assert all(not any(c.isalpha() and ord(c) < 128 for c in x["name"]) for x in r), "奖励名含英文"
    print(f"写入: {out}")
    print(f"Boss: {b['name']} HP={b['maxHp']} 攻击={b['attack']} 防御={b['defense']}")
    print(f"招式: {len(DATA['combat']['moves'])} 个；奖励档: {len(r)} 档")
    print("奖励:", " / ".join(f"{x['threshold']:.0%}→{x['points']}分+{x['summonTickets']}令" for x in r))


if __name__ == "__main__":
    main()
