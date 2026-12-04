;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro
;
; C64 port: this file is now DATA ONLY. The original beebasm source's
; OSWORD-based control-flow routines (StartTune/Refresh/MusicTest/Stop/
; tune/tune0/tune1, and their WK/CNT/IX/SPD/SND/DUR workspace) have been
; removed - they're mechanically translatable but meaningless on SID
; (OSWORD &7 is a BBC OS call into the SN76489). See src-c64/SIDMUSIC.asm
; for the real SID-driving replacement, which defines "tune"/"StartTune"
; itself and reads the tables below directly, under the exact same
; external calling convention (JSR tune with Y = the LT table's byte
; offset for the chosen tune) the 3 real call sites (INIT.asm/HIGH.asm)
; already use unchanged.
;
;\ REM SAVE":2.MUSIC1"
;\ REM "Crazee Rider" Music Program
;\ REM 28th March 1987.
;\ REM Beware! LIMITED FLEXIBILITY VERSION!

D1=0*64
D2=1*64
D3=2*64
D4=3*64
Rest=63

SPT:
.byte <(5)
.byte <(10)
.byte <(15)
.byte <(20)  ;In Between Levels
.byte <(3)
.byte <(6)
.byte <(9)
.byte <(12)  ;Every 6 Levels
.byte <(3)
.byte <(6)
.byte <(18)
.byte <(36)  ;New High Score
DURATAB:
.byte <(5)
.byte <(5)
.byte <(5)  ;In Between Levels
.byte <(3)
.byte <(3)
.byte <(3)  ;Every 6 Levels
.byte <(15)
.byte <(15)
.byte <(15)  ;New High Score

;Data Look-up Table
;Contains all the gen pertaining to each individual tune.

;Order is as follows:

;Address of channel 1 data.         2
;Offset from ch. 1 to ch. 2 data.   1
;Offset from ch. 1 to ch. 3 data.   1
;Index into speeds table            1
;Envelope to use on ALL 3 channels  1
;Index into durations table         1

;         Addr1      Index2           Index3      Speed   Env     Dur
LT:
.word (BETW1) & $FFFF
.byte <(BETW2-BETW1)
.byte <(BETW3-BETW1)
.byte <(03)
.byte <(6)
.byte <(02)
.word (HIGH1) & $FFFF
.byte <(HIGH2-HIGH1)
.byte <(HIGH3-HIGH1)
.byte <(11)
.byte <(5)
.byte <(08)
.word (EVRY61) & $FFFF
.byte <(EVRY62-EVRY61)
.byte <(EVRY63-EVRY61)
.byte <(7)
.byte <(7)
.byte <(2)

;Between Levels Music

