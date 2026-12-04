#!/usr/bin/env python3
"""
Converts disasm/enhanced/tune_timeline.json (the real note/duration data
extracted by running the actual enhanced-disk MCRsr6 6502 code through
disasm/tools/cpu6502.py - see that file and MCRsr6.info for the full
derivation) into a compact per-channel note-stream for src-c64/
ATTRACTDATA.asm.

REVISED: all 4 source channels (0,1,2 = SN76489 tone A/B/C, 3 = noise)
are now extracted. An earlier version of this script dropped channel 3
as "negligible" - that was wrong: it measured channel 3's AUDIBILITY
under a broken constant-volume substitute, not whether it actually does
anything. Its real note-trigger stream (which doesn't depend on that
substitute at all) fires continuously from tick 0 - it's the tune's
drum/bassline track, alternating 2 noise-control values (SN76489
"periodic"/low-rate vs "white"/higher-rate - a classic kick/snare
simulation) roughly every 6-36 ticks, never resting. Channels 0 and 2
(tone A/C) start ~2.6s in (their own streams begin with a real REST,
not a volume gate), channel 1 (tone B) doesn't start until ~7.8s-ish of
*this engine's own ticks* in (scales to a later real-world time once
the tempo is corrected - see ATTRACTMUSIC.asm). This - not any
attenuation data - is what actually produces "drum alone, then A+C
enter, then B much later": plain REST encoding in the real note stream,
confirmed structurally by the first real note-trigger tick of each
channel, independent of the (still not reproduced, see below) volume
automation.

What this script still does NOT try to reproduce: the original per-tick
attenuation curve. That curve's audibility gate turned out to depend
only on entry_frame_tick's A parameter being >=$80 (a screen-RAM byte on
real hardware - see MCRsr6.info), not on any genuine time-varying
envelope data; the *value* of the attenuation nibble once gated open
barely varied with A at all, and it's shared identically across all 4
channels (same global sign-bit gate), which rules it out as the source
of per-channel entry timing anyway - that's the REST encoding above.
ATTRACTMUSIC.asm instead applies its own simple software envelope per
note-trigger. The pitch/rhythm data (which note, for how long) IS real
and is what this script extracts.

Source events use the BBC engine's own tick (User-VIA Timer 2 - see
MCRsr6.info's erratum for the real-world Hz this corresponds to, which
has needed two corrections so far; the point is moot for this script
since durations stay in original tick units regardless - see
ATTRACTMUSIC.asm for how those ticks map to real time). Coalesced tone-
channel note durations are overwhelmingly *shorter than a single 50/60Hz
video frame* (mean ~4-9 ticks, i.e. a fast arpeggio/texture effect, not
ordinary note lengths) - so ATTRACTMUSIC.asm must tick at close to this
same rate (via a CIA timer) to sound right; quantizing to vsync would
average the arpeggio away to mush. Durations here stay in those
original ticks for exactly that reason - no rescaling.

Per-channel stream format (consumed by ATTRACTMUSIC.asm):
    byte 0..: repeating (value, duration) pairs
        value (channels 0-2, tone): 0-57 = pitch_table index
                                     (ATTRACTPITCH.asm), $FF = rest
        value (channel 3, noise):   0 = "kick" (SN76489's periodic/
                                     low-rate noise setting)
                                     1 = "snare" (SN76489's white/
                                     higher-rate setting)
                                     (channel 3's real data never rests,
                                     so $FF doesn't occur there, but the
                                     player still honours it defensively)
        duration: 1-255, ticks to hold before reading the next pair.
                  Source notes longer than 255 ticks are split into
                  multiple consecutive same-value pairs.
    terminated by a single $FE byte (not a valid value), immediately
    followed by one 16-bit little-endian word: the *entry index* (not
    stream position - the player keeps a parallel entry counter) to
    resume from on loop, i.e. how many (value,duration) pairs to skip
    from the start when looping back. Every entry is exactly 2 bytes,
    so the player converts this to a byte offset with one shift, no
    stream-walking needed.
"""
import json
import sys

import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TIMELINE = os.path.join(ROOT, "disasm/enhanced/tune_timeline.json")
OUT = os.path.join(ROOT, "src-c64/ATTRACTDATA.asm")
INTRO_TICKS = 13453  # confirmed loop point, see MCRsr6.info / find_loop.py

