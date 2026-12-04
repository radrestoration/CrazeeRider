;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE":2.END"
;\ B%=P%
;\ [OPT pass

tab_xfudge:
.byte <($F8)
.byte <($F8)
.byte <(0)
.byte <(0)
.byte <(0)
.byte <($F8)
.byte <($F8)
.byte <(0)
.byte <(0)
.byte <(0)

; Graphic pointers for my bike
; tyre position 0

tab_biket0_lo:
.byte <(<(biket0+spsiz*4))
.byte <(<(biket0+spsiz*3))
.byte <(<(biket0+spsiz*0))
.byte <(<(biket0+spsiz*1))
.byte <(<(biket0+spsiz*2))
.byte <(<(biket0+spsiz*9))
.byte <(<(biket0+spsiz*8))
.byte <(<(biket0+spsiz*5))
.byte <(<(biket0+spsiz*6))
.byte <(<(biket0+spsiz*7))
tab_biket0_hi:
.byte <(>(biket0+spsiz*4))
.byte <(>(biket0+spsiz*3))
.byte <(>(biket0+spsiz*0))
.byte <(>(biket0+spsiz*1))
.byte <(>(biket0+spsiz*2))
.byte <(>(biket0+spsiz*9))
.byte <(>(biket0+spsiz*8))
.byte <(>(biket0+spsiz*5))
.byte <(>(biket0+spsiz*6))
.byte <(>(biket0+spsiz*7))

; As above, tyre position 1

tab_biket1_lo:
.byte <(<(biket1+spsiz*4))
.byte <(<(biket1+spsiz*3))
.byte <(<(biket1+spsiz*0))
.byte <(<(biket1+spsiz*1))
.byte <(<(biket1+spsiz*2))
.byte <(<(biket1+spsiz*9))
.byte <(<(biket1+spsiz*8))
.byte <(<(biket1+spsiz*5))
.byte <(<(biket1+spsiz*6))
.byte <(<(biket1+spsiz*7))

tab_biket1_hi:
.byte <(>(biket1+spsiz*4))
.byte <(>(biket1+spsiz*3))
.byte <(>(biket1+spsiz*0))
.byte <(>(biket1+spsiz*1))
.byte <(>(biket1+spsiz*2))
.byte <(>(biket1+spsiz*9))
.byte <(>(biket1+spsiz*8))
.byte <(>(biket1+spsiz*5))
.byte <(>(biket1+spsiz*6))
.byte <(>(biket1+spsiz*7))

; Graphic pointers for closest
; other bike

tab_bike2t0_lo:
.byte <(<(bike2t0+spsiz*4))
.byte <(<(bike2t0+spsiz*3))
.byte <(<(bike2t0+spsiz*0))
.byte <(<(bike2t0+spsiz*1))
.byte <(<(bike2t0+spsiz*2))
.byte <(<(bike2t0+spsiz*9))
.byte <(<(bike2t0+spsiz*8))
.byte <(<(bike2t0+spsiz*5))
.byte <(<(bike2t0+spsiz*6))
.byte <(<(bike2t0+spsiz*7))
tab_bike2t0_hi:
.byte <(>(bike2t0+spsiz*4))
.byte <(>(bike2t0+spsiz*3))
.byte <(>(bike2t0+spsiz*0))
.byte <(>(bike2t0+spsiz*1))
.byte <(>(bike2t0+spsiz*2))
.byte <(>(bike2t0+spsiz*9))
.byte <(>(bike2t0+spsiz*8))
.byte <(>(bike2t0+spsiz*5))
.byte <(>(bike2t0+spsiz*6))
.byte <(>(bike2t0+spsiz*7))

; As above, tyre position 1

tab_bike2t1_lo:
.byte <(<(bike2t1+spsiz*4))
.byte <(<(bike2t1+spsiz*3))
.byte <(<(bike2t1+spsiz*0))
.byte <(<(bike2t1+spsiz*1))
.byte <(<(bike2t1+spsiz*2))
.byte <(<(bike2t1+spsiz*9))
.byte <(<(bike2t1+spsiz*8))
.byte <(<(bike2t1+spsiz*5))
.byte <(<(bike2t1+spsiz*6))
.byte <(<(bike2t1+spsiz*7))

tab_bike2t1_hi:
.byte <(>(bike2t1+spsiz*4))
.byte <(>(bike2t1+spsiz*3))
.byte <(>(bike2t1+spsiz*0))
.byte <(>(bike2t1+spsiz*1))
.byte <(>(bike2t1+spsiz*2))
.byte <(>(bike2t1+spsiz*9))
.byte <(>(bike2t1+spsiz*8))
.byte <(>(bike2t1+spsiz*5))
.byte <(>(bike2t1+spsiz*6))
.byte <(>(bike2t1+spsiz*7))

; 2nd largest other bike

tab_bike3t0_lo:
.byte <(<(bike3t0+spsiz1*2))
.byte <(<(bike3t0+spsiz1*2))
.byte <(<(bike3t0+spsiz1*0))
.byte <(<(bike3t0+spsiz1*1))
.byte <(<(bike3t0+spsiz1*1))
.byte <(<(bike3t0+spsiz1*5))
.byte <(<(bike3t0+spsiz1*5))
.byte <(<(bike3t0+spsiz1*3))
.byte <(<(bike3t0+spsiz1*4))
.byte <(<(bike3t0+spsiz1*4))

tab_bike3t0_hi:
.byte <(>(bike3t0+spsiz1*2))
.byte <(>(bike3t0+spsiz1*2))
.byte <(>(bike3t0+spsiz1*0))
.byte <(>(bike3t0+spsiz1*1))
.byte <(>(bike3t0+spsiz1*1))
.byte <(>(bike3t0+spsiz1*5))
.byte <(>(bike3t0+spsiz1*5))
.byte <(>(bike3t0+spsiz1*3))
.byte <(>(bike3t0+spsiz1*4))
.byte <(>(bike3t0+spsiz1*4))

tab_bike3t1_lo:
.byte <(<(bike3t1+spsiz1*2))
.byte <(<(bike3t1+spsiz1*2))
.byte <(<(bike3t1+spsiz1*0))
.byte <(<(bike3t1+spsiz1*1))
.byte <(<(bike3t1+spsiz1*1))
.byte <(<(bike3t1+spsiz1*5))
.byte <(<(bike3t1+spsiz1*5))
.byte <(<(bike3t1+spsiz1*3))
.byte <(<(bike3t1+spsiz1*4))
.byte <(<(bike3t1+spsiz1*4))

tab_bike3t1_hi:
.byte <(>(bike3t1+spsiz1*2))
.byte <(>(bike3t1+spsiz1*2))
.byte <(>(bike3t1+spsiz1*0))
.byte <(>(bike3t1+spsiz1*1))
.byte <(>(bike3t1+spsiz1*1))
.byte <(>(bike3t1+spsiz1*5))
.byte <(>(bike3t1+spsiz1*5))
.byte <(>(bike3t1+spsiz1*3))
.byte <(>(bike3t1+spsiz1*4))
.byte <(>(bike3t1+spsiz1*4))

;\ ]
;\ PRINT"End graf.  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
