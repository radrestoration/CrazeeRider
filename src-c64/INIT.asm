;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"INIT"
;\ B%=P%
;\ [OPT pass

exec:

LDX #1
JSR keyinfo  ; Display K
LDX #2
JSR keyinfo  ; Display S
JSR clstop
JSR hard_reset  ; score bytes hold ASCII "0" ($30) in the data section - they must be digit values 0-9 before show_score
JSR show_score  ; Show 000000
JSR dispchq  ; Display chqrd flag
JMP dispheader

; -----------------------------
; -----------------------------

newgame:
LDA #SKY_COLOUR  ; C64: blue sky while playing, black otherwise
STA split_sky
LDA jmpstart
STA current_track
JSR trktens_units  ; calc new 10s 1s for start track number as text chars.
JSR hard_reset
JSR show_score  ; show 000000 always!

nxt_circuit:

JSR show_speed

; simple var. setup, probably go into 'reset' when checked!

LDA #0
STA position
STA bahead
JSR show_pos
LDA #obikesracing-obatstart
STA bbehind

JSR reset

repeat:

; Set up data according to track number

LDA #0
STA tdataoff
JSR getrkoff
LDA secdtab,X
STA secdel  ; Delay value for road sections
LDA trackdata_lo,X
STA tdata
LDA trackdata_hi,X
STA tdata+1
JSR dmap
LDA #0
STA tdataoff  ; Reset pointer back to start of data
JSR strxy
LDA #$51
LDX #4
JSR pltmin  ; EOR my position at start line

LDX current_track
CPX #5
BCC usetab
LDX #5
usetab:
LDA catchsp_tab,X
STA catch_speed
LDY overtsp_tab,X
STY overtake_speed


; Now put the track on the screen for the start

JSR calc_track
LDX #road_height-1
test_setup:
LDA new_left,X
STA old_left,X
DEX
BPL test_setup
JSR mount_colour
JSR proc_mount
JSR display_road
JSR update_road
JSR mount_repair  ; hide road row 0 (on the mountains' last line) again
LDA #$FF
STA restarted
JSR obnewspd  ; New speed values when bikes are init.

; Put all the bikes on the screen ready for the start

JSR startbikes  ; Put other bikes on at start
JSR shwmybik

JSR shwnam  ; Show trk number and name for about a second then erase it

LDA #50
STA curvol
LDA #$FF
STA stcnt
JSR start_up


; This is the main loop --------------------------

again:
CLI
INC counter
JSR keys
JSR controls
JSR move_road
BIT track_fin
BPL aga0
LDA myspeed
BEQ endlop
aga0:
JSR calc_track
JSR bikes_pre_road  ; C64: copy the cells of bikes at the road's edge ...
JSR update_road
JSR mount_repair  ; hide road row 0 (on the mountains' last line) again
JSR bikes_post_road  ; ... and put back what update_road wiped
JSR process_signs
JSR mybike  ;  Leave if ok
JSR sndrevs
JSR otherbikes
LDA alterspd
CMP myspeed
BEQ ncoln  ; No speed change due to collision
JSR contr9  ; Display new speed
ncoln:
; LDX #&9F JSR check_key BEQ endlop Skip track (TAB key)
LDA demo_on
BEQ nodemo
JSR spcts0
BEQ demstop
nodemo:
LDX #$8F
JSR check_key
BEQ pesc
JMP again
demstop:
JMP demo_end

pesc:
LDX #13  ; C64: the escape wipe takes half the time of the end-of-race one
LDA #$E0
JSR clsrow_a  ; Clear flags as well !!
JMP pescap

; End of the main loop --------------------------

endlop:
LDA demo_on
BEQ endrace
JMP demo_end
endrace:
LDY #50
JSR frame_delay  ; delay
LDA #obikesracing
SEC
SBC position
TAX
LDA #0
CLC
posbon:
ADC #3  ; Add 3*10 (30) for each bike behind you
DEX
BPL posbon
JSR add_score  ; Add position bonus to score
JSR sndbon
LDY #35
JSR frame_delay  ; short delay

JSR clsrows  ; Clear map and road/mountain area only (not flags!)
LDA #'0'-32
LDX #4
bonus:
STA bonusdig,X
DEX
BPL bonus

LDY #12
JSR pstring  ; TRACK COMPLETED
LDY #20
JSR frame_delay  ; short delay
bonus1:
LDA hits
BEQ bonus0  ; 0 bonus
DEC hits
JSR shw_hits
LDA #20
JSR add_score  ; Add 200 to score
LDY #6
JSR frame_delay
JSR sndbon
LDX #2  ; Hundreds column offset
TXA  ; Intial value to be added to hundreds column (2*100=200)
bonus2:
CLC
ADC bonusdig,X
STA bonusdig,X
CMP #'9'-32+1
BCC bonus1
SBC #10
STA bonusdig,X
LDA #1  ; Carry one to next column ie tens,hundreds,thousands
DEX
BPL bonus2

bonus0:
LDY #8
JSR pstring
LDY #10
JSR pstring
LDY #35
JSR frame_delay
LDA position
CMP #6
BCS notqual

LDA jmpstart
BNE ntpasw  ; No passwords if you don't start from trk 1 (0)
LDY #26
LDA current_track
CMP #6
BEQ dopasw  ; Chk if end of track 7
LDY #28
CMP #13
BEQ dopasw  ; Chk if end of track 14
LDY #36
CMP #20
BNE ntpasw  ; Chk if end of track 21

dopasw:
JSR pstring  ; Display password
LDY #6
JSR pstring  ; Display PRESS SPACE TO PLAY
dopas0:
LDY #25
JSR frame_delay  ; .5 second delay
LDY #14
JSR tune  ; Play tune
JSR spcts0
BNE dopas0  ; Keep playing until space pressed
BEQ ntpas0  ; Always

ntpasw:
LDY #30
JSR pstring  ; Print WELL DONE!, not if 7th/14th track!
LDY #0
JSR tune

ntpas0:
LDY #25
JSR frame_delay
JSR clstop
INC current_track
JSR trktens_units  ; calc new 10s 1s for trk number
JMP nxt_circuit


notqual:
LDY #14
JSR pstring  ; YOU HAVE NOT QUALIFIED
LDA #120
JSR delspc  ; Wait 120 frames OR until space pressed
JSR clstop

pescap:
LDA demo_on
BNE demstop2
LDA current_track
CMP highlevel
BCC ntgrtr
STA highlevel

ntgrtr:
JMP ntgrt2
demstop2:
JMP demo_end
ntgrt2:
JSR attract_screen  ; C64: redraw it all, or bits of bikes are left behind

JSR flush  ; FX 15,0 when escape is pressed or when you don't qualify
JSR hig  ; See if new hi, process if it is.

dispheader:
JSR attract_start  ; C64: as the Enhanced version, the tune starts here
LDA #0
STA jmpstart
STA grahold
disphe0:
LDY #0
JSR pstring  ; CRAZEE RIDER etc.
LDY #2
JSR pstring
LDA #3
STA pst_up  ; C64 port credit under the author's name, 3 lines up, rows 2 and 3 below
LDY #38
JSR pstring
LDA #1
STA pst_up  ; second line 2 pixels lower, so the two lines aren't touching
LDY #40
JSR pstring
LDY #4
LDA #4
STA pst_up  ; C64: (C) Superior Software 4 lines higher, clear of the dashboard
JSR pstring
LDA #0
STA pst_up
LDY #6
JSR pstring
LDA #50
STA temp2
waitspc:
DEC temp2
BEQ waitspc0
JSR spctstloop
BNE waitspc

waitspc2:
JSR flag_stop
JSR attract_stop  ; C64: attract tune off, the game is starting
LDX #$3F
LDA #0
delchflg:
STA FLAG_BASE,X
STA FLAG_BASE+$140,X
STA FLAG_BASE+$280,X
STA FLAG_BASE+$3C0,X
DEX
BPL delchflg
JSR clstop
JMP newgame

waitspc0:
JSR clstop
JSR attract_flag_show  ; C64: the Enhanced version's waving flag
LDA #2
STA pst_up  ; C64: the title sits 2 lines higher, clear of the first score row
LDY #18
JSR pstring  ; TODAYS BEST SCORE
LDA #0
STA pst_up
JSR phi
LDA #20  ; C64: 4 seconds, as the Enhanced version
STA temp2
waitspc1:
JSR spctstloop
BEQ waitspc2
DEC temp2
BNE waitspc1

; C64: the Enhanced version goes on to a picture, then a demo race
JSR flag_stop
JSR attract_picture
PHP
JSR attract_screen
PLP
BEQ waitspc2  ; space: start a game

JSR rand
AND #3
STA current_track
JSR trktens_units
JSR hard_reset
JSR show_score
LDX #$3F
LDA #0
demflg:
STA FLAG_BASE,X
STA FLAG_BASE+$140,X
STA FLAG_BASE+$280,X
STA FLAG_BASE+$3C0,X
DEX
BPL demflg
LDA #SKY_COLOUR  ; C64: the demo race has the blue sky too
STA split_sky
LDA #1
STA demo_on
JMP nxt_circuit

; C64: the demo race is over, or was stopped with space
demo_end:
LDA #0
STA demo_on
demrel:
JSR spcts0
BEQ demrel  ; or the title would take it as "start"
JSR attract_screen
JMP dispheader

spctstloop:
LDY #10
JSR frame_delay
LDA temp2
PHA
JSR keys_b
JSR chkjmp
PLA
STA temp2
LDA grahold
BNE spcloo
JSR rand
AND #7
BNE spcts0
LDA seed+1
AND #3
ADC #7
STA grahold  ; temp use of grahold
spcloo:
DEC grahold  ; decrement number of revs counter
JSR brm  ; Make random interval brrrummms during header pages!

; spcts0  is called in MUSIC1 and other places (don't alter!!!)

spcts0:
LDX #$9D
JMP check_key

trktens_units:
LDX current_track
INX
TXA
LDX #'0'-32  ; 0 in my char set
tenu3:
CMP #100
BCC tenu4
SBC #100
INX
BCS tenu3
tenu4:
LDY #'0'-32  ; 0 in my char set
tens_unit1:
CMP #10
BCC tens_unit0
SBC #10
INY
BCS tens_unit1
tens_unit0:
ADC #'0'-32  ; my ascii for 0
tens_unit2:
STX txttrknum
STY txttrknum+1
STA txttrknum+2
RTS

delspc:
STA temp1
delsp0:
JSR fx19
JSR spcts0
BEQ delsp1  ; Exit when space pressed
DEC temp1
BNE delsp0
delsp1:
RTS

catchsp_tab:
.byte <(132)
.byte <(133)
.byte <(134)
.byte <(136)
.byte <(138)
.byte <(140)  ; Very hard level
overtsp_tab:
.byte <(112)
.byte <(113)
.byte <(114)
.byte <(116)
.byte <(118)
.byte <(120)  ; Very hard level

; Section delay values for each track

secdtab:
.byte <(5)
.byte <(5)
.byte <(6)
.byte <(3)
.byte <(5)
.byte <(5)
.byte <(5)

chkjmp:
LDA highlevel
CMP #6
BCC chkjm0
LDA #5
chkjm0:
STA temp1
chkjm1:
LDY temp1
LDX jmpkeys,Y
JSR check_key
BNE chkjm2
LDA temp1
STA jmpstart
JSR sndbon  ; Use bonus 'bip' to acknowledge jmp key press
chkjm2:
DEC temp1
BPL chkjm1
RTS

highlevel:
.byte <(0)
jmpstart:
.byte <(0)

jmpkeys:
.byte <($CF)
.byte <($CE)
.byte <($EE)  ; 1 2 3 keys
.byte <($ED)
.byte <($EC)
.byte <($CB)  ; 4 5 6 keys

dispchq:
LDX #$3F
dispch0:
LDA chqflag,X
STA FLAG_BASE,X
LDA chqflag+$40,X
STA FLAG_BASE+$140,X
LDA chqflag+$80,X
STA FLAG_BASE+$280,X
LDA chqflag+$C0,X
STA FLAG_BASE+$3C0,X
DEX
BPL dispch0
RTS

;\ ]
;\ PRINT"Init       from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN
