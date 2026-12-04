;
; Crazee Rider C64 port - attract-mode SID player.
;
; Plays the enhanced-disk-only "left idle at the title screen" tune,
; reverse-engineered from BBC sideways-RAM bank 6 (MCRsr6) by running the
; real 6502 code through a from-scratch emulator (disasm/tools/
; cpu6502.py) rather than hand-decoding every branch - see MCRsr6.info
; for the full derivation. This is NOT a translation of any src/*.6502
; file: the real tune exists only in the enhanced disk, nowhere in the
; git-committed BBC source.
;
; What's real, what's a substitute (read this before judging how it
; sounds - see also the "if it doesn't sound right" section below):
;
; - PITCH and RHYTHM are real, extracted data: src-c64/ATTRACTDATA.asm
;   (tools/gen_attract_data.py) is the actual coalesced value/duration
;   stream captured by running the real engine for its full intro+loop
;   (32269 of its own BBC Timer-2 ticks - see below for the real rate -
;   see MCRsr6.info for how the loop point was found: engine state
;   exactly repeats with period 18816 ticks starting at tick 13453).
;   Tone pitches are looked up in src-c64/ATTRACTPITCH.asm (tools/
;   gen_attract_pitch_lut.py), built from the real 58-note SN76489
;   period table found in MCRsr6 at $8206/$8241 (confirmed real
;   semitones, 4MHz SN76489 clock), not a formula.
; - ALL 4 of the BBC engine's channels are played (3 tone + noise) - an
;   earlier version of this file dropped the noise channel as
;   "negligible", which was wrong: that measurement used a broken
;   constant-volume substitute and never checked whether the channel's
;   note-TRIGGER data (independent of volume) actually does anything.
;   It does: channel 3 (noise) fires continuously from tick 0, the
;   tune's drum/bassline track, alternating 2 noise-control settings
;   (SN76489 "periodic"/low-rate vs "white"/higher-rate - a kick/snare
;   simulation) roughly every 6-36 ticks, never resting. Channels 0 and
;   2 (tone A/C) don't start until a real REST in their own data ends,
;   ~2.6s of this engine's own ticks in; channel 1 (tone B) stays
;   resting much longer. This - not any volume data - is what produces
;   "drum alone, then A+C, then B much later": see gen_attract_data.py.
; - The SID only has 3 voices for 4 real source channels. Channels 0
;   and 2 (tone A/C) get a voice each, permanently (attract_voice_tick_
;   simple, below). Channels 1 and 3 (tone B and noise/drum) SHARE the
;   third voice: channel 3 takes priority whenever it fires a new hit
;   (every ~6-36 ticks, continuously) but only holds the voice for a
;   short capped transient (DRUM_STEAL_TICKS, not its full real
;   duration - the real noise data never rests, so honouring its full
;   duration would mean channel 1 never gets the voice at all); channel
;   1 gets the voice back between hits and resumes wherever its own
;   stream has gotten to meanwhile (it keeps ticking its own countdown/
;   fetch logic throughout, just suppresses the actual SID write while
;   the drum owns the voice - see attract_voice_tick_shared).
; - VOLUME/ENVELOPE for the tone channels is NOT extracted data - it's
;   a substitute, and after a lot of circling on per-note ADSR
;   retriggering (see the long history below, kept for the record) the
;   whole approach was replaced with a different architecture. ROOT
;   CAUSE, found by stepping back rather than tuning another parameter:
;   the SN76489 has a directly-writable per-channel attenuation
;   register and NO envelope hardware at all, so there's no such thing
;   as a "retrigger" on the real hardware, ever - amplitude is just a
;   number you poke. SID has the opposite: NO direct per-voice volume
;   write, only an ADSR envelope generator driven by a GATE bit, and
;   rapid gate retriggering audibly clicks/pops (a well-known SID
;   quirk) no matter how the ADSR is tuned - confirmed here directly
;   (the standard "hard restart" anti-click fix made no audible
;   difference). Three voices all doing this independently is what was
;   compounding into "poppy"/circling complaints rather than one clean,
;   describable artifact. Three options were considered: (1) keep
;   retriggering everywhere - authentic shape, structurally clicky;
;   (2) hold the gate per phrase everywhere (legato) - no clicks, but a
;   fabricated sustain on every voice; (3) hybrid - use SID's filter
;   cutoff as a continuous, click-free volume control for ONE voice
;   (the filter is a single shared resource on real SID hardware, not
;   per-voice, so this only works for one), and simplify the other two
;   to legato. Option 3 is what's implemented:
;   - Channel 0 (tone A) -> voice 0, the "lead": picked over channel 2
;     as the busier of the two permanent tone channels (more coalesced
;     note events in the extracted data). Its ADSR is set ONCE, at
;     init, to attack=0/decay=0/sustain=15(max)/release=0 and the gate
;     is turned on ONCE, at init, and never touched again - the
;     envelope generator is effectively bypassed, just holding at full
;     output forever. All of the actual volume/decay shaping for this
;     voice happens by writing the filter cutoff ($D415/$D416) every
;     single tick instead (attract_voice_tick_lead), following the
;     SAME verified real decay curve described below (peak ~200,
;     -56/tick, floor 0, reset on every new note) - just driving a
;     filter instead of an attenuation/ADSR value. At cutoff 0 the
;     low-pass filter chokes the signal down to near-silence, so a
;     decayed-out note and an actual rest both end up inaudible without
;     the gate ever moving - genuinely continuous, zero retrigger
;     clicks, on real hardware behaviour (filter cutoff has no gate/
;     envelope involvement at all). SID_BASE+23 is set once at init to
;     route ONLY voice 0 through the filter (no more dynamic toggling).
;   - Channels 1 and 2 (tone B/C) are simplified to legato: gate only
;     toggles on rest<->note transitions, held through fast pitch-only
;     changes within a run, using the invented-sustain ADSR
;     (attract_adsr_ad/sr below) - accepted as the less-accurate choice
;     for these two in exchange for not having 2 more voices fighting
;     with independent clicks.
;   Each tone voice's hardware ADSR
;   (attract_adsr_ad/attract_adsr_sr) is a first guess (fast attack/
;   decay, high sustain, moderate release) with no claim to
;   authenticity - tune these first if the dynamics feel off. The drum
;   hits each have their own ADSR (attract_kick_adsr_ad/sr,
;   attract_hihat_adsr_ad/sr) and 2 fixed
;   frequencies standing in for "kick"/"snare" (attract_kick_freq/
;   attract_snare_freq) - SID's noise waveform has no equivalent of the
;   SN76489's periodic-vs-white mode switch, so this just picks 2
;   different voice frequencies (which does audibly affect SID noise
;   character) as a stand-in. CORRECTED: the drum's first-guess ADSR had
;   sustain=0 with a decay roughly as long as the whole steal window
;   (DRUM_STEAL_TICKS), so most of each hit was spent fading toward
;   silence rather than sitting at an audible level - reported as "too
;   quiet". Now decays fast (24ms) to a held sustain plateau (10/15)
;   instead, so the hit stays loud for the rest of its window. STILL
;   reported as "very quiet...more static than the original" after
;   that fix - turned out the low-pass filter added for the melody's
;   "harsh/thin" complaint (see below) was ALSO being applied to this
;   shared voice, cutting into the noise waveform's high-frequency
;   content - both quieter and less differentiated between kick/snare.
;   Voice 1 was excluded from that filter while the drum owned it
;   (SID_BASE+23 toggled in attract_tick_b_and_drum), filtered again
;   once channel 1 (tone B) got it back. SUPERSEDED by the architecture
;   change below: voice 1 is never part of the filter at all any more
;   (the filter is now dedicated entirely to voice 0's continuous
;   envelope), so there's nothing left to toggle - that code is gone.
;   All 4 of these (tone ADSR, drum ADSR, kick/snare frequencies) are
;   first guesses - say what's off and I'll adjust them specifically.
; - Added a mild low-pass filter on voices 0/2 (the permanent tone
;   voices) after "harsh/thin timbre" feedback on the raw 50%-duty
;   pulse wave (attract_music_init, SID_BASE+21-24). CORRECTED: the
;   first cutoff (1600/2047) was reported as making the melody notes
;   "blend into each other" - too much smoothing on fast pitch changes
;   - opened up much further (1991/2047) so it mostly just takes the
;   very top off rather than smearing note-to-note transitions. Voice 1
;   (shared B/drum) is excluded from this filter entirely and toggled
;   separately in attract_tick_b_and_drum (see "quiet...more static"
;   below) rather than sharing voice 0/2's settings. Separately, "notes
;   change too rapidly to track" was also reported - that may be a
;   real, correctly-extracted characteristic of the source (3 SID
;   voices faking richer harmony via fast arpeggios - mean coalesced
;   note length is only ~40-100ms at the current tempo) rather than a
;   bug, since artificially slowing note-to-note changes would mean
;   deviating from the actual extracted data. Worth checking against
;   the reference recording
;   specifically for this one, rather than assuming it needs fixing.
;   SUPERSEDED: this fixed-cutoff filter is gone - voice 0's filter
;   cutoff is now written every tick as its continuous envelope (see
;   above), and voice 2 has no filter at all any more (plain pulse,
;   legato). The "blend into each other" and "changes too rapidly to
;   track" reports were both about the OLD per-note-retrigger approach
;   on channels 0/2 together; channel 2 is simplified legato now, which
;   changes this tradeoff again - worth re-checking fresh rather than
;   assuming the old notes still apply.
; - Tick rate: coalesced tone-channel note durations are overwhelmingly
;   SHORTER than one 50/60Hz video frame - a fast arpeggio/texture
;   effect (3 SID voices faking richer harmony), not ordinary note
;   lengths, and quantizing to vsync would average it into mush. So
;   this engine ticks off CIA1 Timer A at a fast fixed rate instead,
;   matching the original's own BBC-side Timer 2 interval.
;   CORRECTED (first version of this file assumed a flat 1250Hz/800-
;   cycle reload, from an under-checked read of MCRMod done without a
;   proper disassembly - that reload value turned out to belong to an
;   unrelated nearby instruction. Re-examined with real hex-level
;   verification: MCRMod actually loads User-VIA Timer 2 from a 6-entry
;   table ($0997 lo-byte/$099D hi-byte in MCRMod, all lo-bytes 0),
;   selected by a variable at BBC address $121A that two keys in
;   MCRider nudge up/down (an in-game tempo adjust, 0-5) - this is a
;   real, user-adjustable tempo knob, not a fixed engine rate. Its
;   default/initial value is index 3: reload 6656 cycles @ the BBC's
;   1MHz VIA clock = 150.24Hz - this was built after the first version
;   (1250Hz) played ~8x too fast by ear.
;   SECOND CORRECTION: the 150.24Hz version played ~2x too fast by ear
;   (and "chirpy") - halved the rate again (reload x2) rather than re-
;   deriving it statically.
;   STATUS AFTER A THIRD REPORT OF "too fast": went back to MCRMod's
;   actual bytes once more (not guessing) to pin down the real per-tick
;   reload precisely. Found the $0997/$099D table IS real but belongs
;   to a one-time setup routine (arms Timer 2, loads its FIRST reload
;   from that table) that's jumped PAST by the recurring IRQ handler
;   (L09B6) - which reloads Timer 2 with a literal $0320=800 every
;   time, the SAME number the very first (1250Hz) version used. So a
;   literal reading of this code says 1250Hz was right all along, which
;   contradicts it being reported ~8x too fast by ear - i.e. there's
;   still a real contradiction here between the static reading and
;   what's actually been heard, not yet resolved. Rather than guess a
;   fourth tempo value from this, the "jumps right into the music"
;   report turned out to be a SEPARATE, confirmed, concrete bug (see
;   gen_attract_data.py - channels resting from tick 0 had no rest
;   encoded at all, since the source timeline only records a tick when
;   something is actually written) - fixed without touching tempo, on
;   the reasonable chance that a real, audible intro changes the "too
;   fast" perception too (a few seconds of a repeating pattern is easy
;   to misjudge as "instant" if you don't consciously notice it's
;   there). THIRD TEMPO CORRECTION: with the intro fixed, reported as
;   "about 3/4 of what it should be" (i.e. too SLOW this time, by a
;   factor of 4/3) - so still empirical, but now a precise ratio against
;   a fixed reference point (the intro) rather than an open-ended "too
;   fast". New base cycle count = 13312 * 3/4 = 9984 (~100.16Hz).
;   FOURTH CORRECTION: reported as "still a touch too fast" - a small
;   empirical nudge this time (+10% cycles, not a big ratio): base cycle
;   count now 9984 * 1.10 = 10982 (~91.06Hz).
;   PAL CIA1 Timer A reload = 10820, NTSC = 11232 (both = round(10982 *
;   clock/1000000)). Detected at runtime the same way SIDMUSIC.asm picks its
;   pitch LUT. This is a SEPARATE engine from SIDMUSIC.asm's raster-
;   IRQ-driven 3-tune player (that one's note lengths are ordinary,
;   vsync-rate ticking is correct for it) - the two are not meant to
;   run at the same time.
;
; If it doesn't sound right: (1) tempo - say by what factor/direction;
; (2) the tone ADSR guess - too clicky/percussive means the gate-
; retrigger logic may need to retrigger less often, too smeared/droning
; means more often; (3) the drum sound/rhythm - kick vs snare frequency
; choice, drum ADSR shape, or DRUM_STEAL_TICKS (how much of each hit is
; audible before B gets the voice back - too short loses the drum feel,
; too long starves B); (4) the loop point or intro length, or missing/
; too-prominent parts - points at disasm/tools/find_loop.py or
; gen_attract_data.py rather than this player.

.include "c64.inc"

SID_VOICE_STRIDE = 7
DRUM_STEAL_TICKS = 4

; Temporary debug toggle: mutes channels 0/1/2 (tone A/B/C) entirely so
; only the drum (channel 3) plays, to isolate and tune it on its own.
; Set back to 0 to restore the full mix.
DRUM_ONLY_TEST = 0

; Peak level the lead voice's (channel 0) decay resets to on every new
; note, before counting down by 56/tick - see attract_voice_tick_lead.
; Same verified real shape as attract_adsr below, just driving a filter
; cutoff instead of an ADSR.
ATTRACT_LEAD_PEAK = 200
ATTRACT_LEAD_DECAY_RATE = 56

.zeropage

; 4 per-channel note-stream pointers (lo,hi x4), dereferenced via (zp,X)
; indexed-indirect addressing with X = channel*2 - same convention as
; SIDMUSIC.asm's mus_pat_ptrs, for the same reason (6502 has no (zp),Y
; *write*, and INC/DEC have no ,Y form at all).
attract_ptrs:
.res 8

attract_freq_lo_ptr:
.res 2
attract_freq_hi_ptr:
.res 2

dvs_seen_high:
.byte 0

afb_voice:   ; attract_fetch_byte's stashed channel index, see there
.byte 0
avt_voice:   ; attract_voice_tick_simple/_shared's stashed channel index
.byte 0
avt_note:
.byte 0
avt_lo:
.byte 0
avt_hi:
.byte 0
avt_loop_lo:
.byte 0
avt_loop_hi:
.byte 0

.segment "DATA"

; attract_voice_tick_lead's current decay level (0-255), written to the
; filter cutoff every tick - see the file header's architecture note.
attract_lead_decay:
.byte 0

attract_video_pal:
.byte 0

; ticks remaining until this channel's next (value,duration) fetch -
; one entry per logical channel, 0-3 (0,2=tone A/C; 1=tone B; 3=noise).
attract_countdown:
.res 4
; nonzero if this channel currently wants to be sounding (mid-phrase),
; so a new note within the same phrase re-writes pitch only, not the
; gate. For channel 1 this reflects B's own intent, independent of
; whether it currently owns the shared voice - see attract_v2_owner.
attract_gate_on:
.res 4

; Channel 1 (tone B)'s last computed frequency, remembered so it can be
; restored to the shared voice after a drum hit steals it - channel 1
; keeps ticking its own stream even while it doesn't own the voice.
attract_b_freq_lo:
.byte 0
attract_b_freq_hi:
.byte 0

; 0 = channel 1 (tone B) currently owns the shared voice, 1 = channel 3
; (drum) does.
attract_v2_owner:
.byte 0
; ticks left of the current drum hit's capped audible transient (only
; meaningful while attract_v2_owner=1).
attract_v2_steal_left:
.byte 0

; attract_calib_tick's own counter/state - see there.
calib_lo:
.byte 0
calib_hi:
.byte 0
calib_color_idx:
.byte 0

; VERIFIED (not guessed - see MCRsr6.info and disasm/tools, the real
; amplitude-envelope engine traced and its parameters read directly out
; of emulated execution): the dominant instrument (>90% of all notes in
; the piece) decays linearly by 56/255 per tick, starting around 200,
; reaching silence in ~4 ticks (~45ms at the real tempo) - and critically,
; has NO sustain plateau at all. Every note is a fresh attack-then-decay-
; to-silence pluck, not a held tone. This exact shape is what channel 0
; (the lead) now reproduces via continuous filter-cutoff writes instead
; of an ADSR - see attract_voice_tick_lead and the file header's
; architecture note. NOT yet verified/implemented there either: the
; real engine also runs a 4-phase pitch arpeggio in parallel (zero
; offset for the first two phases, then real deviations in phases 3-4)
; with a secondary effect on the attenuation path I don't yet trust my
; reading of - left alone for now rather than implementing on a shaky
; foundation.
;
; Channels 1/2 (tone B/C) don't use this verified shape at all - they're
; simplified to legato (gate held through a phrase, see the file
; header), which needs an invented sustain plateau to have anything to
; hold onto rather than decaying to silence immediately after each
; retrigger-free pitch change. CORRECTED: sustain=12 (of 15) reported
; "very shrill" when channel 1 (tone B) enters - a continuously-held,
; near-max-volume, completely unfiltered square tone (voice 1/2 can't
; share channel 0's filter-cutoff envelope - SID has exactly one
; filter, and routing voice 1 through it too would make voice 1's
; volume pump along with voice 0's unrelated envelope, not shape its
; own) reads as piercing in a way the real source's rapid decaying
; plucks never would, since the verified real shape has NO sustain
; plateau at all (see above) - sustain=12 was far from that. Dropped
; to sustain=4, much closer to the real "barely any sustain" reality
; while still giving legato something audible to hold onto between
; retriggers.
attract_adsr_ad = $02
attract_adsr_sr = $45

; First-guess drum ADSR: fast attack, short decay, sustain=0 (so a hit
; fully decays rather than holding - a one-shot "hit" shape, not a
; drone), short release (barely matters - the next event force-
; retriggers the gate regardless).
; CHANGED (twice): one shared ADSR for both hits was reported "not
; nearly loud enough" - gave them separate shapes. CHANGED AGAIN: that
; version (sustain=12 held for most of the hit's window) was then
; reported as "more static than I'd expect" - holding raw SID noise at
; a loud level for 30-40ms reads as sustained hiss, not a sharp hit.
; Both now decay to full silence (sustain=0) quickly instead of holding
; - a brief punch, not a static burst. CHANGED AGAIN: quantified by
; comparing crest factor (peak/RMS) between the real recording and this
; port - real=2.33, port=1.62, i.e. the port's overall level is more
; uniform/less dynamic. A too-loud, too-constant drum filling in the
; natural quiet gaps between melody-note decays is a direct explanation
; for both "poppy" and "more static than expected" at once. Kick's
; decay matched to hihat's (both now the fastest SID rate, ~6ms) and
; DRUM_STEAL_TICKS shortened further (6->4) so the drum occupies the
; shared voice for less time per hit, leaving more real silence between
; hits instead of a near-continuous noise floor.
attract_kick_adsr_ad = $00
attract_kick_adsr_sr = $00
attract_hihat_adsr_ad = $00
attract_hihat_adsr_sr = $00

; First-guess SID frequencies standing in for the SN76489's periodic
; (kick-like) vs white (snare-like) noise settings - SID's noise
; waveform has no mode switch to match, just a frequency-dependent
; character change. Low value -> slower/more "periodic-feeling" noise;
; higher value -> faster/hissier.
attract_kick_freq_lo  = $00
attract_kick_freq_hi  = $10
attract_snare_freq_lo = $00
attract_snare_freq_hi = $40

.segment "CODE"

; attract_music_init: clears the SID, detects PAL/NTSC, sets up CIA1
; Timer A for the real ~150.24Hz tick (see the CORRECTED note above),
; installs the IRQ handler, starts it. Call once, interrupts enabled
; from reset (it SEIs itself).
attract_music_init:
    sei

    ldx #$00
    lda #$00
ami_clear:
    sta SID_BASE,x
    inx
    cpx #$19
    bne ami_clear

    ; Filter is now dedicated entirely to voice 0 (the lead) as its
    ; continuous volume control - see the file header's architecture
    ; note. Routed to ONLY voice 0, fixed here, never toggled again.
    ; Cutoff lo stays 0 forever (attract_voice_tick_lead only ever
    ; writes the hi byte, giving 8 bits of resolution which is plenty);
    ; cutoff hi starts at 0 (silent) until the first real note sets it.
    lda #$00
    sta SID_BASE+21     ; filter cutoff lo - fixed at 0, unused from here
    sta SID_BASE+22     ; filter cutoff hi - written every tick, see above
    lda #$01
    sta SID_BASE+23     ; resonance=0, route voice 0 only
    lda #$1F
    sta SID_BASE+24     ; master volume, low-pass mode on

    jsr detect_video_standard   ; shared with SIDMUSIC.asm
    sta attract_video_pal
    lda attract_video_pal       ; (detect_video_standard's own PLP
    bne ami_pick_pal            ; clobbers Z - re-test the memory copy)

ami_pick_ntsc:
    lda #<attract_freq_lo_ntsc
    sta attract_freq_lo_ptr
    lda #>attract_freq_lo_ntsc
    sta attract_freq_lo_ptr+1
    lda #<attract_freq_hi_ntsc
    sta attract_freq_hi_ptr
    lda #>attract_freq_hi_ntsc
    sta attract_freq_hi_ptr+1
    jmp ami_picked
ami_pick_pal:
    lda #<attract_freq_lo_pal
    sta attract_freq_lo_ptr
    lda #>attract_freq_lo_pal
    sta attract_freq_lo_ptr+1
    lda #<attract_freq_hi_pal
    sta attract_freq_hi_ptr
    lda #>attract_freq_hi_pal
    sta attract_freq_hi_ptr+1
ami_picked:

    ; Pulse waveform, ~50% duty, voices 0/1/2 - matches SIDMUSIC.asm's
    ; convention (the source SN76489 tone channels are plain square
    ; waves with no PWM, 50% is the direct equivalent). Voice 1 starts
    ; out serving channel 1 (tone B); the drum will switch it to noise
    ; when it first fires.
    lda #$00
    sta SID_BASE+2
    sta SID_BASE+2+SID_VOICE_STRIDE
    sta SID_BASE+2+SID_VOICE_STRIDE*2
    lda #$08
    sta SID_BASE+3
    sta SID_BASE+3+SID_VOICE_STRIDE
    sta SID_BASE+3+SID_VOICE_STRIDE*2

    ; Voice 0 (lead): envelope generator bypassed - attack=0, decay=0,
    ; sustain=15 (max), release=0, so once gated it just holds at full
    ; output forever. Gated on ONCE, right here, and never touched
    ; again - all real volume/decay shaping for this voice happens via
    ; the filter cutoff every tick instead (attract_voice_tick_lead).
    lda #$00
    sta SID_BASE+5          ; voice 0 AD
    lda #$F0
    sta SID_BASE+6          ; voice 0 SR (sustain=15, release=0)
    lda #$41                ; pulse waveform + gate on, permanently
    sta SID_BASE+4

    ; Voices 1/2 (tone B/C): simplified legato, invented-sustain ADSR -
    ; see attract_adsr_ad/sr's comment.
    lda #attract_adsr_ad
    sta SID_BASE+5+SID_VOICE_STRIDE
    sta SID_BASE+5+SID_VOICE_STRIDE*2
    lda #attract_adsr_sr
    sta SID_BASE+6+SID_VOICE_STRIDE
    sta SID_BASE+6+SID_VOICE_STRIDE*2

    ; Reset per-channel playback state: stream pointers to the start of
    ; each channel's data, countdown=1 (so the very first IRQ tick
    ; fetches a value immediately, not after waiting), gate_on=0.
    lda #<attract_stream_0
    sta attract_ptrs+0
    lda #>attract_stream_0
    sta attract_ptrs+1
    lda #<attract_stream_1
    sta attract_ptrs+2
    lda #>attract_stream_1
    sta attract_ptrs+3
    lda #<attract_stream_2
    sta attract_ptrs+4
    lda #>attract_stream_2
    sta attract_ptrs+5
    lda #<attract_stream_3
    sta attract_ptrs+6
    lda #>attract_stream_3
    sta attract_ptrs+7

    ldx #$00
ami_reset_loop:
    lda #$01
    sta attract_countdown,x
    lda #$00
    sta attract_gate_on,x
    inx
    cpx #$04
    bne ami_reset_loop

    lda #$00
    sta attract_v2_owner
    sta attract_v2_steal_left
    sta attract_b_freq_lo
    sta attract_b_freq_hi
    sta attract_lead_decay
    sta calib_lo
    sta calib_hi
    sta calib_color_idx
    lda calib_colors
    sta $D020

    ; CIA1 Timer A: continuous IRQ at ~150.24Hz. Disable+ack everything
    ; else on CIA1 first (same reasoning as SIDMUSIC.asm: the stock
    ; jiffy-clock source must not also land in this handler).
    lda #$7F
    sta $DC0D
    lda $DC0D

    lda attract_video_pal
    bne ami_cia_pal
ami_cia_ntsc:
    lda #<11232
    ldx #>11232
    jmp ami_cia_picked
ami_cia_pal:
    lda #<10820
    ldx #>10820
ami_cia_picked:
    sta $DC04
    stx $DC05
    lda #$11            ; force-load latch, start, continuous mode
    sta $DC0E
    lda #$81            ; enable Timer A interrupt
    sta $DC0D

    lda #<attract_irq
    sta IRQVec
    lda #>attract_irq
    sta IRQVec+1

    cli
    rts

; attract_irq: one engine tick across all 4 channels, ~150.24Hz via
; CIA1 Timer A. Acks by reading $DC0D (clears CIA1's ICR). Exits through
; the KERNAL's own A/X/Y-restore-and-RTI stub, same as SIDMUSIC.asm.
attract_irq:
    pha
    txa
    pha
    tya
    pha

    lda $DC0D

.if !DRUM_ONLY_TEST
    jsr attract_voice_tick_lead    ; channel 0 (tone A) -> voice 0, lead
    ldx #$02            ; channel 2 (tone C) -> voice 2, legato
    jsr attract_voice_tick_simple
.endif
    jsr attract_tick_b_and_drum
    jsr attract_calib_tick

    pla
    tay
    pla
    tax
    pla
    jmp $EA31

; attract_calib_tick: real-time tempo calibration aid. Changes the
; border colour every CALIB_TICKS engine ticks (currently 911 - this
; engine's own "10 seconds" at the CURRENT, still-unverified tempo
; guess of ~91.06Hz: 10*91.06=910.6). Time the border colour changes
; with a real stopwatch (or against the reference video) - the actual
; number of real seconds between changes, divided into 10, gives the
; exact correction factor needed, no more guessing by ear. Cycles
; through 8 very distinct colours so consecutive changes are
; unambiguous even glancing at it briefly.
CALIB_TICKS = 911
attract_calib_tick:
    inc calib_lo
    bne act_check
    inc calib_hi
act_check:
    lda calib_lo
    cmp #<CALIB_TICKS
    bne act_done
    lda calib_hi
    cmp #>CALIB_TICKS
    bne act_done

    lda #$00
    sta calib_lo
    sta calib_hi
    ldx calib_color_idx
    inx
    cpx #$08
    bne act_store
    ldx #$00
act_store:
    stx calib_color_idx
    lda calib_colors,x
    sta $D020
act_done:
    rts

calib_colors:
.byte $01, $02, $05, $07, $03, $06, $0D, $08   ; white,red,green,yellow,cyan,blue,lt.green,orange

; attract_voice_tick_lead: channel 0 (tone A) -> SID voice 0, the
; "lead" - see the file header's architecture note. No X parameter
; (always channel/voice 0). Ticks the duration countdown exactly like
; attract_voice_tick_simple (including the $FE loop trailer), but never
; touches the gate at all: voice 0's envelope is set up once at init to
; just hold at full output forever, and the audible volume/decay comes
; entirely from writing the filter cutoff every tick instead, following
; the same verified real decay curve as before (reset to
; ATTRACT_LEAD_PEAK on every new note, -ATTRACT_LEAD_DECAY_RATE/tick,
; floored at 0) - a rest doesn't force anything to 0 directly, it just
; stops pitch updates and lets whatever decay was already in progress
; keep going, same as the real engine's own per-tick decay (see
; MCRsr6.info). This is genuinely continuous and click-free on real SID
; hardware: filter cutoff has no gate/envelope involvement whatsoever.
attract_voice_tick_lead:
    dec attract_countdown+0
    bne avtl_decay

avtl_fetch:
    lda #$00
    sta avt_voice
    ldx #$00
    jsr attract_fetch_byte
    cmp #$FE
    beq avtl_loop_reset
    sta avt_note

    ldx #$00
    jsr attract_fetch_byte
    sta attract_countdown+0

    lda avt_note
    cmp #$FF
    beq avtl_decay      ; rest: no pitch change, decay continues as-is

    ; real note: write frequency, reset the decay peak - no gate touch.
    tay
    lda (attract_freq_lo_ptr),y
    sta SID_BASE+0
    lda (attract_freq_hi_ptr),y
    sta SID_BASE+1
    lda #ATTRACT_LEAD_PEAK
    sta attract_lead_decay

avtl_decay:
    lda attract_lead_decay
    sec
    sbc #ATTRACT_LEAD_DECAY_RATE
    bcs avtl_decay_ok
    lda #$00
avtl_decay_ok:
    sta attract_lead_decay
    sta SID_BASE+22        ; filter cutoff hi = decay value, directly
    rts

avtl_loop_reset:
    jsr attract_do_loop_reset
    jmp avtl_fetch

; attract_voice_tick_simple: X = channel (always 2 now - channel 0 has
; its own attract_voice_tick_lead, see above). Ticks this channel's
; duration countdown; on expiry, fetches the next (value,duration) pair
; (looping back via the stream's own $FE/loop-index trailer when it
; runs out), and either rewrites frequency (real note) or gates off
; (rest). Simplified legato: gate only toggles on rest<->note
; transitions, held through fast pitch-only changes within a run - see
; the file header's architecture note for why (channel 0 keeps the
; verified retrigger-free shape via the filter instead; this channel
; and channel 1 trade accuracy for not clicking against each other).
; CHANGED (twice, from history kept for the record): first added a
; separate "silence a tick early" gap mechanism (attract_gate_off_at)
; to fix notes "running into each other" under the old sustained-ADSR
; retrigger approach - removed once reported "poppy". Then replaced the
; retrigger approach itself with this legato one (see architecture
; note) rather than continuing to tune retrigger timing.
attract_voice_tick_simple:
    dec attract_countdown,x
    bne avt_rts

avts_fetch:
    stx avt_voice
    jsr attract_fetch_byte
    cmp #$FE
    beq avts_loop_reset
    sta avt_note

    ldx avt_voice
    jsr attract_fetch_byte
    ldx avt_voice
    sta attract_countdown,x

    lda avt_note
    cmp #$FF
    beq avts_rest

    ; real note: look up and write this channel's own voice registers.
    tay
    lda (attract_freq_lo_ptr),y
    sta avt_lo
    lda (attract_freq_hi_ptr),y
    sta avt_hi
    ldy voice_reg_base,x
    lda avt_lo
    sta SID_BASE+0,y
    lda avt_hi
    sta SID_BASE+1,y

    ; Only gate on when moving from a rest into a run of notes - holds
    ; through subsequent pitch-only changes within the run. No
    ; retrigger clicks, but needs attract_adsr_sr's invented sustain to
    ; have anything to hold onto - see the file header's architecture
    ; note.
    lda attract_gate_on,x
    bne avts_already_on
    lda #$41
    jsr voice_store_control
    lda #$01
    sta attract_gate_on,x
avts_already_on:
    rts

avts_rest:
    lda attract_gate_on,x
    beq avt_rts         ; already resting, nothing to do
    jsr voice_gate_off
    lda #$00
    sta attract_gate_on,x
avt_rts:
    rts

avts_loop_reset:
    jsr attract_do_loop_reset
    jmp avts_fetch

; attract_tick_b_and_drum: ticks channels 1 (tone B) and 3 (drum),
; which share SID voice 1 (voice_reg_base index 1 - physical registers
; at SID_BASE+4+SID_VOICE_STRIDE etc). Channel 3 always takes priority
; when it fires a new hit; channel 1 gets the voice back
; DRUM_STEAL_TICKS after each hit starts, resuming wherever its own
; stream has gotten to (it ticks its own countdown/fetch every call,
; regardless of ownership - only the actual SID write is suppressed
; while the drum owns the voice).
attract_tick_b_and_drum:
.if !DRUM_ONLY_TEST
    ; --- channel 1 (tone B): always tick; only write if we own voice 1 ---
    ldx #$01
    dec attract_countdown,x
    bne atb_b_done

    stx avt_voice
    jsr attract_fetch_byte
    cmp #$FE
    beq atb_b_loop_reset
    sta avt_note
    ldx avt_voice
    jsr attract_fetch_byte
    ldx avt_voice
    sta attract_countdown,x

    lda avt_note
    cmp #$FF
    beq atb_b_rest

    tay
    lda (attract_freq_lo_ptr),y
    sta attract_b_freq_lo
    lda (attract_freq_hi_ptr),y
    sta attract_b_freq_hi

    lda attract_v2_owner
    bne atb_b_done      ; drum has the voice right now - stay remembered only

    lda attract_b_freq_lo
    sta SID_BASE+0+SID_VOICE_STRIDE
    lda attract_b_freq_hi
    sta SID_BASE+1+SID_VOICE_STRIDE

    ; Only gate on when moving from a rest into a run - same simplified
    ; legato approach as attract_voice_tick_simple, see the file
    ; header's architecture note.
    lda attract_gate_on+1
    bne atb_b_done
    lda #$41
    ldx #$01
    jsr voice_store_control
    lda #$01
    sta attract_gate_on+1
    jmp atb_b_done

atb_b_rest:
    lda #$00
    sta attract_gate_on+1
    lda attract_v2_owner
    bne atb_b_done      ; drum has the voice - nothing to actually silence
    ldx #$01
    jsr voice_gate_off
    jmp atb_b_done

atb_b_loop_reset:
    jsr attract_do_loop_reset
    ldx #$01
    lda #$01
    sta attract_countdown,x    ; so the very next tick's dec hits 0 and
                                ; fetches the real first value there
atb_b_done:
.endif

    ; --- channel 3 (drum): check for steal-expiry first, then for a new hit ---
    lda attract_v2_owner
    beq atb_d_check_new_hit

    dec attract_v2_steal_left
    bne atb_d_check_new_hit

    ; steal expired - hand voice 1 back to channel 1 (tone B). Voice 1
    ; is never part of the filter any more (dedicated to voice 0's
    ; continuous envelope - see the file header), so no toggling needed
    ; here.
    lda #$00
    sta attract_v2_owner
    lda #$00            ; pulse waveform, gate off (cycle before re-gating)
    ldx #$01
    jsr voice_store_control
    lda #attract_adsr_ad
    sta SID_BASE+5+SID_VOICE_STRIDE
    lda #attract_adsr_sr
    sta SID_BASE+6+SID_VOICE_STRIDE
    lda attract_b_freq_lo
    sta SID_BASE+0+SID_VOICE_STRIDE
    lda attract_b_freq_hi
    sta SID_BASE+1+SID_VOICE_STRIDE
    lda attract_gate_on+1
    beq atb_d_check_new_hit
    lda #$41
    ldx #$01
    jsr voice_store_control

atb_d_check_new_hit:
    ldx #$03
    dec attract_countdown,x
    beq atb_d_fetch_new_hit
    rts                  ; inline, not "bne atb_rts" - that branch is
                          ; now out of 6502's +-127 range
atb_d_fetch_new_hit:

    stx avt_voice
    jsr attract_fetch_byte
    cmp #$FE
    beq atb_d_loop_reset
    sta avt_note
    ldx avt_voice
    jsr attract_fetch_byte
    ldx avt_voice
    sta attract_countdown,x

    lda avt_note
    cmp #$FF
    beq atb_rts         ; defensive - real noise data never actually rests

    ; new drum hit: claim voice 1, pick kick/hihat frequency+ADSR by
    ; value. CHANGED: still reported "not nearly loud enough" after the
    ; sustain/filter fixes, and "not quite" a real alternating hihat/
    ; kick feel - gave the 2 hits distinctly different envelope shapes
    ; now (punchy+sustained vs. short+crisp) instead of sharing one
    ; ADSR, and raised DRUM_STEAL_TICKS for more presence overall.
    ; which raw value is "kick" vs "hihat" is still a guess - if it's
    ; backwards (the thump is where the tick should be or vice versa),
    ; that's a 1-line swap in gen_attract_data.py's noise_value(), not
    ; a rework - say so and I'll flip it.
    lda #$01
    sta attract_v2_owner
    ; CHANGED: DRUM_STEAL_TICKS capped every hit uniformly, which made
    ; the drum "too quiet during the melody" (channel 1/B reclaims the
    ; voice fast even on hits that could've safely run longer) AND,
    ; during the intro before channel 1 ever has anything to say,
    ; capped hits for no reason (nothing was waiting for the voice back
    ; - also reported "overly loud...a lot of clicking" there, likely
    ; just unmasked retrigger clicks with nothing else in the mix, not
    ; fixable by a shorter cap). Only cap the hit when channel 1
    ; actually wants the voice (its own gate_on flag is set); otherwise
    ; let the hit run its real full duration - there's no one to give
    ; the voice back to anyway.
    lda attract_gate_on+1
    beq atb_d_full       ; channel 1 idle - no cap needed
    lda attract_countdown+3
    cmp #DRUM_STEAL_TICKS
    bcc atb_d_short
    lda #DRUM_STEAL_TICKS
    sta attract_v2_steal_left
    jmp atb_d_freq
atb_d_short:
    sta attract_v2_steal_left
    jmp atb_d_freq
atb_d_full:
    lda attract_countdown+3
    sta attract_v2_steal_left
atb_d_freq:
    lda #$00            ; gate off first - forces a fresh attack even if
    ldx #$01            ; voice 1 was already gated on a moment ago
    jsr voice_store_control

    lda avt_note
    bne atb_d_hihat
    lda #attract_kick_adsr_ad
    sta SID_BASE+5+SID_VOICE_STRIDE
    lda #attract_kick_adsr_sr
    sta SID_BASE+6+SID_VOICE_STRIDE
    lda #attract_kick_freq_lo
    sta SID_BASE+0+SID_VOICE_STRIDE
    lda #attract_kick_freq_hi
    sta SID_BASE+1+SID_VOICE_STRIDE
    jmp atb_d_fire
atb_d_hihat:
    lda #attract_hihat_adsr_ad
    sta SID_BASE+5+SID_VOICE_STRIDE
    lda #attract_hihat_adsr_sr
    sta SID_BASE+6+SID_VOICE_STRIDE
    lda #attract_snare_freq_lo
    sta SID_BASE+0+SID_VOICE_STRIDE
    lda #attract_snare_freq_hi
    sta SID_BASE+1+SID_VOICE_STRIDE
atb_d_fire:
    lda #$81            ; noise waveform + gate on
    ldx #$01
    jsr voice_store_control
    rts

atb_d_loop_reset:
    jsr attract_do_loop_reset
    ldx #$03
    lda #$01
    sta attract_countdown,x    ; so the very next tick's dec hits 0 and
                                ; fetches the real first value there
atb_rts:
    rts

; Reached avt_voice's channel's stream terminator ($FE). The next 2
; bytes are the loop entry-index (little-endian); every stream entry is
; exactly 2 bytes (value,duration), so entry-index*2 is the byte offset
; from that channel's own stream base to resume at. Repositions the
; pointer only - callers re-fetch afterward themselves (either by
; jumping back to their own fetch code, or - for the shared-voice
; channels, which can't cheaply re-enter mid-routine - by just leaving
; the countdown at 0 so the next tick fetches the first real value
; there, costing one harmless extra idle tick).
attract_do_loop_reset:
    ldx avt_voice
    jsr attract_fetch_byte
    sta avt_loop_lo
    ldx avt_voice
    jsr attract_fetch_byte
    sta avt_loop_hi

    asl avt_loop_lo
    rol avt_loop_hi

    ldx avt_voice
    lda attract_stream_base_lo,x
    clc
    adc avt_loop_lo
    sta avt_lo
    lda attract_stream_base_hi,x
    adc avt_loop_hi
    sta avt_hi

    lda avt_voice
    asl a
    tax
    lda avt_lo
    sta attract_ptrs,x
    lda avt_hi
    sta attract_ptrs+1,x
    rts

; attract_fetch_byte: X = channel (0-3). Returns A = the next byte from
; that channel's stream, advancing its pointer pair. Stashes/restores X
; around the (zp,X) selector math, same reasoning as SIDMUSIC.asm's
; fetch_note (INC/DEC have no ,Y addressing mode at all on 6502).
attract_fetch_byte:
    stx afb_voice
    txa
    asl a
    tax

    lda (attract_ptrs,x)
    inc attract_ptrs,x
    bne afb_done
    inc attract_ptrs+1,x
afb_done:
    ldx afb_voice
    rts

attract_stream_base_lo:
.byte <attract_stream_0, <attract_stream_1, <attract_stream_2, <attract_stream_3
attract_stream_base_hi:
.byte >attract_stream_0, >attract_stream_1, >attract_stream_2, >attract_stream_3

; This file is deliberately self-contained (no dependency on
; SIDMUSIC.asm) even though the two share some logic, because they're
; never meant to run together - see the file header. Small enough not
; to be worth factoring out.

voice_reg_base:
.byte 0, SID_VOICE_STRIDE, SID_VOICE_STRIDE*2

; voice_store_control: X = voice, A = value for that voice's control
; register ($D404/$D40B/$D412).
voice_store_control:
    ldy voice_reg_base,x
    sta SID_BASE+4,y
    rts

; voice_gate_off: X = voice. Clears the gate bit only (keeps the
; waveform bits), triggering the SID envelope's release phase.
voice_gate_off:
    lda #$40
    jmp voice_store_control

; detect_video_standard: syncs to raster line 0, then watches for line
; >=280 (PAL-only, 312 lines/frame) vs. wrapping back to line 0 without
; reaching it (NTSC, 263 lines/frame). Returns A = 1 (PAL) or 0 (NTSC).
; Preserves the caller's flags via PHP/PLP around its own SEI - but see
; attract_music_init's comment: PLP clobbers Z right after, so callers
; re-test the saved copy of A, not A itself, after calling this.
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

.include "ATTRACTPITCH.asm"
.include "ATTRACTDATA.asm"
