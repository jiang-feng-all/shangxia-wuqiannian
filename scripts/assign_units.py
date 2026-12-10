# -*- coding: utf-8 -*-
"""V3 英雄兵种分配：步兵 / 骑兵 / 弓兵。

规则：
1. 默认按主属性映射：武力→骑兵、谋略→弓兵、统率→步兵。
2. 典故覆盖表：按历史典故纠正明显不符者（长平白起、鸳鸯阵戚继光归步兵；
   霍去病、成吉思汗等以骑战著称者归骑兵；辕门射戟吕布归弓兵）。
3. 蚩尤（Boss）主将设为步兵，并率 30 名混编小兵：骑兵 10 / 步兵 10 / 弓兵 10（不影响数值）。

兵种仅用于图鉴/选将/动画小兵外观展示，不参与 Boss 战数值计算，避免破坏已验证的平衡。

运行：python3 scripts/assign_units.py
输出：hero_cards.json 增 unitType；daily_boss.json 的 boss 增 unitType 与 unitComposition。
"""

import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data"

# 主属性默认映射
BY_ATTR = {"武力": "骑兵", "谋略": "弓兵", "统率": "步兵"}

# 典故覆盖：英雄 → (兵种, 依据)
OVERRIDES = {
    # 改骑兵：以骑战/机动著称
    "霍去病": ("骑兵", "漠北骑兵奔袭，封狼居胥"),
    "卫青": ("骑兵", "率骑兵奇袭龙城、漠北决战"),
    "李世民": ("骑兵", "玄甲精骑虎牢关陷阵"),
    "成吉思汗": ("骑兵", "蒙古铁骑机动战术"),
    "赵武灵王": ("骑兵", "胡服骑射，改革骑兵"),
    "李靖": ("骑兵", "精骑夜袭阴山灭东突厥"),
    "郭子仪": ("骑兵", "朔方军骑战平定安史"),
    "窦宪": ("骑兵", "率骑北击匈奴，燕然勒功"),
    "班超": ("骑兵", "西域机动用兵"),
    "努尔哈赤": ("骑兵", "八旗铁骑起兵"),
    "朱棣": ("骑兵", "靖难之役骑兵突击"),
    "刘秀": ("骑兵", "昆阳之战骑兵突围"),
    "吕布": ("弓兵", "辕门射戟，一箭退敌"),
    "花木兰": ("骑兵", "北魏边塞骑兵从军"),
    "妇好": ("骑兵", "商代战车与骑兵征伐"),
    # 改步兵：以步兵/守城/阵战著称
    "白起": ("步兵", "长平之战步兵围歼赵军"),
    "韩信": ("步兵", "井陉背水一战，步兵列阵"),
    "戚继光": ("步兵", "鸳鸯阵步卒抗倭"),
    "周亚夫": ("步兵", "细柳营治军，步兵平七国之乱"),
    "廉颇": ("步兵", "赵国步兵坚壁拒秦"),
    "李牧": ("步兵", "雁门步兵伏击匈奴"),
    "蒙恬": ("步兵", "率步兵修筑长城拒匈奴"),
    "陈庆之": ("步兵", "白袍军七千北伐"),
    "平阳公主": ("步兵", "娘子军守卫关中"),
    "秦良玉": ("步兵", "白杆兵步卒征战"),
    "冼夫人": ("步兵", "岭南步军保境安民"),
    "吴广": ("步兵", "大泽乡起义步兵"),
    "杨业": ("步兵", "雁门关步兵守边"),
    "祖逖": ("步兵", "中流击楫，步兵北伐"),
    "梁红玉": ("步兵", "黄天荡水陆步军击鼓"),
    "杨妙真": ("步兵", "梨花枪步战"),
    "宋襄公": ("步兵", "泓水之战车步兵"),
    "阖闾": ("步兵", "吴国步军伐楚"),
    "楚庄王": ("步兵", "春秋车步军问鼎中原"),
    "于谦": ("步兵", "北京保卫战步兵守城"),
    "谢安": ("步兵", "淝水之战以步卒破前秦"),
    "袁崇焕": ("步兵", "宁远坚城守军"),
    "陈胜": ("步兵", "起义步兵首倡"),
    "勾践": ("步兵", "越国步兵卧薪尝胆"),
}


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def save(name, data):
    (DATA / name).write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    skills = load("hero_skills.json")
    cards = load("hero_cards.json")
    boss_data = load("daily_boss.json")

    main_attr = {h: ss[0]["attr"] for h, ss in skills["heroSkills"].items()}
    dist = Counter()
    for card in cards:
        name = card["name"]
        if name in OVERRIDES:
            unit, _ = OVERRIDES[name]
        else:
            unit = BY_ATTR.get(main_attr.get(name, "武力"), "步兵")
        card["unitType"] = unit
        dist[unit] += 1

    # Boss 主将设为步兵，率 30 名混编小兵（骑/步/弓各 10）
    boss_data["boss"]["unitType"] = "步兵"
    boss_data["boss"]["unitComposition"] = {"骑兵": 10, "步兵": 10, "弓兵": 10}

    save("hero_cards.json", cards)
    save("daily_boss.json", boss_data)

    # 校验
    assert len(cards) == 97
    assert all(c.get("unitType") in ("步兵", "骑兵", "弓兵") for c in cards)
    assert boss_data["boss"]["unitType"] == "步兵"
    comp = boss_data["boss"]["unitComposition"]
    assert comp == {"骑兵": 10, "步兵": 10, "弓兵": 10}
    assert sum(comp.values()) == 30
    print(f"兵种分配完成: {dict(dist)}  合计 {sum(dist.values())}")
    print(f"典故覆盖 {len(OVERRIDES)} 位，其余按主属性映射")
    print(f"Boss 蚩尤: 主将步兵，混编小兵 {comp} 共 {sum(comp.values())}")


if __name__ == "__main__":
    main()
