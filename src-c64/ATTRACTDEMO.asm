;
; The rest of the Enhanced version's attract sequence, taken from its code
; (disc file MCRider):
;
;   title, about 10 s              (INIT.asm, dispheader)
;   high scores, 4 s, with a waving flag
;   full-screen picture, about 10 s
;   a demo race: one lap of one of the first four tracks, computer driven
;   ... and round again.
;
; Space starts a game, except during the demo, where it returns to the
; title. The tune (ATTRACTGAME.asm) plays throughout.
;
; The picture and flag frames are extracted from the disc by
; tools/gen_attract_art.py. The picture is kept compressed in the RAM at
; $C400, which runs on under the I/O area.
;

.include "c64.inc"

PIC_STORE     = $C400
PIC_END       = $E000
PIC_COLOURS   = $16             ; pixel 1 white, pixel 2 blue ...
PIC_COLOUR3   = $02             ; ... pixel 3 red
FLAG_COL      = 32              ; the waving flag: 3 rows of 6 cells
FLAG_FRAMES   = 4
FLAG_RATE     = 4               ; video frames per flag frame
FLAG_SIZE     = 3*48
; The high score table (HIGH.asm, phi) flashes while the flag waves, as in
; the Enhanced version: the first entry green <-> off, the others white <->
; red, changing every 2nd flag frame (every flag frame was too fast). Only the cells' colours change: the
; first entry's green is pixel 2 (screen RAM, low nibble), the others'
; white is pixel 3 (colour RAM).
FLASH_COL     = 1
FLASH_COLS    = 32
FLASH_ROW     = 8               ; the first entry; the others every 2 rows
FLASH_ENTRIES = 6

.zeropage

ad_src:  .res 2
ad_dst:  .res 2
ad_ref:  .res 2

.segment "ATTRACT"
picture_packed:
.incbin "build/c64/attract_pic.bin"
picture_packed_end:
.assert picture_packed_end - picture_packed <= PIC_END - PIC_STORE, error, "picture too big"
PICTURE_PAGES = >(picture_packed_end - picture_packed + 255)

.segment "RODATA"

flag_frames:
.incbin "build/c64/attract_flag.bin"

flag_lo:
.repeat FLAG_FRAMES, I
.byte <(flag_frames + I*FLAG_SIZE)
.endrep
flag_hi:
.repeat FLAG_FRAMES, I
.byte >(flag_frames + I*FLAG_SIZE)
.endrep

dodge_steer:
.byte 2,1

.segment "DATA"

