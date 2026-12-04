;
; Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
; (c) Kevin Edwards 1986-2018
; Twitter @KevEdwardsRetro
;
; C64 port - zero-page scratch/working storage. Mechanical translation of
; the BBC source's own ZPWORK.6502 (same variables, same order) - just
; .zeropage + .res/.byte/.word instead of beebasm's ORG 0 + EQUB/EQUW/SKIP.

.zeropage

temp:
.dword 0            ; Double
temp1:
.word 0
temp2:
.word 0
temp3:
.word 0
temp4:
.word 0
temp5:
.dword 0            ; Double

grad:
.byte 0
curve_start:
.byte 0

midx:
.byte 0

tdata:
.word 0
tdataoff:
.byte 0

sprheight:
.byte 0

seed:
.word 0
.byte 0
curr_id:
.byte 0
grahold:
.word 0
.byte 0

vec:
.word 0

vec2:
.word 0
vec3:
.word 0

holdxoff:
.byte 0
holdcounter:
.byte 0

; xycalc's private scratch (C64SCREEN.asm) - it must not touch temp1/
; temp2, which callers load before calling it.
xyc_a:
.word 0
xyc_b:
.word 0

; Symbol values for other bikes - 17 * maxbikes(5) = 85 bytes, which
; doesn't fit in what's left of the ZEROPAGE segment's region (ZP, 94
; bytes, already holding the scalars above) alongside cc65's own
; reserved zp usage - spills into the cfg's separate ZP2 region instead
; (86 bytes), still genuine zero-page addressing, just a second bank of
; it.
.segment "ZP2": zeropage

obike_st:
.res maxbikes
obike_speed:
.res maxbikes
obike_accel:
.res maxbikes

obike_side:
.res maxbikes
obike_leandel:
.res maxbikes
obike_xoff:
.res maxbikes
obike_y:
.res maxbikes
obike_leanpos:
.res maxbikes
obike_lasttyre:
.res maxbikes

obike_scrlo:
.res maxbikes
obike_scrhi:
.res maxbikes
obike_gralo:
.res maxbikes
obike_grahi:
.res maxbikes
obike_graoff:
.res maxbikes
obike_sprheight:
.res maxbikes
obike_wid:
.res maxbikes

obike_counter:
.res maxbikes

; back in the main ZEROPAGE region - ZP2 only has room for 16 of these
; 17 maxbikes(5)-byte arrays (86 bytes available minus a few cc65
; reserves it for its own use), ZEROPAGE has plenty of slack (38/94
; used above).
.zeropage

obike_gradconst:
.res maxbikes