BETW1:
.byte <(7+D1)
.byte <(9+D1)
.byte <(12+D1)
.byte <(14+D1)
.byte <(16+D1)
.byte <(19+D1)
.byte <(21+D1)
.byte <(24+D1)
.byte <(28+D1)
.byte <(31+D1)
.byte <(33+D1)
.byte <(36+D1)
.byte <(40+D1)
.byte <(43+D1)
.byte <(45+D1)
.byte <(48+D1)
.byte <(9+D1)
.byte <(11+D1)
.byte <(15+D1)
.byte <(18+D1)
.byte <(21+D1)
.byte <(23+D1)
.byte <(27+D1)
.byte <(30+D1)
.byte <(33+D1)
.byte <(35+D1)
.byte <(39+D1)
.byte <(42+D1)
.byte <(45+D1)
.byte <(47+D1)
.byte <(51+D1)
.byte <(54+D1)
.byte <(10+D1)
.byte <(14+D1)
.byte <(17+D1)
.byte <(21+D1)
.byte <(22+D1)
.byte <(26+D1)
.byte <(29+D1)
.byte <(33+D1)
.byte <(34+D1)
.byte <(38+D1)
.byte <(41+D1)
.byte <(45+D1)
.byte <(46+D1)
.byte <(50+D1)
.byte <(53+D1)
.byte <(57+D1)
.byte <(12+D1)
HAL:
.byte <(0)
BETW2:
;      EQUB 0
.byte <(9+D2)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D2)
.byte <(9+D2)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D2)
.byte <(9+D2)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(9+D1)
.byte <(9+D2)
.byte <(21+D2)
.byte <(9+D2)
.byte <(9+D1)
.byte <(0)
BETW3:
;      EQUB 0
.byte <(19+D2)
.byte <(31+D2)
.byte <(31+D1)
.byte <(19+D1)
.byte <(19+D1)
.byte <(19+D1)
.byte <(31+D2)
.byte <(19+D2)
.byte <(31+D1)
.byte <(19+D1)
.byte <(19+D2)
.byte <(18+D2)
.byte <(30+D2)
.byte <(30+D1)
.byte <(18+D1)
.byte <(18+D1)
.byte <(18+D1)
.byte <(30+D2)
.byte <(18+D2)
.byte <(30+D1)
.byte <(18+D1)
.byte <(18+D2)
.byte <(17+D2)
.byte <(29+D2)
.byte <(29+D1)
.byte <(17+D1)
.byte <(17+D1)
.byte <(17+D1)
.byte <(29+D2)
.byte <(17+D2)
.byte <(29+D1)
.byte <(17+D1)
.byte <(17+D2)
.byte <(16+D1)
.byte <(0)

;Highest Score Fanfare

HIGH1:
.byte <(Rest+D1)
HIGH2:
.byte <(19+D2)
.byte <(19+D1)
.byte <(19+D1)
.byte <(19+D1)
.byte <(19+D1)
.byte <(21+D2)
.byte <(19+D2)
.byte <(21+D2)
.byte <(22+D2)
.byte <(22+D1)
.byte <(22+D1)
.byte <(22+D1)
.byte <(22+D1)
.byte <(24+D2)
.byte <(22+D2)
.byte <(24+D2)
.byte <(25+D2)
.byte <(25+D1)
.byte <(25+D1)
.byte <(25+D1)
.byte <(25+D1)
.byte <(27+D2)
.byte <(25+D2)
.byte <(27+D2)
.byte <(28+D2)
.byte <(28+D1)
.byte <(28+D1)
.byte <(28+D1)
.byte <(28+D1)
.byte <(30+D2)
.byte <(28+D2)
.byte <(30+D2)
.byte <(32+D1)
.byte <(0)
HIGH3:
.byte <(7+D4)
.byte <(10+D4)
.byte <(13+D4)
.byte <(20+D3)
.byte <(22+D3)
.byte <(24+D4)
.byte <(0)

;Every 6 levels Music

EVRY61:
.byte <(31+D4)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D2)
.byte <(31+D2)
.byte <(7+D2)
.byte <(7+D2)
.byte <(31+D2)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D2)
.byte <(31+D4)
.byte <(31+D2)
.byte <(7+D2)
.byte <(7+D2)
.byte <(31+D4)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D2)
.byte <(31+D2)
.byte <(7+D2)
.byte <(7+D2)
.byte <(31+D2)
.byte <(31+D1)
.byte <(31+D1)
.byte <(31+D2)
.byte <(31+D4)
.byte <(31+D2)
.byte <(7+D2)
.byte <(7+D2)
.byte <(0)
EVRY62:
.byte <(Rest+D1)
EVRY63:
.byte <(19+D4)
.byte <(Rest+D4)
.byte <(19+D2)
.byte <(19+D2)
.byte <(19+D2)
.byte <(19+D2)
.byte <(19+D4)
.byte <(19+D4)
.byte <(7+D4)
.byte <(7+D4)
.byte <(19+D4)
.byte <(19+D2)
.byte <(19+D2)
.byte <(19+D4)
.byte <(19+D4)
.byte <(Rest+D4)
.byte <(19+D4)
.byte <(7+D4)
.byte <(7+D2)
.byte <(0)
