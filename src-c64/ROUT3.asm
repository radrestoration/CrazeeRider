;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE":2.ROUT3"
;\ B%=P%
;\ [OPT pass


show_score:
LDX #5
STX temp3
shosc0:
LDA score,X
LDX #40
LDY #16
JSR pdigit
shosc1:
DEC temp3
BMI shoexit
LDX temp3
LDY score,X
JSR pdigit2
JMP shosc1
shoexit:
RTS

add_score:
STA temp3+1
TAY
BEQ adscoext
LDX #4
STX temp3
addsco0:
LDX temp3
LDA temp3+1
BEQ adscoext
CLC
ADC score,X
LDY #0
addsco1:
CMP #10
BCC addsco2
INY
SBC #10
BCS addsco1
addsco2:
STA score,X
STY temp3+1
CPX #4
BEQ addsco3
TAY
JSR pdigit2
DEC temp3
BPL addsco0
RTS
addsco3:
LDX #32
LDY #16
JSR pdigit
DEC temp3
BPL addsco0
adscoext:
RTS


show_pos:
LDX position
INX
TXA
LDY #0
shwpos:
CMP #10
BCC shwpos0
SBC #10
INY
BNE shwpos
shwpos0:
STY temp+3
LDX #96
LDY #224
JSR pdigit
LDY temp+3
JMP pdigit2

; Clears the minimap area (bitmap rows 0-4 from byte offset $60 for A
; bytes - $98 for the map alone, $E0 to include the flag as well), then
; wipes the road/mountain/gap rows (5-19) a line at a time.
clsrows:
LDX #30  ; wipe speed: delay per cell (escape uses 13: half the time)
LDA #$98
clsrow_a:
STA temp1
STX wipe_rate
LDA #<(BITMAP_BASE+$60)
STA clsmap+1
LDA #>(BITMAP_BASE+$60)
STA clsmap+2
LDY #5
clmap0:
LDX #0
TXA
clsmap:
STA $FFFF,X
INX
CPX temp1
BCC clsmap
LDA clsmap+1
ADC #$3F
STA clsmap+1  ; C=1 before ADC
LDA clsmap+2
ADC #1
STA clsmap+2
DEY
BNE clmap0

JSR start_erase  ; Make sure start lights are erased as well
LDX #0
LDY #5*8
JSR xycalc
STA temp4+1
STX temp4
STA temp3+1
STX temp3
LDA #20*8-5*8  ; line counter (set after xycalc, which uses temp2 as scratch)
STA temp2
clsro2:
LDX #40  ; bytes across
LDY #0
clsro0:
LDA #0
STA (temp3),Y
TYA
CLC
ADC #8
TAY
BCC clsro1
INC temp3+1
clsro1:
LDA wipe_rate
STA temp2+1
clsrdel:
DEC temp2+1
BNE clsrdel
DEX
BNE clsro0
LDA temp4
AND #7
CMP #7
BNE clsro3
LDA temp4
ADC #$38  ; c=1 here
STA temp3
STA temp4
LDA temp4+1
ADC #1
STA temp3+1
STA temp4+1
BNE clsro4  ; always
clsro3:
LDX temp4
INX
STX temp3
STX temp4
LDX temp4+1
STX temp3+1
clsro4:
DEC temp2
BNE clsro2
RTS

getrkoff:
LDA current_track
getrkof1:
CMP numoftracks
BCC getrkof0
SBC numoftracks
BCS getrkof1
getrkof0:
TAX
RTS

keyinfo:
LDA adrlo,X
STA keylet
LDA adrhi,X
STA keylet+1
LDA keylettab,X
STA keychar
LDY #22
JMP pstring

keys:
LDA counter
AND #7
BNE keys0
keys_b:
LDX #2
STX curr_id  ; Use curr_id as a counter variable

keys1:
LDY curr_id
LDX keytable,Y
JSR check_key
BNE keys2
LDX curr_id
LDA fpause,X
EOR #$FF
STA fpause,X  ; Change option flag
JSR keyinfo  ; Erase current option letter
JSR flush  ; FX 15,0 (not really wanted for K/J but it does it)
LDX curr_id
BEQ keys3  ; branch if Pause option, P or space!

LDA keylettab,X
EOR leteor,X
STA keychar
STA keylettab,X
JMP keys6
keys3:
JSR chkp
BEQ keys3  ; wait until key is released
key4:
JSR chkp
BNE key4  ; wait until key is pressed
key5:
JSR chkp
BEQ key5  ; wait until released
LDA #0
STA fpause  ; reset pause flag to 0 (off)

keys6:
LDY #22
JSR pstring  ; display new option letter
keys2:
DEC curr_id
BPL keys1
keys0:
RTS

adrlo:
.byte <($B0)
.byte <($A)
.byte <($18)
adrhi:
.byte <($7F)
.byte <($7F)
.byte <($7F)
keylettab:
.byte <('P'-32)
.byte <('K'-32)
.byte <('S'-32)
keytable:
.byte <($C8)
.byte <($B9)
.byte <($AE)  ; P K S

fpause:
.byte <(0)
fjoy:
.byte <(0)
fsound:
.byte <($FF)

leteor:
.byte <(' '-32 ^ 'P'-32)  ; doesn't actually get used
.byte <('K'-32 ^ 'J'-32)
.byte <('S'-32 ^ 'Q'-32)


flush:
LDA #15
LDX #0
JMP osbyte

;\ ]
;\ PRINT"Routine 3  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN

.pushseg
.segment "DATA"
wipe_rate: .byte 30
.popseg
