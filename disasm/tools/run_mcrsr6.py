"""
Runs the real MCRsr6 (enhanced-disk sideways-RAM bank 6: the attract-mode
music engine) bytes through the small 6502 interpreter in cpu6502.py, and
logs every byte written to $FE41 (the System-VIA data latch that
via_send_byte uses to bit-bang the SN76489) - i.e. the real sequence of
sound-chip commands the engine produces.

entry_frame_tick's A/X/Y parameters matter a lot: MCRMod (the enhanced
replacement for MODULE, which arms User-VIA Timer 2 and calls
entry_frame_tick on every Timer-2 IRQ - see MCRsr6.info's header comment)
always passes X=$0F, Y=$D0 (both literal constants baked into MCRmod
itself), and A=the current byte at BBC address $239F. Neither MCRMod nor
MCRider ever WRITES to $239F - the only two references in any overlay
file are MCRMod's own read and one `BIT $239F` test in MCRider - so this
is almost certainly a live screen-RAM byte, not a dedicated envelope
variable: the engine reads whatever is currently on screen (drawn by the
attract-mode graphics in bank 4/7) as a cheap source of frame-varying
modulation. With A=0 (as if nothing were on screen there) the engine
runs but every channel stays latched at max attenuation (silent)
forever - confirmed by comparing reg_events for registers 1/3/5/7 across
a 20000-tick run. With a nonzero A (tested with $FF) real ADSR-shaped
attenuation sweeps and varying tone frequencies appear immediately - see
the opcode-table discoveries in MCRsr6.info for how CALL/JMP/LOOP/
set-instrument-byte commands advance each channel's stream pointer.

For an eventual SID port, bit-exact reproduction of $239F's screen-RAM-
driven modulation is neither practical nor necessary - substituting a
real software envelope (as already built for the 3-tune SIDMUSIC.asm
engine) is the right call once this file's note-stream data is decoded.
"""
import sys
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

events = []  # (tick, raw SN76489 byte written to $FE41)
tick_counter = [0]

def write_hook(addr, val):
    if addr == 0xFE41:
        events.append((tick_counter[0], val))

cpu.write_hook = write_hook

SENTINEL = 0xFFFF

def call(addr, a=0, x=0, y=0):
    cpu.a, cpu.x, cpu.y = a, x, y
    cpu.sp = 0xFD
    ret = SENTINEL - 1
    cpu.push((ret >> 8) & 0xFF)
    cpu.push(ret & 0xFF)
    cpu.pc = addr
    steps = 0
    while cpu.pc != SENTINEL:
        cpu.step()
        steps += 1
        if steps > 3_000_000:
            raise RuntimeError(f"call to {addr:04X} ran too long")
    return steps

ENTRY_INIT_SILENCE = 0x80AD
ENTRY_INIT_VOICES = 0x8121
ENTRY_FRAME_TICK = 0x8077

call(ENTRY_INIT_SILENCE)
call(ENTRY_INIT_VOICES, y=7)

NUM_TICKS = int(sys.argv[1]) if len(sys.argv) > 1 else 5000
FRAME_A = int(sys.argv[2], 0) if len(sys.argv) > 2 else 0xFF  # stand-in for the real $239F screen byte

for t in range(NUM_TICKS):
    tick_counter[0] = t
    call(ENTRY_FRAME_TICK, a=FRAME_A, x=0x0F, y=0xD0)

print(f"ran {NUM_TICKS} ticks with A={FRAME_A:#x}, total SN76489 writes: {len(events)}")
reg_counts = {}
for _, v in events:
    if v & 0x80:
        reg_counts[(v >> 4) & 7] = reg_counts.get((v >> 4) & 7, 0) + 1
print("writes per register:", reg_counts)
