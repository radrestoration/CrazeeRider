;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"TRACK1"

;\ B%=P%
;\ [OPT pass

;\ Re-map EQUS strings for this file - reset below!

; Passwords for completion of track 7, 14 and 21

pwrd1:
.word ($6B38) & $FFFF
.byte <($80)
.byte $23,$28,$21,$34,$34,$25,$32
.byte <($FF)
pwrd2:
.word ($6B38) & $FFFF
.byte <($80)
.byte $26,$35,$32,$2E,$21,$23,$25
.byte <($FF)
pwrd3:
.word ($6B38) & $FFFF
.byte <($80)
.byte $28,$25,$2C,$29,$30,$21,$24
.byte <($FF)

; General text overflow from MODULE

wdone:
.word ($6DA8) & $FFFF
.byte <($80)
.byte $37,$25,$2C,$2C,$00,$24,$2F,$2E,$25,$01
.byte <($FF)

shwnam:
JSR getrkoff
LDA tknlow,X
STA txnam  ; Screen low address
LDY tknmoff,X
LDX #0
shna0:
LDA tkna1,Y
STA ttnam,X
BMI shna1
INY
INX
BNE shna0  ; Always
shna1:
JSR shna2
LDY #15
JSR frame_delay
LDA #80
JSR delspc  ; Wait 80 frames OR until space pressed (see INIT)
shna2:
LDA #3
STA pst_rows  ; C64: 3 rows higher, above the start-line bikes (which sit where the BBC had this text)
LDY #20
JSR pstring
LDY #24
JSR pstring
LDA #0
STA pst_rows
RTS

tknmoff:
.byte <(tkna1-tkna1)
.byte <(tkna2-tkna1)
.byte <(tkna3-tkna1)
.byte <(tkna4-tkna1)
.byte <(tkna5-tkna1)
.byte <(tkna6-tkna1)
.byte <(tkna7-tkna1)

tknlow:
.byte <($40+$38)  ; Le Mans
.byte <($40+$23)  ; Anderstorp
.byte <($40+$20)  ; Paul Ricard
.byte <($40+$19)  ; Brands Hatch
.byte <($40+$3B)  ; Misano
.byte <($40+$20)  ; Silverstone
.byte <($40+$20)  ; Nurburgring

tkna1:
.byte $2C,$25,$00,$2D,$21,$2E,$33
.byte <($FF)
tkna2:
.byte $21,$2E,$24,$25,$32,$33,$34,$2F,$32,$30
.byte <($FF)
tkna3:
.byte $30,$21,$35,$2C,$00,$32,$29,$23,$21,$32,$24
.byte <($FF)
tkna4:
.byte $22,$32,$21,$2E,$24,$33,$00,$28,$21,$34,$23,$28
.byte <($FF)
tkna5:
.byte $2D,$29,$33,$21,$2E,$2F
.byte <($FF)
tkna6:
.byte $33,$29,$2C,$36,$25,$32,$33,$34,$2F,$2E,$25
.byte <($FF)
tkna7:
.byte $2E,$35,$32,$22,$35,$32,$27,$32,$29,$2E,$27
.byte <($FF)


; Number of tracks defined

numoftracks:
.byte <(7)

trackdata_lo:
.byte <(<trak1)
.byte <(<trak2)
.byte <(<trak3)
.byte <(<trak4)
.byte <(<trak5)
.byte <(<trak6)
.byte <(<trak7)

trackdata_hi:
.byte <(>trak1)
.byte <(>trak2)
.byte <(>trak3)
.byte <(>trak4)
.byte <(>trak5)
.byte <(>trak6)
.byte <(>trak7)


; Start line position and road direction values

slinx:
.byte <(62)  ; Le Mans
.byte <(95)  ; Anderstorp
.byte <(95)  ; Paul Ricard
.byte <(59)  ; Brands Hatch
.byte <(83)  ; Misano
.byte <(59)  ; Silverstone
.byte <(106)  ; Nurburgring
sliny:
.byte <(42)  ; Le Mans
.byte <(54)  ; Anderstorp
.byte <(41)  ; Paul Ricard
.byte <(33)  ; Brands Hatch
.byte <(46)  ; Misano
.byte <(37)  ; Silverstone
.byte <(45)  ; Nurburgring
slind:
.byte <(2)  ;  Le Mans
.byte <(19)  ; Anderstorp
.byte <(18)  ; Paul Ricard
.byte <(0)  ;  Brands Hatch
.byte <(1)  ;  Misano
.byte <(0)  ;  Silverstone
.byte <(19)  ; Nurburgring

trak6:

; Silverstone

.byte <($80+14)
.byte <(2)
.byte <($80+1*4+2)  ; Copse
.byte <($80+8)
.byte <(2)
.byte <(1*4+1)  ; Maggots
.byte <($80+6)
.byte <(1)
.byte <($80+2*4+2)  ; Becketts
.byte <($80+13)
.byte <(2)
.byte <(0*4+1)  ; Chapel
.byte <($80+18)  ; Hangar straight
.byte <(2)
.byte <($80+2*4+1)  ; Stowe
.byte <($80+8)
.byte <(1)
.byte <($80+2*4+1)  ; Club
.byte <($80+6)
.byte <(0)
.byte <(2*4+0)  ; Abbey
.byte <($80+20)
.byte <(1)
.byte <($80+0*4+2)  ; Woodcote
.byte <(1)
.byte <(0*4+2)  ; Woodcote 2
.byte <(0)
.byte <($80+2*4+1)  ; Out of woodcote
.byte <($80+5)
.byte <($FF)

trak4:

; Brands Hatch

.byte <($80+18)
.byte <(2)
.byte <($80+3*4+1)  ; Paddock
.byte <($80+7)
.byte <(1)
.byte <($80+3*4+2)  ; Druids
.byte <($80+3)
.byte <(0)
.byte <(2*4+1)  ; Graham Hill 1
.byte <($80+4)
.byte <(0)
.byte <(0*4+1)  ; Graham Hill 2
.byte <($80+16)
.byte <(2)
.byte <(4*4+1)  ; Surtrees
.byte <($80+10)
.byte <(0)
.byte <($80+0*4+0)  ; Gentle
.byte <($80+17)
.byte <(2)
.byte <($80+3*4+1)  ; Hawthorns
.byte <($80+18)
.byte <(2)
.byte <($80+0*4+2)  ; Westfield
.byte <($80+9)
.byte <(0)
.byte <($80+1*4+0)  ; Gentle
.byte <($80+6)
.byte <(1)
.byte <($80+1*4+2)  ; Dingle Dell
.byte <($80+6)
.byte <(1)
.byte <(1*4+2)  ; Stirlings
.byte <($80+21)
.byte <(2)
.byte <($80+3*4+1)  ; Clearways
.byte <($80+13)
.byte <($FF)

trak3:

; Paul Ricard

.byte <($80+13)  ; Ligne Droite des stands
.byte <(1)
.byte <(1*4+0)
.byte <($80+1)
.byte <(1)
.byte <($80+0*4+0)
.byte <($80+4)
.byte <(2)
.byte <($80+0*4+2)  ; La chicane
.byte <(2)
.byte <(0*4+2)
.byte <($80+3)
.byte <(1)
.byte <($80+2*4+2)  ; L'Ecole
.byte <($80+4)
.byte <(1)
.byte <($80+1*4+2)  ; Sainte-Baume
.byte <($80+2)
.byte <(0)
.byte <(1*4+1)
.byte <($80+38)  ; Mistral
.byte <(1)
.byte <($80+2*4+1)  ; Signes
.byte <($80+16)
.byte <(1)
.byte <($80+5*4+1)  ; Beausset
.byte <($80+3)
.byte <(0)
.byte <($80+2*4+0)
.byte <(0)
.byte <(5*4+1)  ; L'Epingle
.byte <($80+2)
.byte <(0)
.byte <($80+2*4+1)
.byte <(0)
.byte <(3*4+1)
.byte <($80+2)
.byte <(0)
.byte <($80+1*4+2)
.byte <($80+3)
.byte <($FF)


trak2:

; Anderstorp

.byte <($80+6)
.byte <(1)
.byte <($80+5*4+1)  ; Start Kurvan
.byte <($80+8)
.byte <(1)
.byte <(5*4+1)  ; Opel Kurvan
.byte <($80+15)
.byte <(2)
.byte <(1*4+2)  ; Hansen Kurvan
.byte <($80+13)
.byte <(0)
.byte <($80+12*4+0)  ; Karusell Kurvan
.byte <($80+6)
.byte <(1)
.byte <(1*4+2)  ; Gislaved Kurvan
.byte <($80+11)
.byte <(1)
.byte <($80+3*4+1)  ; Sodra Kurvan
.byte <($80+8)
.byte <(0)
.byte <($80+2*4+0)
.byte <($80+25)
.byte <(1)
.byte <($80+1*4+0)
.byte <($80+11)
.byte <(1)
.byte <($80+1*4+1)  ; Norra Kurvan
.byte <($80+11)
.byte <(2)
.byte <($80+1*4+2)  ; Laktar Kurvan
.byte <($80+7)
.byte <($FF)

trak5:

; Misano

.byte <($80+6)
.byte <(0)
.byte <(0*4+0)
.byte <($80+6)
.byte <(1)
.byte <($80+1*4+1)  ; Into Curva Misano
.byte <($80+2)
.byte <(1)
.byte <($80+1*4+1)  ; Out of Curva Misano
.byte <($80+5)
.byte <(0)
.byte <($80+0*4+0)
.byte <($80+1)
.byte <(0)
.byte <($80+1*4+0)
.byte <($80+6)
.byte <(1)
.byte <(2*4+2)  ; Curva Cattolica
.byte <($80+4)
.byte <(2)
.byte <(1*4+1)
.byte <($80+5)
.byte <(2)
.byte <(0*4+1)
.byte <($80+12)
.byte <(1)
.byte <(1*4+1)  ; Curva Bellaria
.byte <($80+34)
.byte <(2)
.byte <(3*4+2)  ; Curva Gesenatico
.byte <($80+6)
.byte <(0)
.byte <($80+0*4+0)
.byte <($80+7)
.byte <(2)
.byte <($80+2*4+2)  ; Riccione
.byte <($80+16)
.byte <(1)
.byte <(0*4+2)
.byte <($80+2)
.byte <(0)
.byte <(3*4+2)  ; Curva Rimini
.byte <(1)
.byte <($80+2*4+0)
.byte <($80+6)
.byte <($FF)

trak1:

; Le Mans

.byte <($80+24)
.byte <(1)
.byte <($80+5*4+0)
.byte <($80+21)  ; Dunlop Bridge Straight
.byte <(1)
.byte <($80+3*4+2)  ; Virage De La Chapelle
.byte <($80+10)  ; Chapelle+
.byte <(2)
.byte <(6*4+1)  ; Virage Du Musee
.byte <($80+16)
.byte <(1)
.byte <($80+3*4+2)  ; Virage Garage Vert
.byte <($80+26)
.byte <(1)
.byte <(1*4+1)
.byte <($80+14)
.byte <(0)
.byte <($80+2*4+2)  ; Les S Du Garage Bleu
.byte <($80+4)
.byte <(0)
.byte <(1*4+2)
.byte <($80+6)
.byte <(1)
.byte <($80+2*4+2)  ; Virage Du Raccordement
.byte <($80+5)
.byte <($FF)


trak7:

; Nurburgring

.byte <($80+16)
.byte <(0)
.byte <($80+0*4+2)  ; Into Castrol Esses
.byte <($80+2)
.byte <(0)
.byte <(2*4+1)
.byte <($80+7)
.byte <(0)
.byte <(1*4+1)
.byte <($80+4)
.byte <(0)
.byte <($80+3*4+1)  ; Ford Kurve
.byte <($80+6)
.byte <(0)
.byte <(2*4+0)
.byte <($80+3)
.byte <(1)
.byte <($80+6*4+1)  ; Dunlop Kehre
.byte <($80+5)
.byte <(1)
.byte <(1*4+1)
.byte <($80+1)
.byte <(1)
.byte <($80+0*4+1)
.byte <($80+8)
.byte <(0)
.byte <(1*4+2)
.byte <($80+11)
.byte <(0)
.byte <($80+3*4+1)  ; Bid-Kurve
.byte <($80+9)
.byte <(1)
.byte <($80+1*4+0)
.byte <($80+12)
.byte <(0)
.byte <(1*4+2)  ; Veedol Schikane
.byte <(0)
.byte <($80+1*4+2)
.byte <($80+5)
.byte <(1)
.byte <($80+4*4+1)  ; Romer Kurve
.byte <($80+4)
.byte <($FF)


;\ Re-map Back to normal ASCII

;\ ]
;\ PRINT"Track 1    from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN

;\ DEF FNmyasc2(oldasc$)
;\ IF pass>4 O%=O%+LEN(oldasc$):P%=P%+LEN(oldasc$):=pass
;\ FORL%=1TOLEN(oldasc$)
;\ ?(O%+L%-1)=ASC(MID$(oldasc$,L%,1))-32
;\ NEXT
;\ O%=O%+LEN(oldasc$)
;\ P%=P%+LEN(oldasc$)
;\ =pass
