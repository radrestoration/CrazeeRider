;
; The attract tune in the game: it starts when the title screen has been
; left alone for ATTRACT_AFTER rounds, as the Enhanced disc plays it, and
; stops when the game starts.
;
; The engine is built to run at $8000, where the screen is, so a copy moved
; to $E000 (tools/relocate_attract.py) is used, in the RAM under the
; KERNAL. It is loaded after the program and copied up at startup, before
; the screen is set up over it. The KERNAL is switched out only while the
; engine runs, inside the frame interrupt.
;

.include "c64.inc"

BANK          = $E000
ATTRACT_SAVE  = $C000           ; unchanged copies of what the engine alters
ATTRACT_AFTER = 3               ; rounds of title and high scores
STATE_PAGES   = 4               ; its variables are in the first 4 pages ...
STATE_1       = BANK+$071B      ; ... apart from these self-modified bytes
STATE_2       = BANK+$0A2A
STATE_3       = BANK+$0D39

.segment "ATTRACT"
attract_image:
.incbin "build/c64/attract_e000.bin"
attract_image_end:
ATTRACT_PAGES = >(attract_image_end - attract_image + 255)

.import __ATTRACT_LOAD__
.assert __ATTRACT_LOAD__ <= $8000, lderror, "program too big: it must end below the screen"

.segment "DATA"

attract_on:     .byte 0
attract_time:   .byte 0         ; 50 Hz ticks owed on NTSC
attract_frames: .byte 0         ; counts frame interrupts
attract_rounds: .byte 0
attract_saved:  .res 3

.segment "CODE"

; attract_load: put the engine in place. Call once, first thing, with
; interrupts off.
attract_load:
    lda $01
    pha
    lda #$35                    ; RAM at $E000
    sta $01
    ldx #ATTRACT_PAGES
    ldy #0
al_copy:
al_from:
    lda attract_image,y
al_to:
    sta BANK,y
    iny
    bne al_copy
    inc al_from+2
    inc al_to+2
    dex
    bne al_copy

    ldy #0
al_save:
.repeat STATE_PAGES, I
    lda BANK+I*256,y
    sta ATTRACT_SAVE+I*256,y
.endrep
    iny
    bne al_save
    lda STATE_1
    sta attract_saved+0
    lda STATE_2
    sta attract_saved+1
    lda STATE_3
    sta attract_saved+2

    ; an NMI (RESTORE) while the KERNAL is out must have somewhere to go
    lda #<attract_nmi
    sta $FFFA
    lda #>attract_nmi
    sta $FFFB
    pla
    sta $01
    rts

attract_nmi:
    rti

; attract_title_round: the title screen has gone round once more.
attract_title_round:
    lda attract_on
    bne atr_done
    inc attract_rounds
    lda attract_rounds
    cmp #ATTRACT_AFTER
    bcs attract_start
atr_done:
    rts

attract_start:
    php
    sei
    lda $01
    pha
    lda #$35
    sta $01
    ldy #0
as_restore:
.repeat STATE_PAGES, I
    lda ATTRACT_SAVE+I*256,y
    sta BANK+I*256,y
.endrep
    iny
    bne as_restore
    lda attract_saved+0
    sta STATE_1
    lda attract_saved+1
    sta STATE_2
    lda attract_saved+2
    sta STATE_3
    jsr sound_reset
    jsr attract_engine_start
    pla
    sta $01
    lda #1
    sta attract_on
    plp
    rts

; attract_stop: silence, and start counting rounds again.
attract_stop:
    lda #0
    sta attract_rounds
    lda attract_on
    beq ast_done
    lda #0
    sta attract_on              ; the interrupt now leaves it alone
    ldx #$17
ast_clear:
    sta SID_BASE,x
    dex
    bpl ast_clear
    lda #$0F
    sta SID_BASE+24
    jsr sound_reset
ast_done:
    rts

; attract_irq_tick: once per video frame, from the raster IRQ; runs the
; engine at 50 Hz.
attract_irq_tick:
    inc attract_frames
    lda attract_on
    beq ati_done
    lda video_is_pal
    bne ati_run
    lda attract_time
    clc
    adc #50
    cmp #60
    bcc ati_wait
    sbc #60
    sta attract_time
ati_run:
    lda $01
    pha
    lda #$35
    sta $01
    lda fsound                  ; S key: the engine mutes itself
    jsr attract_engine_tick
    jsr sn_render
    pla
    sta $01
ati_done:
    rts
ati_wait:
    sta attract_time
    rts

.include "ATTRACTSN.asm"
