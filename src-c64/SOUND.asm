;
; Crazee Rider C64 port - sound effects: OSWORD 7 (SOUND) on SID.
;
; The game's effect code (MODULE.asm and friends) is unchanged and still
; passes BBC SOUND parameter blocks to OSWORD 7. This file stands in for
; the MOS sound system, to the extent the game uses it:
;
; - Every SOUND the game makes has the flush bit set, so there is no
;   queue: a new SOUND simply replaces what its channel was doing.
; - Envelopes (bas_extra/LOADER.bas.txt) are stepped every centisecond,
;   T=0 counting as 1 cs, and a repeating pitch envelope restarts from
;   the SOUND's own pitch, as in MOS 1.20. Duration is in 1/20 s; 255
;   means forever.
; - The attack phase is not stepped. Where it is audible (envelopes 1, 2
;   and 4) the SID's hardware attack stands in for it; the level starts
;   at the attack target. Decay, sustain and release only ever fall, and
;   are followed through the SID sustain nibble.
; - BBC channel 0 (noise) with pitch 3 or 7 is clocked by channel 1's
;   pitch, which the engine and crash sounds rely on: periodic noise is
;   a 1/15 duty pulse at 1/15 of that frequency, white noise is the SID
;   noise waveform shifting at that frequency. Only those two noise
;   types are used.
; - Four BBC channels share three SID voices: channels 0-2 take voices
;   0-2, and channel 3 borrows a voice whose own channel is silent
;   (voice 0 if channel 0 is not playing, else usually voice 1, as
;   channel 1 is often only the noise clock).
;
; The tunes (SIDMUSIC.asm) are SOUND commands too, as on the BBC. A voice
; with no channel on it is left alone.

.include "c64.inc"

SFX_CHANNELS = 4
SFX_VOICES   = 3
SFX_FOREVER  = 255
SFX_NONE     = $FF

PHASE_DECAY   = 1
PHASE_SUSTAIN = 2
PHASE_RELEASE = 3

PW_SQUARE   = $0800
PW_PERIODIC = $0111         ; 1/15 duty

.zeropage

sfx_ptr:
.res 2

.segment "RODATA"

; The BBC ENVELOPEs 1-10, parameters after N:
;   T, PI1-3, PN1-3, AA, AD, AS, AR, ALA, ALD
ENV_SIZE = 13
ENV_T   = 0
ENV_PI  = 1
ENV_PN  = 4
ENV_AD  = 8
ENV_AS  = 9
ENV_AR  = 10
ENV_ALA = 11
ENV_ALD = 12

env_data:
.byte   1, <3,<-1,0,     10,30,0,    10,<-1,<-1,<-1,   126,100
.byte   1, 1,0,0,        9,5,0,      9,<-2,<-2,<-2,    112,90
.byte   1, <-3,0,0,      255,0,0,    0,0,0,0,          0,0
.byte   1, 0,0,0,        0,0,0,      10,<-1,<-1,<-1,   126,100
.byte   2, 1,<-1,1,      2,4,2,      126,<-20,0,<-3,   126,90
.byte   0, 0,0,0,        0,0,0,      126,<-3,0,<-7,    126,80
.byte 129, 0,1,<-1,      3,5,5,      126,<-4,0,<-6,    126,60
.byte   0, 4,<-1,<-2,    10,20,20,   126,0,0,<-5,      110,0
.byte   5, 6,6,<-16,     2,1,1,      126,<-5,<-2,<-6,  120,90
.byte   1, 10,<-20,0,    6,6,0,      126,<-3,<-2,<-7,  126,90

env_offset:
.repeat 10, I
    .byte I*ENV_SIZE
.endrep

; SID attack/decay byte per envelope (attack 8 = 100 ms)
env_attack:
.byte $80,$80,$00,$80,$00,$00,$00,$00,$00,$00

voice_offset:
.byte 0, 7, 14

.segment "DATA"

; Per BBC channel
sfx_on:      .res SFX_CHANNELS
sfx_env:     .res SFX_CHANNELS   ; envelope 1-10, or 0 = fixed volume
sfx_amp:     .res SFX_CHANNELS   ; 0-126
sfx_pitch:   .res SFX_CHANNELS
sfx_poff:    .res SFX_CHANNELS   ; pitch envelope offset
sfx_dur:     .res SFX_CHANNELS   ; 1/20 s left
sfx_frac:    .res SFX_CHANNELS   ; cs left in the current 1/20 s
sfx_stepcnt: .res SFX_CHANNELS   ; cs left in the current envelope step
sfx_psec:    .res SFX_CHANNELS   ; pitch section 0-2, 3 = finished
sfx_psteps:  .res SFX_CHANNELS
sfx_phase:   .res SFX_CHANNELS
sfx_retrig:  .res SFX_CHANNELS

