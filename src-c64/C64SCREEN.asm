;
; Crazee Rider C64 port - VIC-II screen setup and the C64-native
; replacement for the BBC source's xycalc (ROUT1.6502's X,Y -> screen
; address routine, removed from ROUT1.asm - see there).
;
; BBC MODE 5 (the road-view mode, confirmed against the real game) and
; C64 multicolor bitmap mode turn out to share the same basic screen
; memory shape: both are cell-interleaved, 8 consecutive bytes per
; on-screen column within an 8-scanline-tall row (this is WHY the
; existing mechanically-translated drawing code's "+8 to step to the
; next thing" loops - e.g. ROAD1.asm's poke_road - already work
; unmodified here: on the 6502, (zp),Y indexed addressing plus a
; carry-into-the-high-byte on overflow is just generic 16-bit pointer
; arithmetic, not a BBC-specific "256 = one row" assumption, so those
; loops don't care what the real row stride is). What's NOT the same:
; BBC MODE 5 packs each byte's 4 pixels in an INTERLEAVED bit order
; (pixel N's 2-bit colour index is bit(7-N) and bit(3-N), not two
; adjacent bits) - C64 multicolor just uses plain adjacent bit-pairs.
; That's purely a data-format difference, handled by the graphics
; conversion tool (tools/bbc_gfx_to_c64.py), not by this address math.
;
; Also NOT the same: screen height. BBC MODE 5 is 256 lines (32 8-line
; rows); C64's bitmap/character display is natively 200 lines (25
; 8-line rows) - there's no way to just ask VIC-II for more. CONST.asm
; has the reworked vertical layout (sky/road/dashboard proportions) -
; see its comments for the reasoning.
;
; Layout chosen here: VIC-II bank 2 ($8000-$BFFF), selected once at
; init via CIA2 and left alone - see c64.inc for the full history (bank
; 2 offset $0000 -> VIC char-ROM shadow; bank 3 offset $2000 -> CPU
; KERNAL-ROM shadow corrupting mvemybik's read-modify-write sprite
; blit; settled on bank 2 offset $2000, clear of both, with BASIC
; banked out via $01 so the CPU's own reads there see real RAM too).
; Bitmap at bank offset $2000 (absolute $A000-$BF3F, 8000 bytes = 320
; bytes/row * 25 rows), screen/colour-pointer RAM at bank offset $0000
; (absolute $8000, a 1K-aligned block that's otherwise free - the last
; 8 bytes of it, $83F8-$83FF, are the hardware sprite pointers), sprite
; data from $8400 up, all clear of the $9000-$9FFF char-ROM shadow.
; See c64.inc.

.include "c64.inc"

.segment "CODE"

; c64_screen_init: selects VIC bank 2, enables multicolor bitmap mode
; at 25 rows (200 lines), clears bitmap/screen/colour RAM. Call once,
; before anything tries to draw.
c64_screen_init:
    ; CIA2 port A bits 0-1 select the VIC-II's 16K bank (inverted:
    ; %01 = bank 2, $8000-$BFFF). Bits 2-7 are the serial bus and
    ; RS232 lines - preserve them.
    lda CIA2_PRA
    and #%11111100
    ora #%00000001
    sta CIA2_PRA

    ; Bank BASIC ROM out of the CPU's own memory map ($36: LORAM=0
    ; removes BASIC at $A000-$BFFF -> RAM, HIRAM=1 keeps KERNAL at
    ; $E000-$FFFF, CHAREN=1 keeps I/O at $D000-$DFFF). The bitmap lives
    ; at $A000-$BF3F (see c64.inc) and mvemybik's sprite blit reads it
    ; back (EOR) as well as writing it, so the CPU needs to see real
    ; RAM there, not BASIC ROM. KERNAL is left in: SIDMUSIC.asm/
    ; ATTRACTMUSIC.asm/this file's own irq_sky_split all chain to
    ; KERNAL's $EA31 for free keyboard scanning, and nothing here calls
    ; into BASIC ROM, so there's no downside to leaving it banked out
    ; permanently from here on.
    lda #$36
    sta $01

    ; $D018: screen/colour-pointer RAM at bank offset $0000 (upper
    ; nibble = 0) - bitmap at bank offset $2000 (bit 3 = 1). Low 3 bits
    ; are the character-set select, meaningless in bitmap mode.
    lda #$08
    sta VIC_MEM_SET

    ; $D011: bitmap mode (BMM) + display enabled (DEN) + 25-row/200-
    ; line mode (RSEL) + Y-scroll 3. Y-scroll must be 3, not 0: with 0
    ; the bitmap starts 3 lines above the display window, clipping its
    ; top 3 lines and leaving 3 blank lines at the bottom, and putting
    ; the sky/road colour split 3 lines off the bitmap.
    lda #%00111011
    sta VIC_CTRL1

    ; $D016: multicolor mode (MCM) + 40-column mode (CSEL) + no
    ; X-scroll.
    lda #%00011000
    sta VIC_CTRL2

    ; Placeholder colours - real per-area colours come from the
    ; converted graphics (screen/colour RAM) plus whatever raster-split
    ; accents get added later (see the BBC mode 5 palette-split note in
    ; the port planning discussion).
    lda #0
    sta VIC_BORDER
    sta VIC_BG_CLR0

    jsr csi_clear_bitmap
    jsr csi_clear_screen
    jsr csi_clear_colour

    ; COLOUR PASS - verified, not guessed, for pixel-values 1/2/3 now.
    ; Pixel-value 2 (screen RAM lower nibble): traced ROAD1.asm's
    ; draw_trk_row/init_right (the left/right off-road fill) and
    ; confirmed it's the grass/off-road area - green.
    ; Pixel-values 1 and 3 (screen RAM upper nibble / colour RAM):
    ; traced process_kerb2's left_kerb_gra lookup (UPDATE.asm) to the
    ; actual converted kerb-texture data (object-c64/O.KERBGRA) and
    ; decoded it directly (see tools/ - same technique as the mountain
    ; verification) - it's a red/white zigzag stripe pattern (960
    ; pixel-2/green, 360 pixel-1, 360 pixel-3, 240 pixel-0/background
    ; across the whole file; visually a clean diagonal zigzag, not
    ; noise). That means my original guess had 1 and 3 backwards (had
    ; screen-RAM-upper as white, colour-RAM as light grey) - corrected
    ; here: pixel-value 1 = red, pixel-value 3 = white.
    lda #$25            ; upper nibble=2(red, pixel1), lower nibble=5(green, pixel2)
    jsr csi_fill_screen
    lda #$01            ; white, pixel3
    jsr csi_fill_colour
    rts

