;;
;; Crazee Rider C64 port - standalone listening test for the enhanced-
;; disk attract-mode tune (ATTRACTMUSIC.asm). Deliberately excludes all
;; the game-logic files Master-c64.mak.asm builds (BIKES/ROUT/TRACK1/
;; etc.) - this is purely so the ~40KB of extracted note data (see
;; ATTRACTMUSIC.asm's header) fits the memory budget; it has nothing to
;; do with the real game and should not be built into it.
;;

.include "src-c64/c64.inc"

.segment "STARTUP"
.segment "INIT"
.segment "ONCE"

.segment "CODE"
    ; This build's CODE+DATA (~41KB, attract-test-c64.cfg's HIMEM=$CF00)
    ; extends past $A000, which by default is BASIC ROM, not RAM - the
    ; program's own bytes ARE there (loading always writes through to
    ; real RAM regardless of banking) but READS of anything in that
    ; range would see BASIC ROM content instead until banked out. This
    ; silently corrupted everything placed there - most of the drum
    ; channel's note data AND, worse, all of ATTRACTMUSIC.asm's runtime
    ; state variables (attract_countdown/gate_on/attract_v2_owner etc,
    ; the DATA segment, which landed at $A89D-$A8A9) - DEC/LDA on those
    ; read back ROM bytes instead of the real counters, so the player's
    ; whole tick/fetch state machine was effectively reading garbage.
    ; That's almost certainly the "a few clicks and pops, then mostly
    ; nothing" - occasional ROM bytes happened to produce a spurious
    ; trigger, but the real logic was never actually seeing its own
    ; writes. Bank out BASIC (keep KERNAL in - attract_irq's exit via
    ; $EA31 needs it - and I/O, for the SID/CIA/VIC registers) so $A000-
    ; $BFFF is real, readable RAM: standard C64 CPU-port value $36
    ; (LORAM=0 BASIC out, HIRAM=1 KERNAL in, CHAREN=1 I/O in).
    lda #$36
    sta $01

    jsr attract_music_init
forever:
    jmp forever

.include "src-c64/ATTRACTMUSIC.asm"
