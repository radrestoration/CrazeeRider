;
; C64 port: keeps the road update from leaving bits of other bikes behind.
;
; update_road rewrites the cells at the road's edges (and the kerbs) with
; plain stores, which wipes any part of a bike drawn over them. The bike's
; next move then EORs its old image onto the clean background and leaves a
; ghost, which stays until that line of road changes again. Far bikes on a
; bend, near the kerb, did this.
;
; So for a bike near the road's edge, its cells are copied before
; update_road, and after it every cell that has changed (that update_road
; rewrote) gets the bike's image EORed back in, which is what the cell
; held before. The bike is never erased as a whole, so it does not blink.
;
.pushseg
.segment "DATA"

SNAP_SIZE = 30*5                ; the largest bike: 30 lines of 5 cells

obike_c0:       .res maxbikes   ; first cell and bottom road line of each
obike_xb:       .res maxbikes   ; bike, set by obikenewinfo
bike_snap:      .res maxbikes   ; bit 7: its cells are copied
snapbuf:        .res maxbikes*SNAP_SIZE

nb_x:           .byte 0         ; (obikenewinfo's real X)
nb_c0:          .byte 0         ; the bike being tested: first and last cell
nb_c1:          .byte 0
nb_b:           .byte 0         ; its bottom, middle and top road lines
nb_mid:         .byte 0
nb_top:         .byte 0
nb_y:           .byte 0         ; line being tested
nb_t1:          .byte 0         ; an edge's cell before and after the update
nb_t2:          .byte 0
nb_pad:         .byte 0
nb_bike:        .byte 0         ; copying and patching
nb_h:           .byte 0
nb_w:           .byte 0
nb_off:         .byte 0
nb_idx:         .byte 0
nb_row:         .byte 0

.segment "CODE"

snap_lo:
.repeat maxbikes, I
.byte <(snapbuf + I*SNAP_SIZE)
.endrep
snap_hi:
.repeat maxbikes, I
.byte >(snapbuf + I*SNAP_SIZE)
.endrep

; bikes_pre_road: after calc_track, before update_road.
bikes_pre_road:
    ldx #maxbikes-1
bpr_loop:
    lda #0
    sta bike_snap,x
    lda obike_st,x
    bpl bpr_next
    lda obike_sprheight,x
    beq bpr_next                ; nothing showing
    jsr bike_near_edge
    bcc bpr_next
    lda #$80
    sta bike_snap,x
    stx nb_bike
    jsr bike_copy
    ldx nb_bike
bpr_next:
    dex
    bpl bpr_loop
    rts

; bikes_post_road: after update_road and mount_repair.
bikes_post_road:
    ldx #maxbikes-1
bpo_loop:
    lda bike_snap,x
    bpl bpo_next
    stx nb_bike
    jsr bike_patch
    ldx nb_bike
bpo_next:
    dex
    bpl bpo_loop
    rts

; bike_setup: X = bike. temp2 = its bottom-left cell on the screen,
; temp3 = its copy buffer, temp4 = its image, nb_h lines of nb_w+1 cells.
bike_setup:
    lda obike_scrlo,x
    sta temp2
    lda obike_scrhi,x
    sta temp2+1
    lda snap_lo,x
    sta temp3
    lda snap_hi,x
    sta temp3+1
    lda obike_gralo,x
    sta temp4
    lda obike_grahi,x
    sta temp4+1
    lda obike_sprheight,x
    sta nb_h
    lda obike_wid,x
    sta nb_w
    lda obike_graoff,x
    sta nb_row                  ; where its image starts
    rts

; bike_up: temp2 one line up, as the sprite routines do.
bike_up:
    lda temp2
    and #7
    beq bu_cell
    dec temp2
    rts
bu_cell:
    lda temp2
    sec
    sbc #$39
    sta temp2
    lda temp2+1
    sbc #1
    sta temp2+1
    rts

; bike_next: temp3 one byte on.
bike_next:
    inc temp3
    bne bn_done
    inc temp3+1
bn_done:
    rts

; bike_copy: X = bike. Its cells go to its buffer, left to right, bottom
; line first.
bike_copy:
    jsr bike_setup
bc_line:
    lda #0
    sta nb_off
    ldx nb_w
    inx
bc_cell:
    ldy nb_off
    lda (temp2),y
    ldy #0
    sta (temp3),y
    jsr bike_next
    lda nb_off
    clc
    adc #8
    sta nb_off
    dex
    bne bc_cell
    jsr bike_up
    dec nb_h
    bne bc_line
    rts

; bike_patch: X = bike. A cell that is not what was copied was rewritten,
; and its part of the bike's image is gone: EOR it back in. The image is
; one byte per cell, right to left, nb_w+1 to a line.
bike_patch:
    jsr bike_setup
bpa_line:
    lda #0
    sta nb_off
    lda nb_row
    clc
    adc nb_w
    sta nb_idx                  ; the image byte of the leftmost cell
    ldx nb_w
    inx
bpa_cell:
    ldy nb_off
    lda (temp2),y
    ldy #0
    cmp (temp3),y
    beq bpa_same
    ldy nb_idx
    eor (temp4),y
    ldy nb_off
    sta (temp2),y
bpa_same:
    jsr bike_next
    dec nb_idx
    lda nb_off
    clc
    adc #8
    sta nb_off
    dex
    bne bpa_cell
    lda nb_row
    clc
    adc nb_w
    adc #1
    sta nb_row
    jsr bike_up
    dec nb_h
    bne bpa_line
    rts

; bike_near_edge: C set if bike X reaches the cells update_road writes at
; the left or right edge, on its bottom, middle or top line. Preserves X.
bike_near_edge:
    lda obike_c0,x
    sta nb_c0
    clc
    adc obike_wid,x             ; widths are cells-1
    sta nb_c1
    lda obike_xb,x
    cmp #road_height
    bcc bne_b
    lda #road_height-1
bne_b:
    sta nb_b
    sec
    sbc obike_sprheight,x
    bcc bne_t0                  ; shorter than its height: top is line 0
    clc
    adc #1
    jmp bne_t
bne_t0:
    lda #0
bne_t:
    sta nb_top
    clc
    adc nb_b
    lsr a
    sta nb_mid
    lda nb_b
    jsr line_hit
    bcs bne_done
    lda nb_mid
    jsr line_hit
    bcs bne_done
    lda nb_top
    jsr line_hit
bne_done:
    rts

; line_hit: A = road line. C set if the bike's cells touch the zone around
; either edge on that line. Preserves X.
line_hit:
    sta nb_y
    tay
    lda old_left,y
    lsr a
    lsr a
    sta nb_t1
    lda new_left,y
    lsr a
    lsr a
    sta nb_t2
    lda #1
    jsr zone_test
    bcs lh_done
    ldy nb_y
    sec
    lda old_left,y
    adc right_offset,y
    lsr a
    lsr a
    sta nb_t1
    sec
    lda new_left,y
    adc right_offset,y
    lsr a
    lsr a
    sta nb_t2
    lda #1
    jsr zone_test
lh_done:
    rts

; zone_test: the zone runs from min(nb_t1,nb_t2)-2 to max(nb_t1,nb_t2)+A
; (cells). C set if cells nb_c0..nb_c1 touch it.
zone_test:
    sta nb_pad
    lda nb_t1
    cmp nb_t2
    beq zt_no                   ; the edge has not moved a cell: only the kerb is
                                ; rewritten, which the next frame puts right
    ldy nb_t1                   ; Y = the lower, A = the higher
    lda nb_t2
    cmp nb_t1
    bcs zt_order
    ldy nb_t2
    lda nb_t1
zt_order:
    clc
    adc nb_pad
    cmp nb_c0
    bcc zt_no                   ; the zone ends left of the bike
    sty nb_t1
    lda nb_c1
    clc
    adc #2
    cmp nb_t1
    bcc zt_no                   ; the zone starts right of the bike
    sec
    rts
zt_no:
    clc
    rts

.popseg
