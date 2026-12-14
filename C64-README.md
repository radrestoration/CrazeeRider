# Crazee Rider C64 port - technical notes

Playing instructions are in [README.md](README.md). The repository holds the
original BBC Micro game, unchanged, alongside the C64 port of it.

## How the port works

The game logic in `src-c64/` is a mechanical beebasm -> ca65 translation of
`src/*.6502` (`tools/beebasm2ca65.py`, plus hand fixes noted in the files),
with the machine-specific parts rewritten:

- **Startup:** `Master-c64.mak.asm` sets up the screen, static HUD
  (`draw_hud`), SID and the sky/road raster IRQ (which also ticks the
  music once per frame), then starts `exec` (`INIT.asm`: title pages, race
  loop, track end, high scores).
- **Input:** `osbyte $81` (INKEY) in `c64_stubs.asm` scans the keyboard
  through CIA1 for the BBC key codes the game uses, and merges joystick
  port 2. `osbyte 19` waits for a frame; `osrdch` reads keys (and fire, as
  RETURN) for high-score name entry. IRQs end in `jmp $EA81`, not `$EA31`,
  because the KERNAL's keyboard/cursor code writes zero-page bytes the game
  uses. The extra keys are rows in that file's key table.
- **Screen:** BBC and C64 bitmaps share the 320-bytes-per-row layout, so
  BBC addresses translate by row (`bbc_to_c64`, used by `pstring`;
  `xycalc` shifts Y >= 200 up 48 lines for the dashboard digits).
- **Road and bikes:** bikes are EOR-drawn into the bitmap, and
  `update_road` overwrites road-edge cells with plain stores.
  `OBIKES5.asm` copies the cells of bikes near a moving edge beforehand and
  patches back what was overwritten, without erasing the bike.
- **Sound effects:** `SOUND.asm` implements `OSWORD 7` and the BBC
  envelopes on SID, for both effects and tunes. Its header lists the
  approximations.
- **Music:** `SIDMUSIC.asm` is the BBC's own tune player, reading the data
  in `MUSIC1.asm` and issuing `SOUND` commands at 50 Hz. PAL or NTSC is
  detected at runtime and the tempo is the same on both.
- **Attract sequence,** as in the Enhanced version: title, high scores
  with a waving flag, a full-screen picture, then a computer-driven demo
  lap, with its tune throughout and no sound effects. `ATTRACTDEMO.asm` has
  the sequence and the driver; `tools/gen_attract_art.py` extracts the
  picture and flag from the disc.
- **Attract tune:** its original BBC engine and data run unchanged but for
  their address (`tools/relocate_attract.py` moves them to `$E000`); only
  the sound chip is imitated, in `ATTRACTSN.asm`. `make attract-native` is a
  listening test with controls.
- **Loading screen:** `intro/intro.asm` is a small program of its own that
  shows the attract picture, then loads the game from the disk. The picture
  is 203 lines and 200 are shown, so a white line is drawn at the top and
  bottom in place of the lost frame.
- **Colours and memory:** the sky is blue during a game and the demo and
  black otherwise; score and track map are yellow, the road black. The
  resident program must end below `$8000`. About 4K of bike sprites are
  copied to `$9000-$9FFF` at startup (`HIGHDATA` segment), and the dashboard
  panel is stored compressed (`tools/pack_gfx.py`).
- **Layout changes** made for the 48-line sky: SCORE top left, track maps
  shrunk to fit above the mountains (`map_point` in `MINI.asm`), start
  lights right of the map, hit icons squeezed into 3 rows, high-score table
  2 rows higher.

`src/DOWN.6502` (the BBC relocating loader) is not needed on the C64.

## Differences still open

- The BBC palette changes partway down the screen
  (`src/MODULE.6502` `framev`/`myirq`) are not ported.
- The dashboard panel (`O.NEWPANL`) is drawn without its bottom row.

## Build

```
make          # BBC disc, C64 PRG and disk
make bbc      # build/bbc/CrazeeRiderBBC.ssd
make c64      # build/c64/CrazeeRider-c64.PRG
make d64      # build/c64/CrazeeRider-c64.d64: loading screen + game
make zip      # build/CrazeeRider-C64.zip, the release contents
make help     # all targets, including the attract tune listening test
make clean    # remove build output
```

The BBC build needs [beebasm](https://github.com/stardot/beebasm) (the
snap build can only see files under your home directory). The C64 build
needs cc65 and [rad-tools](https://github.com/radrestoration/rad-tools)
(the disk image writer, the 6502 simulator and compressor the attract
artwork is made with, the pitch numbers). Tool locations (cc65, beebasm,
VICE, b-em, rad-tools) go in `tools.cfg` (copy `tools.cfg.tmpl`; not
checked in); anything unset is run by name from your PATH.

## Run

```
make run      # the disk in VICE x64sc, loading screen first
make run-prg  # the game PRG alone, no loading screen
make run-bbc  # BBC Master disc in b-em, autobooting
```

The BBC disc image loads in any BBC emulator (B-em, BeebEm).

## Release

Add a `## vX.Y.Z` section to [CHANGELOG.md](CHANGELOG.md) and commit, then:

```
make publish TAG=vX.Y.Z DRY=1   # preview
make publish TAG=vX.Y.Z         # tag, push the tag, GitHub release (gh)
```

`make release` alone builds the versioned zip and `SHA256SUMS` in
`build/release/`.

## Layout

- `src/*.6502`, `Master.mak`, `Prebuild.mak`, `CR_BLANK.SSD`,
  `bas_extra/` - the original BBC version, unchanged, from
  [CrazeeRiderBBC](https://github.com/pnaulls/CrazeeRiderBBC) (see
  [README-BBC.md](README-BBC.md); `original_image/` is its disc dump).
- `src-c64/*.asm` - the C64 port's ca65 source.
- `intro/` - the C64 loading screen program.
- `object/O.*` - BBC graphics/data binaries, `.incbin`'d unchanged where
  referenced (KERB/ROFFSET/KERBGRA/END2's bike sprites).
- `src-c64/SIDMUSIC.asm`, `src-c64/SOUND.asm` - tune player and sound
  driver.
- `src-c64/ATTRACTDEMO.asm` - the attract sequence.
- `src-c64/ATTRACTGAME.asm`, `ATTRACTSN.asm`, `ATTRACTTEST.asm` - the
  attract tune in the game, its sound chip imitation, and the listening
  test.
- `src-c64/PITCHLUT.asm` - generated pitch tables. Don't hand-edit -
  re-run the generator instead.
- `tools/beebasm2ca65.py` - the mechanical syntax converter (a stand-in
  for rad-tools `common/beebasm2ca65.py`, shared with Galaforce 2).
- `tools/gen_pitch_lut.py` - generates `PITCHLUT.asm` from the BBC
  `SOUND` pitch scale.
- `Master-c64.mak.asm` - build entry point (mirrors the original
  `Master.mak`'s file order).
- `crazeerider-c64.cfg` - cc65 linker config (same shape as
  Galaforce1C64's).
- `tools/`, `disasm/` - generators and the analysis of the Enhanced
  version.
