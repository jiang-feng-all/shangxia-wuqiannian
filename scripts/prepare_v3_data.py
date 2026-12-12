#!/usr/bin/env python3
"""题库数据管线：答案打散 + 卡牌品质定价 + Boss 奖励改英雄碎片。

V4 起题库扩到 485 题（每关 5 题）。已有题目的答案位置保留不重排，
只对新题按基准做索引交换打散；重复运行结果一致。
"""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"

# 品质 -> 商店积分价签
TIER_PRICE = {"常见": 50, "稀有": 150, "史诗": 400, "传说": 1000}
# 品质 -> 包裹兑换所需英雄碎片
TIER_SHARDS = {"常见": 40, "稀有": 100, "史诗": 250, "传说": 600}
# Boss 五档奖励碎片（与 threshold 一一对应）
# V5 提额：四档(85%伤害)=250 即可日换 1 位史诗，五档 350 还有结余；
# 三档 160 配合一次额外挑战也能换史诗，传说约两天 1 位。
REWARD_SHARDS = [50, 100, 160, 250, 350]


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def save(name, data):
    (DATA / name).write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def shuffle_answers():
    """从基准 questions_master.json 重建题目。

    已有题目若答案文本与基准一致，则保留当前选项顺序，避免重排破坏此前修复结果；
    新增题目（V4 每关补 2 题）用索引交换法打散答案位置，相邻题位置不同。
    历史 bug：旧实现用"旋转"算法且 answerIndex 更新方向不匹配，已彻底弃用。
    """
    import random
    from collections import Counter

    master = load("questions_master.json")
    current = {q["id"]: q for q in load("questions.json")}
    rng = random.Random(20261210)
    qs = []
    prev = None

    for base in master:
        base_opts = list(base["options"])
        correct_text = base_opts[base["answerIndex"]]  # 基准答案恒在索引 0
        existing = current.get(base["id"])
        reuse = False
        if existing:
            ei = existing["answerIndex"]
            reuse = (
                0 <= ei < len(existing["options"])
                and sorted(existing["options"]) == sorted(base_opts)
                and existing["options"][ei] == correct_text
            )
        if reuse:
            q = dict(existing)
            q["v3Shuffled"] = True
            q["v3ShuffledOffset"] = q["answerIndex"]
            prev = q["answerIndex"]
        else:
            q = dict(base)
            opts = list(base_opts)
            target = rng.randrange(4)
            if prev is not None and target == prev:
                target = (target + 1 + rng.randrange(3)) % 4
            if target:
                opts[0], opts[target] = opts[target], opts[0]
            assert opts[target] == correct_text, f"{base['id']} 交换后答案错位"
            q["options"] = opts
            q["answerIndex"] = target
            q["v3Shuffled"] = True
            q["v3ShuffledOffset"] = target
            prev = target
        qs.append(q)

    save("questions.json", qs)
    dist = dict(Counter(q["answerIndex"] for q in qs))
    print(f"题库重建: {len(qs)} 题, 分布 {dist}（已有题保留位置，新题按基准打散）")


def price_cards():
    skills = load("hero_skills.json")
    hero_skills = skills["heroSkills"]
    cards = load("hero_cards.json")
    counts = {}
    for card in cards:
        n = len(hero_skills.get(card["name"], []))
        tier = {4: "传说", 3: "史诗", 2: "稀有"}.get(n, "常见")
        card["tier"] = tier
        card["cost"] = TIER_PRICE[tier]
        counts[tier] = counts.get(tier, 0) + 1
    save("hero_cards.json", cards)
    print(f"卡牌定价: {counts}, 价签 {TIER_PRICE}")


def boss_rewards():
    data = load("daily_boss.json")
    rewards = data["rewards"]
    assert len(rewards) == len(REWARD_SHARDS), "奖励档数与碎片配置不一致"
    for reward, shards in zip(rewards, REWARD_SHARDS):
        reward["shards"] = shards
        # 奖励改为英雄碎片：积分与求贤令归零，避免双份奖励
        reward["points"] = 0
        reward["summonTickets"] = 0
    data["fragmentRules"] = {
        "name": "英雄碎片",
        "exchangeByTier": TIER_SHARDS,
        "note": "打蚩尤得英雄碎片，在包裹里按品质兑换任意英雄；打到四档（85%伤害）起每天即可兑换1位史诗英雄。升星用的同名碎片另行计算。",
    }
    save("daily_boss.json", data)
    print("Boss奖励: 五档碎片", REWARD_SHARDS, "兑换价", TIER_SHARDS)


def verify():
    qs = load("questions.json")
    master = load("questions_master.json")
    assert len(qs) == len(master) == 485
    by_id = {q["id"]: q for q in master}

    # 逐题校验：题干、解析不变；当前答案文本必须与原始基准的正确答案文本一致
    for q in qs:
        m = by_id[q["id"]]
        assert q["stem"] == m["stem"], f"{q['id']} 题干被改动"
        assert q["explanation"] == m["explanation"], f"{q['id']} 解析被改动"
        ai = q["answerIndex"]
        assert 0 <= ai < len(q["options"]), f"{q['id']} 答案索引越界"
        assert q["options"][ai] == m["options"][m["answerIndex"]], \
            f"{q['id']} 答案错位: 当前'{q['options'][ai]}' != 正确'{m['options'][m['answerIndex']]}'"
        assert sorted(q["options"]) == sorted(m["options"]), f"{q['id']} 选项集合被改动"

    from collections import Counter
    dist = Counter(q["answerIndex"] for q in qs)
    assert all(q.get("v3Shuffled") for q in qs)
    assert min(dist.values()) > 80, f"答案分布过于集中: {dist}"
    cards = load("hero_cards.json")
    assert len(cards) == 97
    assert all(c["cost"] == TIER_PRICE[c["tier"]] for c in cards)
    bd = load("daily_boss.json")
    assert [r["shards"] for r in bd["rewards"]] == REWARD_SHARDS
    assert bd["fragmentRules"]["exchangeByTier"] == TIER_SHARDS
    print("校验通过: 485题答案逐题与原基准一致 / 分布均衡 / 97卡定价正确 / Boss碎片正确")


if __name__ == "__main__":
    shuffle_answers()
    price_cards()
    boss_rewards()
    verify()
