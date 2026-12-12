"""Generates FrameSnap brand PNGs (app icon, adaptive foreground, splash).

Pure-stdlib PNG writer: draws the aperture mark pixel by pixel so the assets
are reproducible and need no image library. Run: python3 tool/generate_brand_assets.py
"""
import math, struct, zlib, os

def write_png(path, w, h, pixel):
    # pixel(x, y) -> (r, g, b, a)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(pixel(x, y))
    def chunk(tag, data):
        c = struct.pack('>I', len(data)) + tag + data
        return c + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(bytes(raw), 9))
    png += chunk(b'IEND', b'')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'wb').write(png)
    print(path, len(png), 'bytes')

def inside_rounded(x, y, x0, y0, x1, y1, r):
    if x < x0 or x > x1 or y < y0 or y > y1: return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r

def make_icon(size, inset_frac, path, bg):
    def pixel(x, y):
        m = size * inset_frac
        x0, y0, x1, y1, r = m, m, size - m, size - m, size * 0.24
        if not inside_rounded(x, y, x0, y0, x1, y1, r):
            return bg
        # diagonal gradient #5B9BFF -> #2F66D6
        t = (x + y) / (2 * size)
        cr = int(0x5B + (0x2F - 0x5B) * t); cg = int(0x9B + (0x66 - 0x9B) * t); cb = int(0xFF + (0xD6 - 0xFF) * t)
        cx = cy = size / 2
        d = math.hypot(x - cx, y - cy)
        ring_r = size * 0.205
        if abs(d - ring_r) < size * 0.045:
            return (255, 255, 255, 255)
        if d < size * 0.055:
            return (255, 255, 255, 255)
        # amber dot at upper right of the ring (capture accent)
        ax, ay = cx + size * 0.145, cy - size * 0.145
        if math.hypot(x - ax, y - ay) < size * 0.038:
            return (0xFF, 0xB0, 0x20, 255)
        # play triangle in lower area of lens
        # triangle vertices around center-right
        px = x - cx; py = y - cy
        if -size*0.02 < px < size*0.11 and abs(py) < size*0.055 - px*0.45:
            return (255, 255, 255, 255)
        return (cr, cg, cb, 255)
    write_png(path, size, size, pixel)

os.chdir(os.path.join(os.path.dirname(__file__), '..'))
dark = (0x0D, 0x0F, 0x14, 255)
# 1024 launcher icon (full-bleed dark, glyph inset)
make_icon(1024, 0.10, 'assets/images/app_icon.png', dark)
# Adaptive foreground: safe-zone glyph on transparent (Flutter crops masks);
# we draw on the brand dark so masks look intentional on every OEM.
make_icon(1024, 0.22, 'assets/images/app_icon_foreground.png', (0,0,0,0))
# Splash: 512 square, dark bg, centered mark
make_icon(512, 0.30, 'assets/images/splash.png', dark)
print('done')
