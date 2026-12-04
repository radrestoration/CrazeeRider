;
; Crazee Rider C64 port - tune player, plus the video standard detection
; and pitch tables that SOUND.asm also uses.
;
; This is src/MUSIC1.6502's own player (StartTune/Refresh/MusicTest/Stop/
; tune), reading the unchanged tables in MUSIC1.asm. As on the BBC, it
; runs once per 50 Hz frame and issues SOUND commands, so the notes get
; the real envelopes, durations (1/20 s) and the sound on/off flag.
; SOUND.asm plays them. On NTSC it runs on 5 frames in 6, to keep the
; BBC tempo.
;

.include "c64.inc"

SID_VOICE_STRIDE = 7

.zeropage

mus_ptr:                    ; the tune's first note stream
.res 2

; PAL or NTSC pitch table, selected by sid_music_init
freq_table_lo_ptr:
.res 2
freq_table_hi_ptr:
.res 2

.segment "DATA"

video_is_pal:   .byte 0     ; 1 = PAL
mus_playing:    .byte 0     ; nothing plays until a tune is started
mus_time:       .byte 0     ; 50 Hz ticks owed on NTSC

; the BBC's CNT, IX, SPD and DUR
mus_cnt:        .res 3
mus_ix:         .res 3
mus_spd:        .res 4
mus_dur:        .res 3

; SOUND parameter block: channel, amplitude (envelope), pitch, duration
mus_snd:        .word 0, 0, 0, 0

.segment "RODATA"

.include "PITCHLUT.asm"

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

    ; 50% pulse width on all 3 voices (SOUND.asm narrows it for periodic
    ; noise, and sound_reset restores it).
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
; Tunes. Y = byte offset into MUSIC1.asm's LT table (0, 7 or 14).
; ---------------------------------------------------------------------

; tune: play a tune, returning when its last notes have been started (they
; finish by themselves) or when space is pressed.
tune:
    jsr start_tune
tune_wait:
    jsr spcts0
    beq stop_tune
    lda mus_playing
    bne tune_wait
    rts

stop_tune:
    lda #0
    sta mus_playing
    jmp sound_reset

start_tune:
    lda #0
    sta mus_playing             ; keep the IRQ out while setting up
    jsr sound_reset             ; preserves Y

    lda LT+0,y
    sta mus_ptr
    lda LT+1,y
    sta mus_ptr+1
    lda #0
    sta mus_ix+0
    lda LT+2,y
    sta mus_ix+1
    lda LT+3,y
    sta mus_ix+2
    lda LT+5,y
    sta mus_snd+2               ; one envelope for all three channels

    ldx LT+6,y
    lda DURATAB,x
    sta mus_dur+2
    lda DURATAB-1,x
    sta mus_dur+1
    lda DURATAB-2,x
    sta mus_dur+0

    ldx LT+4,y
    ldy #3
st_speed:
    lda SPT,x
    sta mus_spd,y
    dex
    dey
    bpl st_speed

    lda #1
    sta mus_cnt+0
    sta mus_cnt+1
    sta mus_cnt+2
    sta mus_playing
    rts

; irq_music_tick: music-only IRQ, used until C64SCREEN.asm's irq_sky_split
; takes over the vector. Returns through the KERNAL's register-restore and
; RTI ($EA81), not $EA31, whose keyboard and clock code writes zero page
; that the game uses.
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

; music_tick: once per video frame. Clobbers A/X/Y.
music_tick:
    lda mus_playing
    beq mt_done
    lda video_is_pal
    bne mus_refresh
    lda mus_time
    clc
    adc #50
    cmp #60
    bcc mt_wait
    sbc #60
    sta mus_time
    jmp mus_refresh
mt_wait:
    sta mus_time
mt_done:
    rts

; mus_refresh: the BBC's Refresh followed by MusicTest.
mus_refresh:
    ldx #2
mr_channel:
    dec mus_cnt,x
    bne mr_next
    ldy mus_ix,x
    lda (mus_ptr),y
    beq mr_next                 ; end of this channel
    inc mus_ix,x
    pha
    and #Rest
    cmp #Rest
    beq mr_rest
    asl a
    asl a                       ; SOUND pitch is in quarter semitones
    sta mus_snd+4
    txa
    clc
    adc #$11                    ; channels 1-3, flush
    sta mus_snd+0
    lda mus_dur,x
    sta mus_snd+6
    txa
    pha
    ldx #<mus_snd
    ldy #>mus_snd
    jsr sound                   ; MODULE.asm: does nothing if sound is off
    pla
    tax
mr_rest:
    pla                         ; top two bits: which speed
    rol a
    rol a
    rol a
    and #3
    tay
    lda mus_spd,y
    sta mus_cnt,x
mr_next:
    dex
    bpl mr_channel

    ; the tune is over when every channel's next byte is the terminator
    lda #0
    ldx #2
mr_test:
    ldy mus_ix,x
    ora (mus_ptr),y
    dex
    bpl mr_test
    sta mus_playing
    rts
