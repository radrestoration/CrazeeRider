;
; Listening test for the Enhanced disc's attract tune. The original BBC
; engine and tune data (disc file MCRsr6, sideways RAM bank 6) run
; unchanged: it is copied to $8000, the address it was assembled for, and
; called once per 50 Hz tick as the BBC calls it. Only its routine that
; writes a byte to the SN76489 sound chip is replaced, by a SID version
; (src-c64/ATTRACTSN.asm). The test's keys are in src-c64/ATTRACTTEST.asm.
;

.include "src-c64/c64.inc"

.segment "STARTUP"
.segment "INIT"
.segment "ONCE"

.segment "CODE"
    jsr attract_native_init
forever:
    jmp forever

.include "src-c64/ATTRACTTEST.asm"
