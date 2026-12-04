#!/usr/bin/env python3
"""
Converts BBC MODE 5 (2bpp) bitmap graphics to C64 multicolor-bitmap
format.

VERIFIED (not assumed) against a real extracted asset: decoding
object/O.DIGITS with BBC's bit-interleaved pixel packing and rendering
it produces unmistakable "0123456789" digit glyphs; the naive
"sequential adjacent-bit-pairs" alternative produces noise. See
tools/verify_bbc_mode5_format.py for the check.

Format facts, both verified:
- Memory layout: cell-interleaved, 8 consecutive bytes = one on-screen
  column's 8 scanlines (BBC MODE 5's documented 10K screen size = 40
  bytes/row * 32 rows * 8 bytes/cell confirms this; C64 multicolor
  bitmap uses the exact same cell-interleaved shape, just a different
  total row count/width - see src-c64/C64SCREEN.asm's header). This
  means NO byte reordering is needed between the two formats, only a
  per-byte bit reshuffle.
- Bit packing differs: BBC packs each byte's 4 pixels with
  INTERLEAVED bits - pixel N's 2-bit colour index is (bit(7-N),
  bit(3-N)), not two adjacent bits. C64 multicolor uses plain adjacent
  pairs (pixel 0 = bits 7-6, pixel 1 = bits 5-4, etc). This script
  does the bit reshuffle per byte; the colour INDEX values (0-3)
  themselves are preserved unchanged (both platforms are talking about
  "pixel value 0-3", just packed differently - what colour each index
  maps to is a separate question, set via C64 screen/colour RAM, not
  this file-format conversion).

Usage: bbc_gfx_to_c64.py <input> <output>
       bbc_gfx_to_c64.py --batch <input_dir> <output_dir>
"""
import sys
import os


def decode_bbc_byte(b):
    """4 pixel values (0-3), left to right, BBC MODE 5 interleaved bits."""
    px = []
    for n in range(4):
        hi = (b >> (7 - n)) & 1
        lo = (b >> (3 - n)) & 1
        px.append((hi << 1) | lo)
    return px


def encode_c64_byte(pixels):
    """4 pixel values (0-3) -> one C64 multicolor byte, adjacent bit pairs."""
    b = 0
    for n, v in enumerate(pixels):
        b |= (v & 3) << ((3 - n) * 2)
    return b


def convert_bytes(data):
    out = bytearray(len(data))
    for i, byte in enumerate(data):
        out[i] = encode_c64_byte(decode_bbc_byte(byte))
    return bytes(out)


def convert_file(in_path, out_path):
    data = open(in_path, "rb").read()
    converted = convert_bytes(data)
    with open(out_path, "wb") as f:
        f.write(converted)
    return len(data)


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)

    if args[0] == "--batch":
        in_dir, out_dir = args[1], args[2]
        os.makedirs(out_dir, exist_ok=True)
        total = 0
        for name in sorted(os.listdir(in_dir)):
            in_path = os.path.join(in_dir, name)
            if not os.path.isfile(in_path):
                continue
            out_path = os.path.join(out_dir, name)
            size = convert_file(in_path, out_path)
            print(f"  {name:16s} {size:5d} bytes -> {out_path}")
            total += 1
        print(f"converted {total} files, {in_dir} -> {out_dir}")
    else:
        in_path, out_path = args[0], args[1]
        size = convert_file(in_path, out_path)
        print(f"converted {size} bytes: {in_path} -> {out_path}")


if __name__ == "__main__":
    main()
