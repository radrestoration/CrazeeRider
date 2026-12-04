"""
Extracts a real, playable note/duration/volume timeline for all 4 SN76489
channels of the enhanced-disk attract-mode tune (MCRsr6), by running the
actual 6502 code through cpu6502.py and reconstructing the real hardware
register writes - rather than hand-decoding the bytecode's CALL/LOOP/
pattern-table format, which is correct but would require perfectly
replicating its stack/loop bookkeeping. Since the emulator runs the real
bytes, loops/calls/returns all resolve themselves correctly for free.

Usage: python3 extract_tune.py [num_ticks] [frame_a]
  num_ticks defaults to 32269 - the full intro+loop (see MCRsr6.info and
  find_loop.py). The tick rate used for the printed seconds (TICK_HZ,
  below) is the real BBC default tempo, ~150.24Hz - NOT 1250Hz, which
  was an earlier misread later corrected (see MCRsr6.info's erratum).
  frame_a is the stand-in for the real $239F screen-RAM byte MCRMod passes
  as entry_frame_tick's A parameter each tick (see MCRsr6.info and
  run_mcrsr6.py's docstring) - defaults to $FF (confirmed to produce real
  ADSR-shaped output rather than permanent silence).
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

# the confirmed 58-note chromatic period table (period[i] = lo | hi<<8)
lo_tab = data[0x8206-BASE:0x8206-BASE+59]
hi_tab = data[0x8241-BASE:0x8241-BASE+59]
PERIODS = [lo_tab[i] | (hi_tab[i] << 8) for i in range(58)]  # drop the 0 terminator

NOTE_NAMES = ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]

def period_to_note(period):
    if period <= 0:
        return None
    best_i, best_err = None, None
    for i, p in enumerate(PERIODS):
        err = abs(p - period)
        if best_err is None or err < best_err:
            best_err, best_i = err, i
    return best_i, best_err

SN_CLOCK = 4_000_000  # BBC's SN76489 clock

def period_to_hz(period):
    if period <= 0:
        return 0.0
    return SN_CLOCK / (32.0 * period)

tick = [0]
# per-register running state: for tone regs (0,2,4) track pending low nibble
# until the continuation byte arrives; for single-byte regs just record directly.
pending_lo = {0: None, 2: None, 4: None}
# timeline[channel] = list of dicts: start_tick, period, note, err, atten
timeline = {0: [], 1: [], 2: [], 3: []}
REG_TO_CH = {0: 0, 1: 0, 2: 1, 3: 1, 4: 2, 5: 2, 6: 3, 7: 3}
last_atten = {0: 15, 1: 15, 2: 15, 3: 15}

def close_open_note(ch, end_tick):
    if timeline[ch] and "end_tick" not in timeline[ch][-1]:
        timeline[ch][-1]["end_tick"] = end_tick

def write_hook(addr, val):
    if addr != 0xFE41:
        return
    t = tick[0]
    if val & 0x80:
        reg = (val >> 4) & 7
        data4 = val & 0xF
        ch = REG_TO_CH[reg]
        if reg in (0, 2, 4):
            pending_lo[reg] = (t, data4)
        elif reg == 6:
            # noise control - record as a pseudo "note" using the raw 3-bit value
            close_open_note(3, t)
            timeline[3].append({"start_tick": t, "period": None, "note": f"noise{data4&7}",
                                 "err": 0, "atten": last_atten[3]})
        else:
            # attenuation register (1,3,5,7)
            last_atten[ch] = data4
            if timeline[ch]:
                timeline[ch][-1]["atten_changes"] = timeline[ch][-1].get("atten_changes", [])
                timeline[ch][-1]["atten_changes"].append((t, data4))
    else:
        # continuation byte - belongs to whichever tone reg most recently latched
        for reg in (0, 2, 4):
            if pending_lo[reg] is not None:
                lt, data4 = pending_lo[reg]
                if lt == t:
                    period = data4 | ((val & 0x3F) << 4)
                    ch = REG_TO_CH[reg]
                    close_open_note(ch, t)
                    note_i, err = period_to_note(period) if period else (None, None)
                    timeline[ch].append({"start_tick": t, "period": period,
                                          "note": note_i, "err": err, "atten": last_atten[ch]})
                    pending_lo[reg] = None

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

call(0x80AD)
call(0x8121, y=7)

# CONFIRMED (disasm/tools/find_loop.py, see MCRsr6.info): the whole-
# engine state (all 4 channels' stream pointers, ticks-remaining, call-
# stack depth/return-addresses/loop-counts) exactly repeats with period
# 18816 ticks starting at tick 13453 - i.e. a 13453-tick intro plays
# once, then an 18816-tick section loops forever. 32269 ticks covers
# the entire unique composition. At the real ~150.24Hz default tempo
# (see MCRsr6.info's erratum - earlier versions of this comment wrongly
# said 1250Hz) that's a ~89.5s intro then a ~125.2s loop.
NUM_TICKS = int(sys.argv[1]) if len(sys.argv) > 1 else 32_269
FRAME_A = int(sys.argv[2], 0) if len(sys.argv) > 2 else 0xFF

TICK_HZ = 150.24  # User VIA Timer2, real default-tempo reload 6656 @ 1MHz
                  # (see MCRsr6.info's erratum - NOT the 1250Hz/800-cycle
                  # reload this file originally assumed)

import time
t0 = time.time()
for t in range(NUM_TICKS):
    tick[0] = t
    call(0x8077, a=FRAME_A, x=0x0F, y=0xD0)
for ch in range(4):
    close_open_note(ch, NUM_TICKS)
print(f"simulated {NUM_TICKS} ticks ({NUM_TICKS/TICK_HZ:.1f}s of real playback time) in {time.time()-t0:.1f}s wall-clock",
      file=sys.stderr)

import json

OUT = os.path.join(ROOT, "disasm/enhanced/tune_timeline.json")
dump = {
    "tick_hz": TICK_HZ,
    "num_ticks": NUM_TICKS,
    "intro_ticks": 13453,
    "loop_period_ticks": 18816,
    "frame_a_used": FRAME_A,
    "note": "channel order: 0,1,2 = SN76489 tone channels A/B/C, 3 = noise. "
            "'note' is an index 0-57 into pitch_table_lo/hi (see MCRsr6.info); "
            "noiseN events use the raw 3-bit noise-control nibble instead.",
    "channels": timeline,
}
with open(OUT, "w") as f:
    json.dump(dump, f, indent=1, default=str)
print(f"wrote full timeline to {OUT}", file=sys.stderr)

for ch in range(4):
    print(f"\n=== channel {ch} ({'noise' if ch==3 else 'tone'}): {len(timeline[ch])} events ===")
    for ev in timeline[ch][:40]:
        st = ev["start_tick"]
        en = ev.get("end_tick", NUM_TICKS)
        dur_s = (en - st) / TICK_HZ
        if ev["note"] is None:
            label = "?"
        elif isinstance(ev["note"], str):
            label = ev["note"]
        else:
            label = f"note{ev['note']} ({NOTE_NAMES[ev['note']%12]}{ev['note']//12}) err={ev['err']}"
        print(f"  t={st:7d} ({st/TICK_HZ:6.2f}s) dur={en-st:5d}t ({dur_s:5.3f}s) atten={ev['atten']:2d} {label}")
    if len(timeline[ch]) > 40:
        print(f"  ... ({len(timeline[ch])-40} more events)")
