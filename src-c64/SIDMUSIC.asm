;
; Crazee Rider C64 port - SID music engine.
;
; NOT a translation of anything in src/*.6502 - the BBC side is an
; OS-mediated hardware queue (OSWORD &7 into the SN76489), which has no
; real equivalent on SID. This is a from-scratch 50/60Hz interrupt-
; driven tracker-style player instead, reading the BBC's own tune note-
; streams (MUSIC1.6502's LT/BETW1-3/HIGH1-3/EVRY61-63 tables - unchanged
; data, kept as pure data in src-c64/MUSIC1.asm; its own OSWORD-era
; control-flow routines (StartTune/Refresh/MusicTest/Stop/tune/
; tune0/tune1 and their WK/CNT/IX/SPD/SND/DUR workspace) have been
; removed from that file - this file replaces all of them under the
; same external label ("tune", called exactly as before: JSR tune with
; Y = the LT table's byte offset for the chosen tune - 0/7/14 - see
; INIT.asm/HIGH.asm's 3 call sites, unchanged).
;
; Architecture decisions, and why (see the project discussion this came
; out of - an initial generic proposal got checked against the actual
; decoded BBC source and corrected on 3 points, then a follow-up
; proposal to add software pitch-envelope support got checked the same
; way and *confirmed*, with one remaining unverified numeric detail -
; both checks below):
;
; - 3 plain melodic voices, no "voice 3 noise/drum multiplexer": traced
;   src/MUSIC1.6502's own StartTune/Refresh and confirmed the real tune
;   player only ever drives 3 tone channels (Refresh's WK loop is
;   hard-coded 2,1,0; the per-note channel byte TXA:ADC#&11 only ever
;   yields $11/$12/$13 - BBC SOUND channels 1-3). The noise channel is
;   only used by separate one-off sound EFFECTS elsewhere in
;   MODULE.6502, never by the music engine - there is no drum track in
;   this soundtrack to multiplex in.
; - Pitch is a logical BBC SOUND pitch index (0-62, 63=rest - see
;   Refresh's "AND #Rest:CMP #Rest"), not a raw SN76489 hardware
;   countdown period - the OS does that conversion on the BBC side and
;   we never see the raw period value. tools/gen_pitch_lut.py builds the
;   pitch-index -> SID frequency LUT from the BBC's documented SOUND
;   pitch semantics (pitch 53 = middle C, 4 units/semitone) + the
;   standard SID PAL/NTSC frequency formula, not a period inversion.
; - No per-note volume data exists to map to pulse-width or $D418:
;   StartTune sets ONE envelope number for all 3 channels for the whole
;   tune (LT table's envelope field); Refresh only ever updates pitch
;   and duration per note. The amplitude *shape* comes entirely from the
;   BBC ENVELOPE statement that number refers to (bas_extra/LOADER.bas.txt),
;   applied autonomously once a note starts - so the direct SID
;   equivalent is each voice's own hardware ADSR generator (set from
;   that envelope's decoded attack/decay/sustain/release -
;   tools/gen_envelope_adsr.py), gated on/off per note.
; - Pitch-bend/vibrato IS real and worth implementing: checked ENVELOPE
;   5/6/7's actual PI1-3/PN1-3 fields (not assumed) - envelope 6
;   ("longish straight", Between-Levels tune) has all 3 PI values at 0,
;   genuinely no pitch motion, but envelope 5 ("vibrato", High-Score
;   fanfare) is PI=(+1,-1,+1)/PN=(2,4,2) - a symmetric up/down/up wobble
;   - and envelope 7 ("down with a delay", Every-6-Levels) is
;   PI=(0,+1,-1)/PN=(3,5,5) - a hold then a bend, matching their own
;   comments almost exactly. PI units are the SOUND statement's own
;   pitch units (quarter-semitone - MUSIC1.6502's Refresh does
;   "ASL A:ASL A" (x4) on the raw 0-62 note index before it would reach
;   a real SOUND call, confirming raw data is 1 unit/semitone and
;   SOUND/ENVELOPE pitch fields are quarter-semitone), so the frequency
;   LUT is built at quarter-semitone resolution (index = raw_note*4 +
;   pitch deviation, both in the same units) rather than one entry per
;   semitone.
; - NOT fully verified: envelope 7's T=129. BBC ENVELOPE's T is
;   documented as step length in centiseconds, with a negative T having
;   a special "let the pitch glide continue across notes" meaning.
;   tools/gen_envelope_adsr.py reads 129 as a signed byte (-127,
;   magnitude 127 = 1.27s/step) on that basis, but does NOT implement
;   the glide-continuation behaviour, and this number hasn't been
;   confirmed by ear yet - envelope 7's bend may turn out too slow.
; - PAL and NTSC both supported, detected at runtime (your real
;   hardware is NTSC; PAL is VICE-only - see project notes) rather than
;   assuming either: a runtime raster-line check (detect_video_standard)
;   picks between two precomputed pitch LUTs (different SID clocks) and
;   two precomputed envelope step-tick tables (different frame rates).
;   ADSR timing itself needs no PAL/NTSC variant - SID's envelope
;   generator runs off its own internal oscillator, not the video clock.
; - Known approximation: SID's hardware release phase always decays to
;   true 0, but the BBC ENVELOPE's release (AMP4) decays only to ANUM2
;   (a non-zero floor - 90/80/60 for envelopes 5/6/7). There's no SID
;   hardware equivalent of "release to a non-zero floor and hold" - the
;   decoded release *rate* targets reaching that floor, matching the
;   real envelope's speed, but the SID voice keeps fading past it to
;   silence afterward instead of holding there. Likely inaudible in
;   practice (by then the note's long gone or a new one's retriggered
;   the attack), but it's a real, acknowledged gap, not fixed.

.include "c64.inc"

.zeropage

music_frame_count:
.byte 0

; 3 per-channel note-stream pointers (lo,hi,lo,hi,lo,hi), dereferenced
; via (zp,X) indexed-indirect addressing with X = channel*2 - the only
; engine state that actually needs to live in zero page (everything
; else below is plain X-indexed absolute addressing, which works in any
; segment).
mus_pat_ptrs:
.res 6

; Pointers to whichever pitch-frequency table (PAL or NTSC, picked at
; init by detect_video_standard) is active, for (zp),Y lookups.
freq_table_lo_ptr:
.res 2
freq_table_hi_ptr:
.res 2

.segment "DATA"

; 0 = NTSC, 1 = PAL - see detect_video_standard.
video_is_pal:
.byte 0

; Per-channel (3 bytes, indexed 0-2):
mus_cnt:            ; ticks remaining until this channel's next note fetch
.res 3
mus_gate_cnt:       ; ticks remaining until this note's gate turns off
.res 3
mus_stopped:        ; nonzero once this channel's stream hits its 0 terminator
.res 3
mus_dur:            ; this tune's fixed gate-length for this channel (from DURATAB)
.res 3
mus_base_pitch:     ; current note's pitch*4 (quarter-semitone), before pitch-env
.res 3
mus_pitch_dev:      ; current pitch-envelope deviation (signed, quarter-semitone)
.res 3
mus_pitch_phase:    ; which PI/PN phase (0-2), or 3 = finished/held
.res 3
mus_pitch_steps_left:
.res 3
mus_pitch_timer:    ; ticks remaining until this voice's next pitch-env step
.res 3

; Tune-wide (same envelope applies to all 3 channels for a whole tune -
; see StartTune's real behaviour): speed table (4 tempo values, one per
; note's 2-bit duration class) and the active envelope's pitch-envelope
; shape.
mus_spd:
.res 4
active_pi:
.res 3
active_pn:
.res 3
active_step_ticks:
.byte 0

SID_VOICE_STRIDE = 7

.segment "RODATA"

.include "PITCHLUT.asm"
.include "ENVELOPES.asm"

.segment "CODE"

; ---------------------------------------------------------------------
; Init
; ---------------------------------------------------------------------

; sid_music_init: clears all 25 SID registers, detects PAL/NTSC and
; selects the matching pitch LUT, installs the 50/60Hz raster IRQ. Call
; once, with interrupts still enabled from reset (it SEIs itself).
sid_music_init:
    sei

    ldx #$00
    lda #$00
smi_clear:
    sta SID_BASE,x
    inx
    cpx #$19
    bne smi_clear

    lda #$0F
    sta SID_BASE+24     ; master volume, filter off

    jsr detect_video_standard
    sta video_is_pal
    ; (detect_video_standard's own PLP, restoring the caller's flags
    ; from before its SEI, clobbers the Z flag A's load just set - so
    ; re-test video_is_pal itself, not A, for the branch below)
    lda video_is_pal
    bne smi_pick_pal

; (picking the table base addresses needs 4 separate byte loads - laid
; out plainly rather than cleverly, since this only runs once)
smi_pick_ntsc:
    lda #<music_freq_lo_ntsc
    sta freq_table_lo_ptr
    lda #>music_freq_lo_ntsc
    sta freq_table_lo_ptr+1
    lda #<music_freq_hi_ntsc
    sta freq_table_hi_ptr
    lda #>music_freq_hi_ntsc
    sta freq_table_hi_ptr+1
    jmp smi_picked
smi_pick_pal:
    lda #<music_freq_lo_pal
    sta freq_table_lo_ptr
    lda #>music_freq_lo_pal
    sta freq_table_lo_ptr+1
    lda #<music_freq_hi_pal
    sta freq_table_hi_ptr
    lda #>music_freq_hi_pal
    sta freq_table_hi_ptr+1
smi_picked:

    ; Fixed pulse waveform width (~50% duty), same for all 3 voices,
    ; all the time - we never map volume to pulse width (see file
    ; header), so this never needs to change again.
    lda #$00
    sta SID_BASE+2
    sta SID_BASE+2+SID_VOICE_STRIDE
    sta SID_BASE+2+SID_VOICE_STRIDE*2
    lda #$08
    sta SID_BASE+3
    sta SID_BASE+3+SID_VOICE_STRIDE
    sta SID_BASE+3+SID_VOICE_STRIDE*2

    ; Disable CIA1's own timer IRQ (the stock jiffy-clock source) so it
    ; can't also fire through the same IRQ line as the raster interrupt
    ; below - without this the two sources would both land in our
    ; handler at uncoordinated rates instead of a clean tick.
    lda #$7F
    sta $DC0D
    lda $DC0D

    ; Raster IRQ once per frame (PAL 50.125Hz / NTSC ~59.826Hz - either
    ; way, "once per real frame" is the tick, no PAL/NTSC-specific setup
    ; needed here). Line 0 chosen arbitrarily - this player never
    ; touches the display.
    lda #$00
    sta VIC_RASTER
    lda VIC_CTRL1
    and #$7F
    sta VIC_CTRL1
    lda #$01
    sta VIC_IRQ_EN

    lda #<irq_music_tick
    sta IRQVec
    lda #>irq_music_tick
    sta IRQVec+1

    lda #$FF
    sta VIC_IRQ

    cli
    rts

; detect_video_standard: returns A = 0 (NTSC) or 1 (PAL). Built from
; first principles, not a memorised cycle-exact trick: PAL has 312
; raster lines/frame (0-311), NTSC has 263 (0-262) - $D012 holds the low
; 8 bits of the current line, $D011 bit 7 the 9th bit. Sync to line 0,
; then watch the live raster signal: if it ever reaches line 280 (past
; NTSC's maximum, comfortably below PAL's), it's PAL; if it wraps back
; to a new frame (bit 7 goes high then clear again) without reaching
; 280, it's NTSC. Polls the real hardware signal throughout, so it's
; correct regardless of CPU speed - no cycle-counting assumptions.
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

; ---------------------------------------------------------------------
; Tune control (external entry points - same calling convention as the
; BBC source's own tune/StartTune: Y = raw byte offset into MUSIC1.asm's
; LT table, i.e. 0/7/14 for the 3 real tunes)
; ---------------------------------------------------------------------

; tune: Y = LT offset. Starts the tune and blocks (polling, not busy-
; waiting the actual playback - that's the IRQ's job in the background)
; until it finishes naturally or space is pressed, exactly like the
; original tune/tune0/tune1 did.
tune:
    jsr start_tune
tune_wait:
    jsr spcts0
    beq tune_space_pressed
    jsr music_playing
    bne tune_wait
    rts
tune_space_pressed:
    jsr stop_tune
    rts

; start_tune: Y = LT offset (0/7/14). Sets up all 3 channel pointers,
; the tune's speed table and per-channel gate durations (same SPT/
; DURATAB backward-indexed read the original StartTune used - that
; mechanism is just data layout, not OS-specific, so it's kept as-is),
; and applies the tune's envelope (ADSR + pitch-envelope shape) to all
; 3 SID voices.
start_tune:
    sty st_lt_off

    ; Channel 0 pointer = LT's own address field.
    lda LT+0,y
    sta mus_pat_ptrs+0
    lda LT+1,y
    sta mus_pat_ptrs+1

    ; Channel 1/2 pointers = channel 0's address + LT's offset fields.
    lda LT+2,y
    clc
    adc mus_pat_ptrs+0
    sta mus_pat_ptrs+2
    lda mus_pat_ptrs+1
    adc #0
    sta mus_pat_ptrs+3

    lda LT+3,y
    clc
    adc mus_pat_ptrs+0
    sta mus_pat_ptrs+4
    lda mus_pat_ptrs+1
    adc #0
    sta mus_pat_ptrs+5

    ; Speed table: SPT[idx], SPT[idx-1], SPT[idx-2], SPT[idx-3] -> SPD[0..3]
    ; (same backward read as the original StartTune's .SL loop).
    ldx LT+4,y
    ldy #3
st_speed_loop:
    lda SPT,x
    sta mus_spd,y
    dex
    dey
    bpl st_speed_loop

    ; Gate durations: DURATAB[idx], [idx-1], [idx-2] -> mus_dur[0..2].
    ldy st_lt_off
    ldx LT+6,y
    ldy #2
st_dur_loop:
    lda DURATAB,x
    sta mus_dur,y
    dex
    dey
    bpl st_dur_loop

    ; Reset all 3 channels' playback state.
    ldx #0
st_reset_loop:
    lda #1
    sta mus_cnt,x       ; force an immediate note fetch on the first tick
    lda #0
    sta mus_gate_cnt,x
    sta mus_stopped,x
    sta mus_pitch_dev,x
    lda #3              ; phase 3 = "finished/held" - mus_pitch_phase is
    sta mus_pitch_phase,x ; otherwise uninitialized RAM, and the very
                           ; first tick of all 3 voices calls
                           ; pitch_envelope_tick before any note (and
                           ; hence pitch_envelope_start) has run
    inx
    cpx #3
    bne st_reset_loop

    ; Envelope: LT+5,y is the raw BBC envelope number (always 5, 6 or 7
    ; for this soundtrack - see the LT table in MUSIC1.asm) -> table
    ; index 0/1/2 via -5.
    ldy st_lt_off
    lda LT+5,y
    sec
    sbc #5
    jmp apply_envelope_adsr

st_lt_off:
.byte 0

; apply_envelope_adsr: A = envelope table index (0/1/2, see
; tools/gen_envelope_adsr.py's ordering - envelope 5/6/7 respectively).
; Sets all 3 SID voices' AD/SR from the decoded envelope, and loads this
; tune's pitch-envelope shape (PI/PN + the region-correct step-tick
; count) into the tune-wide active_pi/active_pn/active_step_ticks.
apply_envelope_adsr:
    sta aea_idx

    tay
    lda envelope_ad,y
    sta SID_BASE+5
    sta SID_BASE+5+SID_VOICE_STRIDE
    sta SID_BASE+5+SID_VOICE_STRIDE*2
    lda envelope_sr,y
    sta SID_BASE+6
    sta SID_BASE+6+SID_VOICE_STRIDE
    sta SID_BASE+6+SID_VOICE_STRIDE*2

    lda aea_idx
    asl a
    clc
    adc aea_idx         ; *3 - envelope_pi/pn are 3 bytes per envelope
    tax

    ldy #0
aea_copy_pi:
    lda envelope_pi,x
    sta active_pi,y
    inx
    iny
    cpy #3
    bne aea_copy_pi

    lda aea_idx
    asl a
    clc
    adc aea_idx
    tax
    ldy #0
aea_copy_pn:
    lda envelope_pn,x
    sta active_pn,y
    inx
    iny
    cpy #3
    bne aea_copy_pn

    lda video_is_pal
    beq aea_ntsc
    ldy aea_idx
    lda envelope_step_ticks_pal,y
    jmp aea_store_ticks
aea_ntsc:
    ldy aea_idx
    lda envelope_step_ticks_ntsc,y
aea_store_ticks:
    sta active_step_ticks
    rts

aea_idx:
.byte 0

; stop_tune: silences all 3 voices immediately (gate off) and marks all
; 3 channels stopped, so voice_tick becomes a no-op for all of them.
stop_tune:
    ldx #0
stt_loop:
    lda #1
    sta mus_stopped,x
    jsr voice_gate_off
    inx
    cpx #3
    bne stt_loop
    rts

; music_playing: A/Z = 0 if all 3 channels have stopped, nonzero if any
; channel is still going (same convention as the original MusicTest -
; callers do BNE to mean "still playing").
music_playing:
    lda mus_stopped+0
    beq mp_yes
    lda mus_stopped+1
    beq mp_yes
    lda mus_stopped+2
    beq mp_yes
    lda #0
    rts
mp_yes:
    lda #1
    rts

; ---------------------------------------------------------------------
; The 50/60Hz heartbeat
; ---------------------------------------------------------------------

; irq_music_tick: standalone music-only IRQ (used by sid_music_init
; until C64SCREEN.asm's irq_sky_split takes over the vector): acks the
; raster IRQ, runs one engine tick, then returns through the KERNAL's
; register-restore/RTI tail ($EA81). NOT the full $EA31 continuation:
; its keyboard scan/cursor/jiffy code writes zero-page locations
; ($A0-$A2, $C5, $CB-$D0, $F5-$F6...) that this game uses as its own
; variables (the ZP2 region in the linker config). Keys are read
; directly from CIA1 instead (c64_stubs.asm).
irq_music_tick:
    pha
    txa
    pha
    tya
    pha

    lda #$FF
    sta VIC_IRQ

    jsr music_tick

    pla
    tay
    pla
    tax
    pla
    jmp $EA81

; music_tick: one engine tick across all 3 voices. Also called from
; C64SCREEN.asm's irq_sky_split once per frame, so the game needs just
; the one raster IRQ chain. Clobbers A/X/Y.
music_tick:
    inc music_frame_count

    ldx #$00
imt_voice_loop:
    jsr voice_tick
    inx
    cpx #$03
    bne imt_voice_loop
    rts

; ---------------------------------------------------------------------
; Per-voice per-tick work
; ---------------------------------------------------------------------

; voice_tick: X = voice index (0-2). Advances the pitch envelope (if a
; note is sounding), handles gate-off at the note's own duration, and -
; once the tempo countdown hits zero - fetches and starts the next
; note. Preserves X across calls (restored via txa/pha .. pla/tax at
; irq_music_tick's level; this routine itself only reads X, it never
; needs to save it internally).
voice_tick:
    lda mus_stopped,x
    bne vt_done

    jsr pitch_envelope_tick

    lda mus_gate_cnt,x
    beq vt_check_note
    dec mus_gate_cnt,x
    bne vt_check_note
    jsr voice_gate_off

vt_check_note:
    dec mus_cnt,x
    bne vt_done

    jsr fetch_note
    lda mus_stopped,x
    bne vt_done

    lda vt_raw_byte
    and #$3F
    cmp #63             ; Rest - see MUSIC1.asm's "Rest=63"
    beq vt_reschedule
    jsr voice_note_on

vt_reschedule:
    lda vt_raw_byte
    rol a
    rol a
    rol a
    and #3
    tay
    lda mus_spd,y
    sta mus_cnt,x

vt_done:
    rts

; fetch_note: X = voice. Reads the next byte from that channel's note
; stream (via the (zp,X) indexed-indirect pointer in mus_pat_ptrs) into
; vt_raw_byte and advances the pointer. A 0 byte means the stream ended
; - matches the BBC source (it just goes silent and stays there, no
; auto-loop) - sets mus_stopped,X instead of advancing further.
; Preserves X.
fetch_note:
    stx fn_voice        ; (zp,X) indexed-indirect needs the pointer-pair
    txa                 ; selector IN X, but X is also our voice index
    asl a                ; everywhere else - stash it, use X=voice*2
    tax                   ; here, restore it before returning either way
                           ; (INC/DEC also have no ,Y form at all on 6502,
                           ; so this isn't just a register-pressure choice)

    lda (mus_pat_ptrs,x)
    beq fn_stop
    sta vt_raw_byte

    inc mus_pat_ptrs,x
    bne fn_done
    inc mus_pat_ptrs+1,x
fn_done:
    ldx fn_voice
    rts

fn_stop:
    ldx fn_voice
    lda #1
    sta mus_stopped,x
    rts

fn_voice:
.byte 0

vt_raw_byte:
.byte 0

; voice_note_on: X = voice. vt_raw_byte's low 6 bits are the new note's
; pitch index (0-62). Starts this voice's pitch envelope from scratch,
; looks up the SID frequency for (pitch*4 + 0 deviation), writes it,
; and gates the voice on. Reloads mus_gate_cnt,X from this tune's fixed
; mus_dur,X.
voice_note_on:
    lda vt_raw_byte
    and #$3F
    asl a
    asl a               ; x4 -> quarter-semitone units, same scale the
    sta mus_base_pitch,x ; BBC SOUND pitch parameter itself uses

    jsr pitch_envelope_start

    jsr voice_write_frequency

    lda #$41            ; pulse waveform, gate on
    jsr voice_store_control

    lda mus_dur,x
    sta mus_gate_cnt,x
    rts

; voice_gate_off: X = voice. Clears the gate bit only (keeps the
; waveform bits), triggering the SID envelope's release phase.
voice_gate_off:
    lda #$40
    jmp voice_store_control

; voice_store_control: X = voice, A = value for that voice's control
; register ($D404/$D40B/$D412). Small shared helper so the X*7 voice-
; register-offset math only lives in one place.
voice_store_control:
    ldy voice_reg_base,x
    sta SID_BASE+4,y
    rts

voice_reg_base:
.byte 0, SID_VOICE_STRIDE, SID_VOICE_STRIDE*2

; voice_write_frequency: X = voice. Looks up the SID frequency for this
; voice's current (mus_base_pitch,X + mus_pitch_dev,X) and writes it to
; that voice's FREQLO/FREQHI registers. No runtime math beyond the
; add - the actual Hz conversion is the precomputed LUT.
voice_write_frequency:
    lda mus_base_pitch,x
    clc
    adc mus_pitch_dev,x
    tay

    lda (freq_table_lo_ptr),y
    sta wwf_lo
    lda (freq_table_hi_ptr),y
    sta wwf_hi

    ldy voice_reg_base,x
    lda wwf_lo
    sta SID_BASE+0,y
    lda wwf_hi
    sta SID_BASE+1,y
    rts

wwf_lo:
.byte 0
wwf_hi:
.byte 0

; ---------------------------------------------------------------------
; Software pitch envelope (see the file header for which real envelopes
; actually move the pitch, and the T=129/envelope-7 confidence caveat)
; ---------------------------------------------------------------------

; pitch_envelope_start: X = voice. Called from voice_note_on when a new
; note begins. Finds the first phase (0/1/2) whose active_pn is
; nonzero, or sets phase 3 ("finished/held", no motion at all - this is
; what envelope 6, all-zero PNs, always lands on immediately) if none
; is. Resets the deviation to 0 either way - a new note always starts
; from its own plain pitch.
pitch_envelope_start:
    lda #0
    sta mus_pitch_dev,x
    lda #0
    jmp pitch_envelope_find_phase_from

; pitch_envelope_tick: X = voice. Called every tick for every active
; voice (even ones with no pitch motion at all - it's a cheap no-op for
; those, see "phase 3" above). Counts down to the next step; when due,
; applies that phase's PI to the running deviation, re-writes the
; voice's frequency, and advances to the next phase once this phase's
; steps run out.
pitch_envelope_tick:
    lda mus_pitch_phase,x
    cmp #3
    beq pet_done        ; finished/held - no motion, nothing to do

    dec mus_pitch_timer,x
    bne pet_done

    lda active_step_ticks
    sta mus_pitch_timer,x

    ldy mus_pitch_phase,x
    lda active_pi,y
    clc
    adc mus_pitch_dev,x
    sta mus_pitch_dev,x

    jsr voice_write_frequency

    dec mus_pitch_steps_left,x
    bne pet_done

    lda mus_pitch_phase,x
    clc
    adc #1
    jmp pitch_envelope_find_phase_from

pet_done:
    rts

; pitch_envelope_find_phase_from: X = voice, A = phase to start
; searching from (0-3). Finds the first phase >= A with a nonzero
; active_pn, sets mus_pitch_phase/steps_left/timer,X from it, or lands
; on phase 3 (finished/held) if none remain. Shared by
; pitch_envelope_start (search from 0) and pitch_envelope_tick's phase
; rollover (search from the just-finished phase + 1).
pitch_envelope_find_phase_from:
pefpf_loop:
    cmp #3
    bcs pefpf_finished

    sta mus_pitch_phase,x
    tay
    lda active_pn,y
    beq pefpf_next

    sta mus_pitch_steps_left,x
    lda active_step_ticks
    sta mus_pitch_timer,x
    rts

pefpf_next:
    lda mus_pitch_phase,x
    clc
    adc #1
    jmp pefpf_loop

pefpf_finished:
    lda #3
    sta mus_pitch_phase,x
    rts
