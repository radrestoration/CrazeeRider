;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE":2.MINI"
;\ B%=P%
;\ [OPT pass

; On entry X=15 degree multiple value (0 to 23)

minit:
LDA #$80
STA mingradder
LDX degree
LDA congrad,X
STA mingcon  ; gradient constant value for given angle
LDY #1
TXA
BNE minit3
DEY
BEQ minit0  ; always
minit3:
CPX #12
BCC minit0
BNE minit4
DEY
BEQ minit0  ; always
minit4:
LDY #$FF
minit0:
STY bkrelx  ; relative X change

LDY #$FF
CPX #6
BCC minit2
BNE minit5
INY
BEQ minit2
minit5:
CPX #18
BCC minit1
BNE minit2
INY
BEQ minit2  ; always
minit1:
LDY #1
minit2:
STY bkrely  ; relative Y change
RTS

minadd:
LDA mingradder
CLC
ADC mingcon
STA mingradder  ; Add grad const to grad adder
BCC miad0
miad1:
LDA curx,Y
CLC
ADC bkrelx,Y
STA curx,Y
miad:
CLC
miad0:
LDA curx,X
ADC bkrelx,X
STA curx,X
RTS

minsub:
LDA mingradder
SEC
SBC mingcon
STA mingradder  ; Subtract grad const from grad adder
BCS miad
BCC miad1

.segment "DATA"
plot_x:  .byte 0
plot_y:  .byte 0
map_mul: .byte 0
map_val: .byte 0
.segment "CODE"

dmap:
JSR strxy
LDA #0
STA track_fin
dmap0:
JSR decode
BIT track_fin
BMI dmapex
JSR minit  ; calculate new grad const,relx and rely
LDA #0
STA curve_stage
dmap1:
LDA #$11  ; opcode for ORA (ind),Y
LDX #0
JSR promin  ; X=offset ORA value for white block
BIT curve_stage
BPL dmap1
JMP dmap0

dmapex:
LDA #0
STA track_fin
RTS

stepblk:
LDY degree
LDX #1  ; assume line follows Y axis
CPY #21
BCS miaxis  ; 15 degree is 21 to 23
CPY #3
BCC miaxis  ; 15 degree is 0 to 2
CPY #15
BCS miaxi0
CPY #9
BCS miaxis
miaxi0:
DEX  ; line follows X axis so X=0
miaxis:
TXA
EOR #1
TAY
LDA degree
CMP #21
BCS usadr
CMP #9
BCC usadr
JMP minsub
usadr:
JMP minadd

; Was "STX temp2" - xycalc (C64SCREEN.asm) uses temp2/temp2+1 as its own
; scratch while computing the address, so stashing the shift value there
; before calling it just gets clobbered (same bug class fixed in
; BIKES.asm's mvemybik and ROUT1.asm's pdigit). "temp" is a distinct zp
; byte xycalc never touches, so it survives the call.
pltmin:
STA indself
STX temp
JSR map_point  ; C64: shrunk to fit our shorter sky
LDX plot_x
LDY plot_y
JSR xycalc
STA temp1+1
STX temp1
LDA plot_x
AND #3
ORA temp
TAX
LDA blkshf,X
STA temp2
LDX #3
LDY #0
pltm0:
LDA temp2
indself:
ORA (temp1),Y
STA (temp1),Y
LDA temp1
AND #7
BNE pltm1
LDA temp1
SEC
SBC #$39
STA temp1
BCS pltm2
DEC temp1+1
pltm2:
DEC temp1+1
BNE pltm3  ; always
pltm1:
DEC temp1
pltm3:
DEX
BNE pltm0
RTS

; C64: the BBC's maps are up to 62 lines tall and there are 40 above our
; mountains. Each point is moved to
;   y = top + (cury - min) * scale,  x = MAP_CX + (curx - MAP_CX) * scale
; with scale in 256ths (0 = full size), per track. map_min is the least
; cury of the track's map; the tables were measured from the track data.
map_point:
JSR getrkoff
LDA map_scale,X
STA map_mul
LDA cury
SEC
SBC map_min,X
JSR map_scaled
CLC
ADC map_top,X
STA plot_y
LDA curx
SEC
SBC #MAP_CX
BCS map_right
EOR #$FF
ADC #1  ; C=0
JSR map_scaled
EOR #$FF
SEC
ADC #MAP_CX
STA plot_x
RTS
map_right:
JSR map_scaled
CLC
ADC #MAP_CX
STA plot_x
RTS

; A = A * map_mul / 256 (A itself if map_mul is 0). Preserves X.
map_scaled:
LDY map_mul
BEQ map_done
STA map_val
LDA #0
LDY #8
map_bit:
LSR map_val
BCC map_noadd
CLC
ADC map_mul
map_noadd:
ROR A
DEY
BNE map_bit
map_done:
RTS

MAP_CX = 86

; Le Mans, Anderstorp, Paul Ricard, Brands Hatch, Misano, Silverstone,
; Nurburgring
map_scale:
.byte 184,230,0,180,180,158,0
map_min:
.byte 4,9,5,0,4,<-3,6
map_top:
.byte 3,3,5,3,3,3,3

; C64 multicolor equivalents of the BBC's interleaved pixel masks
; ($88,$44,$22,$11 = colour 3; $80,$40,$20,$10 = colour 2).
blkshf:
.byte <($C0)
.byte <($30)
.byte <($0C)
.byte <($03)  ; colour 3 blocks
.byte <($80)
.byte <($20)
.byte <($08)
.byte <($02)  ; colour 2 blocks


congrad:
.byte <(0)
.byte <($44)
.byte <($94)
.byte <($FF)
.byte <($94)
.byte <($44)
.byte <(0)
.byte <($44)
.byte <($94)
.byte <($FF)
.byte <($94)
.byte <($44)
.byte <(0)
.byte <($44)
.byte <($94)
.byte <($FF)
.byte <($94)
.byte <($44)
.byte <(0)
.byte <($44)
.byte <($94)
.byte <($FF)
.byte <($94)
.byte <($44)

decode:
LDX secdel
STX sect_length
LDX #$FF
STX new_sect
INX
STX restarted
STX curve_stage
STX curve_start
LDY tdataoff
INC tdataoff
LDA (tdata),Y
BPL deco0

CMP #$FF
BNE deco
STA track_fin
RTS

deco:
STA road_direct  ; neg. value
AND #$7F
STA clen
STA rlclen
STX secparts  ; X=0
STX degrel
INC curve_stage  ; to 1
RTS

deco0:
AND #$1F
STA rlclen
STA clen
INC tdataoff
INY
LDA (tdata),Y
TAX
AND #3
STA curve_dest
STA degrel
TXA
LSR A
LSR A
AND #$1F
STA secparts
LDY #0
TXA
BPL deco1
INY
deco1:
STY road_direct

; 'decode' drops through to 'grdstep'.

grdstep:
LDA degree
LDX road_direct
BMI grdst0  ; If straight
BNE grdst1  ; If right curve

CLC
SBC degrel
BCS grdst2  ; Sub 1 more than curve type 0=1,1=2...
ADC #24
grdst2:
STA degree
JMP minit
grdst0:
RTS

grdst1:
SEC
ADC degrel  ; add 1 more than curve type
CMP #24
BCC grdst2
SBC #24
BCS grdst2  ; always


promin:
TAY
PHA
TXA
PHA
TYA
JSR pltmin
JSR stepblk
PLA
TAX
PLA
JSR pltmin
DEC clen
BPL promex
LDA rlclen
STA clen
DEC secparts
BPL promex2
LDX #$FF
STX curve_stage
INX
STX curve_start
promex:
RTS
promex2:
JMP grdstep

; Set up start line x,y coordinates and road 'degree' direction

strxy:
JSR getrkoff
LDA slinx,X
STA curx
LDA sliny,X
SEC
SBC #9  ; the C64 sky is 48 lines tall, not 80: lift the map 9 lines (10 left a 2-line gap above the mountains)
STA cury
LDA slind,X
STA degree
RTS

;\ ]
;\ PRINT"Mini map   from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
