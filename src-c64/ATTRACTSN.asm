;
; The Enhanced disc's attract tune: calls into the original BBC engine and
; imitates the SN76489 sound chip it drives on SID. Used by the game
; (ATTRACTGAME.asm) and the listening test (ATTRACTTEST.asm).
;
; The includer defines BANK, where the engine (disc file MCRsr6) is, and
; video_is_pal.
;
; Approximations:
; - The SN76489 has 3 tones and noise, the SID 3 voices: the noise borrows
;   the quietest tone's voice, for the loud part of each hit.
; - SID has no per-voice volume, so the sustain level stands in for it
;   (16 steps, linear, against the SN76489's 2 dB steps). Raising it needs
;   the gate to be retriggered, so small rises are ignored.
; - Levels are scaled up 2 steps: the tune never uses the loudest two.
; - White noise is SID noise. The tune never sounds periodic noise, so it
;   is not imitated, nor is noise clocked from the third tone.
;
; an_smooth, an_high and an_low select variations the listening test can
; compare; their initial values are the ones chosen by ear.

.include "c64.inc"

BANK_TICK     = BANK+$0006      ; A = sound on, X = $0F, Y = $D0
BANK_SILENCE  = BANK+$00AD
BANK_VOICES   = BANK+$0121      ; Y = 7
BANK_SN_WRITE = BANK+$0103      ; A = byte for the SN76489

NOISE_SHARES  = 1               ; version 1: the voice the noise takes
NOISE_MIN     = 3               ; version 2: quietest drum level to play
RISE_MIN      = 3               ; version 2: smallest rise to restart for
CUTOFF        = $30             ; filter cutoff (high byte) for hiss 6
THUMP_START   = $0B00           ; thump: SID frequency, and fall per tick
THUMP_FALL    = $0200
THUMP_TICKS   = 2
NO_HOST       = $FF
.segment "DATA"

; SN76489 state
sn_period_lo: .byte 0,0,0
sn_period_hi: .byte 0,0,0
sn_att:       .byte 15,15,15,15
sn_noise:     .byte 0
sn_latch:     .byte 0

; per SID voice
an_vlevel:      .byte 0,0,0
an_vwave:       .byte 0,0,0

an_voice:     .byte 0
an_wave:      .byte 0
an_new:       .byte 0
an_freq:      .res 2
an_pw:        .res 2
an_num:       .res 3
an_rem:       .res 2
an_div:       .res 2
an_smooth:    .byte 1           ; keys 1/2
                                ; an_high and an_low must follow
an_high:      .byte 1           ; keys 3-6 (1 = the BBC's pitch)
an_low:       .byte 0           ; keys Q W E T
tones_on:     .byte $FF         ; 0 mutes the tones (test: D held)
drum_att:     .byte 15          ; last tick's, to spot a new hit
drum_age:     .byte 0           ; ticks since it
filter_route: .byte 0
an_host:      .byte NO_HOST     ; voice the noise has borrowed
an_score:     .byte 0
an_best:      .byte 0

.segment "RODATA"

; attenuation -> sustain level
level_table:
.byte 15,15,15,12,9,8,6,5,4,3,2,2,2,1,1,0

voice_regs:
.byte 0,7,14

; per drum variant: pitch shift (2 = the BBC's pitch) and filter
high_shift:
.byte 3,2,4,3
high_filter:
.byte 0,0,0,1
low_shift:
.byte 2,3,2,2
low_filter:
.byte 0,0,1,0

.segment "CODE"

; attract_engine_start: start the tune on a freshly loaded engine.
attract_engine_start:
    lda #$4C                    ; JMP sn_write over the BBC VIA code
    sta BANK_SN_WRITE
    lda #<sn_write
    sta BANK_SN_WRITE+1
    lda #>sn_write
    sta BANK_SN_WRITE+2

    ldx #11                     ; sound chip state: all silent
    lda #0
an_sn:
    sta sn_period_lo,x
    dex
    bpl an_sn
    ldx #3
    lda #15
an_att:
    sta sn_att,x
    dex
    bpl an_att

    jsr BANK_SILENCE
    ldy #7
    jsr BANK_VOICES

    jmp voices_reset

; attract_engine_tick: one 50 Hz tick. A = the BBC's sound-on flag.
attract_engine_tick:
    ldx #$0F
    ldy #$D0
    jmp BANK_TICK

; voices_reset: after a jump, forget what the SID voices were doing.
voices_reset:
    lda #0
    ldx #2
vr_loop:
    sta an_vlevel,x
    sta an_vwave,x
    dex
    bpl vr_loop
    lda #NO_HOST
    sta an_host
    lda #$1F                    ; low-pass, volume 15
    sta SID_BASE+24
    rts

; sn_write: A = one byte written to the SN76489. Preserves X and Y.
sn_write:
    php
    pha
    stx an_x+1
    sty an_y+1
    tay
    bpl sw_data
    lsr a                       ; latch: 1rrrdddd
    lsr a
    lsr a
    lsr a
    and #7
    sta sn_latch
    tax
    tya
    and #$0F
    sta an_new
    jsr sw_is_period
    bcs sw_register
    lda sn_period_lo,x
    and #$F0
    ora an_new
    sta sn_period_lo,x
    jmp sw_done
sw_data:
    and #$3F                    ; data: 00dddddd, for the latched register
    sta an_new
    ldx sn_latch
    jsr sw_is_period
    bcs sw_register
    lda an_new                  ; period bits 4-9
    asl a
    asl a
    asl a
    asl a
    sta an_wave
    lda sn_period_lo,x
    and #$0F
    ora an_wave
    sta sn_period_lo,x
    lda an_new
    lsr a
    lsr a
    lsr a
    lsr a
    sta sn_period_hi,x
    jmp sw_done
sw_register:                    ; X = 1,3,5,7: attenuation; 6: noise
    lda an_new
    and #$0F
    cpx #6
    bne sw_att
    sta sn_noise
    jmp sw_done
sw_att:
    pha
    txa
    lsr a
    tax
    pla
    sta sn_att,x
sw_done:
an_x:
    ldx #0
an_y:
    ldy #0
    pla
    plp
    rts

; X = SN register. C clear for a tone period, with X = tone channel 0-2;
; otherwise C set and X unchanged.
sw_is_period:
    cpx #6
    bcs sip_no
    txa
    lsr a
    bcs sip_no
    tax
    clc
    rts
sip_no:
    sec
    rts

; sn_render: put the SN76489 state on the SID.
sn_render:
    lda sn_att+3
    cmp drum_att
    bcs sr_same_hit             ; not louder than before
    ldx #0
    stx drum_age
sr_same_hit:
    sta drum_att
    lda #0
    sta filter_route
    jsr noise_host
    ldx #2
sr_loop:
    stx an_voice
    cpx an_host
    beq sr_noise
    ldy sn_att,x
    lda level_table,y
    ldy tones_on
    bne sr_heard
    lda #0
sr_heard:
    sta an_new
    lda sn_period_lo,x
    sta an_div
    lda sn_period_hi,x
    sta an_div+1
    jsr period_to_freq
    lda #<$0800
    sta an_pw
    lda #>$0800
    sta an_pw+1
    lda #$41
    sta an_wave
    jmp sr_write
sr_noise:
    ldy sn_att+3
    lda level_table,y
    sta an_new
    jsr noise_to_freq
sr_write:
    jsr voice_write
    ldx an_voice
    dex
    bpl sr_loop
    lda #CUTOFF
    sta SID_BASE+22
    lda filter_route
    sta SID_BASE+23
    inc drum_age
    rts

; noise_host: set an_host to the voice the noise gets this tick, if any.
noise_host:
    ldy sn_att+3
    lda level_table,y
    ldx an_smooth
    bne nh_smooth
    ldx #NO_HOST
    cmp #1
    bcc nh_store
    ldx #NOISE_SHARES
    bne nh_store                ; always
nh_smooth:
    cmp #NOISE_MIN
    bcs nh_audible
    ldx #NO_HOST
    bne nh_store                ; always
nh_audible:
    lda an_host
    cmp #NO_HOST
    bne nh_done                 ; keep the same voice for the whole hit

    ; the quietest tone; of equals, one another tone is doubling
    lda #$FF
    sta an_best
    ldx #2
nh_loop:
    ldy sn_att,x
    lda level_table,y
    asl a
    sta an_score
    jsr doubled
    bcc nh_compare
    lda an_score
    beq nh_compare
    dec an_score
nh_compare:
    lda an_score
    cmp an_best
    bcs nh_next
    sta an_best
    stx an_host
nh_next:
    dex
    bpl nh_loop
nh_done:
    rts
nh_store:
    stx an_host
    rts

; doubled: C set if another audible tone has the same period as tone X.
doubled:
    ldy #2
db_loop:
    sty an_div
    cpx an_div
    beq db_next
    lda sn_att,y
    cmp #15
    beq db_next
    lda sn_period_lo,y
    cmp sn_period_lo,x
    bne db_next
    lda sn_period_hi,y
    cmp sn_period_hi,x
    beq db_yes
db_next:
    dey
    bpl db_loop
    clc
    rts
db_yes:
    sec
    rts

; The noise channel. The SN76489 shifts at 4 MHz/512 (the high drum),
; /1024 or /2048 (the low drum); SID noise shifts at 16 times its
; frequency. period_to_freq gives 4 MHz/32/n, so with n = 64, 128 or 256
; the result is 4 times too small for it to clamp, and 2 shifts then give
; the BBC's pitch.
noise_to_freq:
    lda sn_noise
    and #3
    cmp #3
    bcc nf_known
    lda #2
nf_known:
    pha
    tax
    lda nf_rate_lo,x
    sta an_div
    lda nf_rate_hi,x
    sta an_div+1
    jsr period_to_freq
    lda #$81
    sta an_wave
    pla
    cmp #2
    beq nf_low

    ldx an_high
    ldy high_shift,x
    lda high_filter,x
    jmp nf_play
nf_low:
    lda an_low
    cmp #3
    bne nf_low_hiss
    lda drum_age
    cmp #THUMP_TICKS
    bcc nf_thump
nf_low_hiss:
    ldx an_low
    ldy low_shift,x
    lda low_filter,x
nf_play:                        ; Y = shift, A = filter
    beq nf_shift
    ldx an_host
    lda voice_bit,x
    sta filter_route
nf_shift:
    jmp freq_shift

nf_thump:
    lda #<THUMP_START
    sta an_freq
    lda #>THUMP_START
    ldy drum_age
    beq nf_triangle
    sec
    sbc #>THUMP_FALL
nf_triangle:
    sta an_freq+1
    lda #$11
    sta an_wave
    rts

voice_bit:
.byte 1,2,4

nf_rate_lo:
.byte <64,<128,<256
nf_rate_hi:
.byte >64,>128,>256

freq_shift:
    lsr an_freq+1
    ror an_freq
    dey
    bne freq_shift
    rts

; an_freq = SID frequency for SN period an_div: K / period, where
; K = 4 MHz/32 * 2^24 / SID clock. Clamps to $FFFF.
period_to_freq:
    lda an_div
    ora an_div+1
    bne pf_nonzero
    lda #4                      ; period 0 means 1024
    sta an_div+1
pf_nonzero:
    lda video_is_pal
    beq pf_ntsc
    lda #<2128500
    sta an_num
    lda #>2128500
    sta an_num+1
    lda #^2128500
    sta an_num+2
    jmp pf_divide
pf_ntsc:
    lda #<2050551
    sta an_num
    lda #>2050551
    sta an_num+1
    lda #^2050551
    sta an_num+2
pf_divide:                      ; 24 by 16 bit; the quotient replaces an_num
    lda #0
    sta an_rem
    sta an_rem+1
    ldx #24
pf_bit:
    asl an_num
    rol an_num+1
    rol an_num+2
    rol an_rem
    rol an_rem+1
    lda an_rem
    sec
    sbc an_div
    tay
    lda an_rem+1
    sbc an_div+1
    bcc pf_next
    sta an_rem+1
    sty an_rem
    inc an_num
pf_next:
    dex
    bne pf_bit
    lda an_num+2
    beq pf_fits
    lda #$FF
    sta an_freq
    sta an_freq+1
    rts
pf_fits:
    lda an_num
    sta an_freq
    lda an_num+1
    sta an_freq+1
    rts

; voice_write: voice an_voice gets an_freq, an_pw, an_wave at level an_new.
; All ADSR rates stay 0, so a retrigger takes effect at once.
voice_write:
    ldx an_voice
    ldy voice_regs,x
    lda an_freq
    sta SID_BASE+0,y
    lda an_freq+1
    sta SID_BASE+1,y
    lda an_pw
    sta SID_BASE+2,y
    lda an_pw+1
    sta SID_BASE+3,y
    lda #0
    sta SID_BASE+5,y

    lda an_new
    asl a
    asl a
    asl a
    asl a                       ; sustain, release 0
    pha
    lda an_vwave,x
    cmp an_wave
    bne vw_retrigger            ; tone <-> noise
    lda an_vlevel,x
    cmp an_new
    bcs vw_quieter
    lda an_smooth               ; louder
    beq vw_retrigger
    lda an_vlevel,x
    beq vw_retrigger            ; from silence: always
    clc
    adc #RISE_MIN
    cmp an_new
    bcc vw_retrigger
    beq vw_retrigger
    pla                         ; too small to restart for: stay as we are
    rts
vw_quieter:
    pla
    sta SID_BASE+6,y            ; same or quieter: just move the sustain
    jmp vw_done
vw_retrigger:
    lda an_wave
    and #$FE
    sta SID_BASE+4,y            ; gate off
    pla
    sta SID_BASE+6,y
    lda an_wave
    sta SID_BASE+4,y            ; and on
vw_done:
    lda an_new
    sta an_vlevel,x
    lda an_wave
    sta an_vwave,x
    rts