; Per SID voice: which BBC channel it holds, whether it is gated, and the
; sustain level last set.
v_chan:  .byte SFX_NONE, SFX_NONE, SFX_NONE
v_gated: .res SFX_VOICES
v_level: .res SFX_VOICES

sfx_ch1_pitch: .byte 0          ; channel 1's tone: the noise clock
sfx_time:      .byte 0          ; cs owed to the envelopes

sfx_want:  .res SFX_VOICES      ; sound_render's channel for each voice
sfx_new:   .res 4               ; sound_osword's parameters
sfx_freq:  .res 2
sfx_pw:    .res 2
sfx_wave:  .byte 0

.segment "CODE"

; sound_osword: X/Y = SOUND parameter block (channel, amplitude, pitch,
; duration; low bytes are all that matter). Preserves X and Y.
sound_osword:
    php
    sei                         ; the tune player calls this from the IRQ
    stx sfx_ptr
    sty sfx_ptr+1
    txa
    pha
    tya
    pha

    ; as the Enhanced version, no effects (such as the title screen's
    ; revs) while the attract tune has the voices
    lda attract_on
    beq so_wanted
    jmp so_done
so_wanted:

    ldy #0
    lda (sfx_ptr),y
    and #3
    tax
    ldy #2
    lda (sfx_ptr),y
    sta sfx_new+1               ; amplitude
    ldy #4
    lda (sfx_ptr),y
    sta sfx_new+2               ; pitch
    ldy #6
    lda (sfx_ptr),y
    sta sfx_new+3               ; duration

    lda sfx_new+2
    sta sfx_pitch,x
    cpx #1
    bne so_not_clock
    sta sfx_ch1_pitch
so_not_clock:
    lda sfx_new+3
    sta sfx_dur,x
    lda #5
    sta sfx_frac,x
    lda #0
    sta sfx_poff,x

    lda sfx_new+1
    beq so_fixed
    bmi so_fixed

    ; envelope 1-10
    cmp #11
    bcs so_done
    sta sfx_env,x
    tay
    lda env_offset-1,y
    tay
    lda env_data+ENV_ALA,y
    sta sfx_amp,x
    lda #PHASE_DECAY
    sta sfx_phase,x
    lda #1
    sta sfx_stepcnt,x
    sta sfx_retrig,x
    lda #0
    jsr pitch_section
    jmp so_start

so_fixed:                       ; 0 to -15
    eor #$FF
    clc
    adc #1
    asl a
    asl a
    asl a                       ; volume*8, so that amp/8 = volume
    sta sfx_amp,x
    lda #0
    sta sfx_env,x

so_start:
    lda #1
    sta sfx_on,x
so_done:
    pla
    tay
    pla
    tax
    plp
    rts

; sound_reset: stop all sounds and put the voices back to their idle
; state. Preserves Y.
sound_reset:
    php
    sei
    tya
    pha
    ldx #SFX_CHANNELS-1
    lda #0
sr_chan:
    sta sfx_on,x
    dex
    bpl sr_chan
    ldx #SFX_VOICES-1
sr_voice:
    lda v_chan,x
    cmp #SFX_NONE
    beq sr_next
    jsr voice_release
sr_next:
    lda voice_offset,x
    stx sfx_wave
    tax
    lda #<PW_SQUARE
    sta SID_BASE+2,x
    lda #>PW_SQUARE
    sta SID_BASE+3,x
    ldx sfx_wave
    dex
    bpl sr_voice
    pla
    tay
    plp
    rts

; sound_tick: once per video frame, from the raster IRQ.
sound_tick:
    lda sfx_time
    clc
    adc #100                    ; cs per second ...
    sta sfx_time
    ldy video_is_pal
    bne st_pal
st_ntsc:
    cmp #60                     ; ... over frames per second
    bcc sound_render
    sbc #60
    sta sfx_time
    jsr sound_step
    lda sfx_time
    jmp st_ntsc
st_pal:
    cmp #50
    bcc sound_render
    sbc #50
    sta sfx_time
    jsr sound_step
    lda sfx_time
    jmp st_pal

; sound_render: put the audible channels on the SID voices.
sound_render:
    ldx #SFX_VOICES-1
re_own:
    lda #SFX_NONE
    sta sfx_want,x
    jsr audible                 ; channel X on voice X
    bcc re_own_next
    txa
    sta sfx_want,x
re_own_next:
    dex
    bpl re_own

    ldx #3
    jsr audible
    bcc re_voices
    ldx #SFX_VOICES-1           ; stay on the voice it already has
re_keep:
    lda v_chan,x
    cmp #3
    bne re_keep_next
    lda sfx_want,x
    cmp #SFX_NONE
    beq re_take
