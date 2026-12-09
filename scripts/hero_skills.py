# -*- coding: utf-8 -*-
"""V2 全英雄分档技能数据：常见 1 / 稀有 2 / 史诗 3 / 传说 4（第 4 为专属技）。

设计原则：
- 技能数量随品质递增，传说第 4 技能沿用 13 位传说英雄的典故专属技。
- 通用技能按武力 / 谋略 / 统率三维分组，每位英雄按「主属性 → 次属性 → 第三属性」
  顺序取技能，保证组合多样且覆盖三维；主属性取自人物历史定位。
- 每 5 级 / 升星解锁：1 星解锁第 1 技能，3 星第 2，5 星第 3；
  传说专属技收集到卡即解锁（作为传说档核心卖点）。
- Boss 战招式倍率统一，技能加成只用于养成页展示，避免数值膨胀破坏已验证的平衡。

运行：python3 scripts/hero_skills.py
输出：assets/data/hero_skills.json
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# ---------------------------------------------------------------- 品质与解锁
TIER_SKILL_COUNT = {"常见": 1, "稀有": 2, "史诗": 3, "传说": 4}
TIER_UNLOCK_STARS = {"常见": [1], "稀有": [1, 3], "史诗": [1, 3, 5], "传说": [1, 3, 5, 1]}

# ---------------------------------------------------------------- 通用技能池
# (名称, 属性, 一句话效果)  每属性 6 个，轮换取用避免全服英雄技能雷同
COMMON_POOL = {
    "武力": [
        ("勇猛", "临阵争先，武力小幅提升"),
        ("奋迅", "抓住战机快速出击，武力小幅提升"),
        ("破阵", "冲击敌阵，武力小幅提升"),
        ("神射", "远距离精准打击，武力小幅提升"),
        ("陷阵", "身先士卒冲入敌阵，武力小幅提升"),
        ("骁勇", "勇武过人，武力小幅提升"),
    ],
    "谋略": [
        ("奇谋", "出奇制胜，谋略小幅提升"),
        ("巧思", "巧用条件，谋略小幅提升"),
        ("远略", "着眼长远，谋略小幅提升"),
        ("明察", "洞察局势，谋略小幅提升"),
        ("连环", "环环相扣，谋略小幅提升"),
        ("筹策", "运筹谋划，谋略小幅提升"),
    ],
    "统率": [
        ("坚守", "稳守阵地，统率小幅提升"),
        ("统御", "镇定指挥，统率小幅提升"),
        ("号令", "令行禁止，统率小幅提升"),
        ("安抚", "收拢人心，统率小幅提升"),
        ("镇定", "处变不惊，统率小幅提升"),
        ("持重", "稳扎稳打，统率小幅提升"),
    ],
}
ATTR_ORDER = ["武力", "谋略", "统率"]
COMMON_VALUE = 0.08  # 通用技能加成，仅用于养成页展示

# ---------------------------------------------------------------- 传说专属技
# (英雄, 技能名, 主属性, 加成值, 典故, 一句话效果, 定位)
LEGENDARY_SKILLS = [
    ("黄帝", "指南破雾", "统率", 0.25, "涿鹿之战造指南车辨方向，破蚩尤迷雾", "迷雾中辨明方向，全军统率提升", "统率型·战场辨识"),
    ("炎帝", "神农尝草", "谋略", 0.25, "神农尝百草，辨识药性与五谷", "识草木之性，谋略与辨识提升", "谋略型·辨识"),
    ("秦始皇", "书同文轨", "统率", 0.30, "统一文字、度量衡与车轨，巩固大一统", "制度一统，统率与全局加成提升", "统率型·全局"),
    ("项羽", "破釜沉舟", "武力", 0.30, "巨鹿之战凿沉渡船、打破炊具，以必死决心破秦", "决死一击，武力大幅提升", "武力型·爆发"),
    ("刘邦", "约法三章", "谋略", 0.28, "入关中约法三章，收拢民心", "以德收心，谋略与人心加成提升", "谋略型·人心"),
    ("诸葛亮", "八阵图", "谋略", 0.30, "推演兵法，作八阵图", "运筹布阵，谋略大幅提升", "谋略型·布阵"),
    ("李世民", "玄甲陷阵", "武力", 0.30, "虎牢关率玄甲军一战擒两王", "精骑突击，武力大幅提升", "武力型·突击"),
    ("武则天", "殿试选才", "谋略", 0.28, "开创殿试，亲自选拔人才", "慧眼识才，谋略与识人加成提升", "谋略型·识人"),
    ("成吉思汗", "蒙古铁骑", "武力", 0.30, "野狐岭以骑兵战术破金军", "骑射机动，武力大幅提升", "武力型·机动"),
    ("朱元璋", "高筑广积", "统率", 0.28, "采纳'高筑墙、广积粮、缓称王'之策", "稳扎稳打，统率与经营加成提升", "统率型·经营"),
    ("郑成功", "跨海登台", "统率", 0.30, "率舟师跨海登陆，驱逐荷兰殖民者收复台湾", "跨海用兵，统率大幅提升", "统率型·水战"),
    ("康熙帝", "雅克萨反击", "武力", 0.28, "组织雅克萨自卫反击，捍卫边疆", "御侮安边，武力与守土加成提升", "武力型·守土"),
    ("吕布", "辕门射戟", "武力", 0.30, "营门竖戟，一箭射中戟尖退纪灵之兵", "一箭退敌，武力大幅提升；但谋略 -5%（有勇无谋）", "武力型·神射·有勇无谋"),
]

# ---------------------------------------------------------------- 品质分档
TIER_HEROES = {
    "传说": ["黄帝", "炎帝", "秦始皇", "项羽", "刘邦", "吕布", "诸葛亮", "李世民", "武则天", "成吉思汗", "朱元璋", "郑成功", "康熙帝"],
    "史诗": ["女娲", "大禹", "姜尚", "周公旦", "齐桓公", "管仲", "晋文公", "勾践", "商鞅", "白起", "卫青", "霍去病", "曹操", "周瑜", "谢安", "杨坚", "李靖", "郭子仪", "赵匡胤", "戚继光", "郑和", "朱棣", "文天祥", "于谦"],
    "稀有": ["嫘祖", "蚩尤", "启", "少康", "商汤", "妇好", "曹刿", "宋襄公", "楚庄王", "阖闾", "西施", "孙膑", "田忌", "赵武灵王", "苏秦", "乐毅", "廉颇", "李牧", "蒙恬", "陈胜", "韩信", "吕雉", "张骞", "班超", "王昭君", "刘秀", "窦宪", "班昭", "蔡文姬", "貂蝉"],
    "常见": ["妲己", "妹喜", "许穆夫人", "宣太后", "吴广", "周亚夫", "荀灌娘", "谢道韫", "祖逖", "花木兰", "冼夫人", "冯太后", "陈庆之", "平阳公主", "杨玉环", "文成公主", "柴荣", "杨业", "李清照", "梁红玉", "杨妙真", "马皇后", "秦良玉", "海瑞", "张居正", "努尔哈赤", "袁崇焕", "孝庄太后", "王贞仪", "慈禧"],
}

# ---------------------------------------------------------------- 主属性定位
# 传说 13 位取专属技主属性；其余按历史定位人工标定（武将=武力，谋臣=谋略，君王=统率）
MAIN_ATTR = {
    # 史诗
    "女娲": "谋略", "大禹": "统率", "姜尚": "谋略", "周公旦": "谋略", "齐桓公": "统率", "管仲": "谋略",
    "晋文公": "统率", "勾践": "谋略", "商鞅": "谋略", "白起": "武力", "卫青": "武力", "霍去病": "武力",
    "曹操": "谋略", "周瑜": "谋略", "谢安": "谋略", "杨坚": "统率", "李靖": "武力", "郭子仪": "统率",
    "赵匡胤": "武力", "戚继光": "武力", "郑和": "统率", "朱棣": "武力", "文天祥": "统率", "于谦": "统率",
    # 稀有
    "嫘祖": "谋略", "蚩尤": "武力", "启": "统率", "少康": "统率", "商汤": "统率", "妇好": "武力",
    "曹刿": "谋略", "宋襄公": "武力", "楚庄王": "武力", "阖闾": "武力", "西施": "谋略", "孙膑": "谋略",
    "田忌": "统率", "赵武灵王": "武力", "苏秦": "谋略", "乐毅": "武力", "廉颇": "武力", "李牧": "武力",
    "蒙恬": "武力", "陈胜": "统率", "韩信": "武力", "吕雉": "谋略", "张骞": "谋略", "班超": "武力",
    "王昭君": "谋略", "刘秀": "统率", "窦宪": "武力", "班昭": "谋略", "蔡文姬": "谋略", "貂蝉": "谋略",
    # 常见
    "妲己": "谋略", "妹喜": "谋略", "许穆夫人": "谋略", "宣太后": "谋略", "吴广": "武力", "周亚夫": "武力",
    "荀灌娘": "武力", "谢道韫": "谋略", "祖逖": "武力", "花木兰": "武力", "冼夫人": "统率", "冯太后": "统率",
    "陈庆之": "武力", "平阳公主": "武力", "杨玉环": "谋略", "文成公主": "谋略", "柴荣": "统率", "杨业": "武力",
    "李清照": "谋略", "梁红玉": "武力", "杨妙真": "武力", "马皇后": "谋略", "秦良玉": "武力", "海瑞": "谋略",
    "张居正": "谋略", "努尔哈赤": "武力", "袁崇焕": "统率", "孝庄太后": "谋略", "王贞仪": "谋略", "慈禧": "谋略",
}
for _hero, _name, _attr, *_ in LEGENDARY_SKILLS:
    MAIN_ATTR[_hero] = _attr


def build():
    # 传说专属技能表
    legendary = []
    for idx, (hero, name, attr, value, story, effect, role) in enumerate(LEGENDARY_SKILLS, start=1):
        legendary.append({
            "id": f"SK{idx:03d}",
            "hero": hero,
            "tier": "传说",
            "name": name,
            "mainAttr": attr,
            "value": value,
            "attribution": story,
            "effect": effect,
            "role": role,
            "unlockLevel": 1,
            "penalty": ["谋略", -0.05] if hero == "吕布" else None,
        })

    legendary_by_hero = {s["hero"]: s for s in legendary}

    # 通用技能池展开（带 id 与说明）
    pool = []
    for attr in ATTR_ORDER:
        for idx, (name, desc) in enumerate(COMMON_POOL[attr], start=1):
            pool.append({
                "id": f"GS_{attr}_{idx}",
                "name": name,
                "attr": attr,
                "value": COMMON_VALUE,
                "desc": desc,
            })

    # 每位英雄的技能列表：主 → 次 → 第三属性，按英雄序号轮换池内条目
    hero_skills = {}
    hero_names = [n for tier in ["传说", "稀有", "史诗", "常见"] for n in TIER_HEROES[tier]]
    tier_of = {n: t for t, names in TIER_HEROES.items() for n in names}

    for order, hero in enumerate(hero_names):
        tier = tier_of[hero]
        count = TIER_SKILL_COUNT[tier]
        main = MAIN_ATTR[hero]
        # 属性顺序：主属性 → 顺时针下一属性 → 再下一属性
        start = ATTR_ORDER.index(main)
        attr_seq = [ATTR_ORDER[(start + i) % 3] for i in range(3)]
        skills = []
        for slot, attr in enumerate(attr_seq[:count], start=1):
            candidates = [s for s in pool if s["attr"] == attr]
            pick = candidates[order % len(candidates)]
            skills.append({
                "slot": slot,
                "id": pick["id"],
                "name": pick["name"],
                "kind": "通用",
                "attr": attr,
                "value": pick["value"],
                "desc": pick["desc"],
                "unlockStar": TIER_UNLOCK_STARS[tier][slot - 1],
            })
        if tier == "传说":
            s = legendary_by_hero[hero]
            skills.append({
                "slot": 4,
                "id": s["id"],
                "name": s["name"],
                "kind": "专属",
                "attr": s["mainAttr"],
                "value": s["value"],
                "desc": s["effect"],
                "attribution": s["attribution"],
                "role": s["role"],
                "penalty": s["penalty"],
                "unlockStar": TIER_UNLOCK_STARS[tier][3],
            })
        hero_skills[hero] = skills

    return {
        "tierSkillCount": TIER_SKILL_COUNT,
        "tierUnlockStars": TIER_UNLOCK_STARS,
        "notes": "技能数量按品质递增；传说第 4 技能为典故专属技。通用技能加成仅用于养成页展示，Boss 战招式倍率统一，避免数值膨胀。",
        "commonSkillPool": pool,
        "legendarySkills": legendary,
        "heroSkills": hero_skills,
    }


def write_doc(data):
    """生成技能体系文档，与 JSON 同步，避免重跑脚本后文档脱节。"""
    doc = ROOT / "docs" / "V2传说英雄专属技能清单.md"
    lines = [
        "# 上下五千年 V2 · 英雄技能体系（全英雄分档）",
        "",
        "> 状态：已落地　|　数据文件：`assets/data/hero_skills.json`　|　生成脚本：`scripts/hero_skills.py`",
        "> 文件名沿用旧称《传说英雄专属技能清单》，本版已扩展为 97 位全英雄技能体系。",
        "",
        "## 一、按品质分档的技能数量（用户建议）",
        "",
        "| 品质 | 技能数 | 构成 | 解锁节奏 |",
        "|---|---|---|---|",
        "| 常见 | 1 | 通用技能 ×1 | 收集即得（1 星） |",
        "| 稀有 | 2 | 通用技能 ×2 | 1 星 / 3 星各解锁 1 个 |",
        "| 史诗 | 3 | 通用技能 ×3 | 1 星 / 3 星 / 5 星各解锁 1 个 |",
        "| 传说 | 4 | 通用技能 ×3 + 典故专属技 ×1 | 前 3 个 1/3/5 星；第 4 专属技收集即得 |",
        "",
        "- 每位英雄按「主属性 → 次属性 → 第三属性」取通用技能，主属性由历史定位标定，组合不雷同。",
        "- 通用技能加成 +8%，仅用于养成页三维展示；Boss 战招式倍率统一，技能加成不叠加到伤害公式，保持已验证的数值平衡。",
        "- 传说第 4 技能源自历史典故，是传说档的核心收藏价值；吕布保留「有勇无谋」惩罚，不美化警示人物。",
        "",
        "## 二、通用技能池（18 个）",
        "",
        "| 属性 | 技能 | 一句话效果 |",
        "|---|---|---|",
    ]
    for s in data["commonSkillPool"]:
        lines.append(f"| {s['attr']} | {s['name']} | {s['desc']} |")
    lines += [
        "",
        "## 三、13 位传说英雄专属技能（第 4 技能）",
        "",
        "| 英雄 | 技能名 | 主属性 | 加成 | 典故出处 | 一句话效果 |",
        "|---|---|---|---|---|---|",
    ]
    for s in data["legendarySkills"]:
        penalty = f"，谋略 -5%" if s["penalty"] else ""
        lines.append(
            f"| {s['hero']} | {s['name']} | {s['mainAttr']} | {s['mainAttr']} +{s['value']:.0%}{penalty} | "
            f"{s['attribution']} | {s['effect']} |"
        )
    lines += [
        "",
        "## 四、97 位英雄技能分配一览",
        "",
        "| 英雄 | 品质 | 技能 1 | 技能 2 | 技能 3 | 技能 4（专属） |",
        "|---|---|---|---|---|---|",
    ]
    for hero, skills in data["heroSkills"].items():
        tier = next(t for t, names in TIER_HEROES.items() if hero in names)
        cells = [f"{s['name']}（{s['attr']}）" for s in skills if s["kind"] == "通用"]
        cells += [f"{s['name']}（{s['attr']}）" for s in skills if s["kind"] == "专属"]
        while len(cells) < 4:
            cells.append("—")
        lines.append(f"| {hero} | {tier} | " + " | ".join(cells) + " |")
    lines += [
        "",
        "## 五、校验结果",
        "",
        "- 97 位英雄技能数量与品质严格对应：常见 1 / 稀有 2 / 史诗 3 / 传说 4。",
        "- 13 位传说英雄第 4 技能均为典故专属技，与 `legendarySkills` 一一对应。",
        "- 通用技能池 18 个（武力/谋略/统率各 6 个），按主属性轮转分配，无空缺。",
        "- 吕布身份口径：史实人物 · 警示人物；武力 +30%、谋略 -5%，技能说明点明「有勇无谋」。",
    ]
    doc.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"写入文档: {doc}")


def main():
    data = build()
    out = ROOT / "assets" / "data" / "hero_skills.json"
    out.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

    # 校验
    assert sum(len(v) for v in TIER_HEROES.values()) == 97, "品质分档不是 97 位"
    assert len(data["heroSkills"]) == 97, "技能映射不是 97 位"
    assert len(data["legendarySkills"]) == 13, "专属技能不是 13 个"
    for hero, skills in data["heroSkills"].items():
        tier = next(t for t, names in TIER_HEROES.items() if hero in names)
        assert len(skills) == TIER_SKILL_COUNT[tier], f"{hero} 技能数异常"
        assert [s["slot"] for s in skills] == list(range(1, len(skills) + 1)), f"{hero} 槽位异常"
        if tier == "传说":
            assert skills[3]["kind"] == "专属" and skills[3]["id"].startswith("SK"), f"{hero} 第4技能非专属"
        else:
            assert all(s["kind"] == "通用" for s in skills), f"{hero} 出现非通用技能"

    write_doc(data)
    print(f"写入: {out}")
    print("品质技能数:", TIER_SKILL_COUNT)
    print("通用技能池:", len(data["commonSkillPool"]), "个；专属技能:", len(data["legendarySkills"]), "个")
    print("校验通过：97 位英雄技能数量与品质一致，传说第 4 技能均为专属技")


if __name__ == "__main__":
    main()
