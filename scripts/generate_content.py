"""批量生成 96 关内容骨架脚本。

用途：按 10 章不等量分布，生成 chapters/levels/questions/battles/hero_cards 五个 JSON。
注意：默认输出到 build/generated_data/，不会覆盖 assets/data 里已经精修的示例内容。
生成内容是【示例骨架】，英雄名、故事、题目、战役需由内容编辑逐关替换为正式精做内容。

运行：
    python3 scripts/generate_content.py
    python3 scripts/generate_content.py --output assets/data --force   # 确认覆盖时使用
"""

import argparse
import json
from pathlib import Path

CHAPTERS = [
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

TOTAL = sum(item[3] for item in CHAPTERS)  # 96


def build_content():
    chapters, levels, questions, battles, cards = [], [], [], [], []
    level_no = 0

    for chapter_id, title, era, count in CHAPTERS:
        level_ids = []
        for _ in range(count):
            level_no += 1
            level_id = f"L{level_no:03d}"
            level_ids.append(level_id)

            hero_name = f"待补充英雄{level_no:03d}"
            battle_id = f"B{level_no:03d}"
            question_ids = [
                f"Q{level_no:03d}-1",
                f"Q{level_no:03d}-2",
                f"Q{level_no:03d}-3",
            ]

            levels.append({
                "id": level_id,
                "chapterId": chapter_id,
                "title": f"第{level_no}关（待补充标题）",
                "era": f"{title} · {era}",
                "heroName": hero_name,
                "heroTitle": "【示例内容，待替换】",
                "identityTag": "史实英雄",
                "heroImage": f"assets/images/heroes/{level_id}.png",
                "story": [
                    "【示例内容】这里是本关英雄故事的开头，请替换为查证后的史实叙述。",
                    "【示例内容】这里是故事的发展段落，讲述事件背景与人物处境。",
                    "【示例内容】这里是故事结尾，引出本关的答题与战役任务。",
                ],
                "questionIds": question_ids,
                "battleId": battle_id,
            })

            for q_index, qid in enumerate(question_ids, start=1):
                questions.append({
                    "id": qid,
                    "stem": f"【示例题目 {q_index}】请替换为本关史实相关题干。",
                    "options": ["选项一", "选项二", "选项三", "选项四"],
                    "answerIndex": 0,
                    "explanation": "【示例解析】请替换为查证后的解释。",
                })

            battles.append({
                "id": battle_id,
                "name": f"待补充战役{level_no:03d}",
                "year": era,
                "situation": "【示例内容】请用一句话描述战场形势。",
                "options": [
                    {"text": "策略一（请替换）", "feedback": "【示例反馈】"},
                    {"text": "策略二（请替换）", "feedback": "【示例反馈】"},
                    {"text": "策略三（请替换）", "feedback": "【示例反馈】"},
                ],
                "correctIndex": 0,
                "resultText": "【示例结果】请替换为查证后的史实结果与说明。",
            })

            cards.append({
                "id": f"HC{level_no:03d}",
                "name": hero_name,
                "title": "【示例内容，待替换】",
                "identityTag": "史实英雄",
                "image": f"assets/images/heroes/{level_id}.png",
                "cost": 100,
            })

        chapters.append({
            "id": chapter_id,
            "title": title,
            "era": era,
            "levelIds": level_ids,
        })

    return {
        "chapters.json": chapters,
        "levels.json": levels,
        "questions.json": questions,
        "battles.json": battles,
        "hero_cards.json": cards,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="build/generated_data")
    parser.add_argument("--force", action="store_true", help="允许覆盖目标目录已有文件")
    args = parser.parse_args()

    output = Path(args.output)
    if output.exists() and any(output.iterdir()) and not args.force:
        raise SystemExit(f"目标目录已有文件：{output}，如需覆盖请加 --force")

    output.mkdir(parents=True, exist_ok=True)
    for filename, data in build_content().items():
        (output / filename).write_text(
            json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8"
        )

    print(f"已生成 {TOTAL} 关内容骨架到 {output}")
    print("提示：这些是示例骨架，正式精做内容需逐关替换。")


if __name__ == "__main__":
    main()