re_keep_next:
    dex
    bpl re_keep
    lda sfx_on                  ; channel 0 not in use (the tunes): its
    bne re_other                ; voice is free for good
    lda sfx_want
    cmp #SFX_NONE
    bne re_other
    ldx #0
    beq re_take                 ; always
re_other:
    ldx #1                      ; else voice 1, 2, 0
    lda sfx_want,x
    cmp #SFX_NONE
    beq re_take
    inx
    lda sfx_want,x
    cmp #SFX_NONE
    beq re_take
    ldx #0
    lda sfx_want,x
    cmp #SFX_NONE
    bne re_voices
re_take:
    lda #3
    sta sfx_want,x

re_voices:
    ldx #SFX_VOICES-1
re_loop:
    jsr render_voice
    dex
    bpl re_loop
    rts

; audible: X = channel. C set if it is on and loud enough to hear.
audible:
    lda sfx_on,x
    beq au_no
    lda sfx_amp,x
    cmp #8                      ; C set if sustain nibble would be > 0
    rts
au_no:
    clc
    rts

; render_voice: X = voice, preserved. A sounding voice that changes
; channel, or is restarted, has its gate off for one frame first.
render_voice:
    ldy sfx_want,x
    cpy #SFX_NONE
    bne rv_wanted
    lda v_chan,x
    cmp #SFX_NONE
    beq rv_done                 ; idle: not ours to touch
    jmp voice_release
rv_wanted:
    lda sfx_amp,y
    lsr a
    lsr a
    lsr a
    sta sfx_wave                ; new sustain level (scratch)

    tya
    cmp v_chan,x
    bne rv_restart
    lda sfx_retrig,y
    bne rv_restart
    lda v_gated,x
    beq rv_play
    lda v_level,x               ; sustain can't be raised while gated
    cmp sfx_wave
    bcs rv_play
rv_restart:
    tya
    sta v_chan,x
    lda #0
    sta sfx_retrig,y
    lda v_gated,x
    beq rv_play                 ; gate already off: start at once
    lda #0
    sta v_gated,x
    ldy voice_offset,x
    sta SID_BASE+4,y
rv_done:
    rts

rv_play:
    lda sfx_wave
    sta v_level,x
    jsr channel_wave            ; Y = channel -> sfx_freq/pw/wave

    ldy v_chan,x
    lda sfx_env,y
    tay
    beq rv_no_attack
    lda env_attack-1,y
rv_no_attack:
    ldy voice_offset,x
    sta SID_BASE+5,y
    lda v_level,x
    asl a
    asl a
    asl a
    asl a
    sta SID_BASE+6,y
    lda sfx_freq
    sta SID_BASE+0,y
    lda sfx_freq+1
    sta SID_BASE+1,y
    lda sfx_pw
    sta SID_BASE+2,y
    lda sfx_pw+1
    sta SID_BASE+3,y
    lda sfx_wave
    sta SID_BASE+4,y
    lda #1
    sta v_gated,x
    rts

; voice_release: X = voice, preserved. Silence it and give it up.
voice_release:
    ldy voice_offset,x
    lda #0
    sta SID_BASE+5,y
    sta SID_BASE+6,y
    sta SID_BASE+4,y
    sta v_gated,x
    lda #SFX_NONE
    sta v_chan,x
    rts

; channel_wave: Y = BBC channel. Sets sfx_freq, sfx_pw and sfx_wave (the
; control register value, gate on).
channel_wave:
    lda #<PW_SQUARE
    sta sfx_pw
    lda #>PW_SQUARE
    sta sfx_pw+1
    cpy #0
    beq cw_noise
    lda sfx_pitch,y
    clc
    adc sfx_poff,y
    jsr pitch_to_freq
    lda #$41
    sta sfx_wave
    rts

cw_noise:
    lda sfx_ch1_pitch
    jsr pitch_to_freq
    lda sfx_pitch               ; channel 0 "pitch" = noise type
    and #4
    bne cw_white
    lda #<PW_PERIODIC
    sta sfx_pw
    lda #>PW_PERIODIC
    sta sfx_pw+1
    ; freq/15, near enough: freq/16 + freq/256
    lda sfx_freq+1
    pha
    jsr freq_div16
    pla
    clc
    adc sfx_freq
    sta sfx_freq
    bcc cw_pulse
    inc sfx_freq+1
cw_pulse:
    lda #$41
    sta sfx_wave
    rts
cw_white:
    jsr freq_div16              ; the SID noise register shifts at 16x
    lda #$81
    sta sfx_wave
    rts

freq_div16:
    ldy #4
fd_loop:
    lsr sfx_freq+1
    ror sfx_freq
    dey
    bne fd_loop
    rts

