"""把 AI 生成的自动命名插画重命名为 L001.png ~ L096.png。

依据 scripts/hero_prompts.json 中的英雄名匹配文件名，确保与
levels.json / hero_cards.json 的 heroImage / image 字段一致。

运行：python3 scripts/rename_hero_images.py
"""

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IMG_DIR = ROOT / "assets" / "images" / "heroes"
PROMPTS = ROOT / "scripts" / "hero_prompts.json"


def main():
    prompts = json.loads(PROMPTS.read_text(encoding="utf-8"))
    generated = [
        p for p in IMG_DIR.glob("*.png")
        if not re.match(r"^L\d{3}\.png$", p.name)
    ]

    renamed = 0
    for level_id, info in prompts.items():
        name = info["name"]
        hits = [p for p in generated if name in p.name]
        if len(hits) != 1:
            raise SystemExit(f"{level_id} {name} 匹配到 {len(hits)} 张图，无法重命名")
        target = IMG_DIR / f"{level_id}.png"
        if target.exists():
            target.unlink()
        shutil.move(str(hits[0]), str(target))
        generated.remove(hits[0])
        renamed += 1

    # 清理遗留占位图
    for p in generated:
        p.unlink()

    final = sorted(IMG_DIR.glob("L*.png"))
    if len(final) != 96:
        raise SystemExit(f"最终图片数 {len(final)} != 96")

    print(f"重命名完成：{renamed} 张 -> L001.png ~ L096.png")
    sizes = [p.stat().st_size for p in final]
    print(f"文件大小范围：{min(sizes) // 1024} KB ~ {max(sizes) // 1024} KB")
    print(f"总大小：{sum(sizes) // 1024 // 1024} MB")


if __name__ == "__main__":
    main()
