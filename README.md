# Crazee Rider ( BBC Micro original and C64 port, work in progress )

Original BBC Micro game (c) Kevin Edwards 1986-2018. The BBC version is
here unchanged, alongside a C64 port of it.

## C64 status

Work in progress. The real game flow (`exec` in `INIT.asm`: title pages,
race loop, track end, high scores) is wired in and builds; it has not been
fully play-tested.

The game logic in `src-c64/` is a mechanical beebasm -> ca65 translation of
`src/*.6502` (`tools/beebasm2ca65.py`, plus hand fixes noted in the files),
with the machine-specific parts rewritten:

- **Startup:** `Master-c64.mak.asm` sets up the screen, static HUD
  (`draw_hud`), SID and the sky/road raster IRQ (which also ticks the
  music once per frame), then starts `exec`.
- **Input:** `osbyte $81` (INKEY) in `c64_stubs.asm` scans the keyboard
  through CIA1 for the BBC key codes the game uses, and merges joystick
  port 2. `osbyte 19` waits for a frame; `osrdch` reads keys for
  high-score name entry. IRQs end in `jmp $EA81`, not `$EA31`, because the
  KERNAL's keyboard/cursor code writes zero-page bytes the game uses.
- **Screen:** BBC and C64 bitmaps share the 320-bytes-per-row layout, so
  BBC addresses translate by row (`bbc_to_c64`, used by `pstring`;
  `xycalc` shifts Y >= 200 up 48 lines for the dashboard digits).
- **Music:** `SIDMUSIC.asm` is a 3-voice SID player reading the BBC tune
  data in `MUSIC1.asm`, PAL or NTSC detected at runtime. The BBC
  envelopes are converted to SID ADSR plus a software pitch envelope.

`src/DOWN.6502` (the BBC relocating loader) is not needed on the C64.

## C64 to-do

- Play-test the whole game flow: race, track end, high scores, name entry.
- Sound effects: `OSWORD 7` is a no-op, so all effects are silent.
- The BBC palette changes partway down the screen (`MODULE.asm`
  `framev`/`myirq`) are never called; check which colours are wrong.
- Review the layout changes made for the 48-line sky: SCORE top left, the
  minimap lifted 10 lines (bottom clipped by the mountains), start lights
  right of the map, hit icons squeezed into 3 rows, high-score table 2
  rows higher.
- The dashboard panel (`O.NEWPANL`) is drawn without its bottom row.
- Music is unconfirmed by ear, including envelope 7's `T=129`
  interpretation. SID release always reaches zero, unlike the BBC's.
- Decide whether either of the other attract music versions
  (`make attract-test`, `make attract-idiom`) replaces `SIDMUSIC.asm`.

## Controls

Original BBC keys (all still active, unchanged):

| Key | Action |
| --- | --- |
| Z / X | steer left / right |
| `:` / `/` | accelerate / brake |
| SPACE | start / continue |
| P | pause (press again to resume) |
| K | toggle keyboard/joystick option (letter shown at the bottom) |
| S | sound on/off (no sound effects yet) |
| ESC (RUN/STOP) | quit the race |
| 1-6 (title screen) | choose starting track |

Additions for the C64 (extra ways to do the same things, listed in
`c64_stubs.asm`'s key table - delete a table row to remove one):

| Key | Same as |
| --- | --- |
| A, `;` or `=` (where VICE puts a host `'`) | accelerate |
| cursor down | brake |
| `,` / `.` | steer left / right |
| joystick port 2 | left/right = steer, up = accelerate, down = brake, fire = SPACE |

## Build

```
make          # both versions
make bbc      # build/bbc/CrazeeRiderBBC.ssd
make c64      # build/c64/CrazeeRider-c64.PRG
make help     # all targets, including the attract music test harnesses
make clean    # remove build output
```

The BBC build needs [beebasm](https://github.com/stardot/beebasm) (the
snap build can only see files under your home directory). The C64 build
needs cc65; set `CC65=` if it isn't at `/home/peter/retro/emulators/cc65`.

## Run

```
make run      # C64 version in VICE x64sc
```

The BBC disc image loads in any BBC emulator (B-em, BeebEm).

## Layout

- `src/*.6502`, `Master.mak`, `Prebuild.mak`, `CR_BLANK.SSD`,
  `bas_extra/` - the original BBC version, unchanged, from
  [CrazeeRiderBBC](https://github.com/pnaulls/CrazeeRiderBBC) (see
  [README-BBC.md](README-BBC.md); `original_image/` is its disc dump).
- `src-c64/*.asm` - the C64 port's ca65 source.
- `object/O.*` - BBC graphics/data binaries, `.incbin`'d unchanged where
  referenced (KERB/ROFFSET/KERBGRA/END2's bike sprites).
- `src-c64/SIDMUSIC.asm` - the real SID music engine.
- `src-c64/PITCHLUT.asm`, `src-c64/ENVELOPES.asm` - generated data (see
  the tools below), `.include`d by `SIDMUSIC.asm`. Don't hand-edit -
  re-run the generator instead.
- `tools/beebasm2ca65.py` - the mechanical syntax converter.
- `tools/gen_pitch_lut.py`, `tools/gen_envelope_adsr.py` - generate
  `PITCHLUT.asm`/`ENVELOPES.asm` from the documented BBC SOUND/ENVELOPE
  formulas.
- `Master-c64.mak.asm` - build entry point (mirrors the original
  `Master.mak`'s file order).
- `crazeerider-c64.cfg` - cc65 linker config (same shape as
  Galaforce1C64's).
- `tools/`, `disasm/` - generators and the analysis of the Enhanced
  version's music. `disasm/enhanced/tune_timeline.json` is not kept in
  git: run `python3 disasm/tools/extract_tune.py` before
  `tools/gen_attract_data.py`.
