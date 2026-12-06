#!/usr/bin/env python3
"""
Compress the first LENGTH bytes of a graphics file, in the format that
unpack (src-c64/ATTRACTDEMO.asm) reads.

Usage: pack_gfx.py IN LENGTH OUT
"""
import sys

from gen_attract_art import compress, expand

source, length, target = sys.argv[1], int(sys.argv[2]), sys.argv[3]
data = open(source, "rb").read()[:length]
if len(data) != length:
    sys.exit("%s is shorter than %d bytes" % (source, length))
packed = compress(data)
assert expand(packed) == data
open(target, "wb").write(packed)
print("%s: %d bytes (from %d)" % (target, len(packed), length))
