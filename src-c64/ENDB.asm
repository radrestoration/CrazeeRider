;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"ENDB"
;\ B%=P%
;\ [OPT pass

tab_bike4t0_lo:
.byte <(<(bike4t0+spsiz2*2))
.byte <(<(bike4t0+spsiz2*2))
.byte <(<(bike4t0+spsiz2*0))
.byte <(<(bike4t0+spsiz2*1))
.byte <(<(bike4t0+spsiz2*1))
.byte <(<(bike4t0+spsiz2*5))
.byte <(<(bike4t0+spsiz2*5))
.byte <(<(bike4t0+spsiz2*3))
.byte <(<(bike4t0+spsiz2*4))
.byte <(<(bike4t0+spsiz2*4))

tab_bike4t0_hi:
.byte <(>(bike4t0+spsiz2*2))
.byte <(>(bike4t0+spsiz2*2))
.byte <(>(bike4t0+spsiz2*0))
.byte <(>(bike4t0+spsiz2*1))
.byte <(>(bike4t0+spsiz2*1))
.byte <(>(bike4t0+spsiz2*5))
.byte <(>(bike4t0+spsiz2*5))
.byte <(>(bike4t0+spsiz2*3))
.byte <(>(bike4t0+spsiz2*4))
.byte <(>(bike4t0+spsiz2*4))

tab_bike4t1_lo:
.byte <(<(bike4t1+spsiz2*2))
.byte <(<(bike4t1+spsiz2*2))
.byte <(<(bike4t1+spsiz2*0))
.byte <(<(bike4t1+spsiz2*1))
.byte <(<(bike4t1+spsiz2*1))
.byte <(<(bike4t1+spsiz2*5))
.byte <(<(bike4t1+spsiz2*5))
.byte <(<(bike4t1+spsiz2*3))
.byte <(<(bike4t1+spsiz2*4))
.byte <(<(bike4t1+spsiz2*4))


tab_bike4t1_hi:
.byte <(>(bike4t1+spsiz2*2))
.byte <(>(bike4t1+spsiz2*2))
.byte <(>(bike4t1+spsiz2*0))
.byte <(>(bike4t1+spsiz2*1))
.byte <(>(bike4t1+spsiz2*1))
.byte <(>(bike4t1+spsiz2*5))
.byte <(>(bike4t1+spsiz2*5))
.byte <(>(bike4t1+spsiz2*3))
.byte <(>(bike4t1+spsiz2*4))
.byte <(>(bike4t1+spsiz2*4))

tab_bike5t0_lo:
.byte <(<(bike5t0+spsiz3*0))
.byte <(<(bike5t0+spsiz3*0))
.byte <(<(bike5t0+spsiz3*0))
.byte <(<(bike5t0+spsiz3*0))
.byte <(<(bike5t0+spsiz3*0))
.byte <(<(bike5t0+spsiz3*1))
.byte <(<(bike5t0+spsiz3*1))
.byte <(<(bike5t0+spsiz3*1))
.byte <(<(bike5t0+spsiz3*1))
.byte <(<(bike5t0+spsiz3*1))

tab_bike5t0_hi:
.byte <(>(bike5t0+spsiz3*0))
.byte <(>(bike5t0+spsiz3*0))
.byte <(>(bike5t0+spsiz3*0))
.byte <(>(bike5t0+spsiz3*0))
.byte <(>(bike5t0+spsiz3*0))
.byte <(>(bike5t0+spsiz3*1))
.byte <(>(bike5t0+spsiz3*1))
.byte <(>(bike5t0+spsiz3*1))
.byte <(>(bike5t0+spsiz3*1))
.byte <(>(bike5t0+spsiz3*1))

tab_bike5t1_lo:
.byte <(<(bike5t1+spsiz3*0))
.byte <(<(bike5t1+spsiz3*0))
.byte <(<(bike5t1+spsiz3*0))
.byte <(<(bike5t1+spsiz3*0))
.byte <(<(bike5t1+spsiz3*0))
.byte <(<(bike5t1+spsiz3*1))
.byte <(<(bike5t1+spsiz3*1))
.byte <(<(bike5t1+spsiz3*1))
.byte <(<(bike5t1+spsiz3*1))
.byte <(<(bike5t1+spsiz3*1))

tab_bike5t1_hi:
.byte <(>(bike5t1+spsiz3*0))
.byte <(>(bike5t1+spsiz3*0))
.byte <(>(bike5t1+spsiz3*0))
.byte <(>(bike5t1+spsiz3*0))
.byte <(>(bike5t1+spsiz3*0))
.byte <(>(bike5t1+spsiz3*1))
.byte <(>(bike5t1+spsiz3*1))
.byte <(>(bike5t1+spsiz3*1))
.byte <(>(bike5t1+spsiz3*1))
.byte <(>(bike5t1+spsiz3*1))


;\ ]
;\ PRINT"End graf.B from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
