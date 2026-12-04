;;
;; Crazee Rider C64 port - standalone listening test for the new
;; "idiomatic SID" attract-intro re-arrangement (SIDATTRACT2.asm), a
;; from-scratch 3-voice player (lead/bass/drum) built around the real
;; extracted tune, NOT a translation of ATTRACTMUSIC.asm's faithful-
;; replay engine. Same reasoning as Attract-test-c64.mak.asm for
;; building standalone (keeps game logic out of the way) and for
;; banking BASIC out via $01=$36 (this build's data can land past
;; $A000, which is BASIC ROM by default - see that file's header for
;; the real bug this avoided the first time around).
;;

.include "src-c64/c64.inc"

.segment "STARTUP"
.segment "INIT"
.segment "ONCE"

.segment "CODE"
    lda #$36
    sta $01

    jsr idiom_music_init
forever:
    jmp forever

.include "src-c64/SIDATTRACT2.asm"
