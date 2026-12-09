"""把 content_part1.py + content_part2.py 的精做内容构建为正式 JSON。

运行：python3 scripts/build_full_content.py
输出：assets/data/{chapters,levels,questions,battles,hero_cards}.json
"""

import json
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from content_part1 import CHAPTER_LEVELS as PART1
from content_part2 import CHAPTER_LEVELS as PART2
from content_lubu import LUBU_SPEC
from era_years import ERA_BY_ID

CHAPTER_META = [
    ("CH01", "远古传说", "约前3000—前2070", 6),
    ("CH02", "夏商西周", "约前2070—前771", 8),
    ("CH03", "春秋", "前770—前476", 10),
    ("CH04", "战国", "前475—前221", 10),
    ("CH05", "秦与楚汉", "前221—前202", 8),
    ("CH06", "两汉", "前202—220", 10),
    ("CH07", "三国两晋", "220—420", 8),
    ("CH08", "南北朝隋唐", "420—907", 12),
    ("CH09", "五代宋元", "907—1368", 8),
    ("CH10", "明清", "1368—1912", 16),
]

FEMALE_HEROES = {
    "女娲", "嫘祖", "妇好", "妹喜", "妲己", "西施", "许穆夫人", "宣太后",
    "吕雉", "王昭君", "蔡文姬", "班昭", "貂蝉", "荀灌娘", "谢道韫", "花木兰",
    "冼夫人", "平阳公主", "武则天", "杨玉环", "文成公主", "冯太后", "李清照",
    "梁红玉", "杨妙真", "马皇后", "秦良玉", "孝庄太后", "王贞仪", "慈禧",
}

VALID_TAGS = {"史实英雄", "传说人物", "文学形象", "警示人物"}


def main():
    chapters, levels, questions, battles, cards = [], [], [], [], []
    level_no = 0

    for chapter_id, title, era, expected in CHAPTER_META:
        specs = PART1.get(chapter_id, []) + PART2.get(chapter_id, [])
        if len(specs) != expected:
            raise SystemExit(f"{chapter_id} 关卡数 {len(specs)} != 预期 {expected}")

        level_ids = []
        for spec in specs:
            level_no += 1
            level_id = f"L{level_no:03d}"
            battle_id = f"B{level_no:03d}"
            question_ids = [f"Q{level_no:03d}-{i}" for i in range(1, 4)]
            level_ids.append(level_id)

            if spec["tag"] not in VALID_TAGS:
                raise SystemExit(f"{level_id} 身份标签非法：{spec['tag']}")
            if len(spec["story"]) != 3:
                raise SystemExit(f"{level_id} 故事段落数不是 3")
            if len(spec["questions"]) != 3:
                raise SystemExit(f"{level_id} 题目数不是 3")

            levels.append({
                "id": level_id,
                "chapterId": chapter_id,
                "title": f"{spec['hero']}·{spec['battle'][0]}",
                "era": ERA_BY_ID[level_id],
                "heroName": spec["hero"],
                "heroTitle": spec["title"],
                "identityTag": spec["tag"],
                "heroImage": f"assets/images/heroes/{level_id}.png",
                "story": spec["story"],
                "questionIds": question_ids,
                "battleId": battle_id,
            })

            for index, (stem, options, answer_index, explanation) in enumerate(spec["questions"]):
                if len(options) != 4:
                    raise SystemExit(f"{level_id} 第 {index + 1} 题选项数不是 4")
                questions.append({
                    "id": question_ids[index],
                    "stem": stem,
                    "options": options,
                    "answerIndex": answer_index,
                    "explanation": explanation,
                })

            battle = spec["battle"]
            if len(battle) != 6 or len(battle[3]) != 3:
                raise SystemExit(f"{level_id} 战役结构不合法")
            battles.append({
                "id": battle_id,
                "name": battle[0],
                "year": ERA_BY_ID[level_id],
                "situation": battle[2],
                "options": [
                    {"text": text, "feedback": feedback}
                    for text, feedback in battle[3]
                ],
                "correctIndex": battle[4],
                "resultText": battle[5],
            })

            cards.append({
                "id": f"HC{level_no:03d}",
                "name": spec["hero"],
                "title": spec["title"],
                "identityTag": spec["tag"],
                "image": f"assets/images/heroes/{level_id}.png",
                "cost": 100 + (level_no % 5) * 10,
            })

        chapters.append({
            "id": chapter_id,
            "title": title,
            "era": era,
            "levelIds": level_ids,
        })

    if level_no != 96:
        raise SystemExit(f"基础关卡数 {level_no} != 96")

    # ---- V2 新增：吕布第 97 关（追加，不改动 L001–L096 的编号/图片/存档）----
    level_no += 1
    level_id = f"L{level_no:03d}"
    battle_id = f"B{level_no:03d}"
    question_ids = [f"Q{level_no:03d}-{i}" for i in range(1, 4)]
    spec = LUBU_SPEC
    if spec["tag"] not in VALID_TAGS:
        raise SystemExit(f"{level_id} 身份标签非法：{spec['tag']}")
    levels.append({
        "id": level_id,
        "chapterId": "CH07",
        "title": f"{spec['hero']}·{spec['battle'][0]}",
        "era": ERA_BY_ID[level_id],
        "heroName": spec["hero"],
        "heroTitle": spec["title"],
        "identityTag": spec["tag"],
        "heroImage": f"assets/images/heroes/{level_id}.png",
        "story": spec["story"],
        "questionIds": question_ids,
        "battleId": battle_id,
    })
    for index, (stem, options, answer_index, explanation) in enumerate(spec["questions"]):
        questions.append({
            "id": question_ids[index], "stem": stem, "options": options,
            "answerIndex": answer_index, "explanation": explanation,
        })
    battle = spec["battle"]
    battles.append({
        "id": battle_id, "name": battle[0], "year": ERA_BY_ID[level_id], "situation": battle[2],
        "options": [{"text": t, "feedback": f} for t, f in battle[3]],
        "correctIndex": battle[4], "resultText": battle[5],
    })
    cards.append({
        "id": f"HC{level_no:03d}", "name": spec["hero"], "title": spec["title"],
        "identityTag": spec["tag"],
        "image": f"assets/images/heroes/{level_id}.png",
        "cost": 100 + (level_no % 5) * 10,
    })
    # 把 L097 挂进三国章的展示列表末尾（不影响其它章）
    for chapter in chapters:
        if chapter["id"] == "CH07":
            chapter["levelIds"].append(level_id)

    if level_no != 97:
        raise SystemExit(f"总关卡数 {level_no} != 97")
    if len(questions) != 291:
        raise SystemExit(f"总题目数 {len(questions)} != 291")

    female_count = sum(1 for level in levels if level["heroName"] in FEMALE_HEROES)
    if female_count != 30:
        raise SystemExit(f"女英雄数 {female_count} != 30")

    output = SCRIPT_DIR.parent / "assets" / "data"
    output.mkdir(parents=True, exist_ok=True)
    payload = {
        "chapters.json": chapters,
        "levels.json": levels,
        "questions.json": questions,
        "battles.json": battles,
        "hero_cards.json": cards,
    }
    for filename, data in payload.items():
        (output / filename).write_text(
            json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8"
        )

    print(f"构建完成：{level_no} 关 / {len(questions)} 题 / {len(battles)} 战役 / {len(cards)} 英雄卡（含新增吕布 L097）")
    print(f"女英雄：{female_count} 位；身份标签：{sorted(VALID_TAGS)}")
    print(f"输出目录：{output}")


if __name__ == "__main__":
    main()