; Clears exactly the bitmap's own 8000 bytes (320*25) from BITMAP_BASE
; ($A000-$BF3F): 31 full pages ($A000-$BEFF) plus a final partial page
; of 64 bytes ($BF00-$BF3F). Deliberately NOT rounded up to 32 full
; pages the way csi_clear_screen/csi_clear_colour round up within their
; own areas - no real hazard at this base address any more (unlike the
; old $E000 placement, which would have reached the $FFFA-$FFFF
; hardware vectors), but the exact-8000-byte behaviour is still correct
; and there's no reason to clear 192 bytes nobody uses.
csi_clear_bitmap:
    lda #0
    sta temp1
    lda #>BITMAP_BASE
    sta temp1+1
    ldx #31
    lda #0              ; the high-byte load above left A=$E0 - reload
                         ; 0 before the fill loop, or it writes $E0
                         ; everywhere instead of clearing to black
csi_cb_page:
    ldy #0
csi_cb_byte:
    sta (temp1),y
    iny
    bne csi_cb_byte
    inc temp1+1
    dex
    bne csi_cb_page
    ; final partial page: 64 bytes at temp1 (now $FF00)
    ldy #0
csi_cb_tail:
    sta (temp1),y
    iny
    cpy #64
    bne csi_cb_tail
    rts

; Clears 1024 bytes from SCN_BASE ($C000-$C3FF) - the screen/colour-
; pointer RAM block (1000 bytes used for 40*25) plus its trailing 8
; sprite-pointer bytes, zeroed as a safe starting default.
csi_clear_screen:
    lda #0
    sta temp1
    lda #>SCN_BASE
    sta temp1+1
    ldx #4
    lda #0              ; same reload-A-after-the-high-byte-load fix as
                         ; csi_clear_bitmap
csi_cs_page:
    ldy #0
csi_cs_byte:
    sta (temp1),y
    iny
    bne csi_cs_byte
    inc temp1+1
    dex
    bne csi_cs_page
    rts

; Clears 1024 bytes of real colour RAM ($D800-$DBFF) - not bank-
; switched, always here regardless of which VIC bank is selected.
; Slightly more than the 1000 bytes actually read (40*25), harmless.
csi_clear_colour:
    lda #0
    sta temp1
    lda #>CLR_BASE
    sta temp1+1
    ldx #4
    lda #0              ; same reload-A-after-the-high-byte-load fix as
                         ; csi_clear_bitmap
csi_cc_page:
    ldy #0
csi_cc_byte:
    sta (temp1),y
    iny
    bne csi_cc_byte
    inc temp1+1
    dex
    bne csi_cc_page
    rts

; csi_fill_screen/csi_fill_colour: A = fill byte. Same 1024-byte-block
; shape as csi_clear_screen/csi_clear_colour, parameterised instead of
; hardcoded to 0 - see the "rough first colour pass" in
; c64_screen_init.
csi_fill_screen:
    pha
    lda #0
    sta temp1
    lda #>SCN_BASE
    sta temp1+1
    ldx #4
    pla
csi_fs_page:
    ldy #0
csi_fs_byte:
    sta (temp1),y
    iny
    bne csi_fs_byte
    inc temp1+1
    dex
    bne csi_fs_page
    rts

csi_fill_colour:
    pha
    lda #0
    sta temp1
    lda #>CLR_BASE
    sta temp1+1
    ldx #4
    pla
csi_fc_page:
    ldy #0
csi_fc_byte:
    sta (temp1),y
    iny
    bne csi_fc_byte
    inc temp1+1
    dex
    bne csi_fc_page
    rts

