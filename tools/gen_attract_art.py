#!/usr/bin/env python3
"""
Extract the Enhanced version's attract artwork for the C64: the full-screen
picture and the four frames of the waving "HI SCORE" flag.

Both are drawn by code in sideways RAM bank 5 (disc file MCRsr5, entry
$8000, Y = 0 picture, 4 flag set-up, 6 next flag frame), so that code is
run and the BBC screen at $5800 read back. MODE 5 and C64 multicolor share
the cell layout; only the pixel bits are repacked (bbc_gfx_to_c64.py).

Usage: gen_attract_art.py PICTURE_OUT FLAG_OUT

PICTURE_OUT: 200 of the picture's lines as a C64 bitmap, with a white
line top and bottom, compressed:
  n < 128: n+1 literal bytes follow
  n >= 128: copy (n & 127) + 3 bytes from the offset (2 bytes) back
  $FF $00 $00: end
FLAG_OUT: 4 frames of 3 rows by 6 character cells.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from bbc_gfx_to_c64 import convert_bytes
import radtools                     # rad-tools: common/sim6502.py (the 6502) and pack/lzrun.py (the compressor, also used by pack_gfx.py)
from sim6502 import CPU
from lzrun import compress, expand

BANK = os.path.join(HERE, "..", "disasm/enhanced/raw/36_MCRsr5")
SCREEN = 0x5800
FIRST_LINE = 25             # the picture is on lines 24-226 of 256
FLAG_COL, FLAG_COLS, FLAG_ROWS, FLAG_FRAMES = 32, 6, 3, 4


def draw(cpu, y):
    cpu.pc, cpu.sp, cpu.x, cpu.y = 0x8000, 0xF0, 5, y
    cpu.push(0xFF)
    cpu.push(0xFE)
    for _ in range(5_000_000):
        if cpu.pc == 0xFFFF:
            return
        if cpu.pc >= 0xC000:            # MOS calls (vsync, VDU): ignore
            cpu.rts()
            continue
        cpu.step()
    raise RuntimeError("bank 5 routine did not return")


def main():
    picture_out, flag_out = sys.argv[1:3]
    mem = bytearray(65536)
    bank = open(BANK, "rb").read()
    mem[0x8000:0x8000 + len(bank)] = bank
    cpu = CPU(mem)

    draw(cpu, 0)
    bitmap = bytearray()
    for row in range(25):
        for col in range(40):
            for line in range(8):
                y = FIRST_LINE + row * 8 + line
                bitmap.append(mem[SCREEN + (y // 8) * 320 + col * 8 + (y & 7)])
    if sum(1 for b in bitmap if b) < 4000:
        sys.exit("the picture was not drawn")
    bitmap = bytearray(convert_bytes(bytes(bitmap)))
    # 200 lines of the original's 203 fit: a white line (pixel 1) at the
    # top and bottom stands in for the frame that is lost.
    for col in range(40):
        bitmap[col * 8] = 0x55
        bitmap[(24 * 40 + col) * 8 + 7] = 0x55
    bitmap = bytes(bitmap)
    packed = compress(bitmap)
    assert expand(packed) == bitmap

    mem[SCREEN:0x8000] = bytes(0x8000 - SCREEN)
    draw(cpu, 4)
    frames = []
    for _ in range(FLAG_FRAMES * 3):
        draw(cpu, 6)
        frame = bytearray()
        for row in range(FLAG_ROWS):
            start = SCREEN + row * 320 + FLAG_COL * 8
            frame += mem[start:start + FLAG_COLS * 8]
        frames.append(bytes(frame))
    cycle = frames[:FLAG_FRAMES]
    if len(set(cycle)) != FLAG_FRAMES or frames[FLAG_FRAMES:FLAG_FRAMES * 2] != cycle:
        sys.exit("the flag does not cycle through %d frames" % FLAG_FRAMES)

    with open(picture_out, "wb") as f:
        f.write(packed)
    with open(flag_out, "wb") as f:
        f.write(convert_bytes(b"".join(cycle)))
    print("%s: %d bytes (from 8000); %s: %d bytes"
          % (picture_out, len(packed), flag_out, FLAG_FRAMES * len(cycle[0])))


if __name__ == "__main__":
    main()
