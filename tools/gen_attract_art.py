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
from mos6502 import CPU

BANK = os.path.join(HERE, "..", "disasm/enhanced/raw/36_MCRsr5")
SCREEN = 0x5800
FIRST_LINE = 25             # the picture is on lines 24-226 of 256
FLAG_COL, FLAG_COLS, FLAG_ROWS, FLAG_FRAMES = 32, 6, 3, 4
MAX_MATCH = 127 + 3 - 1     # $FF is kept for the end mark


def draw(cpu, y):
    cpu.PC, cpu.SP, cpu.X, cpu.Y = 0x8000, 0xF0, 5, y
    cpu.push(0xFF)
    cpu.push(0xFE)
    for _ in range(5_000_000):
        if cpu.PC == 0xFFFF:
            return
        if cpu.PC >= 0xC000:            # MOS calls (vsync, VDU): ignore
            low, high = cpu.pop(), cpu.pop()
            cpu.PC = (high << 8 | low) + 1
            continue
        cpu.step()
    raise RuntimeError("bank 5 routine did not return")


def compress(data):
    out, literals, seen, i = bytearray(), bytearray(), {}, 0

    def flush():
        if literals:
            out.append(len(literals) - 1)
            out.extend(literals)
            literals.clear()

    while i < len(data):
        best, offset = 0, 0
        for j in reversed(seen.get(data[i:i + 3], [])[-256:]):
            n = 0
            while n < MAX_MATCH and i + n < len(data) and data[j + n] == data[i + n]:
                n += 1
            if n > best:
                best, offset = n, i - j
        if best >= 4:
            flush()
            out.extend((0x80 + best - 3, offset & 255, offset >> 8))
        else:
            best = 1
            literals.append(data[i])
            if len(literals) == 128:
                flush()
        for k in range(i, i + best):
            seen.setdefault(data[k:k + 3], []).append(k)
        i += best
    flush()
    out.extend((0xFF, 0, 0))
    return bytes(out)


def expand(packed):
    out, i = bytearray(), 0
    while packed[i] != 0xFF:
        n = packed[i]
        if n < 128:
            out += packed[i + 1:i + 2 + n]
            i += 2 + n
        else:
            offset = packed[i + 1] | packed[i + 2] << 8
            for _ in range((n & 127) + 3):
                out.append(out[-offset])
            i += 3
    return bytes(out)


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
