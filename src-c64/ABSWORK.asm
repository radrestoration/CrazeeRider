;
; Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
; (c) Kevin Edwards 1986-2018
; Twitter @KevEdwardsRetro
;
; C64 port - absolute (non-zero-page) working storage. Mechanical
; translation of the BBC source's own ABSWORK.6502 (same variables, same
; order). The BBC version is fixed at &400; on C64 that address is
; screen RAM, so this is just placed in the normal relocatable DATA
; segment instead of forcing a fixed address - nothing here needs a
; specific absolute location, only the symbol names matter to the rest
; of the port.

.segment "DATA"

AbsStartDummy:

old_left:
.res road_height
new_left:
.res road_height

left_lo:
.res road_height
left_hi:
.res road_height
right_lo:
.res road_height
right_hi:
.res road_height

kerb_position:
.byte 0
counter:
.byte 0
counter2:
.byte 0

road_direct:
.byte 0
sect_length:
.byte 0
curve_stage:
.byte 0
curve_dest:
.byte 0

myspeed:
.byte 0
myx:
.byte 0
mynewx:
.byte 0
myrelx:
.byte 0
relxpush:
.byte 0
myleandel:
.byte 0
mypos:
.byte 0
mytyrepos:
.byte 0
mylasttyrepos:
.byte 0
mylastgraoff:
.byte 0
position:
.byte 0
medisabled:
.byte 0
medisabled2:
.byte 0

kcount:
.byte 0
restarted:
.byte 0
current_track:
.byte 0

mount_off:
.byte 0
track_fin:
.byte 0

score:
.byte $30,$30,$30,$30,$30,$30
scr_count:
.byte 0
oldspeed:
.byte $30,$30,$30
newspeed:
.byte $30,$30,$30

new_sect:
.byte 0
startoff:
.byte 0

numobikes:
.byte 0
catch_speed:
.byte 0
overtake_speed:
.byte 0
bahead:
.byte 0
bbehind:
.byte 0
stcnt:
.byte 0
alterspd:
.byte 0

curvol:
.byte 0

intopspd:
.byte 0
inbotspd:
.byte 0

degree:
.byte 0
clen:
.byte 0
rlclen:
.byte 0
degrel:
.byte 0
secparts:
.byte 0
curx:
.byte 0
cury:
.byte 0
bkrelx:
.byte 0
bkrely:
.byte 0
mingcon:
.byte 0
mingradder:
.byte 0

argdel:
.byte 0
hits:
.byte 0
lasthit:
.byte $30,$31,$32,$33
finsnd:
.byte 0

secdel:
.byte 0