; blit_mountains: one-time copy of the converted mountain graphics
; (mount_gra, defined in KERB.asm from object-c64/O.MOUNTIN) into
; bitmap row 5 (Y=40-47, the bottom of the sky, directly above the
; road which starts at ytop=48 - see CONST.asm). On the BBC this
; needed no runtime draw call at all: the graphics data was loaded
; directly at its target screen address as part of the program's own
; memory layout, so it was simply already there. C64's bitmap memory
; is a separate region from where program data loads, so an explicit
; copy is needed - this is that copy, written fresh for C64, not a
; translation of anything from the BBC source (there was nothing to
; translate).
;
; mount_gra is 512 bytes = 64 cells (a tileable 64-cell-wide repeating
; motif, confirmed by rendering it during format verification - see
; tools/verify_bbc_mode5_format.py's sibling check on this asset).
; This screen is 40 cells wide, so only the first 40 cells (one
; screen's worth) are used - the real game likely scrolls this as a
; parallax background while driving; that's not implemented here, this
; is a static backdrop for the first prototype.
blit_mountains:
    lda #<mount_gra
    sta temp1
    lda #>mount_gra
    sta temp1+1
    lda row_lo+5
    sta temp2
    lda row_hi+5
    sta temp2+1
    ldx #0
bm_cell:
    ldy #0
bm_byte:
    lda (temp1),y
    sta (temp2),y
    iny
    cpy #8
    bne bm_byte
    lda temp1
    clc
    adc #8
    sta temp1
    bcc bm_nc1
    inc temp1+1
bm_nc1:
    lda temp2
    clc
    adc #8
    sta temp2
    bcc bm_nc2
    inc temp2+1
bm_nc2:
    inx
    cpx #40
    bne bm_cell

    ; Colour for row 5: red body (screen-RAM upper nibble, pixel value
    ; 1), white snow caps (colour RAM, pixel value 3) - the same
    ; red=1/white=3 convention since cross-confirmed by decoding the
    ; kerb graphics (c64_screen_init's colour-pass comment). Mountain
    ; data doesn't use pixel-value 2 at all (confirmed when this was
    ; first verified - render showed only red/white, no green), so the
    ; $21 below's lower nibble is unused/don't-care for this row, left
    ; as-is rather than changed to match c64_screen_init's green for
    ; consistency's sake alone. Screen/colour RAM is a plain 40-bytes-
    ; per-row grid here (not cell-interleaved like the bitmap), so row
    ; 5 starts at SCN_BASE/CLR_BASE + 5*40, overriding this one row out
    ; of the uniform pass c64_screen_init otherwise applies everywhere.
mount_colour:
    lda #<(SCN_BASE+5*40)
    sta temp1
    lda #>(SCN_BASE+5*40)
    sta temp1+1
    lda #$25            ; red (pixel 1, mountains), green (pixel 2: the road's top row of grass shares this cell row)
    ldy #0
bm_screen_row:
    sta (temp1),y
    iny
    cpy #40
    bne bm_screen_row

    lda #<(CLR_BASE+5*40)
    sta temp1
    lda #>(CLR_BASE+5*40)
    sta temp1+1
    lda #1
    ldy #0
bm_colour_row:
    sta (temp1),y
    iny
    cpy #40
    bne bm_colour_row
    rts

; xycalc: C64-native replacement for the BBC original (removed from
; ROUT1.asm). Same calling convention as the routine it replaces: X =
; pixel x (0-159), Y = pixel y (0-(SCREEN_ROWS*8-1)); returns A:X =
; hi:lo of the byte address containing that pixel's 2-bit colour index
; (the caller still has to know which of the 4 pixels-per-byte it wants
; - this only locates the byte, exactly like the original did).
;
; Address = BITMAP_BASE + (y>>3)*320 + (x>>2)*8 + (y&7), computed via
; a 25-entry row-start table (row_lo/row_hi, one entry per 8-line row)
; rather than multiplying by 320 inline.
xycalc:
    stx xyc_b            ; stash original x - X gets clobbered below

    ; BBC dashboard Y coordinates (>= 200, e.g. the speed/position
    ; digits at 224) are shifted up 48 lines onto the C64's dashboard
    ; rows. Only the row lookup uses the shifted value - 48 is a
    ; multiple of 8, so the line-within-cell below is unaffected.
    tya
    cmp #200
    bcc xyc_row
    sbc #48
xyc_row:
    lsr a
    lsr a
    lsr a                 ; A = row = y>>3 (0-25)
    cmp #25
    bcc xyc_rowok
    lda #24               ; clamp: stray Y values must never index past the table
xyc_rowok:
    tax
    lda row_lo,x
    sta xyc_a
    lda row_hi,x
    sta xyc_a+1

    lda xyc_b
    lsr a
    lsr a                 ; A = col = x>>2 (0-39)
    sta xyc_b
    lda #0
    sta xyc_b+1
    asl xyc_b
    rol xyc_b+1
    asl xyc_b
    rol xyc_b+1
    asl xyc_b
    rol xyc_b+1            ; xyc_b = col*8 (16-bit, 0-312)

    lda xyc_a
    clc
    adc xyc_b
    sta xyc_a
    lda xyc_a+1
    adc xyc_b+1
    sta xyc_a+1

    tya
    and #7                 ; sub-line within the cell (0-7)
    clc
    adc xyc_a
    sta xyc_a
    bcc xyc_done
    inc xyc_a+1
xyc_done:
    ldx xyc_a
    lda xyc_a+1
    rts

; draw_hud: the static parts of the screen the BBC loader wrote
; directly: SCORE label (rows 0-1, from byte 8) and the dashboard panel.
draw_hud:
    ldx #79
dh_score:
    lda score_gra,x
    sta BITMAP_BASE+8,x
    lda score_gra+80,x
    sta BITMAP_BASE+$148,x
    dex
    bpl dh_score

    lda #<panel_gra
    sta temp1
    lda #>panel_gra
    sta temp1+1
    lda #<(BITMAP_BASE+20*320)
    sta temp2
    lda #>(BITMAP_BASE+20*320)
    sta temp2+1
    ldx #6                  ; 5 rows = 1600 bytes = 6 pages + 64
    ldy #0
dh_page:
    lda (temp1),y
    sta (temp2),y
    iny
    bne dh_page
    inc temp1+1
    inc temp2+1
    dex
    bne dh_page
dh_tail:
    lda (temp1),y
    sta (temp2),y
    iny
    cpy #64
    bne dh_tail
    rts

; bbc_to_c64: A:X = hi:lo of a BBC MODE 5 screen address ($5800-$7FFF)
; in, A:X = the matching C64 bitmap address out. Text rows 0-19 keep
; their row; the BBC's gap rows 20-23 move up 4 (C64 rows 16-19) and its
; dashboard rows 26-30 up 6 (rows 20-24), the rest clamping to the last
; row of their area. Clobbers Y, temp+2, temp+3.
bbc_to_c64:
    stx temp+2
    sec
    sbc #$58
    sta temp+3
    ldy #0
b2c_div:
    lda temp+2
    sec
    sbc #<320
    tax
    lda temp+3
    sbc #>320
    bcc b2c_done
    sta temp+3
    stx temp+2
    iny
    bne b2c_div           ; always (at most 32 rows)
b2c_done:                 ; Y = BBC row, temp+3:temp+2 = offset within row
    cpy #20
    bcc b2c_rowok         ; 0-19 keep their row
    cpy #24
    bcs b2c_not_gap
    tya
    sec
    sbc #4                ; BBC gap rows 20-23 -> C64 rows 16-19
    tay
    jmp b2c_rowok
b2c_not_gap:
    cpy #26
    bcs b2c_dash
    ldy #19               ; BBC rows 24-25 -> last gap row
    jmp b2c_rowok
b2c_dash:
    cpy #31
    bcs b2c_last
    tya
    sec
    sbc #6                ; dashboard rows 26-30 -> C64 rows 20-24
    tay
    jmp b2c_rowok
b2c_last:
    ldy #24
b2c_rowok:
    lda row_lo,y
    clc
    adc temp+2
    tax
    lda row_hi,y
    adc temp+3
    rts

; Sky colour (background, pixel-value 0) above the road, a darker
; ground colour below it - the C64-native equivalent of BBC MODE 5's
; own mid-frame palette-split trick (see the port planning
; discussion), done here with a raster IRQ toggling $D021 instead of
; BBC's VideoULA palette-register rewrite.
;
; Raster line numbers: VIC-II's 25-row (RSEL=1) display window is raster
; lines 51-250 on both PAL (6569) and NTSC (6567) - only the number of
; lines in the blanking/border before and after differs. (An earlier
; version of this used 41 for NTSC, putting the split 10 lines early.)
; Bitmap row R's first scanline is therefore at raster line
; (top_split_line)+R*8. Sky/road boundary is row 6 (ytop=48, see
; CONST.asm) -> top_split_line+48. The PAL/NTSC detection is kept so
; the line is still chosen per standard.
TOP_SPLIT_LINE_PAL  = 51
TOP_SPLIT_LINE_NTSC = 51

SKY_COLOUR  = 6              ; blue
ROAD_COLOUR = 11              ; dark grey - shared by the road and
                               ; everything below it for now (the gap/
                               ; dashboard rows have no real content
                               ; yet either)

.segment "DATA"

; 0 = next IRQ fires at the sky/road boundary (currently showing sky,
; about to switch to road); 1 = next IRQ fires at the top of the frame
; (currently showing road, about to switch back to sky for the new
; frame).
split_state:
.byte 0

; Set once by setup_sky_split from detect_video_standard; read by
; irq_sky_split every time it re-arms for the top-of-frame line, since
; that's the one line number PAL/NTSC actually disagree on here (the
; sky/road line is just top_split_line+48, recomputed at setup time
; below instead of stored separately).
top_split_line:
.byte 0

; Raster line where the road colour must start (top_split_line + 48),
; the line before it (what the IRQ handler waits for), and how many
; lines before the road line the IRQ is armed.
road_line:
.byte 0
road_wait:
.byte 0
SPLIT_LEAD = 3
.segment "CODE"

; setup_sky_split: installs the raster IRQ described above. Call once,
; after all static drawing is done, then cli.
;
; CORRECTED: this used to claim no CIA1-disable was needed since this
; is "the only interrupt source active" on this diagnostic path - that
; was wrong. CIA1 Timer A generates the KERNAL jiffy-clock IRQ by
; default REGARDLESS of what this code installs; it was never actually
; disabled anywhere on this path, so it kept firing (~60/sec) through
; the same $0314 vector this overwrites. irq_sky_split never acked
; CIA1's own interrupt source ($DC0D) - only VIC_IRQ - so that IRQ
; never cleared, and a level-triggered, un-acked IRQ re-fires
; immediately after every RTI: the handler was re-entering constantly
; instead of twice a frame, which reads as the whole screen flickering
; (reported after the first real test). Same CIA1-disable sequence
; sid_music_init already uses, just missing here.
setup_sky_split:
    lda #$7F
    sta $DC0D
    lda $DC0D

    jsr detect_video_standard   ; shared with SIDMUSIC.asm; A=1 PAL, A=0 NTSC
    sta top_split_line          ; stash immediately - detect_video_standard's
                                 ; own trailing PLP clobbers Z right after
                                 ; return, so re-test the stored copy, not A
    lda top_split_line
    bne sss_pal
sss_ntsc:
    lda #TOP_SPLIT_LINE_NTSC
    jmp sss_picked
sss_pal:
    lda #TOP_SPLIT_LINE_PAL
sss_picked:
    sta top_split_line

    lda #0
    sta split_state
    lda #SKY_COLOUR
    sta VIC_BG_CLR0

    clc
    lda top_split_line
    adc #48                     ; ytop (CONST.asm) - sky/road boundary row*8
    sta road_line
    sec
    sbc #1
    sta road_wait
    lda road_line
    sec
    sbc #SPLIT_LEAD
    sta VIC_RASTER
    lda VIC_CTRL1
    and #$7F
    sta VIC_CTRL1
    lda #$01
    sta VIC_IRQ_EN

    lda #<irq_sky_split
    sta IRQVec
    lda #>irq_sky_split
    sta IRQVec+1

    lda #$FF
    sta VIC_IRQ
    rts

irq_sky_split:
    pha
    txa
    pha
    tya
    pha

    lda #$FF
    sta VIC_IRQ

    lda split_state
    bne iss_to_sky

iss_to_road:
    ; The $D021 write must not happen while the beam is drawing
    ; background pixels: on many VIC-II revisions a colour-register write
    ; flashes a one-pixel light-grey dot at the write cycle (the "grey
    ; dot bug"). The IRQ fires SPLIT_LEAD lines early (entry latency is
    ; over a line), so wait for the start of the line BEFORE the split,
    ; then burn cycles so the write lands in that line's right border /
    ; the next line's left border (cycles ~55-78 of a line, where no
    ; background shows). The wait loop has ~10 cycles of jitter, which
    ; the window absorbs.
iss_wait:
    lda VIC_RASTER
    cmp road_wait
    bne iss_wait
    ldx #8
iss_delay:
    dex
    bne iss_delay               ; 41 cycles in all
    lda #ROAD_COLOUR
    sta VIC_BG_CLR0
    lda top_split_line          ; next IRQ: top of the frame, in the border
    sec
    sbc #10
    sta VIC_RASTER
    lda #1
    sta split_state
    jmp iss_done

iss_to_sky:
    lda #SKY_COLOUR
    sta VIC_BG_CLR0
    lda road_line
    sec
    sbc #SPLIT_LEAD
    sta VIC_RASTER
    lda #0
    sta split_state
    jsr music_tick              ; once per frame, while the beam is still above the display

iss_done:
    pla
    tay
    pla
    tax
    pla
    jmp $EA81                   ; KERNAL register-restore + RTI (not $EA31 - see SIDMUSIC.asm)

.segment "RODATA"

SCREEN_ROWS = 25

row_lo:
.repeat SCREEN_ROWS, I
    .byte <(BITMAP_BASE + I*320)
.endrep
row_hi:
.repeat SCREEN_ROWS, I
    .byte >(BITMAP_BASE + I*320)
.endrep
