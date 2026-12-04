; Crazee Rider C64 port - standard C64 hardware/KERNAL equates.

.ifndef C64_INC
C64_INC = 1

; VIC-II
VIC_BASE     = $D000

VIC_CTRL1    = VIC_BASE + $11
VIC_CTRL2    = VIC_BASE + $16
VIC_MEM_SET  = VIC_BASE + $18
VIC_BORDER   = VIC_BASE + $20
VIC_BG_CLR0  = VIC_BASE + $21
VIC_BG_CLR1  = VIC_BASE + $22
VIC_BG_CLR2  = VIC_BASE + $23
VIC_SPR_MCOL0 = VIC_BASE + $25
VIC_SPR_MCOL1 = VIC_BASE + $26
VIC_IRQ      = VIC_BASE + $19
VIC_IRQ_EN   = VIC_BASE + $1A
VIC_RASTER   = VIC_BASE + $12

; CIA2 port A: bits 0-1 select which 16K bank the VIC-II reads video
; memory from (inverted: %11=bank0/default $0000-$3FFF, %00=bank3
; $C000-$FFFF - see C64SCREEN.asm).
CIA2_PRA     = $DD00

; Colour RAM (nibble per screen cell, the pixel-value-"11" colour in
; multicolor bitmap mode) - NOT bank-switched, always here regardless
; of which VIC bank is selected.
CLR_BASE     = $D800

; Road/game screen layout - VIC bank 2 ($8000-$BFFF), selected once at
; init and left alone (see C64SCREEN.asm's c64_screen_init).
;
; History: bank 2 was tried first and rejected because VIC-II has a
; hardware quirk where banks 0 and 2 each have a 4K window
; ($1000-$1FFF / $9000-$9FFF) hard-wired to show character ROM instead
; of RAM, regardless of what's actually written there - confirmed the
; hard way (bitmap data in that window displayed as a dense,
; text-shaped pattern - literal font ROM bleeding through,
; reinterpreted as 2bpp pixels). Moved to bank 3 ($C000-$FFFF, clear of
; that window) instead.
;
; Bank 3 then turned out to have a DIFFERENT, CPU-side shadow: its
; bitmap (bank-offset $2000, absolute $E000-$FF3F, chosen to dodge the
; $D000-$DFFF I/O hole) sits inside the KERNAL ROM's own address range.
; Writes there are fine (writes always bypass ROM/IO-banking on the
; 6502's $01-port memory config), but mvemybik's sprite blit (SPRITES.
; asm) does a genuine READ-modify-write EOR, not a blind poke - and
; CPU READS *are* affected by $01-port banking. With the KERNAL banked
; in (the default, never changed), every read-back during that EOR was
; silently pulling KERNAL ROM bytes instead of the bitmap's actual RAM
; content, XORing the sprite against essentially random ROM data -
; this was the real cause of the "corrupted squares", confirmed by
; comparing a live VICE memory dump (bank ram) against the KERNAL ROM
; image byte-for-byte: they matched. (display_road/update_road/
; blit_mountains never showed this because they're pure pokes, no
; read-back - the old "this code never reads its own bitmap back"
; assumption below was true right up until mvemybik's XOR blit was
; added.)
;
; Back to bank 2, this time placing the bitmap at bank-offset $2000
; (absolute $A000-$BF3F) instead of offset $0000 - that's clear of the
; $9000-$9FFF VIC-II char-ROM shadow (which only covers the bank's
; SECOND 4K, not $A000-$BFFF). $A000-$BFFF is BASIC ROM on the CPU
; side, though, so c64_screen_init also banks BASIC out via the $01
; port ($36: BASIC -> RAM, KERNAL and I/O left alone) - KERNAL stays
; in since SIDMUSIC.asm/ATTRACTMUSIC.asm/this file's own irq_sky_split
; all deliberately chain to KERNAL's $EA31 for free keyboard scanning,
; and nothing here calls into BASIC ROM at all, so banking it out costs
; nothing.
;
; Screen/colour-pointer RAM goes in the bank's one remaining free,
; non-shadowed 1K-aligned spot: bank offset $0000 (absolute $8000) -
; see C64SCREEN.asm for the $D018 derivation.
BITMAP_BASE  = $A000
SCN_BASE     = $8000
; Sprite data must live in the same 16K VIC bank, 64-byte aligned.
; Right after the 1K screen/colour-pointer block (which only uses 1000
; of its 1024 bytes - the last 8, $83F8-$83FF, are the hardware sprite
; pointers) - there's 3K free here ($8400-$8FFF) before the $9000-$9FFF
; char-ROM shadow window.
SPRITE_BASE  = $8400

; Throwaway destination for the unwanted second image in shwmybik
; (BIKES.asm): the sprite blit is 30 lines tall (4 cell rows, ~1.3K).
BIKE_SCRATCH = $8800

; BBC MODE 5 and C64 multicolor bitmap share the same byte layout
; (320 bytes per 8-line row, 8 bytes per 4-pixel column), so a BBC
; screen address in rows 0-25 maps to the C64 bitmap as
; BITMAP_BASE + (address - $5800) with no other change. Rows below that
; (the BBC's taller dashboard) are squeezed up by 48 lines at run time
; instead - see xycalc and bbc_to_c64 in C64SCREEN.asm.

; Chequered-flag graphic position (BBC $58F8: row 0, byte 248), top right
; of the sky, 8 cells wide x 4 rows tall.
FLAG_BASE    = BITMAP_BASE+$F8

; SID
SID_BASE     = $D400

; KERNAL
SCINIT  := $FF81
IOINIT  := $FF84
RAMTAS  := $FF87
RESTOR  := $FF8A
SETLFS  := $FFBA
SETNAM  := $FFBD
OPEN    := $FFC0
CLOSE   := $FFC3
CHKIN   := $FFC6
CHKOUT  := $FFC9
CLRCHN  := $FFCC
CHRIN   := $FFCF
CHROUT  := $FFD2
LOAD    := $FFD5
SAVE    := $FFD8
SETTIM  := $FFDB
RDTIM   := $FFDE
STOP    := $FFE1
GETIN   := $FFE4

IRQVec  := $0314
BRKVec  := $0316
NMIVec  := $0318

.endif
