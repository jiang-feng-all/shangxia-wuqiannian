#!/usr/bin/env python3
"""V3 数据修复：答案打散 + 卡牌品质定价 + Boss 奖励改英雄碎片。

可重复运行：答案洗牌用 v3Shuffled 标记防止二次旋转；定价与奖励每次覆盖写入。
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
REWARD_SHARDS = [10, 20, 35, 50, 80]


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def save(name, data):
    (DATA / name).write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def shuffle_answers():
    """从原始基准 questions_master.json 重建题目，用索引交换打散答案位置。

    修复历史 bug：旧实现用"旋转"算法且 answerIndex 更新与旋转方向不匹配，
    导致 227 题的答案字母指向错误选项。新实现从不变的原始基准出发，
    把正确答案（原始恒在索引 0）与目标位置的选项直接交换，保证幂等且正确。
    """
    import random
    master = load("questions_master.json")
    rng = random.Random(20261210)

    # 为每题生成目标答案位置，相邻题不同
    targets = [rng.randrange(4) for _ in master]
    for i in range(1, len(targets)):
        if targets[i] == targets[i - 1]:
            targets[i] = (targets[i] + 1 + rng.randrange(3)) % 4

    qs = []
    for q, target in zip(master, targets):
        q = dict(q)  # 不污染基准
        opts = list(q["options"])
        correct = opts[0]  # 原始基准：正确答案恒在索引 0
        if target != 0:
            opts[0], opts[target] = opts[target], opts[0]
        assert opts[target] == correct, f"{q['id']} 交换后答案错位"
        q["options"] = opts
        q["answerIndex"] = target
        q["v3Shuffled"] = True
        q["v3ShuffledOffset"] = target
        qs.append(q)

    save("questions.json", qs)
    from collections import Counter
    dist = dict(Counter(q["answerIndex"] for q in qs))
    print(f"答案打散: 处理 {len(qs)} 题, 分布 {dist}（基于原始基准重建）")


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
        "note": "打蚩尤得英雄碎片，在包裹里按品质兑换任意英雄；升星用的同名碎片另行计算。",
    }
    save("daily_boss.json", data)
    print("Boss奖励: 五档碎片", REWARD_SHARDS, "兑换价", TIER_SHARDS)


def verify():
    qs = load("questions.json")
    master = load("questions_master.json")
    assert len(qs) == len(master) == 291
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
    assert min(dist.values()) > 40, f"答案分布过于集中: {dist}"
    cards = load("hero_cards.json")
    assert len(cards) == 97
    assert all(c["cost"] == TIER_PRICE[c["tier"]] for c in cards)
    bd = load("daily_boss.json")
    assert [r["shards"] for r in bd["rewards"]] == REWARD_SHARDS
    assert bd["fragmentRules"]["exchangeByTier"] == TIER_SHARDS
    print("校验通过: 291题答案逐题与原基准一致 / 分布均衡 / 97卡定价正确 / Boss碎片正确")


if __name__ == "__main__":
    shuffle_answers()
    price_cards()
    boss_rewards()
    verify()
