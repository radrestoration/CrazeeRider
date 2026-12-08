;
; C64 stand-ins for the BBC MOS entry points the translated source
; still calls by name. Only what the game relies on is implemented:
;   OSBYTE $81  INKEY(-n): is BBC key X down? (Y=$FF if so, else 0)
;   OSBYTE 19   wait for vertical sync
;   OSBYTE $80  joystick as an ADC channel (the K option)
;   OSRDCH      wait for a key (high-score name entry), via a CIA scan
;   OSWORD 7    SOUND, passed to SOUND.asm
; Everything else (OSWRCH, OSASCI, other OSWORDs and OSBYTEs) is a no-op.
;
; Keyboard is scanned directly through CIA1 with interrupts off so the
; KERNAL scan run from our IRQ handlers can't interleave. Joystick port
; 2 is merged into Z/X/:/// and SPACE, read the same way Galaforce does.
;
.segment "CODE"

osword:
    cmp #7              ; SOUND
    bne os_none
    jmp sound_osword    ; SOUND.asm
osasci:
oswrch:
os_none:
    rts

osbyte:
    cmp #$81
    beq ob_inkey
    cmp #19
    beq ob_vsync
    cmp #$80
    beq ob_adc
    rts

ob_inkey:
    txa
    ldy #ik_count-1
ik_find:
    cmp ik_codes,y
    beq ik_found
    dey
    bpl ik_find
    ldy #0              ; not a key we map: report "up"
    rts
ik_found:
    php
    sei
    lda ik_cols,y
    sta $DC00
    nop
    nop
    lda $DC01
    and ik_rows,y
    beq ik_down
    lda ik_joys,y       ; no key: the joystick (port 2) can stand in for it
    beq ik_up
    lda #$FF            ; column lines high so the matrix can't reach the port
    sta $DC00
    lda $DC00
    eor #$FF            ; 1 = pressed (bit0 up, 1 down, 2 left, 3 right, 4 fire)
    and ik_joys,y
    bne ik_down
ik_up:
    lda #$FF
    sta $DC00
    plp
    dey                 ; a code can have alternate keys further down the table
    bmi ik_none
    txa
    jmp ik_find
ik_none:
    ldy #0
    rts
ik_down:
    lda #$FF
    sta $DC00
    plp
    ldy #$FF
    rts

; Returns once per video frame: waits out raster line 251 if we're on
; it, then waits for the next arrival. Polls the VIC itself so it needs
; no IRQ cooperation.
ob_vsync:
    jsr attract_flag_step       ; the title's waving flag
    pha
    ; the attract tune's interrupt can run over the line waited for below,
    ; so while it plays, wait for the next frame interrupt instead
    lda attract_on
    beq vs_leave
    lda attract_frames
vs_frame:
    cmp attract_frames
    beq vs_frame
    pla
    rts
vs_leave:
    lda $D012
    cmp #251
    beq vs_leave
vs_arrive:
    lda $D012
    cmp #251
    bne vs_arrive
    pla
    rts

; Joystick as ADC: X=1 horizontal, X=2 vertical. chkjoy/chkjoy2
; (ROUT2.asm) read Y >= $C0 as left/forward and Y < $40 as right/back.
ob_adc:
    php
    sei
    lda #$FF
    sta $DC00
    lda $DC00
    plp
    eor #$FF            ; bit0 up, bit1 down, bit2 left, bit3 right
    cpx #1
    bne adc_vert
    pha
    and #$04
    bne adc_high
    pla
    pha
    and #$08
    bne adc_low
    pla
    ldy #$80
    rts
adc_vert:
    pha
    and #$01
    bne adc_high
    pla
    pha
    and #$02
    bne adc_low
    pla
    ldy #$80
    rts
adc_high:
    pla
    ldy #$FF
    rts
adc_low:
    pla
    ldy #$00
    rts

; High-score name entry: wait for a key press (after the previous key
; is released) and return its ASCII. We can't use the KERNAL keyboard
; queue: its IRQ routine ($EA31) writes zero-page locations this game
; uses for its own variables, so our IRQ handlers never call it. The
; unshifted PETSCII key table in KERNAL ROM ($EB81, indexed
; column*8+row) does the matrix -> character translation. DEL ($14)
; becomes the BBC's $7F; carry is always clear (no ESCAPE).
; Joystick fire counts as RETURN, or a joystick player could never leave
; the name entry.
osrdch:
osr_release:
    jsr key_scan
    bpl osr_release
    jsr joy_fire
    bne osr_release
osr_press:
    jsr joy_fire
    bne osr_fire
    jsr key_scan
    bmi osr_press
    tax
    lda $EB81,x
    cmp #$FF            ; shift/ctrl/etc. have no character
    beq osr_press
    cmp #$14
    bne osr_done
    lda #$7F
osr_done:
    clc
    rts
osr_fire:
    lda #$0D
    clc
    rts

; joy_fire: Z clear if fire (port 2) is down.
joy_fire:
    lda #$FF
    sta $DC00
    lda $DC00
    and #$10
    eor #$10
    rts

; key_scan: A = matrix index (column*8+row, 0-63) of the first key
; found down, or $FF (N set) if none.
key_scan:
    php
    sei
    ldx #0
    lda #$FE
ks_col:
    sta $DC00
    tay                 ; Y = column-select pattern
    nop
    nop
    lda $DC01
    cmp #$FF
    bne ks_hit
    tya
    sec
    rol a
    inx
    cpx #8
    bne ks_col
    lda #$FF
    sta $DC00
    plp
    lda #$FF
    rts
ks_hit:
    ldy #0
ks_row:
    lsr a
    bcc ks_got
    iny
    bne ks_row
ks_got:
    sty ks_tmp
    txa
    asl a
    asl a
    asl a
    clc
    adc ks_tmp
    sta ks_tmp
    lda #$FF
    sta $DC00
    plp
    lda ks_tmp
    rts
ks_tmp:
    .byte 0

; BBC key code, CIA1 column-select value, CIA1 row mask, joystick mask
ik_codes:
    .byte $9E, $BD, $B7, $97, $9D, $C8, $B9, $AE
    .byte $8F, $CF, $CE, $EE, $ED, $EC, $CB
; alternates: A, ; and = (where VICE puts a host ') accelerate, CRSR-down
; brakes, , and . steer
    .byte $B7, $B7, $B7, $97, $9E, $BD
ik_count = * - ik_codes
;           Z    X    :    /   SPC   P    K    S
ik_cols:
    .byte $FD, $FB, $DF, $BF, $7F, $DF, $EF, $FD
;         STOP  1    2    3    4    5    6
    .byte $7F, $7F, $7F, $FD, $FD, $FB, $FB
;          A    ;    =  CRSR-dn  ,    .
    .byte $FD, $BF, $BF, $FE, $DF, $DF
ik_rows:
    .byte $10, $80, $20, $80, $10, $02, $20, $20
    .byte $80, $01, $08, $01, $08, $01, $08
    .byte $04, $04, $20, $80, $80, $10
; joystick bit that stands in for each key (as Galaforce does)
ik_joys:
    .byte $04, $08, $01, $02, $10, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00
