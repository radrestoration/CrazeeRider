;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"ROUT1"
;\ B%=P%
;\ [OPT pass

fx19:
LDA #19
JMP osbyte

chkp:
LDX #$C8  ; P key
check_key:
LDA #$81
LDY #$FF
JSR osbyte
CPY #$FF
RTS

; xycalc (and its rowlow/rowhi tables) lived here in the original BBC
; source - removed. BBC MODE 5's screen address math doesn't apply to
; C64's multicolor bitmap memory layout (different bit-packing, 200
; lines instead of 256) - see src-c64/C64SCREEN.asm for the real,
; C64-native replacement (same calling convention: X,Y in, A:X address
; out), which is what every caller here still links against under the
; same symbol name.

reset:
LDX #$FF
STX road_direct
INX
STX myspeed
STX oldspeed
STX oldspeed+1
STX oldspeed+2
STX kerb_position
LDA tab_kposlo
STA kcolour1+1
STA kcolour2+1
LDA tab_kposhi
STA kcolour1+2
STA kcolour2+2
STX curve_start
STX curve_stage
STX mount_off
STX track_fin
STX new_sect
STX mytyrepos
STX mylasttyrepos
STX numobikes
STX medisabled
STX medisabled2
STX argdel  ; similar to medisabled but disables sound fx not my bike
STX hits  ; Number of bikes hit off during track
STX finsnd  ; NE when finish line noise is dying way
INX  ; 1
STX kcount
INX  ; 2
STX mypos
STX myleandel
STX mylastgraoff
LDA #centre
STA midx
LDA #centre-4
STA myx  ; was -8
LDA #5
STA scr_count
LDX #maxbikes-1
LDA #0
reset0:
STA obike_st,X
DEX
BPL reset0
LDA #0
LDX #3
reset1:
STA lasthit,X
DEX
BPL reset1
LDA $FC
STA seed
EOR #$DF
STA seed+1
EOR #$24
STA seed+2
RTS

hard_reset:
LDX #5
LDA #0
hardre0:
STA score,X
DEX
BPL hardre0
RTS

controls:
LDA #0
STA myrelx
STA temp1+1
LDX medisabled
BEQ cancontr
DEC medisabled
RTS
cancontr:
LDX medisabled2
BEQ cancon0
DEC medisabled2
RTS

cancon0:
LDA demo_on  ; C64: the computer drives the demo race
BEQ cankeys
JSR demo_drive
JMP contrest
cankeys:

BIT fjoy
BMI rxjoy

LDX #$9E
JSR check_key  ; Z
ROL myrelx
LDX #$BD
JSR check_key  ; X
ROL myrelx
BIT track_fin
BMI condecr
LDX #$B7
JSR check_key  ; colon
ROL temp1+1
LDX #$97
JSR check_key  ; ?
ROL temp1+1
JMP contrest

rxjoy:
LDX #1
JSR chkjoy
ROL myrelx
LDX #1
JSR chkjoy2
ROL myrelx
BIT track_fin
BMI condecr
LDX #2
JSR chkjoy
ROL temp1+1
LDX #2
JSR chkjoy2
ROL temp1+1
BPL contrest  ; always

condecr:
INC temp1+1  ; Force control to decelerate at end of race!
contrest:
LDX myrelx
LDA relxchange,X
LDX myspeed
BNE contr8
LDA #0
contr8:
STA myrelx
LDA counter
LSR A
BCS contr1  ; Alter speed every other game loop
LDX temp1+1
LDA myspeed
CMP #85
BCC contr10  ; was 35 then 75
LDY myx
CPY #8
BEQ contr2
CPY #140
BEQ contr2
contr10:
LDA relspeed,X
BEQ contr1
CLC
ADC myspeed
CMP #maxspeed+1
BCC contr9
contr1:
RTS

contr2:
SBC #2

; contr9 is called by 'BIKES'

contr9:
STA myspeed
LDY #0
contr3:
CMP #100
BCC contr4
INY
SBC #100
BCS contr3
contr4:
STY newspeed+2
LDY #0
contr5:
CMP #10
BCC contr6
INY
SBC #10
BCS contr5
contr6:
STY newspeed+1
STA newspeed
STA oldspeed
LDX #68
LDY #224
JSR pdigit
LDY newspeed+1
CPY oldspeed+1
STY oldspeed+1
BNE prit
JSR pdig_left
JMP prit0
prit:
JSR pdigit2
prit0:
LDY newspeed+2
CPY oldspeed+2
STY oldspeed+2
BEQ contr7
JMP pdigit2
contr7:
RTS

