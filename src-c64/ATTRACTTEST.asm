;
; Listening test for the attract tune (see AttractNative-test-c64.mak.asm):
; the original engine at $8000, where it was assembled to run, with keys to
; compare variations and move around the tune.
;
; Keys, to compare by ear:
;   1  first version: drums always borrow the second tone's voice, and any
;      rise in volume restarts the note
;   2  (default) drums borrow the quietest tone's voice, only for the loud
;      part of each hit, and small rises in volume are ignored
;   The two drums (both white noise), chosen separately:
;   high drum (shift rate 4 MHz/512): 3 an octave below the BBC, 4
;     (default) BBC pitch, 5 two octaves below, 6 as 3 through the
;     low-pass filter
;   low drum (4 MHz/2048): Q (default) BBC pitch, W an octave below,
;     E muffled, T a falling triangle "thump" before the hiss
;   D  (held) drums alone
; and to move around the tune:
;   R  restart     F  forward 10 s     B  back 10 s
;
; Forward runs the engine without sound. Back restores a copy of the
; engine's state, saved every 10 s (the last SLOTS of them), and runs on
; from there.


.include "c64.inc"

BANK          = $8000
SNAP_BASE     = $2C00           ; saved states, above the program
SNAP_SIZE     = 323             ; see state_list
SLOTS         = 64              ; a power of 2
NOW_ROW       = $0400+15*40
TIME_ROW      = $0400+16*40

.import __ONCE_RUN__
.assert __ONCE_RUN__ <= SNAP_BASE, lderror, "program runs into the saved states"
.assert SNAP_BASE + SLOTS*SNAP_SIZE <= BANK, error, "saved states overlap the engine"

CIA_PAL       = 19705 - 1       ; 985248 Hz / 50
CIA_NTSC      = 20455 - 1       ; 1022727 Hz / 50

.zeropage

an_ptr:  .res 2
an_dst:  .res 2

.segment "DATA"

video_is_pal: .byte 0

; position: 10 s block, then seconds and 50ths within it
pos_block:    .byte 0
pos_sec:      .byte 0
pos_tick:     .byte 0
saved_count:  .byte 1           ; saved states usable, ending at pos_block
keys_down:    .byte 0           ; R, F, B held last tick
goal_sec:     .byte 0
goal_tick:    .byte 0
copy_restore: .byte 0
copy_index:   .byte 0
copy_len:     .byte 0

.segment "RODATA"

; Everything the engine changes while playing (found by running the whole
; tune), and the sound chip's state. Address, length.
state_list:
.word $0080
.byte 10
.word BANK+$000C
.byte 3
.word BANK+$02A4
.byte 14
.word BANK+$02C1
.byte 110
.word BANK+$033D
.byte 170
.word BANK+$0410
.byte 1
.word BANK+$071B
.byte 1
.word BANK+$0A2A
.byte 1
.word BANK+$0D39
.byte 1
.word sn_period_lo
.byte 12
state_end:

; R, F, B
act_col:
.byte $FB,$FB,$F7
act_row:
.byte $02,$20,$10
act_bit:
.byte 1,2,4

help_text:
.byte 147
.byte "attract tune test",13,13
.byte "1  first version",13
.byte "2  less stutter",13,13
.byte "high drum:",13
.byte "  3 octave lower  4 bbc pitch",13
.byte "  5 lower         6 muffled",13
.byte "low drum:",13
.byte "  q as before     w lower",13
.byte "  e muffled       t thump",13,13
.byte "d  (hold) drums alone",13
.byte "r restart  f forward  b back",13,13
.byte "now:",13
.byte "time:",0

; setting keys: column to drive low, row bit, which setting (offset from
; an_smooth), its value, screen code to show
set_keys:
.byte $7F,$01, 0,0,'1'
.byte $7F,$08, 0,1,'2'
.byte $FD,$01, 1,0,'3'
.byte $FD,$08, 1,1,'4'
.byte $FB,$01, 1,2,'5'
.byte $FB,$08, 1,3,'6'
.byte $7F,$40, 2,0,17           ; Q
.byte $FD,$02, 2,1,23           ; W
.byte $FD,$40, 2,2,5            ; E
.byte $FB,$40, 2,3,20           ; T
set_end:

bank_image:
.incbin "disasm/enhanced/raw/36_MCRsr6"
bank_end:
BANK_PAGES = >(bank_end - bank_image + 255)

.segment "CODE"

attract_native_init:
    ldx #0
an_print:
    lda help_text,x
    beq an_printed
    jsr $FFD2                   ; KERNAL CHROUT
    inx
    bne an_print
an_printed:
    sei
    lda #$FF
    sta $DC02                   ; keyboard: port A drives, port B reads
    lda #0
    sta $DC03
    jsr restart
    jsr detect_video_standard
    sta video_is_pal

    ; CIA1 timer A at 50 Hz is the only interrupt
    lda #$7F
    sta $DC0D
    lda $DC0D
    lda #0
    sta VIC_IRQ_EN
    lda video_is_pal
    beq an_ntsc
    lda #<CIA_PAL
    ldx #>CIA_PAL
    bne an_timer
an_ntsc:
    lda #<CIA_NTSC
    ldx #>CIA_NTSC
an_timer:
    sta $DC04
    stx $DC05
    lda #<an_irq
    sta IRQVec
    lda #>an_irq
    sta IRQVec+1
    lda #$11
    sta $DC0E
    lda #$81
    sta $DC0D
    cli
    rts

an_irq:
    lda $DC0D
    cld
    jsr read_keys
    jsr step
    jsr sn_render
    jsr show_time
    jmp $EA81

; read_keys: apply the setting keys and D, then R, F, B.
read_keys:
    ldy #0
rk_loop:
    lda set_keys,y
    sta $DC00
    lda $DC01
    and set_keys+1,y
    bne rk_next
    ldx set_keys+2,y
    lda set_keys+3,y
    sta an_smooth,x
rk_next:
    tya
    clc
    adc #5
    tay
    cpy #set_end-set_keys
    bne rk_loop

    ; show the settings after "NOW:"
    ldy #0
rk_show:
    ldx set_keys+2,y
    lda set_keys+3,y
    cmp an_smooth,x
    bne rk_other
    txa
    asl a
    tax
    lda set_keys+4,y
    sta NOW_ROW+5,x
rk_other:
    tya
    clc
    adc #5
    tay
    cpy #set_end-set_keys
    bne rk_show

    lda #$FB                    ; D
    sta $DC00
    lda $DC01
    and #$04
    sta tones_on                ; 0 while held
    
    ; R, F, B act once per press
    ldx #2
rk_action:
    lda act_col,x
    sta $DC00
    lda $DC01
    and act_row,x
    bne rk_up
    lda keys_down
    and act_bit,x
    bne rk_after                ; still held
    lda keys_down
    ora act_bit,x
    sta keys_down
    cpx #1
    beq rk_forward
    bcs rk_back
    jmp restart
rk_forward:
    jmp forward
rk_back:
    jmp back
rk_up:
    lda act_bit,x
    eor #$FF
    and keys_down
    sta keys_down
rk_after:
    dex
    bpl rk_action
    rts

; show_time: m:ss since the start (screen codes; digits as ASCII).
show_time:
    lda pos_block
    ldx #0                      ; minutes = blocks/6
sh_min:
    cmp #6
    bcc sh_secs
    sbc #6
    inx
    bne sh_min
sh_secs:
    clc
    adc #'0'
    sta TIME_ROW+9
    lda pos_sec
    clc
    adc #'0'
    sta TIME_ROW+10
    lda #':'
    sta TIME_ROW+8
    txa
    ldx #'0'
sh_tens:
    cmp #10
    bcc sh_units
    sbc #10
    inx
    bne sh_tens
sh_units:
    clc
    adc #'0'
    sta TIME_ROW+7
    stx TIME_ROW+6
    rts

; restart: the engine and tune afresh.
restart:
    ldx #$18
    lda #0
an_clear:
    sta SID_BASE,x
    dex
    bpl an_clear
    lda #$0F
    sta SID_BASE+24

    ; copy the engine to where it runs
    lda #<bank_image
    sta an_ptr
    lda #>bank_image
    sta an_ptr+1
    lda #<BANK
    sta an_dst
    lda #>BANK
    sta an_dst+1
    ldx #BANK_PAGES
    ldy #0
