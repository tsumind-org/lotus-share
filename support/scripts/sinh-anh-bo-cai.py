#!/usr/bin/env python3
"""Sinh ảnh trình thuật sĩ Inno Setup (BMP 24-bit, nền trắng) từ logo Lotus Share.

Không cần thư viện ngoài. Logo đặt giữa, giữ nguyên tỉ lệ (không cắt, không méo), thu nhỏ bằng lấy trung bình vùng.
Dùng: python3 support/scripts/sinh-anh-bo-cai.py [--xem <thư mục>]   (--xem: ghi thêm bản PNG để nhìn thử)
"""
import struct, sys, zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NGUON = ROOT / 'support/brand/lotus-share/logo-1024.png'
DICH = ROOT / 'support/brand/lotus-share/bo-cai'
LARGE = [(164, 314), (202, 386), (269, 515), (336, 643), (430, 824)]
SMALL = [58, 77, 97, 124]


def doc_png(p):
    d = p.read_bytes()
    pos, idat = 8, b''
    while pos < len(d):
        n, t = struct.unpack('>I4s', d[pos:pos + 8])
        body = d[pos + 8:pos + 8 + n]
        if t == b'IHDR':
            w, h, bd, ct, _, _, il = struct.unpack('>IIBBBBB', body)
            assert (bd, ct, il) == (8, 6, 0), 'cần PNG RGBA 8-bit không đan xen'
        elif t == b'IDAT':
            idat += body
        pos += 12 + n
    raw, bpp, stride = zlib.decompress(idat), 4, w * 4
    out, prev = bytearray(), bytearray(stride)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0
            b = prev[i]
            c = prev[i - bpp] if i >= bpp else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        out += line
        prev = line
    return w, h, out


def tren_nen_trang(w, h, rgba):
    rgb = bytearray(w * h * 3)
    for i in range(w * h):
        r, g, b, a = rgba[i * 4:i * 4 + 4]
        rgb[i * 3] = (r * a + 255 * (255 - a) + 127) // 255
        rgb[i * 3 + 1] = (g * a + 255 * (255 - a) + 127) // 255
        rgb[i * 3 + 2] = (b * a + 255 * (255 - a) + 127) // 255
    return rgb


def thu_nho(w, h, rgb, nw, nh):
    """Lấy trung bình vùng (có trọng số phần lẻ) từ w x h về nw x nh."""
    out = bytearray(nw * nh * 3)
    sx, sy = w / nw, h / nh
    for y in range(nh):
        y0, y1 = y * sy, (y + 1) * sy
        for x in range(nw):
            x0, x1 = x * sx, (x + 1) * sx
            acc, tot = [0.0, 0.0, 0.0], 0.0
            for yy in range(int(y0), min(h, int(y1) + 1)):
                wy = min(yy + 1, y1) - max(yy, y0)
                if wy <= 0: continue
                for xx in range(int(x0), min(w, int(x1) + 1)):
                    wx = min(xx + 1, x1) - max(xx, x0)
                    if wx <= 0: continue
                    k, o = wx * wy, (yy * w + xx) * 3
                    acc[0] += rgb[o] * k; acc[1] += rgb[o + 1] * k; acc[2] += rgb[o + 2] * k
                    tot += k
            o = (y * nw + x) * 3
            out[o:o + 3] = bytes(int(round(c / tot)) for c in acc)
    return out


def canvas(w, h, side, cy, logo):
    buf = bytearray(b'\xff' * (w * h * 3))
    left = (w - side) // 2
    top = max(0, min(h - side, round(h * cy - side / 2)))
    for y in range(side):
        o = ((top + y) * w + left) * 3
        buf[o:o + side * 3] = logo[y * side * 3:(y + 1) * side * 3]
    return buf


def bmp24(w, h, rgb):
    stride = (w * 3 + 3) // 4 * 4
    body = bytearray(stride * h)
    for y in range(h):
        row = (h - 1 - y) * stride
        for x in range(w):
            s = (y * w + x) * 3
            body[row + x * 3:row + x * 3 + 3] = bytes((rgb[s + 2], rgb[s + 1], rgb[s]))
    hd = b'BM' + struct.pack('<IHHI', 54 + len(body), 0, 0, 54)
    hd += struct.pack('<IiiHHIIiiII', 40, w, h, 1, 24, 0, len(body), 2835, 2835, 0, 0)
    return hd + bytes(body)


def png(w, h, rgb):
    raw = b''.join(b'\0' + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b'')


def main():
    xem = Path(sys.argv[sys.argv.index('--xem') + 1]) if '--xem' in sys.argv else None
    w, h, rgba = doc_png(NGUON)
    nen = tren_nen_trang(w, h, rgba)
    DICH.mkdir(parents=True, exist_ok=True)
    jobs = [(f'wizard-large-{a}x{b}', a, b, round(min(a, b) * 0.73), 0.31) for a, b in LARGE]
    jobs += [(f'wizard-small-{s}x{s}', s, s, round(s * 0.86), 0.5) for s in SMALL]
    for ten, a, b, side, cy in jobs:
        img = canvas(a, b, side, cy, thu_nho(w, h, nen, side, side))
        (DICH / f'{ten}.bmp').write_bytes(bmp24(a, b, img))
        if xem:
            xem.mkdir(parents=True, exist_ok=True)
            (xem / f'{ten}.png').write_bytes(png(a, b, img))
        print(ten)


main()
