# Crazee Rider - C64 port

A Commodore 64 port of Kevin Edwards' BBC Micro motorbike racing game
Crazee Rider. Original game (c) Kevin Edwards 1986-2018. 

Comomdore C64 version is a faithful port of the enhanced version with the 6 minute
Martin Galway soundtrack in the demo. Port by Rad Restoration (contact@radrestoration.com)

Version 1.0.0. See [CHANGELOG.md](CHANGELOG.md).

<p align="center">
  <img src="screenshots/c64-title.png" alt="The title screen" width="30%">
  <img src="screenshots/c64-race.png" alt="Game play: passing the pack" width="30%">
  <img src="screenshots/c64-bend.png" alt="Game play: leaning into a bend" width="30%">
</p>
<p align="center">
  <img src="screenshots/c64-picture.png" alt="The Crazee Rider picture" width="30%">
  <img src="screenshots/c64-scores.png" alt="Today's best scores" width="30%">
  <img src="screenshots/c64-start.png" alt="The start line" width="30%">
</p>

## Loading

Runs on PAL and NTSC machines. The release zip holds:

- `CrazeeRider-C64.d64` - a 1541 disk with the loading screen and the game:
  `LOAD"*",8,1` then `RUN`.
- `CrazeeRider-C64-game-only.prg` - the game on its own, without the loading
  screen.

## Playing

Press SPACE or joystick fire to start. Finish each track high enough up to
qualify for the next. Passwords are shown after tracks 7, 14 and 21 if you
started from track 1. On the title screen, keys 1-6 choose the starting track
as you progress. Leave the title screen alone to see the high scores, the
picture and a demo lap.

A new high score asks for your name. Type it and press RETURN; with a
joystick, fire accepts what has been typed.

## Controls

Joystick (port 2): left/right steer, up accelerates, down brakes, fire is
SPACE.

Keyboard:

| Key | Action |
| --- | --- |
| Z or `,` / X or `.` | steer left / right |
| `:`, A, `;` or `=` | accelerate |
| `/` or cursor down | brake |
| SPACE | start / continue; leaves the demo |
| P | pause (press again to resume) |
| K | the original's keyboard/joystick option (letter at the bottom) |
| S | sound effects on/off |
| RUN/STOP | quit the race |
| 1-6 (title screen) | choose the starting track |

In VICE, `=` is where a host `'` key usually lands.

## Building

The source is at <https://github.com/radrestoration/CrazeeRider>.
[C64-README.md](C64-README.md) has the build instructions and technical notes
on the port. The original BBC Micro version is included there too
([README-BBC.md](README-BBC.md)).
