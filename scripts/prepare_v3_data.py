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


def restore_original(q):
    """把已洗牌的选项还原到原始状态（正确答案在索引 0）。"""
    old = q.get("v3ShuffledOffset", 0)
    opts = q["options"]
    if old:
        # 逆转旋转：原 opts' = opts[-old:] + opts[:-old]，还原需左移 old
        q["options"] = opts[old:] + opts[:old]
    q["answerIndex"] = 0
    q.pop("v3Shuffled", None)
    q.pop("v3ShuffledOffset", None)


def shuffle_answers():
    import random
    qs = load("questions.json")
    # 先全部还原到原始状态，保证可重复洗牌
    for q in qs:
        if q.get("v3Shuffled"):
            restore_original(q)

    # 固定种子真随机洗牌，保证相邻题目答案不同
    rng = random.Random(20261210)
    positions = [rng.randrange(4) for _ in qs]
    for i in range(1, len(positions)):
        if positions[i] == positions[i - 1]:
            # 相邻相同则偏移到不同位置
            positions[i] = (positions[i] + 1 + rng.randrange(3)) % 4

    for q, offset in zip(qs, positions):
        opts = q["options"]
        if len(opts) < 2:
            continue
        q["options"] = opts[-offset:] + opts[:-offset] if offset else list(opts)
        q["answerIndex"] = offset
        q["v3Shuffled"] = True
        q["v3ShuffledOffset"] = offset
    save("questions.json", qs)
    from collections import Counter
    dist = dict(Counter(q["answerIndex"] for q in qs))
    print(f"答案打散: 处理 {len(qs)} 题, 分布 {dist}")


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
    from collections import Counter
    dist = Counter(q["answerIndex"] for q in qs)
    assert len(qs) == 291
    assert all(q.get("v3Shuffled") for q in qs)
    assert all(0 <= q["answerIndex"] < len(q["options"]) for q in qs)
    assert min(dist.values()) > 40, f"答案分布过于集中: {dist}"
    cards = load("hero_cards.json")
    assert len(cards) == 97
    assert all(c["cost"] == TIER_PRICE[c["tier"]] for c in cards)
    bd = load("daily_boss.json")
    assert [r["shards"] for r in bd["rewards"]] == REWARD_SHARDS
    assert bd["fragmentRules"]["exchangeByTier"] == TIER_SHARDS
    print("校验通过: 291题答案分布均衡 / 97卡品质定价正确 / Boss碎片奖励正确")


if __name__ == "__main__":
    shuffle_answers()
    price_cards()
    boss_rewards()
    verify()
