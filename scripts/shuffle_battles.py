#!/usr/bin/env python3
"""战役抉择答案打散（幂等）。

battles_master.json 是不变基准：所有题目正确答案固定在索引 0。
每次运行都从基准重建 battles.json，用「索引交换」把正确答案放到目标位置，
避免旋转算法错位，也可以重复运行。
"""
import json
import random
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"
SEED = 20261212


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def save(name, data):
    (DATA / name).write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def ensure_master():
    """首次运行时生成基准：把正确答案（含 feedback）统一换到索引 0。"""
    path = DATA / "battles_master.json"
    if path.exists():
        return load("battles_master.json")
    master = load("battles.json")
    for battle in master:
        opts = list(battle["options"])
        ci = battle["correctIndex"]
        assert 0 <= ci < len(opts), f"{battle['id']} 答案索引越界"
        if ci != 0:
            opts[0], opts[ci] = opts[ci], opts[0]
        battle["options"] = opts
        battle["correctIndex"] = 0
    save("battles_master.json", master)
    return master


def shuffle():
    master = ensure_master()
    rng = random.Random(SEED)
    targets = []
    for i in range(len(master)):
        target = rng.randrange(3)
        if i and target == targets[-1]:
            target = (target + 1 + rng.randrange(2)) % 3
        targets.append(target)

    battles = []
    for battle, target in zip(master, targets):
        battle = dict(battle)
        opts = [dict(o) for o in battle["options"]]
        correct = opts[0]
        if target:
            opts[0], opts[target] = opts[target], opts[0]
        assert opts[target] == correct, f"{battle['id']} 交换后答案错位"
        battle["options"] = opts
        battle["correctIndex"] = target
        battles.append(battle)

    save("battles.json", battles)
    dist = Counter(b["correctIndex"] for b in battles)
    print(f"战役答案打散: {len(battles)} 题, 分布 {dict(dist)}（基于原始基准重建）")


def verify():
    master = load("battles_master.json")
    current = load("battles.json")
    assert len(master) == len(current) == 97
    by_id = {b["id"]: b for b in master}
    for battle in current:
        m = by_id[battle["id"]]
        assert battle["situation"] == m["situation"], f"{battle['id']} 形势被改动"
        assert battle["resultText"] == m["resultText"], f"{battle['id']} 史实结果被改动"
        assert sorted(
            (o["text"], o["feedback"]) for o in battle["options"]
        ) == sorted((o["text"], o["feedback"]) for o in m["options"]), \
            f"{battle['id']} 选项集合被改动"
        ci = battle["correctIndex"]
        assert 0 <= ci < len(battle["options"]), f"{battle['id']} 答案索引越界"
        assert battle["options"][ci] == m["options"][0], \
            f"{battle['id']} 答案错位: {battle['options'][ci]} != {m['options'][0]}"
    dist = Counter(b["correctIndex"] for b in current)
    assert min(dist.values()) >= 25, f"答案分布过于集中: {dist}"
    print("校验通过: 97 题答案逐题与基准一致 / 选项未被改动 / 分布均衡")


if __name__ == "__main__":
    shuffle()
    verify()
