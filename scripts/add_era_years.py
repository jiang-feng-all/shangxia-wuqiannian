# -*- coding: utf-8 -*-
"""为 97 关统一补公元年标注（口径：朝代 · 公元年）。

规则：
- 有确切年份的用确切年；无确切年代的一律加"约"字，不把传说当信史；
- 跨年度战役取关键决战年份，保证每关只有一个年份、格式统一；
- 同步 levels.json 的 era 与 battles.json 的 year，故事页与战役页一致；
- 年份映射在 era_years.py，主构建脚本 build_full_content.py 共用，重跑不丢。

运行：python3 scripts/add_era_years.py
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from era_years import ERA_BY_ID


def main():
    levels_path = DATA / "levels.json"
    battles_path = DATA / "battles.json"
    levels = json.loads(levels_path.read_text(encoding="utf-8"))
    battles = json.loads(battles_path.read_text(encoding="utf-8"))

    assert len(levels) == 97, f"关卡数异常 {len(levels)}"
    assert {lv["id"] for lv in levels} == set(ERA_BY_ID), "年份映射与关卡编号不一致"

    for lv in levels:
        year = ERA_BY_ID[lv["id"]]
        assert "年" in year and " · " in year, f"{lv['id']} 年份格式不合法: {year}"
        lv["era"] = year
    for battle in battles:
        battle["year"] = ERA_BY_ID[battle["id"].replace("B", "L", 1)]

    levels_path.write_text(json.dumps(levels, ensure_ascii=False, indent=2), encoding="utf-8")
    battles_path.write_text(json.dumps(battles, ensure_ascii=False, indent=2), encoding="utf-8")

    approx = sum(1 for v in ERA_BY_ID.values() if "约" in v)
    print(f"已统一 97 关公元年：确切 {97 - approx} 关 / 约年 {approx} 关")
    print("示例:", " | ".join(f"{k} {ERA_BY_ID[k]}" for k in ["L001", "L017", "L064", "L097"]))


if __name__ == "__main__":
    main()
