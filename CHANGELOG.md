# Changelog

Crazee Rider C64 port, newest first. `make publish TAG=vX.Y.Z[-rcN]` uses the
`## vX.Y.Z[-rcN]` section below as the GitHub release notes, so add the section
(heading plus text) before publishing. Keep unreleased work under `## Unreleased`.

## v1.0.0

First C64 release: CrazeeRider-C64.zip holds a 1541 disk image
(CrazeeRider-C64.d64: the loading screen, then the game; LOAD"*",8,1 then RUN),
the game on its own (CrazeeRider-C64-game-only.prg) and README.md.

- Kevin Edwards' BBC Micro game, ported from its source: the race, track
  progression, passwords and the high-score table with name entry.
- The Enhanced version's attract sequence (title, high scores with a waving
  flag, picture, demo lap) and its tune.
- Sound effects and tunes on the SID.
- Keyboard and joystick (port 2); fire accepts the name at high-score entry.
- PAL and NTSC.

### Known issues

- The dashboard panel is drawn without its bottom row.
- Typing a high-score name needs the keyboard.
