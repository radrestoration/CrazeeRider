;;
;; Crazee Rider BBC
;;
;; (C) Kevin Edwards 1986-2018
;;
;; C64 port - the BBC source in src/*.6502 mechanically translated to
;; ca65 (tools/beebasm2ca65.py), with the BBC-specific parts replaced:
;;
;;  - src-c64/SIDMUSIC.asm   SID music engine (was MUSIC1's OSWORD player)
;;  - src-c64/C64SCREEN.asm  VIC-II multicolor bitmap screen, xycalc,
;;                           BBC->C64 screen address mapping, sky/road
;;                           colour split IRQ
;;  - src-c64/c64_stubs.asm  the few OS calls the game relies on: INKEY
;;                           (keyboard + joystick), vsync, name entry.
;;  - src-c64/ATTRACT*.asm   the Enhanced version's attract sequence and tune
;;  - src-c64/SOUND.asm      sound effects: OSWORD 7 and the BBC
;;                           envelopes on SID
;;
;; src/DOWN.6502 is NOT translated/included: it's the BBC's own
;; relocating loader, meaningless on C64 where the KERNAL loader puts the
;; PRG where its 2-byte header says.

.include "src-c64/c64.inc"
.include "src-c64/CONST.asm"
.include "src-c64/ZPWORK.asm"
.include "src-c64/ABSWORK.asm"

.segment "STARTUP"
.segment "INIT"
.segment "ONCE"

.segment "CODE"
    ; Code execution starts cleanly right here at address $080D
    sei

    lda #$0B                    ; screen off: the loading picture is about to be written over
    sta VIC_CTRL1               ; (c64_screen_init turns it on again)

    jsr attract_load            ; before the screen overwrites its copy
    jsr highdata_load

    ; The BBC loader (DOWN.6502 "killzp") zeroes zero page before the
    ; game starts, and the game relies on it: stale bike pointers/sizes
    ; and similar variables would otherwise hold KERNAL leftovers. Clear
    ; the two ranges the linker config gives the game ($22-$7F, $A9-$FD).
    lda #0
    ldx #$22
clr_zp1:
    sta $00,x
    inx
    cpx #$80
    bne clr_zp1
    ldx #$A9
clr_zp2:
    sta $00,x
    inx
    cpx #$FE
    bne clr_zp2

    jsr c64_screen_init
    jsr draw_hud
    jsr sid_music_init      ; leaves its own music-only IRQ installed, I clear
    sei
    jsr setup_sky_split     ; ... replaced by the frame IRQ (colour split + music tick)
    cli
    jmp exec

.include "src-c64/c64_stubs.asm"
.include "src-c64/SIDMUSIC.asm"
.include "src-c64/SOUND.asm"
.include "src-c64/ATTRACTGAME.asm"
.include "src-c64/ATTRACTDEMO.asm"
.include "src-c64/C64SCREEN.asm"

.include "src-c64/MODULE.asm"
.include "src-c64/INIT.asm"
.include "src-c64/SPRITES.asm"
.include "src-c64/BIKES.asm"
.include "src-c64/OBIKES.asm"
.include "src-c64/OBIKES2.asm"
.include "src-c64/OBIKES3.asm"
.include "src-c64/OBIKES4.asm"
.include "src-c64/OBIKES5.asm"
.include "src-c64/ROUT1.asm"
.include "src-c64/ROUT2.asm"
.include "src-c64/ROUT3.asm"
.include "src-c64/ROAD1.asm"
.include "src-c64/KERB.asm"
.include "src-c64/CTRACK.asm"
.include "src-c64/UPDATE.asm"
.include "src-c64/MROAD.asm"
.include "src-c64/TRACK1.asm"
.include "src-c64/MINI.asm"
.include "src-c64/MUSIC1.asm"
.include "src-c64/ROFFSET.asm"
.include "src-c64/KERBGRA.asm"
.include "src-c64/HIGH.asm"
.include "src-c64/END.asm"
.include "src-c64/ENDB.asm"
.include "src-c64/END2.asm"
