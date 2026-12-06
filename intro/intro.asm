;; Crazee Rider (C64 port) - the loading screen, a program of its own that loads the game.
;;
;; The Enhanced version shows its full-screen picture while the game loads; this does the same. The picture
;; (the one the attract sequence shows, from tools/gen_attract_art.py) is a multicolour bitmap in VIC bank 3,
;; which the game's file leaves alone while it loads over this program. The picture stays for about 3 seconds
;; (or until a key or the joystick is pressed), then the loader goes to $0334 and loads the file "GAME".

.setcpu "6502"

ptr     = $fb               ; 2
dst     = $fd               ; 2
ref     = $f9               ; 2
tmp     = $f7
armed   = $f6               ; 1 = no key has been down since the picture came up
cnt     = $f4               ; 2: frames left

BITMAP  = $e000
PICSCR  = $cc00
COLOURS = $16               ; pixel 1 white, pixel 2 blue (screen RAM), pixel 3 red (colour RAM), as in the game
COLOUR3 = $02

.segment "LOADADDR"
    .word $0801
.segment "STUB"
    .word @next
    .word 10
    .byte $9e, "2064", 0
@next:
    .word 0

.segment "CODE"
start:
    sei
    lda #$35
    sta $01
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d01a
    sta $d015
    lda $ba
    cmp #8
    bcc @default
    cmp #12
    bcc @save
@default:
    lda #8                      ; (a PRG autostart may not leave a disk device in $ba)
@save:
    sta loader_src              ; its first byte: the device the game is loaded from
    jsr show_picture
    jsr wait_picture
    ; ---- the loader goes to $0334 (the game's file does not cover it), then runs ----
    ldx #loader_end - loader_src - 1
@copy:
    lda loader_src,x
    sta $0334,x
    dex
    bpl @copy
    jmp $0334 + 1               ; (past the device number)

; (runs at $0334)
loader_src:
    .byte 8
    lda #$37
    sta $01
    lda $0334
    sta $ba
    lda #4
    ldx #<($0334 + (loader_name - loader_src))
    ldy #>($0334 + (loader_name - loader_src))
    jsr $ffbd                   ; SETNAM
    lda #1
    ldx $ba
    ldy #1                      ; load where the file says
    jsr $ffba                   ; SETLFS
    lda #0
    jsr $ffd5                   ; LOAD
    bcs @error
    lda $dc0d                   ; the machine as BASIC leaves it for RUN: the timer interrupt enabled
    lda #$81
    sta $dc0d
    jmp $080d                   ; the game's entry
@error:
    lda #2
    sta $d020                   ; red border and stop
    jmp *
loader_name:
    .byte $47, $41, $4d, $45     ; GAME in PETSCII (the c64 target would convert a string)
loader_end:
    .assert loader_end - loader_src <= 128, error, "relocated loader exceeds the copy loop"

; show_picture: the loading picture, in VIC bank 3
show_picture:
    lda #$0b
    sta $d011                   ; (screen off while it is made)
    lda #0
    sta $d020
    sta $d021
    lda $dd00
    and #$fc
    sta $dd00
    lda #$38                    ; screen $cc00, bitmap $e000
    sta $d018
    lda #$18
    sta $d016
    ldx #0
@s: lda #COLOURS
    sta PICSCR,x
    sta PICSCR+$100,x
    sta PICSCR+$200,x
    sta PICSCR+$300,x
    lda #COLOUR3
    sta $d800,x
    sta $d900,x
    sta $da00,x
    sta $db00,x
    inx
    bne @s
    ; the bitmap, packed as for the attract picture (tools/gen_attract_art.py):
    ;   n < 128: n+1 literal bytes follow; n >= 128: copy (n & 127) + 3 bytes from the offset (2 bytes) back; $FF: end
    lda #<picture
    sta ptr
    lda #>picture
    sta ptr+1
    lda #<BITMAP
    sta dst
    lda #>BITMAP
    sta dst+1
    ldy #0
@next:
    jsr getb
    cmp #$ff
    beq @done
    tax
    bmi @copy
    inx
@lit:
    jsr getb
    sta (dst),y
    jsr putb
    dex
    bne @lit
    beq @next
@copy:
    and #$7f
    clc
    adc #3
    tax
    jsr getb
    sta ref
    jsr getb
    sta ref+1
    sec
    lda dst
    sbc ref
    sta ref
    lda dst+1
    sbc ref+1
    sta ref+1
@cb:
    lda (ref),y
    sta (dst),y
    inc ref
    bne @r
    inc ref+1
@r: jsr putb
    dex
    bne @cb
    beq @next
@done:
    lda #$3b
    sta $d011
    rts

; getb: A = the next packed byte (preserves X and Y)
getb:
    lda (ptr),y
    inc ptr
    bne @r
    inc ptr+1
@r: rts

; putb: dst + 1 (preserves A, X and Y)
putb:
    inc dst
    bne @r
    inc dst+1
@r: rts

; wait_picture: the picture stays up for 3 seconds (150 frames on a PAL machine, 180 on NTSC), or until a key or the
; joystick is pressed; a key still down from the start has to be let go first.
wait_picture:
    lda #0
    sta tmp
    sta armed
@top:
    lda $d011                   ; the raster counter's bit 8: set from line 256 to the end of the frame
    bpl @top
@scan:
    lda $d012
    cmp tmp
    bcc @low
    sta tmp                     ; the highest line seen: 311 (55 past 256) on PAL, 262 (6) on NTSC
@low:
    lda $d011
    bmi @scan
    lda #<150
    ldx #>150
    ldy tmp
    cpy #24
    bcs @pal
    lda #<180
    ldx #>180
@pal:
    sta cnt
    stx cnt+1
@frame:
    lda $d011
    bpl @frame
@end:
    lda $d011
    bmi @end                    ; (a frame has passed)
    jsr any_key
    bne @down
    lda #1
    sta armed
    bne @tick
@down:
    lda armed
    bne @done
@tick:
    lda cnt
    bne @lo
    dec cnt+1
@lo:
    dec cnt
    lda cnt
    ora cnt+1
    bne @frame
@done:
    lda #$ff
    sta $dc00
    rts

; any_key: A = 1 if any key (every keyboard column at once) or the port 2 joystick is down, else 0
any_key:
    lda #0
    sta $dc00
    lda $dc01
    cmp #$ff
    bne @yes
    lda #$ff
    sta $dc00
    lda $dc00
    and #$1f
    cmp #$1f
    bne @yes
    lda #0
    rts
@yes:
    lda #1
    rts

.segment "RODATA"
picture:
.incbin "build/c64/attract_pic.bin"
