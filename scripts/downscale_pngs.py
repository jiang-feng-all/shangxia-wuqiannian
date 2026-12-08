"""纯标准库 PNG 降采样：把 1024x1024 英雄插画缩小到 512x512。

本机无 Pillow/ImageMagick，故用 zlib 自行实现 PNG 解码 + 2x2 盒式降采样 + 重新编码。
输出文件名不变（L001.png~L096.png），无需改动任何数据引用。

运行：python3 scripts/downscale_pngs.py [目标边长，默认 512]
"""

import struct
import sys
import zlib
from pathlib import Path

IMG_DIR = Path(__file__).resolve().parent.parent / "assets" / "images" / "heroes"
SIGNATURE = b"\x89PNG\r\n\x1a\n"


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def read_png(path):
    data = path.read_bytes()
    if data[:8] != SIGNATURE:
        raise ValueError(f"非 PNG 文件: {path}")
    pos, idat, meta = 8, bytearray(), None
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        ctype = data[pos + 4:pos + 8]
        body = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            w, h, depth, color, comp, filt, interlace = struct.unpack(
                ">IIBBBBB", body
            )
            if depth != 8 or interlace != 0 or color not in (2, 6):
                raise ValueError(f"不支持的 PNG 格式: {path} color={color} depth={depth}")
            meta = (w, h, color)
        elif ctype == b"IDAT":
            idat.extend(body)
        elif ctype == b"IEND":
            break
    w, h, color = meta
    bpp = 3 if color == 2 else 4
    raw = zlib.decompress(bytes(idat))
    stride = w * bpp
    rows, prev, pos = [], bytearray(stride), 0
    for _ in range(h):
        ft = raw[pos]
        pos += 1
        cur = bytearray(raw[pos:pos + stride])
        pos += stride
        if ft == 1:
            for i in range(bpp, stride):
                cur[i] = (cur[i] + cur[i - bpp]) & 255
        elif ft == 2:
            for i in range(stride):
                cur[i] = (cur[i] + prev[i]) & 255
        elif ft == 3:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                cur[i] = (cur[i] + ((a + prev[i]) >> 1)) & 255
        elif ft == 4:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                c = prev[i - bpp] if i >= bpp else 0
                cur[i] = (cur[i] + _paeth(a, prev[i], c)) & 255
        elif ft != 0:
            raise ValueError(f"未知 filter type {ft}")
        rows.append(cur)
        prev = cur
    return w, h, color, bpp, rows


def _chunk(ctype, body):
    return (
        struct.pack(">I", len(body))
        + ctype
        + body
        + struct.pack(">I", zlib.crc32(ctype + body) & 0xFFFFFFFF)
    )


def write_png(path, w, h, color, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)
        raw.extend(row)
    data = (
        SIGNATURE
        + _chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, color, 0, 0, 0))
        + _chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + _chunk(b"IEND", b"")
    )
    path.write_bytes(data)


def downscale(rows, w, h, bpp, factor=2):
    nw, nh = w // factor, h // factor
    out = []
    for y in range(nh):
        top, bottom = rows[y * factor], rows[y * factor + 1]
        new_row = bytearray(nw * bpp)
        for x in range(nw):
            for c in range(bpp):
                i = (x * factor) * bpp + c
                total = 0
                for dy in range(factor):
                    src = top if dy == 0 else bottom
                    for dx in range(factor):
                        total += src[i + dx * bpp]
                new_row[x * bpp + c] = total // (factor * factor)
        out.append(new_row)
    return nw, nh, out


def main():
    edge = int(sys.argv[1]) if len(sys.argv) > 1 else 512
    images = sorted(IMG_DIR.glob("L*.png"))
    if not images:
        raise SystemExit("未找到英雄插画")
    before = sum(p.stat().st_size for p in images)

    for path in images:
        w, h, color, bpp, rows = read_png(path)
        if w == edge and h == edge:
            continue
        factor = w // edge
        if factor < 1 or w % factor != 0:
            raise SystemExit(f"{path.name} 尺寸 {w} 无法整除到 {edge}")
        nw, nh, small = downscale(rows, w, h, bpp, factor)
        write_png(path, nw, nh, color, small)

        # 校验：重新解码确认尺寸与非空像素
        vw, vh, _, _, vrows = read_png(path)
        if (vw, vh) != (edge, edge) or not any(vrows[0]):
            raise SystemExit(f"{path.name} 降采样后校验失败")

    after = sum(p.stat().st_size for p in images)
    print(f"已降采样 {len(images)} 张到 {edge}x{edge}")
    print(f"体积：{before / 1024 / 1024:.1f} MB -> {after / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
