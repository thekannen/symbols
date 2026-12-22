"""Draws symbols/icon.png, the mod's 64x64 icon: a tree on land beside the
sea. Our own drawing, no Wonderdraft art. Python's standard library only.

    python tools/make_icon.py
"""
import math
import struct
import zlib
from pathlib import Path

SIZE = 64
SAMPLES = 6  # points per pixel, each way, for smooth edges
OUT = Path(__file__).resolve().parent.parent / "symbols" / "icon.png"

EDGE = (92, 70, 48)
PAPER = (233, 218, 186)
SEA = (62, 124, 178)
WAVE = (190, 216, 232)
LEAF = (86, 128, 74)
TRUNK = (120, 80, 46)


def in_sheet(x, y, inset):
    """Inside the rounded sheet, `inset` pixels in from its edge."""
    low, high, radius = 4 + inset, 60 - inset, max(6 - inset, 1)
    dx = max(low + radius - x, x - (high - radius), 0)
    dy = max(low + radius - y, y - (high - radius), 0)
    return math.hypot(dx, dy) <= radius


def in_tree(x, y, grow):
    """One of three stacked triangles: (top, bottom, half width)."""
    for top, bottom, half in ((11, 25, 9), (18, 34, 12), (26, 44, 13.5)):
        if top - 1.6 * grow <= y <= bottom + grow:
            if abs(x - 24) <= half * (y - top) / (bottom - top) + 1.4 * grow:
                return True
    return False


def colour(x, y):
    """The colour at a point, or None outside the sheet."""
    if not in_sheet(x, y, 0):
        return None
    if not in_sheet(x, y, 3):
        return EDGE
    if in_tree(x, y, 0):
        return LEAF
    if in_tree(x, y, 2) or (abs(x - 24) <= 5 and 44 <= y <= 53):
        return TRUNK if abs(x - 24) <= 3 and y > 46 else EDGE
    coast = 44 + 2.5 * math.sin(y / 6)
    if x > coast + 1.2:
        for wave in (18, 30, 42):
            if 49 < x < 56 and abs(y - wave - 1.5 * math.sin(x * 0.9)) < 1.1:
                return WAVE
        return SEA
    return EDGE if x > coast - 1.2 else PAPER


def pixel(px, py):
    seen = []
    for i in range(SAMPLES * SAMPLES):
        x = px + (i % SAMPLES + 0.5) / SAMPLES
        y = py + (i // SAMPLES + 0.5) / SAMPLES
        c = colour(x, y)
        if c:
            seen.append(c)
    if not seen:
        return bytes(4)
    rgb = [round(sum(c[k] for c in seen) / len(seen)) for k in range(3)]
    return bytes(rgb + [round(255 * len(seen) / SAMPLES**2)])


def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))


def main():
    rows = b"".join(b"\0" + b"".join(pixel(x, y) for x in range(SIZE)) for y in range(SIZE))
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    OUT.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(rows, 9))
        + chunk(b"IEND", b"")
    )
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