show_speed:
LDA #0
LDX #68
LDY #224
JSR pdigit
LDY #0
JSR pdigit2
LDY #0
JMP pdigit2

relspeed:
.byte <(0)
.byte <(-1)
.byte <(1)
.byte <(0)
relxchange:
.byte <(0)
.byte <(2)
.byte <(-2)
.byte <(0)


proc_mount:
LDA mount_off
AND #1
TAX
LDA tab_mnt_hi,X
STA procmt1+2
STA procmt2+2
LDA tab_mnt_lo,X
STA procmt1+1
STA procmt2+1
LDA mount_off
AND #$FE
ASL A
ASL A
TAY
CLC
ADC #$3F
STA temp1
LDX #0
procmt1:
LDA $FFFF,Y
STA BITMAP_BASE+5*320,X
INY
INX
BNE procmt1
LDX #$3F
LDY temp1
procmt2:
LDA $FFFF,Y
STA BITMAP_BASE+5*320+$100,X
DEY
DEX
BPL procmt2
RTS

; The road's top row (road row 0, a strip of grass with no road in it) is
; drawn on line 47, the last line of the mountain cell row. It is meant
; to be hidden under the mountain base, so after every road update this
; redraws just that line (byte 7 of each cell) of the mountains, using the
; same source and scroll position as proc_mount.
mount_repair:
LDA mount_off
AND #1
TAX
LDA tab_mnt_hi,X
STA mrep1+2
STA mrep2+2
LDA tab_mnt_lo,X
STA mrep1+1
STA mrep2+1
LDA mount_off
AND #$FE
ASL A
ASL A
CLC
ADC #7
STA temp1
TAY
LDX #0
mrep1:
LDA $FFFF,Y
STA BITMAP_BASE+5*320+7,X
TYA
CLC
ADC #8
TAY
TXA
CLC
ADC #8
TAX
BNE mrep1  ; 32 cells; the source is a 256-byte ring, so Y wraps by itself
LDX #0
LDY temp1
mrep2:
LDA $FFFF,Y
STA BITMAP_BASE+5*320+$100+7,X
TYA
CLC
ADC #8
TAY
TXA
CLC
ADC #8
TAX
CPX #64
BNE mrep2
mrep2_end:
RTS
tab_mnt_lo:
.byte <(<(mount_gra+$100))
.byte <(<mount_gra)
tab_mnt_hi:
.byte <(>(mount_gra+$100))
.byte <(>mount_gra)

; Was "STA temp2" - xycalc (C64SCREEN.asm) uses temp2/temp2+1 as its own
; scratch while computing the address, so stashing the digit value there
; before calling it just gets clobbered (same bug class fixed in
; BIKES.asm's mvemybik). "temp" is a distinct zp byte xycalc never
; touches, so it survives the call.
pdigit:
STA temp
JSR xycalc
STA pdigit3+2
STX pdigit3+1
TAY
TXA
CLC
ADC #$40
STA pdigit4+1
TYA
ADC #1
STA pdigit4+2
LDY temp
pdigit2:
LDX tab_pdig,Y
LDY #$F
pdigit1:
LDA digits,X
pdigit3:
STA $FFFF,Y
LDA digits+$A0,X
pdigit4:
STA $FFFF,Y
DEX
DEY
BPL pdigit1
pdig_left:
LDA pdigit3+1
SEC
SBC #16
STA pdigit3+1
BCS pdiglt0
DEC pdigit3+2
pdiglt0:
LDA pdigit4+1
SEC
SBC #16
STA pdigit4+1
BCS pdiglt1
DEC pdigit4+2
pdiglt1:
RTS

tab_pdig:
.byte <($F)
.byte <($1F)
.byte <($2F)
.byte <($3F)
.byte <($4F)
.byte <($5F)
.byte <($6F)
.byte <($7F)
.byte <($8F)
.byte <($9F)


;\ ]
;\ PRINT"Routine 1  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
