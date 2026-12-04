;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"CONST"

road_height=80
leftx=0
rightx=159-leftx

; Reworked vertical layout for C64's native 200-line display (BBC MODE
; 5 is 256 lines - there's no VIC-II equivalent of just asking for
; more; open-border/raster tricks exist but are fragile demo-scene
; techniques, not worth the risk for a first port - see the port
; planning discussion). Original BBC layout (Y increases downward,
; 0=top): sky/mountains Y0-79 (80px), road Y80-159 (80px, road_height),
; gap/other-bikes-visible-area Y160-206 (47px), dashboard Y207-255
; (49px) - 256px total.
;
; Reflowed to 200px by keeping road_height FULLY unchanged (most
; gameplay-critical, the perspective feel depends on it) and trimming
; the rest, biggest cut to the least gameplay-critical area (sky):
; sky 80->48px, road 80px unchanged, gap 47->32px, dashboard 49->40px.
; 48+80+32+40 = 200. All boundaries land on multiples of 8 (whole
; character rows), matching C64 bitmap addressing - no partial-row
; headaches. This split is a judgement call, not a verified fact -
; expect to revisit once it's actually visible on screen.
;
; ytop=47, ybase=126 (bottom of road, 47+80-1), consoletop=160.
; The road is one line higher than the cell-row boundary (48): road row
; 0 is just the tip, a full-width strip of grass with no road in it, and
; at 48 it showed as a green line under the mountains. At 47 it shares
; the mountains' last line instead (the mountain redraw leaves that
; line alone - see proc_mount in ROUT1.asm).
ybase=126
ytop=ybase-(road_height-1)
consoletop=160

; pantopy is in the bikes' own coordinates: obike_y is the sprite's base
; relative to the top of the road (screen Y = obike_y + ytop), so the
; panel top (screen line consoletop) is consoletop-ytop. The BBC value
; is 207-80 = 127. An earlier version of this port used 95 (ybase-32,
; mistaking it for a screen coordinate), which clipped the bottoms off
; every bike lower than that while still well above the panel.
pantopy=consoletop-ytop  ;\ :REM top of control panel 'Y' coord. minus 1 from top of road

centre=80

maxspeed=150

; RESOLVED (was flagged as ambiguous during the ymin/ymax work - two
; different usages, only one understood at the time). Traced collme
; (OBIKES4.asm): "LDA #myy; SEC; SBC obike_y,X" computes a straight
; |myy - obike_y| distance for a collision threshold - confirming myy
; ALONE is meant to be on the exact same logical Y-scale as obike_y/
; ymin/ymax, which are already correctly rescaled for the 200-line
; layout. So myy itself needs no change. The separate "myy+ytop"
; usage (BIKES.asm's mvemybik/shwmybik, 3 sites) is a DIFFERENT,
; display-only computation - the player's own bike sprite is always
; drawn at a fixed on-screen position near the dashboard, independent
; of this logical collision-space value - not a second meaning of myy
; that also needs rescaling, just a separate screen-position constant
; that happens to be built from the same base value. It's not broken
; (164, staying safely within the dashboard rows), just not
; necessarily the ideal pixel position - that's a visual call I can't
; make without seeing it rendered.
; Player's bike base line is myy+ytop = 159, the line just above the
; dashboard panel (consoletop): the rear tyre used to run into the panel.
myy=112

;\ REM size of sprite graphics for sizes 0 to 3
spsiz=5*30
spsiz1=4*24
spsiz2=3*18
spsiz3=2*12


maxbikes=5  ;\ :REM max. no. of other bikes allowed on screen together
obikesracing=59  ;\ :REM no. of other bikes in race
maxstep=5  ;\ :REM max. no of pixels the bike moves up/down, was 3 then 4
obatstart=4  ;\ :REM no. of other bikes at start line

; REVIEWED: traced through OBIKES.asm/OBIKES3.asm/OBIKES4.asm.
; obike_y (what ymin/ymax bound) IS compared directly as a literal
; screen-Y coordinate (e.g. "LDA obike_y,X; CMP #ymin; BCS ...; JMP
; obike3 ; Off top of screen" in OBIKES.asm, and ymin is used directly
; as a spawn-Y when a new distant bike is added at the top of the
; screen) - so these genuinely are framebuffer rows, same category as
; ybase/ytop. The original's ymin(23) sits 57px ABOVE its own
; ytop(80) on purpose - real "vanishing point" headroom so distant
; bikes can appear above where the road itself visually starts, before
; growing/descending as they approach. That 57px offset doesn't fit
; the new, much-shorter sky band (only 48px total, rows 0-5) -
; subtracting it from the new ytop(48) would go negative. Scaled
; proportionally instead, by the same 200/256 ratio the whole vertical
; reflow uses (not an arbitrary clamp to 0): ymin 23->18, ymax
; 162->127 (this lands exactly on the new ybase - the original's ymax
; was ybase+3, a few px of slack past the road's bottom edge, which
; this loses, but the real content is "off the bottom of the visible
; road", still a coherent definition either way).
; xmin/xmax/xmiddle are untouched: these bound 'xoff' (horizontal bike
; offset), and the reflow is vertical-only - screen width is still 160
; either side, so there's nothing here that needs rescaling.
ymin=18  ;\ :REM min Y value for bike, was 26, was 23 (BBC 256-line)
ymax=127  ;\ :REM If bike Y>= to this it's out of bounds, was 166, was 162 (BBC 256-line)
xmin=19  ;\ :REM Min. acceptable xoff at 'ymax'
xmax=140  ;\ :REM Max. acceptable xoff at 'ymax'
xmiddle=59  ;\ :REM 'xoff' value at 'ymin' - BBC 75; with the C64 sprite/road alignment 75 made distant bikes converge ~16px right of the road centre


; charset and hsbase are labels now (KERB.asm) - the BBC's fixed
; $800-$127 address would land inside this program's own code on C64.

; osasci/osbyte/oswrch/osword/osrdch: on the BBC these are fixed OS entry
; vectors ($FFE3 etc). On C64 there's no equivalent OS, so these are
; instead real labels pointing at stub routines - see c64_stubs.asm.

;\ PAGE=PG%
;\ RETURN
