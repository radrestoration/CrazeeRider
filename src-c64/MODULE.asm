;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"MODULE"
;\ B%=P%
;\ [OPT pass

;\ Re-map EQUS strings for this file - reset below!

oldvec:
.word ($FFFF) & $FFFF

JMP myirq  ; Jump to my IRQ handler

; Event 4 (frame sync) routine

framev:
LDA #$A0
STA $FE6E  ; Enable T2 IRQs
LDA #0
STA $FE68
STA palsec  ; A MUST be 0 for palsec!!!!
LDA #$1A
STA $FE69
STY yirqsave
LDY #3
irqsetpal:
LDA newpal,Y
STA $FE21
DEY
BPL irqsetpal
LDY yirqsave
irqex:
PLP
RTS  ; Exit event routine back to MOS

newpal:
.byte <($F4)
.byte <($E4)
.byte <($B4)
.byte <($A4)  ; colour 3 to yellow

newpal2:
.byte <($F0)
.byte <($E0)
.byte <($B0)
.byte <($A0)  ; colour 3 to white
.byte <($72)
.byte <($62)
.byte <($32)
.byte <($22)  ; colour 1 to magenta

yirqsave:
.byte <(0)

palist:
.byte <(<newpal2)
.byte <(<palback)
palish:
.byte <(>newpal2)
.byte <(>palback)

palsec:
.byte <(0)

myirq:
LDA $FE6D
BPL tomos
AND #$20
BEQ tomos
STY yirqsave
LDY palsec
LDA palist,Y
STA myirq0+1
LDA palish,Y
STA myirq0+2
LDY #7
myirq0:
LDA $FFFF,Y
STA $FE21
DEY
BPL myirq0
LDA palsec
BEQ tomo1

LDA #$20
STA $FE6E  ; T2 IRQs off
BNE tomo0  ; always
tomo1:
INC palsec
LDA #$F0
STA $FE68
LDA #2
STA $FE69
tomo0:
LDY yirqsave
tomos:
LDA $FC
JMP (oldvec)

palback:
.byte <($76)
.byte <($66)
.byte <($36)
.byte <($26)  ; colour 1 to red
.byte <($76)
.byte <($66)
.byte <($36)
.byte <($26)  ; colour 1 to red

pstring:
LDA strptab,Y
STA temp1
CLC
ADC #3
STA charloc+1
LDA strptab+1,Y
STA temp1+1
ADC #0
STA charloc+2

LDY #0
LDA (temp1),Y
TAX
AND #$F8
STA temp2
TXA
AND #3
STA temp3+1  ; pix.off.
INY
LDA (temp1),Y
STA temp2+1
; Static string headers hold BBC screen addresses ($5800-$7FFF);
; addresses computed at run time with xycalc (HIGH.asm) are already
; C64 bitmap addresses ($A000+).
CMP #$80
BCS pst_native
LDX temp2
JSR bbc_to_c64
STA temp2+1
STX temp2
pst_native:
LDX pst_rows  ; whole cell rows to raise the text by (0 normally)
BEQ pst_norows
pst_rowup:
LDA temp2
SEC
SBC #<320
STA temp2
LDA temp2+1
SBC #>320
STA temp2+1
DEX
BNE pst_rowup
pst_norows:
; xyc_a = the same position one cell row up, for the lines of a glyph
; that a pst_up shift moves into the row above.
LDA temp2
SEC
SBC #<320
STA xyc_a
LDA temp2+1
SBC #>320
STA xyc_a+1
LDY #2
LDA (temp1),Y
; Colour byte: BBC interleaved-pixel masks $88/$80/$08 (colour 3/2/1)
; become C64 multicolor masks $C0/$80/$40 for the leftmost pixel.
AND #$88
STA temp5
AND #$80
STA temp4+1
LDA temp5
AND #$08
ASL A
ASL A
ASL A
ORA temp4+1
STA temp4+1
STA temp5
LDX temp3+1
BEQ charloc
pst0:
LSR temp5
LSR temp5
DEX
BNE pst0

charloc:
LDA $FFFF
BMI pst_pixright
STA temp4
LDX #>charset
ASL A
ASL A  ; I assume A<64!
ADC temp4
BCC pst1
INX
CLC
pst1:
ADC #<charset
BCC pst2
INX
pst2:
STA charbase+1
STX charbase+2
LDX #0
charbase:
LDA $FFFF,X
STA temp5+1  ; char. def. byte
LDY #7
pst3:
ASL temp5+1  ; test 1 in char.def.
BCC pst4  ; Skip if pixel unset!
STY pst_y
TYA
SEC
SBC pst_up  ; line within this glyph row, moved up pst_up lines
BCS pst_cur
ADC #8  ; (C=0) lands in the cell row above
TAY
LDA temp5  ; colour shift byte
EOR (xyc_a),Y
STA (xyc_a),Y
JMP pst_back
pst_cur:
TAY
LDA temp5
EOR (temp2),Y
STA (temp2),Y
pst_back:
LDY pst_y
pst4:
DEY
BPL pst3
JSR pst_pixright
INX
CPX #5
BNE charbase
JSR pst_pixright
INC charloc+1
BNE charloc
INC charloc+2
JMP charloc

pst_pixright:
LSR temp5
LSR temp5  ; 2 bits per pixel on C64
INC temp3+1
LDA temp3+1
CMP #4
BCC pst_pr0

LDA #0
STA temp3+1
LDA temp4+1
STA temp5
LDA xyc_a
ADC #7  ; c=1 here!
STA xyc_a
BCC pst_pr1
INC xyc_a+1
pst_pr1:
SEC
LDA temp2
ADC #7
STA temp2
BCC pst_pr0
INC temp2+1
pst_pr0:
RTS

; Lines / whole cell rows to raise the next pstring text by (0 normally);
; pst_y is scratch.
pst_up:
.byte 0
pst_rows:
.byte 0
pst_y:
.byte 0

strptab:
.word (gamename) & $FFFF
.word (myname) & $FFFF
.word (superior) & $FFFF
.word (prespc) & $FFFF
.word (timbon) & $FFFF
.word (txbondig) & $FFFF
.word (trkcomp) & $FFFF
.word (younotqual) & $FFFF
.word (txnewh) & $FFFF
.word (todays) & $FFFF
.word (trackvalue) & $FFFF
.word (keylet) & $FFFF
.word (txnam) & $FFFF
.word (pwrd1) & $FFFF  ;      Passwords in 'TRACK1'
.word (pwrd2) & $FFFF
.word (wdone) & $FFFF  ; In 'TRACK1'
.word (txhsline) & $FFFF  ; In 'HIGH'
.word (txent) & $FFFF  ; In 'HIGH'
.word (pwrd3) & $FFFF

gamename:
.word ($6118) & $FFFF
.byte <($88)
.byte $23,$32,$21,$3A,$25,$25,$00,$32,$29,$24,$25,$32
.byte <($FF)

myname:
.word ($6380) & $FFFF
.byte <($80)
.byte $22,$39,$00,$2B,$25,$36,$29,$2E,$00,$25,$24,$37,$21,$32,$24,$33
.byte <($FF)

superior:
.word ($74C8) & $FFFF
.byte <($08)
.byte $08,$23,$09,$00,$33,$35,$30,$25,$32,$29,$2F,$32,$00,$33,$2F,$26,$34,$37,$21,$32,$25,$00,$07,$18,$17
.byte <($FF)

prespc:
.word ($7130) & $FFFF
.byte <($88)
.byte $30,$32,$25,$33,$33,$00,$33,$30,$21,$23,$25,$00,$34,$2F,$00,$30,$2C,$21,$39
.byte <($FF)

timbon:
.word ($64A8) & $FFFF
.byte <($88)
.byte $07,$28,$29,$34,$33,$07,$00,$22,$2F,$2E,$35,$33,$00,$1A
.byte <($FF)

txbondig:
.word ($6558) & $FFFF
.byte <($80)
bonusdig:
.byte $10,$10,$10,$10,$10
.byte <($FF)

trkcomp:
.word ($6108) & $FFFF
.byte <($08)
.byte $34,$32,$21,$23,$2B,$00,$23,$2F,$2D,$30,$2C,$25,$34,$25,$24
.byte <($FF)

younotqual:
.word ($725A) & $FFFF
.byte <($88)
.byte $39,$2F,$35,$00,$28,$21,$36,$25,$00,$2E,$2F,$34,$00,$31,$35,$21,$2C,$29,$26,$29,$25,$24
.byte <($FF)

txnewh:
.word ($60FA) & $FFFF
.byte <($08)
.byte $21,$00,$2E,$25,$37,$00,$28,$29,$27,$28,$00,$33,$23,$2F,$32,$25,$01
.byte <($FF)


todays:
.word ($60F0) & $FFFF
.byte <($08)
.byte $34,$2F,$24,$21,$39,$07,$33,$00,$22,$25,$33,$34,$00,$33,$23,$2F,$32,$25,$33
.byte <($FF)

trackvalue:
.word ($69EA) & $FFFF
.byte <($80)
.byte $34,$32,$21,$23,$2B,$00
txttrknum:
.byte $10,$10,$11
.byte <($FF)

keylet:
.word ($FFFF) & $FFFF
.byte <($80)
keychar:
.byte <(0)  ; self modified
.byte <($FF)

txnam:
.word ($6C40) & $FFFF
.byte <($88)  ; Low byte is self modified
ttnam:
.byte $11,$12,$13,$14,$15,$16,$17,$18,$19,$10,$11,$12,$13,$14
.byte <($FF)

sndskd:
.word ($13) & $FFFF
.word (2) & $FFFF
.word (140) & $FFFF
.word (10) & $FFFF
cbsndlit:
.word ($13) & $FFFF
.word (-15) & $FFFF
.word (0) & $FFFF
.word (0) & $FFFF
cbsndbon:
.word ($13) & $FFFF
.word (-15) & $FFFF
.word (130) & $FFFF
.word (1) & $FFFF

cbsndbrm:
.word ($11) & $FFFF
.word (1) & $FFFF
.word (30) & $FFFF
.word (10) & $FFFF
cbsndbr2:
.word ($10) & $FFFF
.word (4) & $FFFF
.word (7) & $FFFF
.word (10) & $FFFF

sndcrun:
LDX #<cbcru
LDY #>cbcru
JSR sound
LDX #<cbcr2
LDY #>cbcr2
BNE sound
cbcru:
.word ($10) & $FFFF
.word (-15) & $FFFF
.word (7) & $FFFF
.word (10) & $FFFF
cbcr2:
.word ($11) & $FFFF
.word (3) & $FFFF
.word (255) & $FFFF
.word (10) & $FFFF
brm:
JSR rand
BPL brm0
RTS
brm0:
LDA cbsndbrm
EOR #3
STA cbsndbrm
CMP #$11
BNE brm1
LDX #<cbsndbr2
LDY #>cbsndbr2
JSR sound
brm1:
LDX #<cbsndbrm
LDY #>cbsndbrm
BNE sound

sndlit:
STX cbsndlit+4
LDA #6
CPX #60
BEQ snlit0
ASL A
snlit0:
STA cbsndlit+6
LDX #<cbsndlit
LDY #>cbsndlit

sound:
BIT fsound
BPL sndisoff
LDA #7
JMP osword
sndisoff:
RTS

sndbon:
LDX #<cbsndbon
LDY #>cbsndbon
BNE sound  ; always

sndrevs:
LDA myspeed
LDY #4
snrev:
CMP spdtab,Y
BCS snrev0
DEY
BNE snrev
snrev0:
LDA myspeed
SEC
SBC spdtab,Y
ASL A
ADC spdbase,Y
TAX
LDA curvol
SEC
SBC #12  ; was 8
BCS snrev4
LDA #0
snrev4:
STA curvol
CPX curvol
BCC snrev3
STX curvol
snrev3:
LDX curvol
LDA myx
CMP #138
BCS adjpit
CMP #12
TXA
BCS norpit
adjpit:
LDA seed+1
AND #7
CMP #3
TXA
BCS norpit
SBC #3
norpit:
STA cbsnd11+4
LSR A
STA cbsnd12+4
LDA medisabled
BNE sndisoff
LDA argdel
BNE fxdely
LDX #<cbsnd10
LDY #>cbsnd10
JSR sound
LDX #<cbsnd11
LDY #>cbsnd11
JSR sound
LDX #<cbsnd12
LDY #>cbsnd12
BNE sound

cbsnd10:
.word ($10) & $FFFF
.word (-12) & $FFFF
.word (3) & $FFFF
.byte <(4)
cbsnd11:
.word ($11) & $FFFF
.word (0) & $FFFF
.word (0) & $FFFF
.word (4) & $FFFF
cbsnd12:
.word ($12) & $FFFF
.word (-10) & $FFFF
.word (0) & $FFFF
.word (4) & $FFFF

fxdely:
DEC argdel
RTS

spdtab:
.byte <(0)
.byte <(30)
.byte <(60)
.byte <(90)
.byte <(120)
spdbase:
.byte <(30)
.byte <(55)
.byte <(100)
.byte <(130)
.byte <(155)

argh:
.word ($11) & $FFFF
.word (8) & $FFFF
.word (80) & $FFFF
.word (4) & $FFFF
arg2:
.word ($12) & $FFFF
.word (8) & $FFFF
.word (86) & $FFFF
.word (4) & $FFFF  ; Envelope 9 not used for C2 arg!

boucr:
.word ($10) & $FFFF
.word (-15) & $FFFF
.word (7) & $FFFF
.word (5) & $FFFF
bouc2:
.word ($11) & $FFFF
.word (10) & $FFFF
.word (100) & $FFFF
.word (5) & $FFFF

bpass:
.word ($13) & $FFFF
.word (-10) & $FFFF
.word (1) & $FFFF
.word (3) & $FFFF


;\ Re-map Back to normal ASCII

;\ ]
;\ PRINT"900 module from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ P%=&E00:O%=HIMEM+&400:C%=P%
;\ PAGE=PG%
;\ RETURN

;\ DEF FNmyascii(oldasc$)
;\ IF pass>4 O%=O%+LEN(oldasc$):P%=P%+LEN(oldasc$):=pass
;\ FORL%=1TOLEN(oldasc$)
;\ ?(O%+L%-1)=ASC(MID$(oldasc$,L%,1))-32
;\ NEXT
;\ O%=O%+LEN(oldasc$)
;\ P%=P%+LEN(oldasc$)
;\ =pass