; pitch_to_freq: A = BBC pitch -> sfx_freq, using the tables SIDMUSIC
; selected for PAL or NTSC.
pitch_to_freq:
    tay
    lda (freq_table_lo_ptr),y
    sta sfx_freq
    lda (freq_table_hi_ptr),y
    sta sfx_freq+1
    rts

; sound_step: one centisecond for all channels.
sound_step:
    ldx #SFX_CHANNELS-1
ss_loop:
    lda sfx_on,x
    beq ss_next
    jsr channel_step
ss_next:
    dex
    bpl ss_loop
    rts

; channel_step: X = channel, preserved.
channel_step:
    dec sfx_frac,x
    bne cs_envelope
    lda #5
    sta sfx_frac,x
    lda sfx_dur,x
    cmp #SFX_FOREVER
    beq cs_envelope
    lda sfx_dur,x
    beq cs_envelope             ; already ended, releasing
    dec sfx_dur,x
    bne cs_envelope
    lda sfx_env,x
    bne cs_release
    sta sfx_on,x                ; fixed volume: just stops
    rts
cs_release:
    lda #PHASE_RELEASE
    sta sfx_phase,x

cs_envelope:
    ldy sfx_env,x
    beq cs_exit
    dec sfx_stepcnt,x
    beq cs_step
cs_exit:
    rts
cs_step:
    lda env_offset-1,y
    tay                         ; Y = this envelope's data
    lda env_data+ENV_T,y
    and #$7F
    bne cs_len
    lda #1
cs_len:
    sta sfx_stepcnt,x

    ; amplitude
    lda sfx_phase,x
    cmp #PHASE_SUSTAIN
    beq cs_sustain
    cmp #PHASE_RELEASE
    beq cs_rel

    lda env_data+ENV_AD,y
    jsr add_amp
    lda env_data+ENV_AD,y
    beq cs_pitch
    bmi cs_decay_down
    lda sfx_amp,x
    cmp env_data+ENV_ALD,y
    bcc cs_pitch
    bcs cs_decayed
cs_decay_down:
    lda env_data+ENV_ALD,y
    cmp sfx_amp,x
    bcc cs_pitch
cs_decayed:
    lda env_data+ENV_ALD,y
    sta sfx_amp,x
    lda #PHASE_SUSTAIN
    sta sfx_phase,x
    bne cs_pitch                ; always

cs_sustain:
    lda env_data+ENV_AS,y
    jsr add_amp
    jmp cs_pitch

cs_rel:
    lda env_data+ENV_AR,y
    jsr add_amp
    lda sfx_amp,x
    bne cs_pitch
    sta sfx_on,x
    rts

cs_pitch:
    lda sfx_psec,x
    cmp #3
    bcs cs_clock
    sty sfx_new
    clc
    adc sfx_new                 ; Y + section
    tay
    lda env_data+ENV_PI,y
    clc
    adc sfx_poff,x
    sta sfx_poff,x
    dec sfx_psteps,x
    bne cs_clock
    lda sfx_psec,x
    clc
    adc #1
    jsr pitch_section
cs_clock:
    cpx #1
    bne cs_done
    lda sfx_pitch+1
    clc
    adc sfx_poff+1
    sta sfx_ch1_pitch
cs_done:
    rts

; add_amp: X = channel, A = signed step. Clamps to 0-126. Preserves X, Y.
add_amp:
    cmp #0
    bmi aa_down
    clc
    adc sfx_amp,x
    cmp #127
    bcc aa_store
    lda #126
    bne aa_store
aa_down:
    clc
    adc sfx_amp,x
    bcs aa_store
    lda #0
aa_store:
    sta sfx_amp,x
    rts

; pitch_section: X = channel, A = section to start looking from. Enters
; the first section from there with any steps; after the last one, starts
; again (offset back to 0) unless T bit 7 says not to. Preserves X.
pitch_section:
    sta sfx_psec,x
    ldy sfx_env,x
    lda env_offset-1,y
    sta sfx_new
    lda sfx_psec,x
ps_find:
    cmp #3
    bcs ps_end
    sta sfx_psec,x
    clc
    adc sfx_new
    tay
    lda env_data+ENV_PN,y
    bne ps_found
    inc sfx_psec,x
    lda sfx_psec,x
    bne ps_find                 ; always
ps_found:
    sta sfx_psteps,x
    rts
ps_end:
    ldy sfx_new
    lda env_data+ENV_T,y
    bmi ps_hold
    lda env_data+ENV_PN,y
    ora env_data+ENV_PN+1,y
    ora env_data+ENV_PN+2,y
    beq ps_hold                 ; no pitch envelope at all
    lda #0
    sta sfx_poff,x
    beq ps_find                 ; always (A = 0)
ps_hold:
    lda #3
    sta sfx_psec,x
    rts