demo_on:        .byte 0         ; the computer is racing
flag_on:        .byte 0
flag_wait:      .byte 0
flag_frame:     .byte 0
flash_phase:    .byte 0         ; 0 as drawn, 1 changed
pic_count:      .byte 0
; the computer driver (the Enhanced version's $062F-$0631)
dodge_time:     .byte 0
centre_time:    .byte 0
dodge_value:    .byte 0

.segment "CODE"

; picture_store: move the packed picture into place. Called from
; attract_load, with interrupts off and all RAM switched in.
picture_store:
    lda #<picture_packed
    sta ps_from+1
    lda #>picture_packed
    sta ps_from+2
    lda #>PIC_STORE
    sta ps_to+2
    ldx #PICTURE_PAGES
    ldy #0
ps_from:
    lda picture_packed,y
ps_to:
    sta PIC_STORE,y
    iny
    bne ps_from
    inc ps_from+2
    inc ps_to+2
    dex
    bne ps_from
    rts

; pic_byte: A = the next packed byte. The store runs under the I/O area, so
; switch that out, without interrupts, for each read. Preserves X and Y.
pic_byte:
    php
    sei
    lda $01
    pha
    lda #$34
    sta $01
    sty pb_y+1
    ldy #0
    lda (ad_src),y
    sta pb_a+1
    pla
    sta $01
    inc ad_src
    bne pb_y
    inc ad_src+1
pb_y:
    ldy #0
    plp
pb_a:
    lda #0
    rts

; picture_draw: unpack the picture over the whole bitmap.
picture_draw:
    lda #<PIC_STORE
    sta ad_src
    lda #>PIC_STORE
    sta ad_src+1
    lda #<BITMAP_BASE
    sta ad_dst
    lda #>BITMAP_BASE
    sta ad_dst+1

; unpack: ad_src (any RAM) to ad_dst (format in tools/gen_attract_art.py).
unpack:
    ldy #0
pd_next:
    jsr pic_byte
    cmp #$FF
    beq pd_done
    tax
    bmi pd_copy
    inx                         ; literals
pd_literal:
    jsr pic_byte
    sta (ad_dst),y
    inc ad_dst
    bne pd_l2
    inc ad_dst+1
pd_l2:
    dex
    bne pd_literal
    beq pd_next                 ; always
pd_copy:
    and #$7F
    clc
    adc #3
    tax
    jsr pic_byte                ; offset back
    sta ad_ref
    jsr pic_byte
    sta ad_ref+1
    lda ad_dst
    sec
    sbc ad_ref
    sta ad_ref
    lda ad_dst+1
    sbc ad_ref+1
    sta ad_ref+1
pd_copy_byte:
    lda (ad_ref),y
    sta (ad_dst),y
    inc ad_ref
    bne pd_c2
    inc ad_ref+1
pd_c2:
    inc ad_dst
    bne pd_c3
    inc ad_dst+1
pd_c3:
    dex
    bne pd_copy_byte
    beq pd_next                 ; always
pd_done:
    rts

; attract_picture: show the picture for about 10 s. Returns with Z set if
; space was pressed. The screen must be redrawn afterwards.
attract_picture:
    lda #0
    sta split_sky
    sta split_road
    sta VIC_BG_CLR0
    jsr fx19
    lda #0                      ; all black while it is unpacked
    jsr csi_fill_screen
    lda #0
    jsr csi_fill_colour
    jsr picture_draw
    lda #PIC_COLOURS
    jsr csi_fill_screen
    lda #PIC_COLOUR3
    jsr csi_fill_colour
    lda #50
    sta pic_count
ap_wait:
    ldy #10
    jsr frame_delay
    jsr spcts0
    beq ap_done
    dec pic_count
    bne ap_wait
    lda #1                      ; Z clear: timed out
ap_done:
    rts

; attract_screen: put back the screen that the title and game draw on.
attract_screen:
    php
    jsr c64_screen_init
    jsr draw_hud
    ldx #1
    jsr keyinfo
    ldx #2
    jsr keyinfo
    jsr show_score
    jsr dispchq
    lda #0                      ; the sky stays black until a game
    sta split_sky
    lda #ROAD_COLOUR
    sta split_road
    plp
    rts

; The waving "HI SCORE" flag, in place of the chequered flags.
attract_flag_show:
    ldx #$3F
    lda #0
fs_clear:
    sta FLAG_BASE,x
    sta FLAG_BASE+$140,x
    sta FLAG_BASE+$280,x
    sta FLAG_BASE+$3C0,x
    dex
    bpl fs_clear
    sta flag_frame
    lda #1
    sta flag_wait
    sta flag_on
    sta flash_phase             ; the first step changes it to "as drawn"
    rts

; flag_stop: the flag and the table's flashing stop, the table back to its
; normal colours.
flag_stop:
    lda #0
    sta flag_on
    sta flash_phase
; flash_apply: put the table's cell colours as flash_phase says.
flash_apply:
    ldx flash_phase
    lda flash_scr,x
    ldy #FLASH_COLS-1
fa_first:
    sta SCN_BASE+FLASH_ROW*40+FLASH_COL,y
    dey
    bpl fa_first
    lda flash_clr,x
    .repeat FLASH_ENTRIES-1, I
    ldy #FLASH_COLS-1
:   sta CLR_BASE+(FLASH_ROW+2+2*I)*40+FLASH_COL,y
    dey
    bpl :-
    .endrep
    rts

flash_scr: .byte $25, $20       ; red/green as c64_screen_init, green off
flash_clr: .byte 1, 2           ; white, red

; attract_flag_step: called at each frame wait. Preserves everything.
attract_flag_step:
    php
    pha
    lda flag_on
    beq fl_done
    dec flag_wait
    bne fl_done
    lda #FLAG_RATE
    sta flag_wait
    txa
    pha
    tya
    pha
    lda flag_frame
    and #1
    bne fl_noflash              ; every 2nd flag frame: 8 video frames
    lda flash_phase
    eor #1
    sta flash_phase
    jsr flash_apply
fl_noflash:
    ldx flag_frame
    lda flag_lo,x
    sta ad_src
    lda flag_hi,x
    sta ad_src+1
    inx
    txa
    and #FLAG_FRAMES-1
    sta flag_frame
    ldy #47
fl_row0:
    lda (ad_src),y
    sta BITMAP_BASE+FLAG_COL*8,y
    dey
    bpl fl_row0
    ldy #95
    ldx #47
fl_row1:
    lda (ad_src),y
    sta BITMAP_BASE+320+FLAG_COL*8,x
    dey
    dex
    bpl fl_row1
    ldy #143
    ldx #47
fl_row2:
    lda (ad_src),y
    sta BITMAP_BASE+640+FLAG_COL*8,x
    dey
    dex
    bpl fl_row2
    pla
    tay
    pla
    tax
fl_done:
    pla
    plp
    rts

; demo_drive: the computer's controls for one game loop, from the
; Enhanced version ($23E6). Sets temp1+1 (2 accelerate, 1 brake, 0 neither)
; and myrelx (2 left, 1 right, 0 straight), as controls does from the keys.
demo_drive:
    ; speed, from the bend
    ldx #2
    lda road_direct
    bmi dd_speed
    ldy myspeed
    ldx #1
    lda curve_dest
    cmp #2
    bcs dd_sharp
    cpy #135
    bcs dd_speed
    cpy #132
    bcc dd_faster
    dex
    beq dd_speed
dd_sharp:
    cpy #126
    bcs dd_speed
    cpy #123
    bcc dd_faster
    dex
    beq dd_speed
dd_faster:
    ldx #2
dd_speed:
    bit track_fin
    bpl dd_set_speed
    ldx #1
dd_set_speed:
    stx temp1+1

    ; steering: back to the middle, with a pause once there
    ldx #0
    lda centre_time
    beq dd_aim
    dec centre_time
    bpl dd_steer
dd_aim:
    inx
    ldy myx
    cpy #centre-4
    bne dd_off_centre
    lda #16
    sta centre_time
    dex
    beq dd_steer
dd_off_centre:
    bcc dd_steer
    inx
dd_steer:
    stx myrelx

    ; swerve from a bike close ahead, once the race is under way
    lda dodge_time
    bne dd_swerve
    lda stcnt
    cmp #$D0
    bcs dd_done
    ldx #maxbikes-1
dd_bike:
    lda obike_st,x
    bpl dd_next
    ldy obike_y,x
    cpy #72
    bcc dd_next
    lda #0
    cpy #road_height
    bcs dd_offset
    lda old_left,y              ; the road's left edge on that line
    sec
dd_offset:
    adc obike_xoff,x
    sec
    sbc myx
    php                         ; carry: it is to the right
    bcs dd_near
    eor #$FF
    adc #1
dd_near:
    tay
    pla
    cpy #20
    bcs dd_next
    and #1
    eor #1                      ; away from it ...
    ldy obike_y,x
    cpy #myy-3
    bcc dd_ahead
    eor #1
    bpl dd_choose               ; always
dd_ahead:
    bit road_direct             ; ... or, further off, with the bend
    bmi dd_choose
    lda road_direct
    eor #1
dd_choose:
    tay
    lda dodge_steer,y
    sta dodge_value
    lda #4
    sta dodge_time
dd_swerve:
    dec dodge_time
    lda dodge_value
    sta myrelx
dd_done:
    rts
dd_next:
    dex
    bpl dd_bike
    rts