REST = 0xFF
END = 0xFE
MAX_DUR = 255


def coalesce(events, value_of):
    out = []
    # BUG FIXED: the source timeline only has an entry when something was
    # actually written to the SN76489 - a channel resting from tick 0
    # (e.g. channels 0/2 don't start until ~2.6s of this engine's own
    # ticks in) has NO entry at all for that stretch, so without this,
    # the generated stream started directly on the first real note with
    # no silence before it - "jumps right into the music" instead of
    # playing the real lead-in. Insert a synthetic rest to cover any gap
    # before the first recorded event.
    if events and events[0]["start_tick"] > 0:
        out.append({"value": REST, "start_tick": 0, "end_tick": events[0]["start_tick"]})
    for e in events:
        value = value_of(e)
        if out and out[-1]["value"] == value:
            out[-1]["end_tick"] = e.get("end_tick", e["start_tick"])
        else:
            out.append({"value": value, "start_tick": e["start_tick"],
                        "end_tick": e.get("end_tick", e["start_tick"])})
    return out


def to_pairs(coalesced):
    pairs = []
    loop_entry_index = None
    for e in coalesced:
        if loop_entry_index is None and e["start_tick"] >= INTRO_TICKS:
            loop_entry_index = len(pairs)
        value = e["value"]
        dur = e["end_tick"] - e["start_tick"]
        if dur <= 0:
            continue
        while dur > 0:
            chunk = min(dur, MAX_DUR)
            pairs.append((value, chunk))
            dur -= chunk
    if loop_entry_index is None:
        loop_entry_index = 0
    return pairs, loop_entry_index


def format_bytes(label, values):
    lines = [f"{label}:"]
    for row_start in range(0, len(values), 16):
        row = values[row_start:row_start + 16]
        lines.append(".byte " + ",".join(f"${v:02X}" for v in row))
    return "\n".join(lines)


def tone_value(e):
    note = e["note"]
    if isinstance(note, str):  # shouldn't occur for channels 0-2, guard anyway
        return None
    return REST if note is None else note


def noise_value(e):
    # SWAPPED per user feedback ("not quite" alternating hihat/kick) -
    # was noise6->0(kick)/noise0->1(hihat), now the other way round.
    # If this is still backwards, swap back - it's a guess either way,
    # not something derivable from the raw register values alone.
    note = e["note"]
    if note == "noise6":
        return 1  # was "kick" (0), now "hihat" (1)
    if note == "noise0":
        return 0  # was "hihat"/"snare" (1), now "kick" (0)
    return REST  # defensive - real data never actually hits this


def main():
    d = json.load(open(TIMELINE))
    out_lines = [
        "; Generated by tools/gen_attract_data.py from disasm/enhanced/tune_timeline.json",
        "; - do not hand-edit, re-run the generator instead.",
        "; See that script's docstring for the (value,duration) stream format",
        "; and MCRsr6.info for where the source data came from.",
        "",
    ]
    total_bytes = 0
    for ch in range(4):
        evs = d["channels"][str(ch)]
        value_of = noise_value if ch == 3 else tone_value
        co = coalesce(evs, value_of)
        pairs, loop_idx = to_pairs(co)
        flat = []
        for value, dur in pairs:
            flat.append(value)
            flat.append(dur)
        flat.append(END)
        flat.append(loop_idx & 0xFF)
        flat.append((loop_idx >> 8) & 0xFF)
        out_lines.append(f"; channel {ch}: {len(pairs)} (value,duration) pairs, "
                          f"loop resumes at pair index {loop_idx}")
        out_lines.append(format_bytes(f"attract_stream_{ch}", flat))
        out_lines.append("")
        total_bytes += len(flat)
        print(f"channel {ch}: {len(pairs)} pairs, {len(flat)} bytes, loop_entry_index={loop_idx}",
              file=sys.stderr)

    with open(OUT, "w") as f:
        f.write("\n".join(out_lines) + "\n")
    print(f"wrote {OUT} ({total_bytes} bytes total)", file=sys.stderr)


if __name__ == "__main__":
    main()
