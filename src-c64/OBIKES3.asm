;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE":2.OBIKES3"
;\ B%=P%
;\ [OPT pass

calc_gra_obikes:
JSR calc_bikesize
LDA obike_lasttyre,X
BNE calgraobik0
LDA ogra_baselo,Y
STA temp1
LDA ogra_basehi,Y
JMP calgraobik1

calgraobik0:
LDA ogra1_baselo,Y
STA temp1
LDA ogra1_basehi,Y

calgraobik1:
STA temp1+1
LDA obike_y,X
JSR calcrealx
AND #2
BEQ calgraobik2  ; Y=0 here
LDY #5  ; offset for shifted graphics
calgraobik2:
TYA
CLC
ADC obike_leanpos,X
TAY

LDA (temp1),Y
TAX
TYA
CLC
ADC #10
TAY  ; adjust for hi bytes
LDA (temp1),Y
TAY
TXA
LDX curr_id
RTS

ogra_baselo:
.byte <(<tab_bike2t0_lo)
.byte <(<tab_bike3t0_lo)
.byte <(<tab_bike4t0_lo)
.byte <(<tab_bike5t0_lo)
ogra_basehi:
.byte <(>tab_bike2t0_lo)
.byte <(>tab_bike3t0_lo)
.byte <(>tab_bike4t0_lo)
.byte <(>tab_bike5t0_lo)

ogra1_baselo:
.byte <(<tab_bike2t1_lo)
.byte <(<tab_bike3t1_lo)
.byte <(<tab_bike4t1_lo)
.byte <(<tab_bike5t1_lo)
ogra1_basehi:
.byte <(>tab_bike2t1_lo)
.byte <(>tab_bike3t1_lo)
.byte <(>tab_bike4t1_lo)
.byte <(>tab_bike5t1_lo)

calc_bikesize:
LDA obike_y,X
calc_bike_b:
LDY #3
calobsize:
CMP sizes_tab,Y
BCC calobsize0
DEY
BNE calobsize
calobsize0:
TYA
RTS

; Distance-tier thresholds compared directly against obike_y (same
; absolute Y-scale as ymin/ymax, CONST.asm) to pick a bike sprite size
; (0=biggest/closest down to 3=smallest/furthest - see calc_bikesize).
; Original values (66/48/32) were positioned within the BBC-layout
; obike_y span [23,162] - rescaled here to their equivalent position
; within the new [ymin,ymax]=[18,127] span (255 is an always-true
; sentinel, not a real threshold, left alone): 66->52, 48->38, 32->25.
sizes_tab:
.byte <(255)
.byte <(52)
.byte <(38)
.byte <(25)  ; was 66 48 32 (BBC layout), was 255 64 50 32 before that

initobike:
INC numobikes
LDY #$FF
STY obike_st,X
INY
STY obike_counter,X
STY obike_accel,X
STY obike_lasttyre,X
LDY #2
STY obike_leandel,X
LDA road_direct
BMI inobike
BNE inobike0
LDY #0
BEQ inobike
inobike0:
LDY #4
inobike:
STY obike_leanpos,X
RTS

put_sprite:
LDY temp4
LDX temp5
STA putgra0+2
STA putgra1+2
STA putgra2+2
STA putgra3+2
STA putgra4+2
STY putgra0+1
STY putgra1+1
STY putgra2+1
STY putgra3+1
STY putgra4+1

LDA putroutlo,X
STA temp5
LDA putrouthi,X
STA temp5+1
LDA putbranchtab,X
STA put_branch+1
LDX temp5+2
JMP (temp5)

putbranchtab:
.byte <(put_wid1-put_branch-2)
.byte <(put_wid2-put_branch-2)
.byte <(put_wid3-put_branch-2)
.byte <(put_wid4-put_branch-2)
.byte <(put_wid5-put_branch-2)

putroutlo:
.byte <(<put_wid1)
.byte <(<put_wid2)
.byte <(<put_wid3)
.byte <(<put_wid4)
.byte <(<put_wid5)
putrouthi:
.byte <(>put_wid1)
.byte <(>put_wid2)
.byte <(>put_wid3)
.byte <(>put_wid4)
.byte <(>put_wid5)

put_wid5:
LDY #$20
putgra0:
LDA $FFFF,X
EOR (temp2),Y
STA (temp2),Y
INX
put_wid4:
LDY #$18
putgra1:
LDA $FFFF,X
EOR (temp2),Y
STA (temp2),Y
INX
put_wid3:
LDY #$10
putgra2:
LDA $FFFF,X
EOR (temp2),Y
STA (temp2),Y
INX
put_wid2:
LDY #8
putgra3:
LDA $FFFF,X
EOR (temp2),Y
STA (temp2),Y
INX
put_wid1:
LDY #0
putgra4:
LDA $FFFF,X
EOR (temp2),Y
STA (temp2),Y
INX

LDA temp2
AND #7
BEQ put0
DEC temp2
put1:
DEC sprheight
put_branch:
BNE put_wid5  ; Self modified
RTS

put0:
LDA temp2
SEC
SBC #$39
STA temp2
LDA temp2+1
SBC #1
STA temp2+1
JMP put1

initgrad:
STA obike_speed,X
JSR rand
AND #$7F
CLC
ADC #xmin
initgrad3:
STY obike_y,X
CMP #xmax+1
BCC intg
LDA #xmiddle
intg:
LDY #ymax-ymin

initgrad2:
STA obike_xoff,X
SEC
SBC #4  ;       Fudge required to give real X
CMP #xmiddle
ROR obike_side,X
SEC
SBC #xmiddle
BCS intg0
EOR #$FF
ADC #1
intg0:
JSR cbikegrad
STA obike_gradconst,X
RTS

startbikes:
LDX #obatstart-1
STX curr_id
sarbi:
LDX curr_id
JSR initobike
LDA stytab,X
STA obike_y,X
SEC
SBC #ymin
TAY
LDA stxofftab,X
JSR initgrad2
LDA #4
STA obike_speed,X
STA obike_accel,X
JSR obikenewinfo
JSR calsinfo0
DEC curr_id
BPL sarbi
RTS

; Spawn Y positions for the race-start other-bikes (startbikes, above -
; "LDA stytab,X; STA obike_y,X" stores these directly into obike_y) -
; same obike_y-absolute-scale fix as sizes_tab: proportional position
; within the original [23,162] span mapped onto the new [18,127] one.
; 126->99, 135->106.
stytab:
.byte <(99)
.byte <(99)
.byte <(106)
.byte <(106)
stxofftab:
.byte <(42)
.byte <(110)
.byte <(58)
.byte <(94)

goodx:
JSR rand
AND #31
STA temp1
LDY myx
CPY #95
BCC gdx
ADC #xmin-1
RTS
gdx:
CPY #63
BCC gdx0
LSR temp1
BCS gdx1
LDA temp1
ADC #xmin
RTS
gdx0:
SEC
gdx1:
LDA #xmax
SBC temp1
RTS

;\ ]
;\ PRINT"Oth.bikes3 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
