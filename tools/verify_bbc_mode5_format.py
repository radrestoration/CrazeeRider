#!/usr/bin/env python3
"""
Verifies BBC MODE 5's pixel bit-packing by decoding object/O.DIGITS
(confirmed to be a 10-digit 0-9 font strip, 8x16px per digit, 20x2
cells) under two hypotheses and rendering both - the real format
should produce recognizable digit glyphs, a wrong guess should not.
Run once to re-confirm; see bbc_gfx_to_c64.py for the format this
established.

Usage: verify_bbc_mode5_format.py [output_dir]
"""
import sys
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DIGITS_PATH = os.path.join(HERE, "..", "object", "O.DIGITS")


def decode_interleaved(b):
    px = []
    for n in range(4):
        hi = (b >> (7 - n)) & 1
        lo = (b >> (3 - n)) & 1
        px.append((hi << 1) | lo)
    return px


def decode_sequential(b):
    return [(b >> 6) & 3, (b >> 4) & 3, (b >> 2) & 3, b & 3]


PALETTE = [(0, 0, 0), (255, 0, 0), (0, 255, 0), (255, 255, 255)]


def render(data, decode_fn, cells_wide, cells_tall, out_path, scale=6):
    px_w, px_h = cells_wide * 4, cells_tall * 8
    img = Image.new("RGB", (px_w, px_h), (64, 64, 64))
    pix = img.load()
    cell_i = 0
    for cy in range(cells_tall):
        for cx in range(cells_wide):
            base = cell_i * 8
            if base + 8 <= len(data):
                for sub in range(8):
                    for n, v in enumerate(decode_fn(data[base + sub])):
                        pix[cx * 4 + n, cy * 8 + sub] = PALETTE[v]
            cell_i += 1
    img.resize((px_w * scale, px_h * scale), Image.NEAREST).save(out_path)
    print(f"saved {out_path}")


if __name__ == "__main__":
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    data = open(DIGITS_PATH, "rb").read()
    render(data, decode_interleaved, 20, 2, os.path.join(out_dir, "verify_interleaved.png"))
    render(data, decode_sequential, 20, 2, os.path.join(out_dir, "verify_sequential.png"))
    print("interleaved should show '0123456789'; sequential should look like noise.")