an_copy:
    lda (an_ptr),y
    sta (an_dst),y
    iny
    bne an_copy
    inc an_ptr+1
    inc an_dst+1
    dex
    bne an_copy

    jsr attract_engine_start
    lda #0
    sta pos_block
    sta pos_sec
    sta pos_tick
    lda #1
    sta saved_count
    rts

; step: one tick of the engine, saving its state at each 10 s boundary.
step:
    lda pos_sec
    ora pos_tick
    bne st_run
    lda #0
    jsr copy_state
st_run:
    lda #$FF                    ; the BBC's sound-on flag
    jsr attract_engine_tick
    inc pos_tick
    lda pos_tick
    cmp #50
    bcc st_done
    lda #0
    sta pos_tick
    inc pos_sec
    lda pos_sec
    cmp #10
    bcc st_done
    lda #0
    sta pos_sec
    inc pos_block
    lda saved_count
    cmp #SLOTS
    bcs st_done
    inc saved_count
st_done:
    rts

; copy_state: A = 0 save, 1 restore, the slot for pos_block.
copy_state:
    sta copy_restore
    lda #<SNAP_BASE
    sta an_dst
    lda #>SNAP_BASE
    sta an_dst+1
    lda pos_block
    and #SLOTS-1
    tax
    beq cp_list
cp_slot:
    lda an_dst
    clc
    adc #<SNAP_SIZE
    sta an_dst
    lda an_dst+1
    adc #>SNAP_SIZE
    sta an_dst+1
    dex
    bne cp_slot
cp_list:
    ldx #0
cp_region:
    lda state_list,x
    sta an_ptr
    lda state_list+1,x
    sta an_ptr+1
    lda state_list+2,x
    sta copy_len
    stx copy_index
    ldy #0
cp_byte:
    lda copy_restore
    bne cp_back
    lda (an_ptr),y
    sta (an_dst),y
    jmp cp_next
cp_back:
    lda (an_dst),y
    sta (an_ptr),y
cp_next:
    iny
    cpy copy_len
    bne cp_byte
    tya
    clc
    adc an_dst
    sta an_dst
    bcc cp_same
    inc an_dst+1
cp_same:
    lda copy_index
    clc
    adc #3
    tax
    cpx #state_end-state_list
    bne cp_region
    rts

; forward 10 s, without sound
forward:
    lda #0
    sta SID_BASE+24
    lda #5                      ; 500 ticks as 5 x 100
    sta goal_sec
fw_outer:
    lda #100
    sta goal_tick
fw_inner:
    jsr step
    dec goal_tick
    bne fw_inner
    dec goal_sec
    bne fw_outer
    jmp voices_reset

; back 10 s: restore the previous block's start and run on to the same
; place in it. With nothing earlier saved, go to the current block's start.
back:
    lda #0
    sta SID_BASE+24
    ldx pos_sec
    ldy pos_tick
    lda saved_count
    cmp #2
    bcs bk_previous
    ldx #0
    ldy #0
    beq bk_restore              ; always
bk_previous:
    dec saved_count
    dec pos_block
bk_restore:
    stx goal_sec
    sty goal_tick
    lda #0
    sta pos_sec
    sta pos_tick
    lda #1
    jsr copy_state
bk_run:
    lda pos_sec
    cmp goal_sec
    bne bk_step
    lda pos_tick
    cmp goal_tick
    beq bk_done
bk_step:
    jsr step
    jmp bk_run
bk_done:
    jmp voices_reset

; detect_video_standard: A = 1 for PAL (a raster line >= 280 exists), 0
; for NTSC.
detect_video_standard:
dvs_sync:
    lda VIC_CTRL1
    bmi dvs_sync
    lda VIC_RASTER
    bne dvs_sync
dvs_high:
    lda VIC_CTRL1
    bpl dvs_high                ; wait for line 256
dvs_poll:
    lda VIC_CTRL1
    bpl dvs_is_ntsc             ; wrapped first
    lda VIC_RASTER
    cmp #24
    bcc dvs_poll
    lda #1
    rts
dvs_is_ntsc:
    lda #0
    rts

.include "ATTRACTSN.asm"
