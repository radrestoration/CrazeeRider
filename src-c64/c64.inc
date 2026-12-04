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

; Screen layout: VIC bank 2 ($8000-$BFFF), selected once at init.
;   $8000  screen/colour-pointer RAM (sprite pointers in its last 8 bytes)
;   $A000  bitmap, $A000-$BF3F
; Two ROM shadows rule out the other places:
; - the VIC sees character ROM at $9000-$9FFF in this bank (and at
;   $1000-$1FFF in bank 0);
; - the sprite blit reads the bitmap back, so the CPU must see RAM there:
;   a bitmap under KERNAL ($E000) read ROM bytes. $A000 is under BASIC,
;   which c64_screen_init banks out ($01=$36).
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
