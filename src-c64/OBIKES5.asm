;
; C64 port: keeps the road update from leaving bits of other bikes behind.
;
; update_road rewrites the cells at the road's edges (and the kerbs) with
; plain stores, which wipes any part of a bike drawn over them. The bike's
; next move then EORs its old image onto the clean background and leaves a
; ghost, which stays until that line of road changes again. Far bikes on a
; bend, near the kerb, did this.
;
; So a bike near the road's edge is erased (EOR) before update_road and
; drawn again (EOR) after it, which is the same as the bike never having
; been there for the update. Bikes in the middle of the road are not
; touched.
;

.pushseg
.segment "DATA"

obike_c0:       .res maxbikes   ; first cell and bottom road line of each
obike_xb:       .res maxbikes   ; bike, set by obikenewinfo
bike_erased:    .res maxbikes   ; bit 7: erased, to be drawn again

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

.segment "CODE"

; bikes_pre_road: after calc_track, before update_road.
bikes_pre_road:
    ldx #maxbikes-1
bpr_loop:
    lda obike_st,x
    bpl bpr_next
    lda obike_sprheight,x
    beq bpr_next                ; nothing showing
    jsr bike_near_edge
    bcc bpr_next
    lda #$80
    sta bike_erased,x
    jsr bike_put
bpr_next:
    dex
    bpl bpr_loop
    rts

; bikes_post_road: after update_road.
bikes_post_road:
    ldx #maxbikes-1
bpo_loop:
    lda bike_erased,x
    bpl bpo_next
    lda #0
    sta bike_erased,x
    jsr bike_put
bpo_next:
    dex
    bpl bpo_loop
    rts

; bike_put: EOR bike X onto the screen exactly as it was last drawn, as
; calc_spinfo does to erase it. Preserves X.
bike_put:
    txa
    pha
    jsr dload_info
    lda sprheight
    beq bp_done
    lda grahold
    jsr put_sprite
bp_done:
    pla
    tax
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
    lda #3
    jsr zone_test
lh_done:
    rts

; zone_test: the zone runs from min(nb_t1,nb_t2)-3 to max(nb_t1,nb_t2)+A
; (cells). C set if cells nb_c0..nb_c1 touch it.
zone_test:
    sta nb_pad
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
    adc #3
    cmp nb_t1
    bcc zt_no                   ; the zone starts right of the bike
    sec
    rts
zt_no:
    clc
    rts

.popseg
