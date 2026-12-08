"""压缩英雄插画，减小 APK 体积（打包前在有 Pillow 的环境运行）。

96 张 1024x1024 原图约 126 MB，直接进 APK 过大。
本脚本原地把 L001.png~L096.png 缩放到 512x512 并重新压缩 PNG，
文件名保持不变，因此无需改动 levels.json / hero_cards.json / pubspec.yaml。

运行：
    pip install Pillow
    python3 scripts/optimize_images.py [目标边长，默认 512]

说明：App 内 HeroImage 显示尺寸仅 96~160 逻辑像素，512x512 足够清晰。
如需保留高清母版，请先备份 assets/images/heroes/ 目录再运行。
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IMG_DIR = ROOT / "assets" / "images" / "heroes"


def main():
    try:
        from PIL import Image
    except ImportError:
        raise SystemExit(
            "缺少 Pillow，请先执行：pip install Pillow\n"
            "当前环境无法压缩，请原样保留 1024x1024 图片。"
        )

    edge = int(sys.argv[1]) if len(sys.argv) > 1 else 512
    images = sorted(IMG_DIR.glob("L*.png"))
    before = sum(p.stat().st_size for p in images)

    for path in images:
        with Image.open(path) as im:
            im = im.convert("RGBA")
            im = im.resize((edge, edge), Image.LANCZOS)
            im.save(path, "PNG", optimize=True)

    after = sum(p.stat().st_size for p in images)
    print(f"已压缩 {len(images)} 张到 {edge}x{edge}")
    print(f"{before / 1024 / 1024:.1f} MB -> {after / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
