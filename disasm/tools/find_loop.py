"""
Finds the real top-level loop point of the MCRsr6 attract-mode tune by
running the actual 6502 code and hashing the full engine state (all 4
channels' stream pointers, ticks-remaining countdowns, call-stack depth,
and the CALL/LOOP return-address + loop-count arrays) after every tick,
looking for an exact repeat.

CONFIRMED RESULT (see MCRsr6.info): state at tick 13453 == state at tick
32269, i.e. an intro of 13453 ticks plays once, then an 18816-tick
section repeats forever. 32269 ticks covers the entire unique
composition - extract_tune.py uses this as its default tick count.
At the BBC's real default tempo (~150.24Hz, NOT the 1250Hz this file
originally assumed before that was found to be a misread - see
MCRsr6.info's erratum and ATTRACTMUSIC.asm's header) that's a ~89.5s
intro then a ~125.2s loop. The tick counts themselves don't change;
only the real-world seconds they correspond to do.
"""
import sys, time
import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "disasm/tools"))
from cpu6502 import CPU

RAW = os.path.join(ROOT, "disasm/enhanced/raw/36_MCRsr6")
BASE = 0x8000
mem = bytearray(65536)
data = open(RAW, "rb").read()
mem[BASE:BASE+len(data)] = data
cpu = CPU(mem)

def call(addr, a=0, x=0, y=0):
    cpu.a, cpu.x, cpu.y = a, x, y
    cpu.sp = 0xFD
    ret = 0xFFFE
    cpu.push((ret >> 8) & 0xFF); cpu.push(ret & 0xFF)
    cpu.pc = addr
    steps = 0
    while cpu.pc != 0xFFFF:
        cpu.step(); steps += 1
        if steps > 3_000_000: raise RuntimeError("too long")
    return steps

call(0x80AD)
call(0x8121, y=7)

def state_sig():
    ptrs = tuple(mem[0x80+i] | (mem[0x81+i] << 8) for i in (0, 2, 4, 6))
    ticks_rem = tuple(mem[0x82A7+i] for i in range(4))
    depths = tuple(mem[0x82AB+i] for i in range(4))
    ret_lo = tuple(mem[0x834D+i] for i in range(8))
    ret_hi = tuple(mem[0x8355+i] for i in range(8))
    loop_n = tuple(mem[0x8345+i] for i in range(8))
    return ptrs, ticks_rem, depths, ret_lo, ret_hi, loop_n

seen = {}
N = int(sys.argv[1]) if len(sys.argv) > 1 else 300_000
t0 = time.time()
seen[state_sig()] = 0
found = None
for t in range(1, N + 1):
    call(0x8077, a=0xFF, x=0x0F, y=0xD0)
    sig = state_sig()
    if sig in seen:
        found = (seen[sig], t)
        break
    seen[sig] = t
    if t % 50000 == 0:
        print(f"...{t} ticks, {time.time()-t0:.1f}s wall", file=sys.stderr)

print("wall time:", time.time() - t0)
if found:
    prev_t, t = found
    print(f"EXACT state repeat found: tick {prev_t} == tick {t}  "
          f"(period = {t-prev_t} ticks = {(t-prev_t)/150.24:.1f}s @ the real ~150.24Hz default tempo)")
else:
    print(f"no exact repeat found within {N} ticks ({N/150.24:.1f}s of playback @ ~150.24Hz)")
    print("final state:", state_sig())
