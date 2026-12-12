#!/usr/bin/env python3
"""V4 扩题：每关补 2 道定制题，卷轴答题从 3 题变 5 题。

从 extra_q_batch1~5.json 读取 194 道新题，追加到 questions_master.json
（基准答案恒在索引 0），并把每关 questionIds 扩到 5 个。
最后调用 prepare_v3_data.py 的统一洗牌管线重建 questions.json，可重复运行。
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"
SCRIPTS = ROOT / "scripts"


def load(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def save(path, data):
    Path(path).write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def collect_new_questions():
    new_questions = []
    for batch_no in range(1, 6):
        batch = load(SCRIPTS / f"extra_q_batch{batch_no}.json")
        for level_id, items in batch.items():
            assert len(items) == 2, f"{level_id} 新题数量不是 2"
            prefix = level_id[1:]
            for offset, item in zip((4, 5), items):
                qid, stem, correct, wrongs, explanation = item
                assert qid == f"Q{prefix}-{offset}", f"ID 不符: {qid}"
                assert len(wrongs) == 3 and len(set(wrongs)) == 3, f"{qid} 错误项异常"
                assert correct not in wrongs, f"{qid} 正确项与错误项重复"
                assert stem and correct and explanation, f"{qid} 字段为空"
                new_questions.append({
                    "id": qid,
                    "stem": stem,
                    "options": [correct] + wrongs,
                    "answerIndex": 0,
                    "explanation": explanation,
                })
    assert len(new_questions) == 194, f"新题总数异常: {len(new_questions)}"
    assert len({q["id"] for q in new_questions}) == 194, "新题 ID 重复"
    return new_questions


def main():
    master = load(DATA / "questions_master.json")
    levels = load(DATA / "levels.json")
    new_questions = collect_new_questions()

    level_by_id = {level["id"]: level for level in levels}
    assert len(level_by_id) == 97
    master_by_id = {q["id"]: q for q in master}
    all_stems = {q["stem"] for q in master}

    for q in new_questions:
        level_id = f"L{q['id'][1:4]}"
        level = level_by_id[level_id]
        if q["id"] in master_by_id:
            existing = master_by_id[q["id"]]
            assert existing["stem"] == q["stem"], f"{q['id']} 基准题干不一致"
            assert existing["options"] == q["options"], f"{q['id']} 基准选项不一致"
        else:
            assert q["stem"] not in all_stems, f"{q['id']} 题干与旧题重复: {q['stem']}"
            master.append(q)
            master_by_id[q["id"]] = q
            all_stems.add(q["stem"])
        if q["id"] not in level["questionIds"]:
            level["questionIds"].append(q["id"])

    assert len(master) == 485, f"基准题数异常: {len(master)}"
    assert all(len(level["questionIds"]) == 5 for level in levels), "存在非 5 题关卡"
    save(DATA / "questions_master.json", master)
    save(DATA / "levels.json", levels)

    sys.path.insert(0, str(SCRIPTS))
    from prepare_v3_data import shuffle_answers, verify

    shuffle_answers()
    verify()


if __name__ == "__main__":
    main()
