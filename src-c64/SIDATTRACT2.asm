;
; Crazee Rider C64 port - "idiomatic SID" re-arrangement of the attract
; tune's intro riff, first ~30s. See the long discussion that led here:
; ATTRACTMUSIC.asm faithfully replays the real BBC/SN76489 data, which
; includes a one-channel-does-two-jobs trick (a single tone channel
; rapidly alternating between a melody note and a fixed pedal/bass note,
; forced by having too few channels) and a near-continuous noise/drum
; track. This is NOT that engine, and not a translation of it - it's a
; from-scratch player built around a genuinely different, SID-idiomatic
; arrangement of the SAME real extracted pitches/rhythm: the melody and
; pedal get their own real sustained SID voices instead of sharing one,
; and the drum gets the third. Same tune, treated as its own instrument
; rather than imitated.
;
; Data (ATTRACTDATA2.asm, from tools/gen_idiomatic_data.py) was derived
; from ATTRACTDATA.asm's real channel 0 (melody+pedal, mechanically
; de-interleaved by alternating pair position - verified over a 32s
; window that one position changes far more often than the other) and
; channel 3 (drum), re-timed to 60Hz frames (this engine ticks once per
; real video frame, PAL or NTSC, same "no tempo compensation" choice
; SIDMUSIC.asm and ATTRACTMUSIC.asm both already make - see their own
; headers). Pitch indices reuse ATTRACTPITCH.asm's real extracted
; SN76489-period-derived table directly, not a new one.
;
; Voice assignment (SID only has 3 voices - this is genuinely 3 parts,
; no sharing/stealing needed, unlike ATTRACTMUSIC.asm's engine):
;   voice 0 (SID_BASE+0):  LEAD  - pulse, no filter, fast attack.
;   voice 1 (SID_BASE+7):  BASS  - pulse, routed through the (static
;                           lowpass) filter for roundness, longer
;                           sustain.
;   voice 2 (SID_BASE+14): DRUM  - noise waveform; "kick" vs "snare"
;                           (the real data's periodic/white distinction)
;                           realised as two different fixed
;                           frequencies, not a waveform change - SID's
;                           noise generator's character is frequency-
;                           dependent (low = slower/grittier, high =
;                           faster/hissier), which is the same real
;                           effect the original comment in
;                           ATTRACTMUSIC.asm already identified and
;                           used for its own noise channel.
;
; Only a lead-sheet-style chordal layer from the earlier Python preview
; (sid_demo.py) is missing here - SID's 3rd voice went to the drum
; instead, the more essential of the two for a first "proper player"
; version. Easy to revisit (e.g. have the drum share its voice with a
; chord stab the way ATTRACTMUSIC.asm already shares tone-B/noise) once
; this is heard and judged.

.include "c64.inc"

IDIOM_VOICE_STRIDE = 7

.zeropage

idiom_ptr:
.word 0
.word 0
.word 0

idiom_cnt:
.byte 0,0,0

idiom_freq_lo_ptr:
.word 0
idiom_freq_hi_ptr:
.word 0

idiom_scratch:
.word 0

.segment "CODE"

; idiom_music_init: call once (SEIs itself, CLIs at the end - same
; convention as sid_music_init/attract_music_init).
idiom_music_init:
    sei

    ldx #$00
    lda #$00
imi_clear:
    sta SID_BASE,x
    inx
    cpx #$19
    bne imi_clear

    ; Lead (voice 0): pulse, ~40% width, no filter.
    lda #$00
    sta SID_BASE+2
    lda #$06
    sta SID_BASE+3
    ; Bass (voice 1): pulse, ~35% width, routed through the filter.
    lda #$00
    sta SID_BASE+2+IDIOM_VOICE_STRIDE
    lda #$05
    sta SID_BASE+3+IDIOM_VOICE_STRIDE

    ; ADSR: lead fast/punchy, bass rounder/longer, drum short decay.
    lda #$06            ; attack 0, decay 6
    sta SID_BASE+5
    lda #$A5            ; sustain 10, release 5
    sta SID_BASE+6
    lda #$08            ; attack 0, decay 8
    sta SID_BASE+5+IDIOM_VOICE_STRIDE
    lda #$C8            ; sustain 12, release 8
    sta SID_BASE+6+IDIOM_VOICE_STRIDE
    lda #$09            ; attack 0, decay 9
    sta SID_BASE+5+IDIOM_VOICE_STRIDE*2
    lda #$06            ; sustain 0, release 6
    sta SID_BASE+6+IDIOM_VOICE_STRIDE*2

    ; Filter: static lowpass on voice 1 (bass) only, moderate cutoff
    ; and resonance for warmth, not a sweep (see c64.inc's VIC_MEM_SET-
    ; style "placeholder, verified separately" caveat - this is a first
    ; pass, easy to animate later).
    lda #$00
    sta SID_BASE+21      ; filter cutoff lo
    lda #$32
    sta SID_BASE+22      ; filter cutoff hi (~1.2kHz-ish static cutoff)
    lda #$82             ; resonance 8, route voice 2 (bass) through it
    sta SID_BASE+23
    lda #$1F             ; lowpass mode, full master volume
    sta SID_BASE+24

    jsr detect_video_standard
    sta idiom_is_pal
    lda idiom_is_pal
    bne imi_pick_pal
imi_pick_ntsc:
    lda #<attract_freq_lo_ntsc
    sta idiom_freq_lo_ptr
    lda #>attract_freq_lo_ntsc
    sta idiom_freq_lo_ptr+1
    lda #<attract_freq_hi_ntsc
    sta idiom_freq_hi_ptr
    lda #>attract_freq_hi_ntsc
    sta idiom_freq_hi_ptr+1
    jmp imi_picked
imi_pick_pal:
    lda #<attract_freq_lo_pal
    sta idiom_freq_lo_ptr
    lda #>attract_freq_lo_pal
    sta idiom_freq_lo_ptr+1
    lda #<attract_freq_hi_pal
    sta idiom_freq_hi_ptr
    lda #>attract_freq_hi_pal
    sta idiom_freq_hi_ptr+1
imi_picked:

    ; Reset all 3 track pointers to their data start, force an
    ; immediate fetch (cnt=0) on the first tick. idiom_ptr is 3 words
    ; (6 bytes: lo0,hi0,lo1,hi1,lo2,hi2) - Y = track index * 2 is the
    ; real byte offset, same convention idiom_tick_track uses.
    ldx #0
imi_reset_loop:
    txa
    asl a
    tay
    lda idiom_track_lo,x
    sta idiom_ptr,y
    lda idiom_track_hi,x
    sta idiom_ptr+1,y
    lda #0
    sta idiom_cnt,x
    inx
    cpx #3
    bne imi_reset_loop

    lda #$7F
    sta $DC0D
    lda $DC0D

    lda #$00
    sta VIC_RASTER
    lda VIC_CTRL1
    and #$7F
    sta VIC_CTRL1
    lda #$01
    sta VIC_IRQ_EN

    lda #<idiom_irq_tick
    sta IRQVec
    lda #>idiom_irq_tick
    sta IRQVec+1

    lda #$FF
    sta VIC_IRQ

    cli
    rts

idiom_is_pal:
.byte 0

idiom_track_lo:
.byte <idiom_lead, <idiom_bass, <idiom_drum
idiom_track_hi:
.byte >idiom_lead, >idiom_bass, >idiom_drum

; idiom_irq_tick: once per frame, ticks all 3 tracks.
idiom_irq_tick:
    pha
    txa
    pha
    tya
    pha

    lda #$FF
    sta VIC_IRQ

    ldx #0
    jsr idiom_tick_track   ; lead
    ldx #1
    jsr idiom_tick_track   ; bass
    ldx #2
    jsr idiom_tick_track   ; drum

    pla
    tay
    pla
    tax
    pla
    jmp $EA31

; idiom_tick_track: X = track index (0=lead,1=bass,2=drum). Decrements
; idiom_cnt,X; on reaching 0, fetches the next (value,duration) pair -
; looping back to the track's own start if duration=0 (the generator's
; end-of-data marker; no real note is ever 0 frames long) - and acts on
; the note (gate off for a tone-track rest, or set frequency + retrigger
; gate otherwise).
idiom_tick_track:
    lda idiom_cnt,x
    beq itt_fetch
    dec idiom_cnt,x
    rts

itt_fetch:
    ; idiom_ptr is 3 words stored as 6 consecutive bytes (lo0,hi0,
    ; lo1,hi1,lo2,hi2) - X here is the TRACK index (0-2), so the real
    ; byte offset into idiom_ptr is X*2. idiom_scratch (own zp word,
    ; above) holds the resolved pointer for the indirect read below.
    txa
    asl a
    tay
    lda idiom_ptr,y
    sta idiom_scratch
    lda idiom_ptr+1,y
    sta idiom_scratch+1

    ldy #0
    lda (idiom_scratch),y        ; value
    pha
    iny
    lda (idiom_scratch),y        ; duration
    bne itt_got_dur

    ; duration=0 -> end marker: reset this track's pointer to its own
    ; start and re-fetch (guaranteed a real note there).
    pla                  ; discard the stale value byte
    lda idiom_track_lo,x
    sta idiom_scratch
    lda idiom_track_hi,x
    sta idiom_scratch+1
    txa
    asl a
    tay
    lda idiom_scratch
    sta idiom_ptr,y
    lda idiom_scratch+1
    sta idiom_ptr+1,y
    ldy #0
    lda (idiom_scratch),y
    pha
    iny
    lda (idiom_scratch),y        ; duration (real note, non-zero by construction)

itt_got_dur:
    sta idiom_cnt,x
    ; advance this track's pointer past the 2 bytes just consumed
    txa
    asl a
    tay
    lda idiom_ptr,y
    clc
    adc #2
    sta idiom_ptr,y
    bcc itt_no_carry
    lda idiom_ptr+1,y   ; INC doesn't support ,y addressing - do it by hand
    clc
    adc #1
    sta idiom_ptr+1,y
itt_no_carry:

    pla                  ; value byte
    cpx #2
    beq itt_drum
    jmp itt_tone

itt_drum:
    ; A = 1 (kick) or 0 (snare) - fixed low/high frequency, same noise
    ; waveform, gate retriggered fresh each hit.
    tay
    lda idiom_drum_freq_lo,y
    sta SID_BASE+IDIOM_VOICE_STRIDE*2
    lda idiom_drum_freq_hi,y
    sta SID_BASE+1+IDIOM_VOICE_STRIDE*2
    lda #$80
    sta SID_BASE+4+IDIOM_VOICE_STRIDE*2
    lda #$81
    sta SID_BASE+4+IDIOM_VOICE_STRIDE*2
    rts

itt_tone:
    cmp #$FF
    bne itt_note
    ; rest: gate off, leave frequency/waveform alone.
    cpx #0
    beq itt_rest_lead
    lda SID_BASE+4+IDIOM_VOICE_STRIDE
    and #$FE
    sta SID_BASE+4+IDIOM_VOICE_STRIDE
    rts
itt_rest_lead:
    lda SID_BASE+4
    and #$FE
    sta SID_BASE+4
    rts

itt_note:
    ; A = pitch index (0-57) into the selected PAL/NTSC frequency table.
    tay
    lda (idiom_freq_lo_ptr),y
    pha
    lda (idiom_freq_hi_ptr),y
    tay
    pla
    cpx #0
    beq itt_set_lead
    sta SID_BASE+IDIOM_VOICE_STRIDE
    tya
    sta SID_BASE+1+IDIOM_VOICE_STRIDE
    lda #$40             ; pulse, gate off
    sta SID_BASE+4+IDIOM_VOICE_STRIDE
    lda #$41             ; pulse, gate on - fresh attack
    sta SID_BASE+4+IDIOM_VOICE_STRIDE
    rts
itt_set_lead:
    sta SID_BASE+0
    tya
    sta SID_BASE+1
    lda #$40
    sta SID_BASE+4
    lda #$41
    sta SID_BASE+4
    rts

; Fixed noise-oscillator frequencies for the 2 drum characters - low
; for the "kick" (periodic-like, real data value 1), high for the
; "snare" (white-like, value 0). Indexed directly by that same 0/1
; value (Y=0 -> snare/high, Y=1 -> kick/low - matches idiom_drum's
; tay/indexed load above).
idiom_drum_freq_lo:
.byte $00, $00    ; [0]=snare, [1]=kick
idiom_drum_freq_hi:
.byte $40, $08    ; snare ~ high reg value, kick ~ low reg value

; detect_video_standard: own copy (same code as SIDMUSIC.asm/
; ATTRACTMUSIC.asm's) rather than pulling in either whole engine just
; for this one routine - this file is meant to build standalone, same
; reasoning as ATTRACTMUSIC.asm having its own copy instead of
; depending on SIDMUSIC.asm. Returns A = 1 (PAL) or 0 (NTSC). Preserves
; the caller's flags via PHP/PLP around its own SEI, but PLP clobbers Z
; right after return - callers re-test their own saved copy of A, not A
; itself (see idiom_music_init).
detect_video_standard:
    php
    sei
dvs_sync:
    lda VIC_CTRL1
    and #$80
    bne dvs_sync
    lda VIC_RASTER
    bne dvs_sync

    lda #$00
    sta dvs_seen_high
dvs_poll:
    lda VIC_CTRL1
    and #$80
    beq dvs_low_range

    lda #$01
    sta dvs_seen_high
    lda VIC_RASTER
    cmp #24             ; line >= 256+24 = 280
    bcs dvs_is_pal
    jmp dvs_poll

dvs_low_range:
    lda dvs_seen_high
    beq dvs_poll        ; haven't reached the high range yet this frame
    lda #$00            ; wrapped to a new frame without reaching 280
    plp
    rts

dvs_is_pal:
    lda #$01
    plp
    rts

dvs_seen_high:
.byte 0

.segment "RODATA"

.include "ATTRACTPITCH.asm"
.include "ATTRACTDATA2.asm"
