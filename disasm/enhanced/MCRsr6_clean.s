; da65 V2.18 - Git 555282497
; Created:    2026-10-15 06:55:00
; Input file: raw/36_MCRsr6
; Page:       1


        .setcpu "6502"

; ----------------------------------------------------------------------------
L0392           := $0392
L078A           := $078A
L082E           := $082E
L083B           := $083B
L0992           := $0992
L1402           := $1402
L143B           := $143B
L1680           := $1680
L183B           := $183B
L1C94           := $1C94
L1D02           := $1D02
L201F           := $201F
L203B           := $203B
L2088           := $2088
L3B94           := $3B94
L5F90           := $5F90
L7290           := $7290
L9F90           := $9F90
LDF88           := $DF88
LFD80           := $FD80
LFE88           := $FE88
; ----------------------------------------------------------------------------
; 4 entry points, 3 bytes each (JMP addr)
jumptable:
L8002           := * + 2
        jmp     entry_init_silence              ; 8000

; ----------------------------------------------------------------------------
L8004           := * + 1
        jmp     entry_init_voices               ; 8003

; ----------------------------------------------------------------------------
        jmp     entry_frame_tick                ; 8006

; ----------------------------------------------------------------------------
        jmp     entry_4                         ; 8009

; ----------------------------------------------------------------------------
work_y: brk                                     ; 800C
work_x: brk                                     ; 800D
work_a: brk                                     ; 800E
; 52 words in 4 groups of 13 ($86xx/$89xx/$8Cxx/$8Fxx) - per-channel 13-entry COMMAND-opcode jump tables, selected by stream_read_event's computed JMP indirect for opcodes $80,$82,...,$98
ptr_table_1:
        .addr   L8669                           ; 800F
        .addr   L8660                           ; 8011
        .addr   L868E                           ; 8013
        .addr   L865A                           ; 8015
        .addr   L8680                           ; 8017
        .addr   L863C                           ; 8019
        .addr   L86A2                           ; 801B
        .addr   L8687                           ; 801D
        .addr   L864A                           ; 801F
        .addr   L86B6                           ; 8021
        .addr   L86D5                           ; 8023
        .addr   L8694                           ; 8025
        .addr   L86A8                           ; 8027
        .addr   L8978                           ; 8029
        .addr   L896C                           ; 802B
        .addr   L899D                           ; 802D
        .addr   L8966                           ; 802F
        .addr   L898F                           ; 8031
        .addr   L8948                           ; 8033
        .addr   L89B1                           ; 8035
        .addr   L8996                           ; 8037
        .addr   L8956                           ; 8039
        .addr   L89C5                           ; 803B
        .addr   L89E4                           ; 803D
        .addr   L89A3                           ; 803F
        .addr   L89B7                           ; 8041
        .addr   L8C87                           ; 8043
        .addr   L8C7B                           ; 8045
        .addr   L8CAC                           ; 8047
        .addr   L8C75                           ; 8049
        .addr   L8C9E                           ; 804B
        .addr   L8C57                           ; 804D
        .addr   L8CC0                           ; 804F
        .addr   L8CA5                           ; 8051
        .addr   L8C65                           ; 8053
        .addr   L8CD4                           ; 8055
        .addr   L8CF3                           ; 8057
        .addr   L8CB2                           ; 8059
        .addr   L8CC6                           ; 805B
        .addr   L8F96                           ; 805D
        .addr   L8F8A                           ; 805F
        .addr   L8FBB                           ; 8061
        .addr   L8F84                           ; 8063
        .addr   L8FAD                           ; 8065
        .addr   L8F66                           ; 8067
        .addr   L8FCF                           ; 8069
        .addr   L8FB4                           ; 806B
        .addr   L8F74                           ; 806D
        .addr   L8FE3                           ; 806F
        .addr   L9002                           ; 8071
        .addr   L8FC1                           ; 8073
        .addr   L8FD5                           ; 8075
; ----------------------------------------------------------------------------
; jump-table slot 2 - the real music tick, driven by MCRMod's User-VIA Timer2 IRQ, NOT vsync
entry_frame_tick:
        sta     work_a                          ; 8077
        sty     work_y                          ; 807A
        stx     work_x                          ; 807D
        jsr     L808F                           ; 8080
        jsr     L8529                           ; 8083
        jsr     L8835                           ; 8086
        jsr     L8B44                           ; 8089
        jmp     L8E53                           ; 808C

; ----------------------------------------------------------------------------
L808F:  jsr     L83E7                           ; 808F
L8092:  jsr     L86F2                           ; 8092
        .byte   $20                             ; 8095
L8096:  ora     ($8A,x)                         ; 8096
        .byte   $4C                             ; 8098
L8099:  bpl     $8028                           ; 8099
; jump-table slot 3 - calls entry_frame_tick's first sub-call twice; never seen called from MCRider via a literal JSR
entry_4:jsr     L808F                           ; 809B
        dec     L80AC                           ; 809E
        bne     entry_4                         ; 80A1
L80A3:  jsr     L808F                           ; 80A3
        dec     L80AC                           ; 80A6
        bne     L80A3                           ; 80A9
        rts                                     ; 80AB

; ----------------------------------------------------------------------------
L80AC:  brk                                     ; 80AC
; jump-table slot 0 - mutes all 4 SN76489 channels (3 tone + noise) via standard reg1/3/5/7 = atten regs
entry_init_silence:
        ldx     #$07                            ; 80AD
L80AF:  txa                                     ; 80AF
        asl     a                               ; 80B0
        asl     a                               ; 80B1
        asl     a                               ; 80B2
        asl     a                               ; 80B3
        ora     #$8F                            ; 80B4
        jsr     via_send_byte                   ; 80B6
        dex                                     ; 80B9
        dex                                     ; 80BA
        bpl     L80AF                           ; 80BB
        lda     #$00                            ; 80BD
        sta     ch_atten_shadow0                ; 80BF
        sta     ch_atten_shadow1                ; 80C2
        sta     ch_atten_shadow2                ; 80C5
        sta     ch_atten_shadow3                ; 80C8
        rts                                     ; 80CB

; ----------------------------------------------------------------------------
; looks up L9AD0 attenuation table, sends via via_send_byte
set_channel_atten:
        stx     L82A4                           ; 80CC
        lsr     a                               ; 80CF
        lsr     a                               ; 80D0
        lsr     a                               ; 80D1
        lsr     a                               ; 80D2
        clc                                     ; 80D3
        adc     work_y                          ; 80D4
        tax                                     ; 80D7
        lda     L9AD0,x                         ; 80D8
        ldy     work_a                          ; 80DB
        bmi     L80E2                           ; 80DE
        lda     #$00                            ; 80E0
L80E2:  eor     #$0F                            ; 80E2
        ora     L82A4                           ; 80E4
        bne     via_send_byte                   ; 80E7
L80E9:  sta     L82A4                           ; 80E9
        txa                                     ; 80EC
        and     #$0F                            ; 80ED
        ora     L82A4                           ; 80EF
        jsr     via_send_byte                   ; 80F2
        txa                                     ; 80F5
        sty     L82A4                           ; 80F6
        ror     L82A4                           ; 80F9
        ror     a                               ; 80FC
        ror     L82A4                           ; 80FD
        ror     a                               ; 8100
        lsr     a                               ; 8101
        lsr     a                               ; 8102
; direct SN76489 write via System VIA ($FE40/$FE41/$FE43) - bypasses OSWORD entirely
via_send_byte:
        php                                     ; 8103
        sei                                     ; 8104
        pha                                     ; 8105
        lda     #$FF                            ; 8106
        sta     $FE43                           ; 8108
        pla                                     ; 810B
        sta     $FE41                           ; 810C
        lda     #$00                            ; 810F
        sta     $FE40                           ; 8111
        nop                                     ; 8114
        nop                                     ; 8115
        nop                                     ; 8116
        nop                                     ; 8117
        nop                                     ; 8118
        nop                                     ; 8119
        lda     #$08                            ; 811A
        sta     $FE40                           ; 811C
        plp                                     ; 811F
        rts                                     ; 8120

; ----------------------------------------------------------------------------
; jump-table slot 1 - called with Y=7 from MCRider; zeroes per-channel state, reloads the 4 stream pointer pairs from the L829B/L829C reset table
entry_init_voices:
        ldx     #$07                            ; 8121
        lda     #$00                            ; 8123
        sta     ch_state0                       ; 8125
        sta     ch_state1                       ; 8128
        sta     ch_state2                       ; 812B
        sta     ch_state3                       ; 812E
L8131:  lda     #$01                            ; 8131
        sta     ch_ticks_remaining,x            ; 8133
        lda     #$07                            ; 8136
        sta     ch_counter2,x                   ; 8138
        lda     L829C,y                         ; 813B
        sta     $80,y                           ; 813E
        lda     L829B,y                         ; 8141
        sta     $7F,y                           ; 8144
        lda     #$00                            ; 8147
        sta     L82AF,x                         ; 8149
        dey                                     ; 814C
        dey                                     ; 814D
        dex                                     ; 814E
        bpl     L8131                           ; 814F
        rts                                     ; 8151

; ----------------------------------------------------------------------------
L8152:  lda     L82CF                           ; 8152
        sta     L82C9                           ; 8155
        lda     L82D0                           ; 8158
        sta     L82CA                           ; 815B
L815E:  lda     L82BB                           ; 815E
        sta     L82CB                           ; 8161
        lda     L82BC                           ; 8164
        sta     L82CC                           ; 8167
        lda     L82BD                           ; 816A
        sta     L82CD                           ; 816D
        lda     L82BE                           ; 8170
        sta     L82CE                           ; 8173
        ldy     L82CA                           ; 8176
        ldx     L82C9                           ; 8179
        lda     #$FC                            ; 817C
        rts                                     ; 817E

; ----------------------------------------------------------------------------
L817F:  lda     L82EE                           ; 817F
        sta     L82E8                           ; 8182
        lda     L82EF                           ; 8185
        sta     L82E9                           ; 8188
L818B:  lda     L82DA                           ; 818B
        sta     L82EA                           ; 818E
        lda     L82DB                           ; 8191
        sta     L82EB                           ; 8194
        lda     L82DC                           ; 8197
        sta     L82EC                           ; 819A
        lda     L82DD                           ; 819D
        sta     L82ED                           ; 81A0
        ldy     L82E9                           ; 81A3
        ldx     L82E8                           ; 81A6
        lda     #$FC                            ; 81A9
        rts                                     ; 81AB

; ----------------------------------------------------------------------------
L81AC:  lda     L830D                           ; 81AC
        sta     L8307                           ; 81AF
        lda     L830E                           ; 81B2
        sta     L8308                           ; 81B5
L81B8:  lda     L82F9                           ; 81B8
        sta     L8309                           ; 81BB
        lda     L82FA                           ; 81BE
        sta     L830A                           ; 81C1
        lda     L82FB                           ; 81C4
        sta     L830B                           ; 81C7
        lda     L82FC                           ; 81CA
        sta     L830C                           ; 81CD
        ldy     L8308                           ; 81D0
        ldx     L8307                           ; 81D3
        lda     #$FC                            ; 81D6
        rts                                     ; 81D8

; ----------------------------------------------------------------------------
L81D9:  lda     L832C                           ; 81D9
        sta     L8326                           ; 81DC
        lda     L832D                           ; 81DF
        sta     L8327                           ; 81E2
L81E5:  lda     L8318                           ; 81E5
        sta     L8328                           ; 81E8
        lda     L8319                           ; 81EB
        sta     L8329                           ; 81EE
        lda     L831A                           ; 81F1
        sta     L832A                           ; 81F4
        lda     L831B                           ; 81F7
        sta     L832B                           ; 81FA
        ldy     L8327                           ; 81FD
        ldx     L8326                           ; 8200
        lda     #$FC                            ; 8203
        rts                                     ; 8205

; ----------------------------------------------------------------------------
; 58-entry chromatic SN76489 tone-period table, low byte (pair with pitch_table_hi) - CONFIRMED: period[i]|,hi[i]<<8 is monotonic descending with ratio 0.9437-0.9468 per step, i.e. real semitones (2^-1/12=0.94387); period[0]=1012 (lowest note) down to perio
pitch_table_lo:
        .byte   $F4,$BB,$85,$53,$23,$F6,$CB,$A3 ; 8206
        .byte   $7D,$59,$38,$18,$FA,$DD,$C2,$A9 ; 820E
        .byte   $91,$7B,$65,$51,$3E,$2C,$1C,$0C ; 8216
        .byte   $FD,$EE,$E1,$D4,$C8,$BD,$B2,$A8 ; 821E
        .byte   $9F,$96,$8E,$86,$7E,$77,$70,$6A ; 8226
        .byte   $64,$5E,$59,$54,$4F,$4B,$47,$43 ; 822E
        .byte   $3F,$3B,$38,$35,$32,$2F,$2C,$2A ; 8236
        .byte   $27,$25,$00                     ; 823E
; the above table's high byte (0-3, since periods top out at 1012)
pitch_table_hi:
        .byte   $03,$03,$03,$03,$03,$02,$02,$02 ; 8241
        .byte   $02,$02,$02,$02,$01,$01,$01,$01 ; 8249
        .byte   $01,$01,$01,$01,$01,$01,$01,$01 ; 8251
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 8259
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 8261
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 8269
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 8271
        .byte   $00,$00                         ; 8279
; 31 entries, value = index*3 - converts a stream duration-class byte into engine-ticks
duration_table_x3:
        .byte   $00,$03,$06,$09,$0C,$0F,$12,$15 ; 827B
        .byte   $18,$1B,$1E,$21,$24,$27,$2A,$2D ; 8283
        .byte   $30,$33,$36,$39,$3C,$3F,$42,$45 ; 828B
        .byte   $48,$4B,$4E,$51,$54,$57,$5A     ; 8293
; ----------------------------------------------------------------------------
        .byte   $01                             ; 829A
L829B:  rts                                     ; 829B

; ----------------------------------------------------------------------------
L829C:  ora     $FC91,x                         ; 829C
        .byte   $92                             ; 829F
        .byte   $D7                             ; 82A0
        sty     $1E,x                           ; 82A1
        .byte   $97                             ; 82A3
L82A4:  brk                                     ; 82A4
L82A5:  brk                                     ; 82A5
        brk                                     ; 82A6
; CONFIRMED (traced entry_init_voices in the emulator): really only a 4-byte array, one per real channel 0-3 - 'ticks until next stream event' countdown, decremented at each channel's own hardcoded copy of L83E7. entry_init_voices's reset loop runs x=7..0 (
ch_ticks_remaining:
        brk                                     ; 82A7
L82A8:  brk                                     ; 82A8
L82A9:  brk                                     ; 82A9
L82AA:  brk                                     ; 82AA
; CONFIRMED: true 4-byte array, one per channel - the per-channel CALL/LOOP-START pattern-nesting depth counter (starts at 7, decremented on CALL/LOOP-START push, incremented on RETURN pop) - see ch_ret_lo/ch_ret_hi/ch_loop_n below.
ch_counter2:
        brk                                     ; 82AB
L82AC:  brk                                     ; 82AC
L82AD:  brk                                     ; 82AD
L82AE:  brk                                     ; 82AE
L82AF:  brk                                     ; 82AF
L82B0:  brk                                     ; 82B0
L82B1:  brk                                     ; 82B1
L82B2:  brk                                     ; 82B2
L82B3:  .byte   $FF                             ; 82B3
L82B4:  .byte   $FF                             ; 82B4
L82B5:  .byte   $11                             ; 82B5
L82B6:  brk                                     ; 82B6
L82B7:  brk                                     ; 82B7
L82B8:  .byte   $EE                             ; 82B8
L82B9:  dey                                     ; 82B9
L82BA:  brk                                     ; 82BA
L82BB:  brk                                     ; 82BB
L82BC:  brk                                     ; 82BC
L82BD:  .byte   $66                             ; 82BD
L82BE:  brk                                     ; 82BE
L82BF:  brk                                     ; 82BF
L82C0:  brk                                     ; 82C0
L82C1:  brk                                     ; 82C1
L82C2:  brk                                     ; 82C2
L82C3:  .byte   $70                             ; 82C3
L82C4:  brk                                     ; 82C4
L82C5:  brk                                     ; 82C5
L82C6:  brk                                     ; 82C6
L82C7:  .byte   $80                             ; 82C7
; per-channel mute/attenuation shadow, 1 of 4, stride 0x1F=31 bytes - zeroed by entry_init_silence
ch_atten_shadow0:
        .byte   $F0                             ; 82C8
L82C9:  brk                                     ; 82C9
L82CA:  brk                                     ; 82CA
L82CB:  brk                                     ; 82CB
L82CC:  .byte   $80                             ; 82CC
L82CD:  .byte   $F0                             ; 82CD
L82CE:  brk                                     ; 82CE
L82CF:  brk                                     ; 82CF
L82D0:  brk                                     ; 82D0
L82D1:  .byte   $80                             ; 82D1
L82D2:  .byte   $F0                             ; 82D2
L82D3:  brk                                     ; 82D3
L82D4:  brk                                     ; 82D4
L82D5:  brk                                     ; 82D5
L82D6:  .byte   $80                             ; 82D6
L82D7:  .byte   $F0                             ; 82D7
L82D8:  brk                                     ; 82D8
L82D9:  brk                                     ; 82D9
L82DA:  brk                                     ; 82DA
L82DB:  brk                                     ; 82DB
L82DC:  .byte   $70                             ; 82DC
L82DD:  brk                                     ; 82DD
L82DE:  brk                                     ; 82DE
L82DF:  brk                                     ; 82DF
L82E0:  brk                                     ; 82E0
L82E1:  brk                                     ; 82E1
L82E2:  brk                                     ; 82E2
L82E3:  brk                                     ; 82E3
L82E4:  brk                                     ; 82E4
L82E5:  brk                                     ; 82E5
L82E6:  brk                                     ; 82E6
ch_atten_shadow1:
        .byte   $4E                             ; 82E7
L82E8:  brk                                     ; 82E8
L82E9:  brk                                     ; 82E9
L82EA:  brk                                     ; 82EA
L82EB:  brk                                     ; 82EB
L82EC:  .byte   $AE                             ; 82EC
L82ED:  brk                                     ; 82ED
L82EE:  brk                                     ; 82EE
L82EF:  brk                                     ; 82EF
L82F0:  brk                                     ; 82F0
L82F1:  .byte   $4E                             ; 82F1
L82F2:  brk                                     ; 82F2
L82F3:  brk                                     ; 82F3
L82F4:  brk                                     ; 82F4
L82F5:  brk                                     ; 82F5
L82F6:  .byte   $AE                             ; 82F6
L82F7:  brk                                     ; 82F7
L82F8:  brk                                     ; 82F8
L82F9:  brk                                     ; 82F9
L82FA:  brk                                     ; 82FA
L82FB:  .byte   $4E                             ; 82FB
L82FC:  brk                                     ; 82FC
L82FD:  brk                                     ; 82FD
L82FE:  brk                                     ; 82FE
L82FF:  brk                                     ; 82FF
L8300:  .byte   $AE                             ; 8300
L8301:  brk                                     ; 8301
L8302:  brk                                     ; 8302
L8303:  brk                                     ; 8303
L8304:  dey                                     ; 8304
L8305:  .byte   $4E                             ; 8305
ch_atten_shadow2:
        .byte   $22                             ; 8306
L8307:  brk                                     ; 8307
L8308:  brk                                     ; 8308
L8309:  dey                                     ; 8309
L830A:  .byte   $AE                             ; 830A
L830B:  .byte   $22                             ; 830B
L830C:  brk                                     ; 830C
L830D:  brk                                     ; 830D
L830E:  dey                                     ; 830E
L830F:  .byte   $5E                             ; 830F
L8310:  .byte   $32                             ; 8310
L8311:  brk                                     ; 8311
L8312:  brk                                     ; 8312
L8313:  .byte   $CC                             ; 8313
L8314:  .byte   $BE                             ; 8314
L8315:  .byte   $76                             ; 8315
L8316:  brk                                     ; 8316
L8317:  brk                                     ; 8317
L8318:  .byte   $CC                             ; 8318
L8319:  .byte   $F1                             ; 8319
L831A:  .byte   $77                             ; 831A
L831B:  brk                                     ; 831B
L831C:  brk                                     ; 831C
L831D:  dey                                     ; 831D
L831E:  .byte   $1F                             ; 831E
L831F:  .byte   $33                             ; 831F
L8320:  brk                                     ; 8320
L8321:  brk                                     ; 8321
L8322:  dey                                     ; 8322
L8323:  .byte   $1F                             ; 8323
L8324:  .byte   $33                             ; 8324
ch_atten_shadow3:
        brk                                     ; 8325
L8326:  brk                                     ; 8326
L8327:  dey                                     ; 8327
L8328:  .byte   $FF                             ; 8328
L8329:  .byte   $33                             ; 8329
L832A:  brk                                     ; 832A
L832B:  brk                                     ; 832B
L832C:  brk                                     ; 832C
L832D:  .byte   $FF                             ; 832D
L832E:  .byte   $11                             ; 832E
L832F:  brk                                     ; 832F
L8330:  brk                                     ; 8330
L8331:  brk                                     ; 8331
L8332:  .byte   $FF                             ; 8332
L8333:  .byte   $11                             ; 8333
L8334:  brk                                     ; 8334
L8335:  brk                                     ; 8335
L8336:  brk                                     ; 8336
L8337:  .byte   $0F                             ; 8337
L8338:  .byte   $01                             ; 8338
L8339:  brk                                     ; 8339
L833A:  brk                                     ; 833A
L833B:  brk                                     ; 833B
; per-channel state, 1 of 4, stride 0x2E=46 bytes - zeroed by entry_init_voices
ch_state0:
        .byte   $FF                             ; 833C
L833D:  .byte   $11                             ; 833D
L833E:  brk                                     ; 833E
L833F:  brk                                     ; 833F
L8340:  .byte   $02                             ; 8340
L8341:  .byte   $FF                             ; 8341
L8342:  .byte   $19                             ; 8342
L8343:  brk                                     ; 8343
L8344:  brk                                     ; 8344
; 8-slot array indexed by ch_counter2 - loop-start's saved param1 (N), read back by LOOP-END ($94) as the countdown; semantics of how/when it seeds the live countdown not fully nailed by static reading, but emulation (disasm/tools/run_mcrsr6.py) confirms th
ch_loop_n:
        .byte   $46                             ; 8345
L8346:  .byte   $FF                             ; 8346
        eor     a:$00,x                         ; 8347
        inc     $FFFF                           ; 834A
; 8-slot array indexed by ch_counter2 - low byte of the return/loop-back stream address pushed by CALL ($80)/LOOP-START ($92)/CALL+transpose ($82)
ch_ret_lo:
        brk                                     ; 834D
L834E:  brk                                     ; 834E
        cpy     $77FF                           ; 834F
        brk                                     ; 8352
        brk                                     ; 8353
        dey                                     ; 8354
; high byte counterpart of ch_ret_lo
ch_ret_hi:
        .byte   $11                             ; 8355
L8356:  .byte   $33                             ; 8356
        brk                                     ; 8357
        brk                                     ; 8358
        dey                                     ; 8359
        brk                                     ; 835A
        .byte   $22                             ; 835B
        brk                                     ; 835C
L835D:  brk                                     ; 835D
L835E:  brk                                     ; 835E
L835F:  .byte   $E0                             ; 835F
L8360:  brk                                     ; 8360
L8361:  brk                                     ; 8361
L8362:  brk                                     ; 8362
L8363:  brk                                     ; 8363
L8364:  .byte   $F0                             ; 8364
L8365:  .byte   $10                             ; 8365
L8366:  brk                                     ; 8366
L8367:  brk                                     ; 8367
L8368:  brk                                     ; 8368
L8369:  .byte   $F0                             ; 8369
ch_state1:
        .byte   $10                             ; 836A
L836B:  brk                                     ; 836B
L836C:  brk                                     ; 836C
L836D:  brk                                     ; 836D
L836E:  .byte   $F0                             ; 836E
L836F:  .byte   $10                             ; 836F
L8370:  brk                                     ; 8370
L8371:  brk                                     ; 8371
L8372:  brk                                     ; 8372
L8373:  .byte   $F0                             ; 8373
L8374:  bpl     L8376                           ; 8374
L8376:  brk                                     ; 8376
        brk                                     ; 8377
        cpx     #$00                            ; 8378
        brk                                     ; 837A
L837B:  brk                                     ; 837B
L837C:  brk                                     ; 837C
        lsr     a:$00                           ; 837D
L8380:  brk                                     ; 8380
        brk                                     ; 8381
        .byte   $AE                             ; 8382
L8383:  brk                                     ; 8383
L8384:  brk                                     ; 8384
L8385:  brk                                     ; 8385
        brk                                     ; 8386
        lsr     a:$00                           ; 8387
        brk                                     ; 838A
L838B:  brk                                     ; 838B
L838C:  .byte   $AE                             ; 838C
L838D:  brk                                     ; 838D
L838E:  brk                                     ; 838E
L838F:  brk                                     ; 838F
L8390:  brk                                     ; 8390
L8391:  .byte   $4E                             ; 8391
L8392:  brk                                     ; 8392
L8393:  brk                                     ; 8393
L8394:  brk                                     ; 8394
L8395:  brk                                     ; 8395
L8396:  .byte   $AE                             ; 8396
L8397:  brk                                     ; 8397
ch_state2:
        brk                                     ; 8398
L8399:  brk                                     ; 8399
L839A:  .byte   $44                             ; 839A
L839B:  .byte   $27                             ; 839B
L839C:  .byte   $11                             ; 839C
L839D:  brk                                     ; 839D
L839E:  brk                                     ; 839E
L839F:  .byte   $66                             ; 839F
L83A0:  .byte   $57                             ; 83A0
L83A1:  .byte   $11                             ; 83A1
L83A2:  brk                                     ; 83A2
        brk                                     ; 83A3
        .byte   $B3                             ; 83A4
        .byte   $A7                             ; 83A5
        .byte   $33                             ; 83A6
        brk                                     ; 83A7
        brk                                     ; 83A8
L83A9:  .byte   $B3                             ; 83A9
L83AA:  .byte   $D7                             ; 83AA
        .byte   $33                             ; 83AB
        brk                                     ; 83AC
        brk                                     ; 83AD
        tax                                     ; 83AE
        sed                                     ; 83AF
        .byte   $11                             ; 83B0
L83B1:  brk                                     ; 83B1
L83B2:  brk                                     ; 83B2
        inc     $118F                           ; 83B3
        brk                                     ; 83B6
        brk                                     ; 83B7
        .byte   $CC                             ; 83B8
L83B9:  .byte   $8F                             ; 83B9
L83BA:  brk                                     ; 83BA
L83BB:  brk                                     ; 83BB
L83BC:  brk                                     ; 83BC
L83BD:  .byte   $CC                             ; 83BD
L83BE:  .byte   $FF                             ; 83BE
L83BF:  brk                                     ; 83BF
L83C0:  brk                                     ; 83C0
L83C1:  brk                                     ; 83C1
L83C2:  dey                                     ; 83C2
L83C3:  .byte   $77                             ; 83C3
L83C4:  brk                                     ; 83C4
L83C5:  brk                                     ; 83C5
ch_state3:
        brk                                     ; 83C6
L83C7:  dey                                     ; 83C7
L83C8:  .byte   $77                             ; 83C8
L83C9:  brk                                     ; 83C9
L83CA:  brk                                     ; 83CA
L83CB:  php                                     ; 83CB
L83CC:  .byte   $0C                             ; 83CC
L83CD:  .byte   $07                             ; 83CD
L83CE:  brk                                     ; 83CE
L83CF:  brk                                     ; 83CF
L83D0:  dey                                     ; 83D0
        cmp     a:$77,x                         ; 83D1
        brk                                     ; 83D4
        dey                                     ; 83D5
        .byte   $DD                             ; 83D6
L83D7:  .byte   $77                             ; 83D7
L83D8:  .byte   $02                             ; 83D8
        brk                                     ; 83D9
        brk                                     ; 83DA
        .byte   $FF                             ; 83DB
        .byte   $BB                             ; 83DC
        ora     ($00,x)                         ; 83DD
L83DF:  brk                                     ; 83DF
L83E0:  .byte   $FF                             ; 83E0
        .byte   $FF                             ; 83E1
        ora     ($00),y                         ; 83E2
        brk                                     ; 83E4
        .byte   $22                             ; 83E5
        .byte   $EE                             ; 83E6
L83E7:  dec     ch_ticks_remaining              ; 83E7
        beq     stream_read_event               ; 83EA
        rts                                     ; 83EC

; ----------------------------------------------------------------------------
; shared per-channel tail: advance stream ptr by A (3 for command, falls through from L83EF's generic +A), then read next event
stream_dispatch_lo:
        lda     #$03                            ; 83ED
stream_advance:
        clc                                     ; 83EF
        adc     $80                             ; 83F0
        sta     $80                             ; 83F2
        bcc     stream_read_event               ; 83F4
        inc     $81                             ; 83F6
; reads (ptr),0: bit7 clear=note event (2 bytes), bit7 set + in {$80,82,..,98}=command event (3 bytes), computed JMP indirect via ptr_table_1 slice
stream_read_event:
        ldy     #$00                            ; 83F8
        lda     ($80),y                         ; 83FA
        bpl     stream_note_common              ; 83FC
        clc                                     ; 83FE
        .byte   $69                             ; 83FF
L8400:  .byte   $8F                             ; 8400
        sta     L8410                           ; 8401
        iny                                     ; 8404
        lda     ($80),y                         ; 8405
        sta     $88                             ; 8407
        tax                                     ; 8409
        iny                                     ; 840A
        lda     ($80),y                         ; 840B
        sta     $89                             ; 840D
        .byte   $6C                             ; 840F
L8410:  .byte   $0F                             ; 8410
        .byte   $80                             ; 8411
; note value in A; cmp #$3B (REST/hold marker) beq L8455 skips pitch retrigger; else does pitch table lookup + attenuation update
stream_note_common:
        cmp     #$3B                            ; 8412
        beq     stream_event_done               ; 8414
        adc     L82AF                           ; 8416
        sta     L82A5                           ; 8419
        tax                                     ; 841C
        lda     work_x                          ; 841D
        lsr     a                               ; 8420
        bcc     L843D                           ; 8421
        lda     pitch_table_lo,x                ; 8423
        sta     L82CF                           ; 8426
        lda     pitch_table_hi,x                ; 8429
        sta     L82D0                           ; 842C
        ldx     L82C5                           ; 842F
        jsr     L846C                           ; 8432
        cpx     L82C5                           ; 8435
        bcc     L843D                           ; 8438
        bit     L82C5                           ; 843A
L843D:  jsr     L8152                           ; 843D
        sta     L82D1                           ; 8440
        lda     #$E0                            ; 8443
        jsr     L80E9                           ; 8445
        lda     L82C0                           ; 8448
        and     #$08                            ; 844B
        beq     stream_event_done               ; 844D
        lda     L82A5                           ; 844F
        sta     L82BD                           ; 8452
; common tail for both note paths: read duration-class byte, look up duration_table_x3, reload ch_ticks_remaining, advance ptr by 2
stream_event_done:
        ldy     #$01                            ; 8455
        lda     ($80),y                         ; 8457
        tax                                     ; 8459
        lda     duration_table_x3,x             ; 845A
        sta     ch_ticks_remaining              ; 845D
        lda     #$02                            ; 8460
        clc                                     ; 8462
        adc     $80                             ; 8463
        sta     $80                             ; 8465
        bcc     L846B                           ; 8467
        inc     $81                             ; 8469
L846B:  rts                                     ; 846B

; ----------------------------------------------------------------------------
L846C:  lda     ch_state0                       ; 846C
        sta     L82C0                           ; 846F
        beq     L84C2                           ; 8472
        lda     L832F                           ; 8474
        sta     L82B3                           ; 8477
        lda     L8330                           ; 847A
        sta     L82B4                           ; 847D
        lda     L8331                           ; 8480
        sta     L82B5                           ; 8483
        lda     L8332                           ; 8486
        sta     L82B6                           ; 8489
        lda     L8333                           ; 848C
        sta     L82B7                           ; 848F
        lda     L8334                           ; 8492
        sta     L82B8                           ; 8495
        lda     L8335                           ; 8498
        sta     L82B9                           ; 849B
        lda     L8336                           ; 849E
        sta     L82BA                           ; 84A1
        lda     L8337                           ; 84A4
        sta     L82BB                           ; 84A7
        lda     L8338                           ; 84AA
        sta     L82BC                           ; 84AD
        lda     L8339                           ; 84B0
        sta     L82BD                           ; 84B3
        lda     L833A                           ; 84B6
        sta     L82BE                           ; 84B9
        lda     L833B                           ; 84BC
        sta     L82BF                           ; 84BF
L84C2:  lda     L833D                           ; 84C2
        sta     L82C1                           ; 84C5
        lda     L833E                           ; 84C8
        sta     L82C2                           ; 84CB
        lda     L833F                           ; 84CE
        sta     L82C3                           ; 84D1
        lda     L8340                           ; 84D4
        sta     L82C4                           ; 84D7
        lda     L8341                           ; 84DA
        sta     L82C5                           ; 84DD
        lda     L8342                           ; 84E0
        sta     L82C6                           ; 84E3
        lda     L8343                           ; 84E6
        sta     L82C7                           ; 84E9
        lda     L8344                           ; 84EC
        sta     ch_atten_shadow0                ; 84EF
L84F2:  rts                                     ; 84F2

; ----------------------------------------------------------------------------
L84F3:  dec     L82B7                           ; 84F3
        bne     L8526                           ; 84F6
        ldy     L82B9                           ; 84F8
        sty     L82B7                           ; 84FB
        ldy     L82BF                           ; 84FE
        bpl     L8506                           ; 8501
        ldy     L82BE                           ; 8503
L8506:  ldx     L82BB                           ; 8506
        stx     $88                             ; 8509
        ldx     L82BC                           ; 850B
        stx     $89                             ; 850E
        lda     L82BD                           ; 8510
        adc     ($88),y                         ; 8513
        dey                                     ; 8515
        sty     L82BF                           ; 8516
        tay                                     ; 8519
        ldx     pitch_table_lo,y                ; 851A
        lda     pitch_table_hi,y                ; 851D
        tay                                     ; 8520
        lda     #$E0                            ; 8521
        jsr     L80E9                           ; 8523
L8526:  jmp     L85CE                           ; 8526

; ----------------------------------------------------------------------------
L8529:  ldx     ch_atten_shadow0                ; 8529
        beq     L84F2                           ; 852C
        clc                                     ; 852E
        lda     L82C0                           ; 852F
        beq     L8526                           ; 8532
        and     #$08                            ; 8534
        bne     L84F3                           ; 8536
        ldx     L82C9                           ; 8538
        ldy     L82CA                           ; 853B
        lda     L82BF                           ; 853E
        beq     L8550                           ; 8541
        dec     L82BF                           ; 8543
        lda     L82C0                           ; 8546
        and     #$02                            ; 8549
        bne     L8597                           ; 854B
        jmp     L85B9                           ; 854D

; ----------------------------------------------------------------------------
L8550:  lda     L82CB                           ; 8550
        beq     L8565                           ; 8553
        dec     L82CB                           ; 8555
        txa                                     ; 8558
        adc     L82B3                           ; 8559
        tax                                     ; 855C
        tya                                     ; 855D
        adc     L82B4                           ; 855E
        tay                                     ; 8561
        jmp     L85B9                           ; 8562

; ----------------------------------------------------------------------------
L8565:  lda     L82CC                           ; 8565
        beq     L857A                           ; 8568
        dec     L82CC                           ; 856A
        txa                                     ; 856D
        adc     L82B5                           ; 856E
        tax                                     ; 8571
        tya                                     ; 8572
        adc     L82B6                           ; 8573
        tay                                     ; 8576
        jmp     L85B9                           ; 8577

; ----------------------------------------------------------------------------
L857A:  lda     L82CD                           ; 857A
        beq     L858F                           ; 857D
        dec     L82CD                           ; 857F
        txa                                     ; 8582
        adc     L82B7                           ; 8583
        tax                                     ; 8586
        tya                                     ; 8587
        adc     L82B8                           ; 8588
        tay                                     ; 858B
        jmp     L85B9                           ; 858C

; ----------------------------------------------------------------------------
L858F:  lda     L82CE                           ; 858F
        beq     L85A4                           ; 8592
        dec     L82CE                           ; 8594
L8597:  txa                                     ; 8597
        adc     L82B9                           ; 8598
        tax                                     ; 859B
        tya                                     ; 859C
        adc     L82BA                           ; 859D
        tay                                     ; 85A0
        jmp     L85B9                           ; 85A1

; ----------------------------------------------------------------------------
L85A4:  lda     L82C0                           ; 85A4
        and     #$81                            ; 85A7
        beq     L85B9                           ; 85A9
        bpl     L85B3                           ; 85AB
        jsr     L8152                           ; 85AD
        jmp     L8550                           ; 85B0

; ----------------------------------------------------------------------------
L85B3:  jsr     L815E                           ; 85B3
        jmp     L8550                           ; 85B6

; ----------------------------------------------------------------------------
L85B9:  cpx     L82C9                           ; 85B9
        stx     L82C9                           ; 85BC
        bne     L85C6                           ; 85BF
        cpy     L82CA                           ; 85C1
        beq     L85CB                           ; 85C4
L85C6:  lda     #$E0                            ; 85C6
        jsr     L80E9                           ; 85C8
L85CB:  sty     L82CA                           ; 85CB
L85CE:  ldx     L82C5                           ; 85CE
        ldy     L82D1                           ; 85D1
        iny                                     ; 85D4
        beq     L8608                           ; 85D5
        iny                                     ; 85D7
        beq     L861C                           ; 85D8
        iny                                     ; 85DA
        beq     L8626                           ; 85DB
        txa                                     ; 85DD
        clc                                     ; 85DE
        adc     L82C1                           ; 85DF
        bcc     L85E6                           ; 85E2
        lda     #$FF                            ; 85E4
L85E6:  cmp     L82C6                           ; 85E6
        bcc     L85F1                           ; 85E9
        lda     L82C6                           ; 85EB
L85EE:  inc     L82D1                           ; 85EE
L85F1:  tax                                     ; 85F1
        dec     L82C7                           ; 85F2
        bne     L85FF                           ; 85F5
        ldx     L82C3                           ; 85F7
        lda     #$FF                            ; 85FA
        sta     L82D1                           ; 85FC
L85FF:  .byte   $8E                             ; 85FF
L8600:  cmp     $82                             ; 8600
L8602:  txa                                     ; 8602
        ldx     #$F0                            ; 8603
        jmp     set_channel_atten               ; 8605

; ----------------------------------------------------------------------------
L8608:  sec                                     ; 8608
        txa                                     ; 8609
        .byte   $ED                             ; 860A
        .byte   $C4                             ; 860B
L860C:  .byte   $82                             ; 860C
        bcc     L8615                           ; 860D
        tax                                     ; 860F
        dec     ch_atten_shadow0                ; 8610
        bne     L85FF                           ; 8613
L8615:  ldx     #$00                            ; 8615
        stx     ch_atten_shadow0                ; 8617
        beq     L85FF                           ; 861A
L861C:  dec     L82C7                           ; 861C
        .byte   $D0                             ; 861F
L8620:  dec     $D1EE,x                         ; 8620
        .byte   $82                             ; 8623
        bne     L85FF                           ; 8624
L8626:  txa                                     ; 8626
        sec                                     ; 8627
        sbc     L82C2                           ; 8628
        bcs     L8631                           ; 862B
        lda     #$00                            ; 862D
        beq     L85EE                           ; 862F
L8631:  cmp     L82C3                           ; 8631
        bcs     L85F1                           ; 8634
        lda     L82C3                           ; 8636
        jmp     L85EE                           ; 8639

; ----------------------------------------------------------------------------
L863C:  inc     ch_counter2                     ; 863C
        ldy     ch_counter2                     ; 863F
        ldx     ch_ret_lo,y                     ; 8642
        lda     ch_ret_hi,y                     ; 8645
        bne     L8680                           ; 8648
L864A:  ldy     #$07                            ; 864A
        ldx     #$15                            ; 864C
L864E:  lda     ($88),y                         ; 864E
        sta     L832F,x                         ; 8650
        dex                                     ; 8653
        dey                                     ; 8654
        bpl     L864E                           ; 8655
        jmp     stream_dispatch_lo              ; 8657

; ----------------------------------------------------------------------------
L865A:  ldx     #$0D                            ; 865A
        ldy     #$0D                            ; 865C
        bne     L864E                           ; 865E
L8660:  iny                                     ; 8660
        lda     ($80),y                         ; 8661
        sta     L82AF                           ; 8663
        lda     #$04                            ; 8666
        .byte   $2C                             ; 8668
L8669:  lda     #$03                            ; 8669
        ldy     ch_counter2                     ; 866B
        clc                                     ; 866E
        adc     $80                             ; 866F
        sta     ch_ret_lo,y                     ; 8671
        lda     $81                             ; 8674
        adc     #$00                            ; 8676
        sta     ch_ret_hi,y                     ; 8678
        dec     ch_counter2                     ; 867B
        lda     $89                             ; 867E
L8680:  stx     $80                             ; 8680
        sta     $81                             ; 8682
        jmp     stream_read_event               ; 8684

; ----------------------------------------------------------------------------
L8687:  stx     L82AF                           ; 8687
L868A:  tya                                     ; 868A
        jmp     stream_advance                  ; 868B

; ----------------------------------------------------------------------------
L868E:  sta     L832F,x                         ; 868E
        jmp     stream_dispatch_lo              ; 8691

; ----------------------------------------------------------------------------
L8694:  sta     L832F,x                         ; 8694
        iny                                     ; 8697
        lda     ($80),y                         ; 8698
        sta     L8330,x                         ; 869A
        lda     #$04                            ; 869D
        jmp     stream_advance                  ; 869F

; ----------------------------------------------------------------------------
L86A2:  sta     L82B3,x                         ; 86A2
        jmp     stream_dispatch_lo              ; 86A5

; ----------------------------------------------------------------------------
L86A8:  sta     L82B3,x                         ; 86A8
        iny                                     ; 86AB
        lda     ($80),y                         ; 86AC
        sta     L82B4,x                         ; 86AE
        lda     #$04                            ; 86B1
        jmp     stream_advance                  ; 86B3

; ----------------------------------------------------------------------------
L86B6:  ldx     ch_counter2                     ; 86B6
        lda     #$02                            ; 86B9
        clc                                     ; 86BB
        adc     $80                             ; 86BC
        sta     ch_ret_lo,x                     ; 86BE
        lda     #$00                            ; 86C1
        adc     $81                             ; 86C3
        sta     ch_ret_hi,x                     ; 86C5
        lda     $88                             ; 86C8
        sta     ch_loop_n,x                     ; 86CA
        dec     ch_counter2                     ; 86CD
        lda     #$02                            ; 86D0
        jmp     stream_advance                  ; 86D2

; ----------------------------------------------------------------------------
L86D5:  ldx     ch_counter2                     ; 86D5
        dec     L8346,x                         ; 86D8
        beq     L86EA                           ; 86DB
        ldy     L834E,x                         ; 86DD
        lda     L8356,x                         ; 86E0
        sty     $80                             ; 86E3
        sta     $81                             ; 86E5
        jmp     stream_read_event               ; 86E7

; ----------------------------------------------------------------------------
L86EA:  inc     ch_counter2                     ; 86EA
        lda     #$01                            ; 86ED
        jmp     stream_advance                  ; 86EF

; ----------------------------------------------------------------------------
L86F2:  dec     L82A8                           ; 86F2
        beq     L8703                           ; 86F5
        rts                                     ; 86F7

; ----------------------------------------------------------------------------
L86F8:  lda     #$03                            ; 86F8
L86FA:  clc                                     ; 86FA
        adc     $82                             ; 86FB
        sta     $82                             ; 86FD
        bcc     L8703                           ; 86FF
        inc     $83                             ; 8701
L8703:  ldy     #$00                            ; 8703
        lda     ($82),y                         ; 8705
        bpl     L871D                           ; 8707
        clc                                     ; 8709
        adc     #$A9                            ; 870A
        sta     L871B                           ; 870C
        iny                                     ; 870F
        lda     ($82),y                         ; 8710
        sta     $88                             ; 8712
        tax                                     ; 8714
        iny                                     ; 8715
        lda     ($82),y                         ; 8716
        sta     $89                             ; 8718
        .byte   $6C                             ; 871A
L871B:  and     #$80                            ; 871B
L871D:  cmp     #$3B                            ; 871D
        beq     L8761                           ; 871F
        adc     L82B0                           ; 8721
        sta     L82A5                           ; 8724
        tax                                     ; 8727
        lda     work_x                          ; 8728
        and     #$02                            ; 872B
        beq     L8749                           ; 872D
        lda     pitch_table_lo,x                ; 872F
        sta     L82EE                           ; 8732
        lda     pitch_table_hi,x                ; 8735
        sta     L82EF                           ; 8738
        ldx     L82E4                           ; 873B
        jsr     L8778                           ; 873E
        cpx     L82E4                           ; 8741
        bcc     L8749                           ; 8744
        stx     L82E4                           ; 8746
L8749:  jsr     L817F                           ; 8749
        sta     L82F0                           ; 874C
        lda     #$C0                            ; 874F
        jsr     L80E9                           ; 8751
        lda     L82DF                           ; 8754
        and     #$08                            ; 8757
        beq     L8761                           ; 8759
        lda     L82A5                           ; 875B
        sta     L82DC                           ; 875E
L8761:  ldy     #$01                            ; 8761
        lda     ($82),y                         ; 8763
        tax                                     ; 8765
        lda     duration_table_x3,x             ; 8766
        sta     L82A8                           ; 8769
        lda     #$02                            ; 876C
        clc                                     ; 876E
        adc     $82                             ; 876F
        sta     $82                             ; 8771
        bcc     L8777                           ; 8773
        inc     $83                             ; 8775
L8777:  rts                                     ; 8777

; ----------------------------------------------------------------------------
L8778:  lda     ch_state1                       ; 8778
        sta     L82DF                           ; 877B
        beq     L87CE                           ; 877E
        lda     L8369                           ; 8780
        sta     L82DE                           ; 8783
        lda     L8368                           ; 8786
        sta     L82DD                           ; 8789
        lda     L8367                           ; 878C
        sta     L82DC                           ; 878F
        lda     L8366                           ; 8792
        sta     L82DB                           ; 8795
        lda     L8365                           ; 8798
        sta     L82DA                           ; 879B
        lda     L8364                           ; 879E
        sta     L82D9                           ; 87A1
        lda     L8363                           ; 87A4
        sta     L82D8                           ; 87A7
        lda     L8362                           ; 87AA
        sta     L82D7                           ; 87AD
        lda     L8361                           ; 87B0
        sta     L82D6                           ; 87B3
        lda     L8360                           ; 87B6
        sta     L82D5                           ; 87B9
        lda     L835F                           ; 87BC
        sta     L82D4                           ; 87BF
        lda     L835E                           ; 87C2
        sta     L82D3                           ; 87C5
        lda     L835D                           ; 87C8
        sta     L82D2                           ; 87CB
L87CE:  lda     L836B                           ; 87CE
        sta     L82E0                           ; 87D1
        lda     L836C                           ; 87D4
        sta     L82E1                           ; 87D7
        lda     L836D                           ; 87DA
        sta     L82E2                           ; 87DD
        lda     L836E                           ; 87E0
        sta     L82E3                           ; 87E3
        lda     L836F                           ; 87E6
        sta     L82E4                           ; 87E9
        lda     L8370                           ; 87EC
        sta     L82E5                           ; 87EF
        lda     L8371                           ; 87F2
        sta     L82E6                           ; 87F5
        lda     L8372                           ; 87F8
        sta     ch_atten_shadow1                ; 87FB
L87FE:  rts                                     ; 87FE

; ----------------------------------------------------------------------------
L87FF:  dec     L82D6                           ; 87FF
        bne     L8832                           ; 8802
        ldy     L82D8                           ; 8804
        sty     L82D6                           ; 8807
        ldy     L82DE                           ; 880A
        bpl     L8812                           ; 880D
        ldy     L82DD                           ; 880F
L8812:  ldx     L82DA                           ; 8812
        stx     $88                             ; 8815
        ldx     L82DB                           ; 8817
        stx     $89                             ; 881A
        lda     L82DC                           ; 881C
        adc     ($88),y                         ; 881F
        dey                                     ; 8821
        sty     L82DE                           ; 8822
        tay                                     ; 8825
        ldx     pitch_table_lo,y                ; 8826
        lda     pitch_table_hi,y                ; 8829
        tay                                     ; 882C
        lda     #$C0                            ; 882D
        jsr     L80E9                           ; 882F
L8832:  jmp     L88DA                           ; 8832

; ----------------------------------------------------------------------------
L8835:  ldx     ch_atten_shadow1                ; 8835
        beq     L87FE                           ; 8838
        clc                                     ; 883A
        lda     L82DF                           ; 883B
        beq     L8832                           ; 883E
        and     #$08                            ; 8840
        bne     L87FF                           ; 8842
        ldx     L82E8                           ; 8844
        ldy     L82E9                           ; 8847
        lda     L82DE                           ; 884A
        beq     L885C                           ; 884D
        dec     L82DE                           ; 884F
        lda     L82DF                           ; 8852
        and     #$02                            ; 8855
        bne     L88A3                           ; 8857
        jmp     L88C5                           ; 8859

; ----------------------------------------------------------------------------
L885C:  lda     L82EA                           ; 885C
        beq     L8871                           ; 885F
        dec     L82EA                           ; 8861
        txa                                     ; 8864
        adc     L82D2                           ; 8865
        tax                                     ; 8868
        tya                                     ; 8869
        adc     L82D3                           ; 886A
        tay                                     ; 886D
        jmp     L88C5                           ; 886E

; ----------------------------------------------------------------------------
L8871:  lda     L82EB                           ; 8871
        beq     L8886                           ; 8874
        dec     L82EB                           ; 8876
        txa                                     ; 8879
        adc     L82D4                           ; 887A
        tax                                     ; 887D
        tya                                     ; 887E
        adc     L82D5                           ; 887F
        tay                                     ; 8882
        jmp     L88C5                           ; 8883

; ----------------------------------------------------------------------------
L8886:  lda     L82EC                           ; 8886
        beq     L889B                           ; 8889
        dec     L82EC                           ; 888B
        txa                                     ; 888E
        adc     L82D6                           ; 888F
        tax                                     ; 8892
        tya                                     ; 8893
        adc     L82D7                           ; 8894
        tay                                     ; 8897
        jmp     L88C5                           ; 8898

; ----------------------------------------------------------------------------
L889B:  lda     L82ED                           ; 889B
        beq     L88B0                           ; 889E
        dec     L82ED                           ; 88A0
L88A3:  txa                                     ; 88A3
        adc     L82D8                           ; 88A4
        tax                                     ; 88A7
        tya                                     ; 88A8
        adc     L82D9                           ; 88A9
        tay                                     ; 88AC
        jmp     L88C5                           ; 88AD

; ----------------------------------------------------------------------------
L88B0:  lda     L82DF                           ; 88B0
        and     #$81                            ; 88B3
        beq     L88C5                           ; 88B5
        bpl     L88BF                           ; 88B7
        jsr     L817F                           ; 88B9
        jmp     L885C                           ; 88BC

; ----------------------------------------------------------------------------
L88BF:  jsr     L818B                           ; 88BF
        jmp     L885C                           ; 88C2

; ----------------------------------------------------------------------------
L88C5:  cpx     L82E8                           ; 88C5
        stx     L82E8                           ; 88C8
        bne     L88D2                           ; 88CB
        cpy     L82E9                           ; 88CD
        beq     L88D7                           ; 88D0
L88D2:  lda     #$C0                            ; 88D2
        jsr     L80E9                           ; 88D4
L88D7:  sty     L82E9                           ; 88D7
L88DA:  ldx     L82E4                           ; 88DA
        ldy     L82F0                           ; 88DD
        iny                                     ; 88E0
        beq     L8914                           ; 88E1
        iny                                     ; 88E3
        beq     L8928                           ; 88E4
        iny                                     ; 88E6
        beq     L8932                           ; 88E7
        txa                                     ; 88E9
        clc                                     ; 88EA
        adc     L82E0                           ; 88EB
        bcc     L88F2                           ; 88EE
        lda     #$FF                            ; 88F0
L88F2:  cmp     L82E5                           ; 88F2
        bcc     L88FD                           ; 88F5
        lda     L82E5                           ; 88F7
L88FA:  inc     L82F0                           ; 88FA
L88FD:  tax                                     ; 88FD
        dec     L82E6                           ; 88FE
        bne     L890B                           ; 8901
        ldx     L82E2                           ; 8903
        lda     #$FF                            ; 8906
        sta     L82F0                           ; 8908
L890B:  stx     L82E4                           ; 890B
        txa                                     ; 890E
        ldx     #$D0                            ; 890F
        jmp     set_channel_atten               ; 8911

; ----------------------------------------------------------------------------
L8914:  sec                                     ; 8914
        txa                                     ; 8915
        sbc     L82E3                           ; 8916
        bcc     L8921                           ; 8919
        tax                                     ; 891B
        dec     ch_atten_shadow1                ; 891C
        bne     L890B                           ; 891F
L8921:  ldx     #$00                            ; 8921
        stx     ch_atten_shadow1                ; 8923
        beq     L890B                           ; 8926
L8928:  dec     L82E6                           ; 8928
        bne     L890B                           ; 892B
        inc     L82F0                           ; 892D
        bne     L890B                           ; 8930
L8932:  txa                                     ; 8932
        sec                                     ; 8933
        sbc     L82E1                           ; 8934
        bcs     L893D                           ; 8937
        lda     #$00                            ; 8939
        beq     L88FA                           ; 893B
L893D:  cmp     L82E2                           ; 893D
        bcs     L88FD                           ; 8940
        lda     L82E2                           ; 8942
        jmp     L88FA                           ; 8945

; ----------------------------------------------------------------------------
L8948:  inc     L82AC                           ; 8948
        ldy     L82AC                           ; 894B
        ldx     L837B,y                         ; 894E
        lda     L8383,y                         ; 8951
        bne     L898F                           ; 8954
L8956:  ldy     #$07                            ; 8956
        ldx     #$15                            ; 8958
L895A:  lda     ($88),y                         ; 895A
        sta     L835D,x                         ; 895C
        dex                                     ; 895F
        dey                                     ; 8960
        bpl     L895A                           ; 8961
        jmp     L86F8                           ; 8963

; ----------------------------------------------------------------------------
L8966:  ldx     #$0D                            ; 8966
        ldy     #$0D                            ; 8968
        bne     L895A                           ; 896A
L896C:  stx     L82B0                           ; 896C
        tax                                     ; 896F
        iny                                     ; 8970
        lda     ($82),y                         ; 8971
        sta     $89                             ; 8973
        lda     #$04                            ; 8975
        .byte   $2C                             ; 8977
L8978:  lda     #$03                            ; 8978
        ldy     L82AC                           ; 897A
        clc                                     ; 897D
        adc     $82                             ; 897E
        sta     L837B,y                         ; 8980
        lda     $83                             ; 8983
        adc     #$00                            ; 8985
        sta     L8383,y                         ; 8987
        dec     L82AC                           ; 898A
        lda     $89                             ; 898D
L898F:  stx     $82                             ; 898F
        sta     $83                             ; 8991
        jmp     L8703                           ; 8993

; ----------------------------------------------------------------------------
L8996:  stx     L82B0                           ; 8996
        tya                                     ; 8999
        jmp     L86FA                           ; 899A

; ----------------------------------------------------------------------------
L899D:  sta     L835D,x                         ; 899D
        jmp     L86F8                           ; 89A0

; ----------------------------------------------------------------------------
L89A3:  sta     L835D,x                         ; 89A3
        iny                                     ; 89A6
        lda     ($82),y                         ; 89A7
        sta     L835E,x                         ; 89A9
        lda     #$04                            ; 89AC
        jmp     L86FA                           ; 89AE

; ----------------------------------------------------------------------------
L89B1:  sta     L82D2,x                         ; 89B1
        jmp     L86F8                           ; 89B4

; ----------------------------------------------------------------------------
L89B7:  sta     L82D2,x                         ; 89B7
        iny                                     ; 89BA
        lda     ($82),y                         ; 89BB
        sta     L82D3,x                         ; 89BD
        lda     #$04                            ; 89C0
        jmp     L86FA                           ; 89C2

; ----------------------------------------------------------------------------
L89C5:  ldx     L82AC                           ; 89C5
        lda     #$02                            ; 89C8
        clc                                     ; 89CA
        adc     $82                             ; 89CB
        sta     L837B,x                         ; 89CD
        lda     #$00                            ; 89D0
        adc     $83                             ; 89D2
        sta     L8383,x                         ; 89D4
        lda     $88                             ; 89D7
        sta     L8373,x                         ; 89D9
        dec     L82AC                           ; 89DC
        lda     #$02                            ; 89DF
        jmp     L86FA                           ; 89E1

; ----------------------------------------------------------------------------
L89E4:  ldx     L82AC                           ; 89E4
        dec     L8374,x                         ; 89E7
        beq     L89F9                           ; 89EA
        ldy     L837C,x                         ; 89EC
        lda     L8384,x                         ; 89EF
        sty     $82                             ; 89F2
        sta     $83                             ; 89F4
        jmp     L8703                           ; 89F6

; ----------------------------------------------------------------------------
L89F9:  inc     L82AC                           ; 89F9
        lda     #$01                            ; 89FC
        jmp     L86FA                           ; 89FE

; ----------------------------------------------------------------------------
L8A01:  .byte   $CE                             ; 8A01
L8A02:  lda     #$82                            ; 8A02
        beq     L8A12                           ; 8A04
        rts                                     ; 8A06

; ----------------------------------------------------------------------------
L8A07:  lda     #$03                            ; 8A07
L8A09:  clc                                     ; 8A09
        adc     $84                             ; 8A0A
        sta     $84                             ; 8A0C
        bcc     L8A12                           ; 8A0E
        inc     $85                             ; 8A10
L8A12:  ldy     #$00                            ; 8A12
        lda     ($84),y                         ; 8A14
        bpl     L8A2C                           ; 8A16
        clc                                     ; 8A18
        adc     #$C3                            ; 8A19
        sta     L8A2A                           ; 8A1B
        iny                                     ; 8A1E
        lda     ($84),y                         ; 8A1F
        sta     $88                             ; 8A21
        tax                                     ; 8A23
        iny                                     ; 8A24
        lda     ($84),y                         ; 8A25
        sta     $89                             ; 8A27
        .byte   $6C                             ; 8A29
L8A2A:  .byte   $43                             ; 8A2A
        .byte   $80                             ; 8A2B
L8A2C:  cmp     #$3B                            ; 8A2C
        beq     L8A70                           ; 8A2E
        adc     L82B1                           ; 8A30
        sta     L82A5                           ; 8A33
        tax                                     ; 8A36
        lda     work_x                          ; 8A37
        and     #$04                            ; 8A3A
        beq     L8A58                           ; 8A3C
        lda     pitch_table_lo,x                ; 8A3E
        sta     L830D                           ; 8A41
        lda     pitch_table_hi,x                ; 8A44
        sta     L830E                           ; 8A47
        ldx     L8303                           ; 8A4A
        jsr     L8A87                           ; 8A4D
        cpx     L8303                           ; 8A50
        bcc     L8A58                           ; 8A53
        bit     L8303                           ; 8A55
L8A58:  jsr     L81AC                           ; 8A58
        sta     L830F                           ; 8A5B
        lda     #$A0                            ; 8A5E
        jsr     L80E9                           ; 8A60
        lda     L82FE                           ; 8A63
        and     #$08                            ; 8A66
        beq     L8A70                           ; 8A68
        lda     L82A5                           ; 8A6A
        sta     L82FB                           ; 8A6D
L8A70:  ldy     #$01                            ; 8A70
        lda     ($84),y                         ; 8A72
        tax                                     ; 8A74
        lda     duration_table_x3,x             ; 8A75
        sta     L82A9                           ; 8A78
        lda     #$02                            ; 8A7B
        clc                                     ; 8A7D
        adc     $84                             ; 8A7E
        sta     $84                             ; 8A80
        bcc     L8A86                           ; 8A82
        inc     $85                             ; 8A84
L8A86:  rts                                     ; 8A86

; ----------------------------------------------------------------------------
L8A87:  lda     ch_state2                       ; 8A87
        sta     L82FE                           ; 8A8A
        beq     L8ADD                           ; 8A8D
        lda     L838B                           ; 8A8F
        sta     L82F1                           ; 8A92
        lda     L838C                           ; 8A95
        sta     L82F2                           ; 8A98
        lda     L838D                           ; 8A9B
        sta     L82F3                           ; 8A9E
        lda     L838E                           ; 8AA1
        sta     L82F4                           ; 8AA4
        lda     L838F                           ; 8AA7
        sta     L82F5                           ; 8AAA
        lda     L8390                           ; 8AAD
        sta     L82F6                           ; 8AB0
        lda     L8391                           ; 8AB3
        sta     L82F7                           ; 8AB6
        lda     L8392                           ; 8AB9
        sta     L82F8                           ; 8ABC
        lda     L8393                           ; 8ABF
        sta     L82F9                           ; 8AC2
        lda     L8394                           ; 8AC5
        sta     L82FA                           ; 8AC8
        lda     L8395                           ; 8ACB
        sta     L82FB                           ; 8ACE
        lda     L8396                           ; 8AD1
        sta     L82FC                           ; 8AD4
        lda     L8397                           ; 8AD7
        sta     L82FD                           ; 8ADA
L8ADD:  lda     L8399                           ; 8ADD
        sta     L82FF                           ; 8AE0
        lda     L839A                           ; 8AE3
        sta     L8300                           ; 8AE6
        lda     L839B                           ; 8AE9
        sta     L8301                           ; 8AEC
        lda     L839C                           ; 8AEF
        sta     L8302                           ; 8AF2
        lda     L839D                           ; 8AF5
        sta     L8303                           ; 8AF8
        lda     L839E                           ; 8AFB
        sta     L8304                           ; 8AFE
        lda     L839F                           ; 8B01
        sta     L8305                           ; 8B04
        lda     L83A0                           ; 8B07
        sta     ch_atten_shadow2                ; 8B0A
L8B0D:  rts                                     ; 8B0D

; ----------------------------------------------------------------------------
L8B0E:  dec     L82F5                           ; 8B0E
        bne     L8B41                           ; 8B11
        ldy     L82F7                           ; 8B13
        sty     L82F5                           ; 8B16
        ldy     L82FD                           ; 8B19
        bpl     L8B21                           ; 8B1C
        ldy     L82FC                           ; 8B1E
L8B21:  ldx     L82F9                           ; 8B21
        stx     $88                             ; 8B24
        ldx     L82FA                           ; 8B26
        stx     $89                             ; 8B29
        lda     L82FB                           ; 8B2B
        adc     ($88),y                         ; 8B2E
        dey                                     ; 8B30
        sty     L82FD                           ; 8B31
        tay                                     ; 8B34
        ldx     pitch_table_lo,y                ; 8B35
        lda     pitch_table_hi,y                ; 8B38
        tay                                     ; 8B3B
        lda     #$A0                            ; 8B3C
        jsr     L80E9                           ; 8B3E
L8B41:  jmp     L8BE9                           ; 8B41

; ----------------------------------------------------------------------------
L8B44:  ldx     ch_atten_shadow2                ; 8B44
        beq     L8B0D                           ; 8B47
        clc                                     ; 8B49
        lda     L82FE                           ; 8B4A
        beq     L8B41                           ; 8B4D
        and     #$08                            ; 8B4F
        bne     L8B0E                           ; 8B51
        ldx     L8307                           ; 8B53
        ldy     L8308                           ; 8B56
        lda     L82FD                           ; 8B59
        beq     L8B6B                           ; 8B5C
        dec     L82FD                           ; 8B5E
        lda     L82FE                           ; 8B61
        and     #$02                            ; 8B64
        bne     L8BB2                           ; 8B66
        jmp     L8BD4                           ; 8B68

; ----------------------------------------------------------------------------
L8B6B:  lda     L8309                           ; 8B6B
        beq     L8B80                           ; 8B6E
        dec     L8309                           ; 8B70
        txa                                     ; 8B73
        adc     L82F1                           ; 8B74
        tax                                     ; 8B77
        tya                                     ; 8B78
        adc     L82F2                           ; 8B79
        tay                                     ; 8B7C
        jmp     L8BD4                           ; 8B7D

; ----------------------------------------------------------------------------
L8B80:  lda     L830A                           ; 8B80
        beq     L8B95                           ; 8B83
        dec     L830A                           ; 8B85
        txa                                     ; 8B88
        adc     L82F3                           ; 8B89
        tax                                     ; 8B8C
        tya                                     ; 8B8D
        adc     L82F4                           ; 8B8E
        tay                                     ; 8B91
        jmp     L8BD4                           ; 8B92

; ----------------------------------------------------------------------------
L8B95:  lda     L830B                           ; 8B95
        beq     L8BAA                           ; 8B98
        dec     L830B                           ; 8B9A
        txa                                     ; 8B9D
        adc     L82F5                           ; 8B9E
        tax                                     ; 8BA1
        tya                                     ; 8BA2
        adc     L82F6                           ; 8BA3
        tay                                     ; 8BA6
        jmp     L8BD4                           ; 8BA7

; ----------------------------------------------------------------------------
L8BAA:  lda     L830C                           ; 8BAA
        beq     L8BBF                           ; 8BAD
        dec     L830C                           ; 8BAF
L8BB2:  txa                                     ; 8BB2
        adc     L82F7                           ; 8BB3
        tax                                     ; 8BB6
        tya                                     ; 8BB7
        adc     L82F8                           ; 8BB8
        tay                                     ; 8BBB
        jmp     L8BD4                           ; 8BBC

; ----------------------------------------------------------------------------
L8BBF:  lda     L82FE                           ; 8BBF
        and     #$81                            ; 8BC2
        beq     L8BD4                           ; 8BC4
        bpl     L8BCE                           ; 8BC6
        jsr     L81AC                           ; 8BC8
        jmp     L8B6B                           ; 8BCB

; ----------------------------------------------------------------------------
L8BCE:  jsr     L81B8                           ; 8BCE
        jmp     L8B6B                           ; 8BD1

; ----------------------------------------------------------------------------
L8BD4:  cpx     L8307                           ; 8BD4
        stx     L8307                           ; 8BD7
        bne     L8BE1                           ; 8BDA
        cpy     L8308                           ; 8BDC
        beq     L8BE6                           ; 8BDF
L8BE1:  lda     #$A0                            ; 8BE1
        jsr     L80E9                           ; 8BE3
L8BE6:  sty     L8308                           ; 8BE6
L8BE9:  ldx     L8303                           ; 8BE9
        ldy     L830F                           ; 8BEC
        iny                                     ; 8BEF
        beq     L8C23                           ; 8BF0
        iny                                     ; 8BF2
        beq     L8C37                           ; 8BF3
        iny                                     ; 8BF5
        beq     L8C41                           ; 8BF6
        txa                                     ; 8BF8
        clc                                     ; 8BF9
        adc     L82FF                           ; 8BFA
        bcc     L8C01                           ; 8BFD
        lda     #$FF                            ; 8BFF
L8C01:  cmp     L8304                           ; 8C01
        bcc     L8C0C                           ; 8C04
        lda     L8304                           ; 8C06
L8C09:  inc     L830F                           ; 8C09
L8C0C:  tax                                     ; 8C0C
        dec     L8305                           ; 8C0D
        bne     L8C1A                           ; 8C10
        ldx     L8301                           ; 8C12
        lda     #$FF                            ; 8C15
        sta     L830F                           ; 8C17
L8C1A:  stx     L8303                           ; 8C1A
        txa                                     ; 8C1D
        ldx     #$B0                            ; 8C1E
        jmp     set_channel_atten               ; 8C20

; ----------------------------------------------------------------------------
L8C23:  sec                                     ; 8C23
        txa                                     ; 8C24
        sbc     L8302                           ; 8C25
        bcc     L8C30                           ; 8C28
        tax                                     ; 8C2A
        dec     ch_atten_shadow2                ; 8C2B
        bne     L8C1A                           ; 8C2E
L8C30:  ldx     #$00                            ; 8C30
        stx     ch_atten_shadow2                ; 8C32
        beq     L8C1A                           ; 8C35
L8C37:  dec     L8305                           ; 8C37
        bne     L8C1A                           ; 8C3A
        inc     L830F                           ; 8C3C
        bne     L8C1A                           ; 8C3F
L8C41:  txa                                     ; 8C41
        sec                                     ; 8C42
        sbc     L8300                           ; 8C43
        bcs     L8C4C                           ; 8C46
        lda     #$00                            ; 8C48
        beq     L8C09                           ; 8C4A
L8C4C:  cmp     L8301                           ; 8C4C
        bcs     L8C0C                           ; 8C4F
        lda     L8301                           ; 8C51
        jmp     L8C09                           ; 8C54

; ----------------------------------------------------------------------------
L8C57:  inc     L82AD                           ; 8C57
        ldy     L82AD                           ; 8C5A
        ldx     L83A9,y                         ; 8C5D
        lda     L83B1,y                         ; 8C60
        bne     L8C9E                           ; 8C63
L8C65:  ldy     #$07                            ; 8C65
        ldx     #$15                            ; 8C67
L8C69:  lda     ($88),y                         ; 8C69
        sta     L838B,x                         ; 8C6B
        dex                                     ; 8C6E
        dey                                     ; 8C6F
        bpl     L8C69                           ; 8C70
        jmp     L8A07                           ; 8C72

; ----------------------------------------------------------------------------
L8C75:  ldx     #$0D                            ; 8C75
        ldy     #$0D                            ; 8C77
        bne     L8C69                           ; 8C79
L8C7B:  stx     L82B1                           ; 8C7B
        tax                                     ; 8C7E
        iny                                     ; 8C7F
        lda     ($84),y                         ; 8C80
        sta     $89                             ; 8C82
        lda     #$04                            ; 8C84
        .byte   $2C                             ; 8C86
L8C87:  lda     #$03                            ; 8C87
        ldy     L82AD                           ; 8C89
        clc                                     ; 8C8C
        adc     $84                             ; 8C8D
        sta     L83A9,y                         ; 8C8F
        lda     $85                             ; 8C92
        adc     #$00                            ; 8C94
        sta     L83B1,y                         ; 8C96
        dec     L82AD                           ; 8C99
        lda     $89                             ; 8C9C
L8C9E:  stx     $84                             ; 8C9E
        sta     $85                             ; 8CA0
        jmp     L8A12                           ; 8CA2

; ----------------------------------------------------------------------------
L8CA5:  stx     L82B1                           ; 8CA5
        tya                                     ; 8CA8
        jmp     L8A09                           ; 8CA9

; ----------------------------------------------------------------------------
L8CAC:  sta     L838B,x                         ; 8CAC
        jmp     L8A07                           ; 8CAF

; ----------------------------------------------------------------------------
L8CB2:  sta     L838B,x                         ; 8CB2
        iny                                     ; 8CB5
        lda     ($84),y                         ; 8CB6
        sta     L838C,x                         ; 8CB8
        lda     #$04                            ; 8CBB
        jmp     L8A09                           ; 8CBD

; ----------------------------------------------------------------------------
L8CC0:  sta     L82F1,x                         ; 8CC0
        jmp     L8A07                           ; 8CC3

; ----------------------------------------------------------------------------
L8CC6:  sta     L82F1,x                         ; 8CC6
        iny                                     ; 8CC9
        lda     ($84),y                         ; 8CCA
        sta     L82F2,x                         ; 8CCC
        lda     #$04                            ; 8CCF
        jmp     L8A09                           ; 8CD1

; ----------------------------------------------------------------------------
L8CD4:  ldx     L82AD                           ; 8CD4
        lda     #$02                            ; 8CD7
        clc                                     ; 8CD9
        adc     $84                             ; 8CDA
        sta     L83A9,x                         ; 8CDC
        lda     #$00                            ; 8CDF
        adc     $85                             ; 8CE1
        sta     L83B1,x                         ; 8CE3
        lda     $88                             ; 8CE6
        sta     L83A1,x                         ; 8CE8
        dec     L82AD                           ; 8CEB
        lda     #$02                            ; 8CEE
        jmp     L8A09                           ; 8CF0

; ----------------------------------------------------------------------------
L8CF3:  ldx     L82AD                           ; 8CF3
        dec     L83A2,x                         ; 8CF6
        beq     L8D08                           ; 8CF9
        ldy     L83AA,x                         ; 8CFB
        lda     L83B2,x                         ; 8CFE
        sty     $84                             ; 8D01
        sta     $85                             ; 8D03
        jmp     L8A12                           ; 8D05

; ----------------------------------------------------------------------------
L8D08:  inc     L82AD                           ; 8D08
        lda     #$01                            ; 8D0B
        jmp     L8A09                           ; 8D0D

; ----------------------------------------------------------------------------
L8D10:  dec     L82AA                           ; 8D10
        beq     L8D21                           ; 8D13
        rts                                     ; 8D15

; ----------------------------------------------------------------------------
L8D16:  lda     #$03                            ; 8D16
L8D18:  clc                                     ; 8D18
        adc     $86                             ; 8D19
        sta     $86                             ; 8D1B
        bcc     L8D21                           ; 8D1D
        inc     $87                             ; 8D1F
L8D21:  ldy     #$00                            ; 8D21
        lda     ($86),y                         ; 8D23
        bpl     L8D3B                           ; 8D25
        clc                                     ; 8D27
        adc     #$DD                            ; 8D28
        sta     L8D39                           ; 8D2A
        iny                                     ; 8D2D
        lda     ($86),y                         ; 8D2E
        sta     $88                             ; 8D30
        tax                                     ; 8D32
        iny                                     ; 8D33
        lda     ($86),y                         ; 8D34
        sta     $89                             ; 8D36
        .byte   $6C                             ; 8D38
L8D39:  .byte   $5D                             ; 8D39
        .byte   $80                             ; 8D3A
L8D3B:  cmp     #$3B                            ; 8D3B
        beq     L8D7F                           ; 8D3D
        adc     L82B2                           ; 8D3F
        sta     L82A5                           ; 8D42
        tax                                     ; 8D45
        lda     work_x                          ; 8D46
        and     #$08                            ; 8D49
        beq     L8D67                           ; 8D4B
        lda     pitch_table_lo,x                ; 8D4D
        sta     L832C                           ; 8D50
        lda     pitch_table_hi,x                ; 8D53
        sta     L832D                           ; 8D56
        ldx     L8322                           ; 8D59
        jsr     L8D96                           ; 8D5C
        cpx     L8322                           ; 8D5F
        bcc     L8D67                           ; 8D62
        stx     L8322                           ; 8D64
L8D67:  jsr     L81D9                           ; 8D67
        sta     L832E                           ; 8D6A
        lda     #$80                            ; 8D6D
        jsr     L80E9                           ; 8D6F
        lda     L831D                           ; 8D72
        and     #$08                            ; 8D75
        beq     L8D7F                           ; 8D77
        lda     L82A5                           ; 8D79
        sta     L831A                           ; 8D7C
L8D7F:  ldy     #$01                            ; 8D7F
        lda     ($86),y                         ; 8D81
        tax                                     ; 8D83
        lda     duration_table_x3,x             ; 8D84
        sta     L82AA                           ; 8D87
        lda     #$02                            ; 8D8A
        clc                                     ; 8D8C
        adc     $86                             ; 8D8D
        sta     $86                             ; 8D8F
        bcc     L8D95                           ; 8D91
        inc     $87                             ; 8D93
L8D95:  rts                                     ; 8D95

; ----------------------------------------------------------------------------
L8D96:  lda     ch_state3                       ; 8D96
        sta     L831D                           ; 8D99
        beq     L8DEC                           ; 8D9C
        lda     L83B9                           ; 8D9E
        sta     L8310                           ; 8DA1
        lda     L83BA                           ; 8DA4
        sta     L8311                           ; 8DA7
        lda     L83BB                           ; 8DAA
        sta     L8312                           ; 8DAD
        lda     L83BC                           ; 8DB0
        sta     L8313                           ; 8DB3
        lda     L83BD                           ; 8DB6
        sta     L8314                           ; 8DB9
        lda     L83BE                           ; 8DBC
        sta     L8315                           ; 8DBF
        lda     L83BF                           ; 8DC2
        sta     L8316                           ; 8DC5
        lda     L83C0                           ; 8DC8
        sta     L8317                           ; 8DCB
        lda     L83C1                           ; 8DCE
        sta     L8318                           ; 8DD1
        lda     L83C2                           ; 8DD4
        sta     L8319                           ; 8DD7
        lda     L83C3                           ; 8DDA
        sta     L831A                           ; 8DDD
        lda     L83C4                           ; 8DE0
        sta     L831B                           ; 8DE3
        lda     L83C5                           ; 8DE6
        sta     L831C                           ; 8DE9
L8DEC:  lda     L83C7                           ; 8DEC
        sta     L831E                           ; 8DEF
        lda     L83C8                           ; 8DF2
        sta     L831F                           ; 8DF5
        lda     L83C9                           ; 8DF8
        sta     L8320                           ; 8DFB
        lda     L83CA                           ; 8DFE
        sta     L8321                           ; 8E01
        lda     L83CB                           ; 8E04
        sta     L8322                           ; 8E07
        lda     L83CC                           ; 8E0A
        sta     L8323                           ; 8E0D
        lda     L83CD                           ; 8E10
        sta     L8324                           ; 8E13
        lda     L83CE                           ; 8E16
        sta     ch_atten_shadow3                ; 8E19
L8E1C:  rts                                     ; 8E1C

; ----------------------------------------------------------------------------
L8E1D:  dec     L8314                           ; 8E1D
        bne     L8E50                           ; 8E20
        ldy     L8316                           ; 8E22
        sty     L8314                           ; 8E25
        ldy     L831C                           ; 8E28
        bpl     L8E30                           ; 8E2B
        ldy     L831B                           ; 8E2D
L8E30:  ldx     L8318                           ; 8E30
        stx     $88                             ; 8E33
        ldx     L8319                           ; 8E35
        stx     $89                             ; 8E38
        lda     L831A                           ; 8E3A
        adc     ($88),y                         ; 8E3D
        dey                                     ; 8E3F
        sty     L831C                           ; 8E40
        tay                                     ; 8E43
        ldx     pitch_table_lo,y                ; 8E44
        lda     pitch_table_hi,y                ; 8E47
        tay                                     ; 8E4A
        lda     #$80                            ; 8E4B
        jsr     L80E9                           ; 8E4D
L8E50:  jmp     L8EF8                           ; 8E50

; ----------------------------------------------------------------------------
L8E53:  ldx     ch_atten_shadow3                ; 8E53
        beq     L8E1C                           ; 8E56
        clc                                     ; 8E58
        lda     L831D                           ; 8E59
        beq     L8E50                           ; 8E5C
        and     #$08                            ; 8E5E
        bne     L8E1D                           ; 8E60
        ldx     L8326                           ; 8E62
        ldy     L8327                           ; 8E65
        lda     L831C                           ; 8E68
        beq     L8E7A                           ; 8E6B
        dec     L831C                           ; 8E6D
        lda     L831D                           ; 8E70
        and     #$02                            ; 8E73
        bne     L8EC1                           ; 8E75
        jmp     L8EE3                           ; 8E77

; ----------------------------------------------------------------------------
L8E7A:  lda     L8328                           ; 8E7A
        beq     L8E8F                           ; 8E7D
        dec     L8328                           ; 8E7F
        txa                                     ; 8E82
        adc     L8310                           ; 8E83
        tax                                     ; 8E86
        tya                                     ; 8E87
        adc     L8311                           ; 8E88
        tay                                     ; 8E8B
        jmp     L8EE3                           ; 8E8C

; ----------------------------------------------------------------------------
L8E8F:  lda     L8329                           ; 8E8F
        beq     L8EA4                           ; 8E92
        dec     L8329                           ; 8E94
        txa                                     ; 8E97
        .byte   $6D                             ; 8E98
L8E99:  .byte   $12                             ; 8E99
        .byte   $83                             ; 8E9A
        tax                                     ; 8E9B
        tya                                     ; 8E9C
        adc     L8313                           ; 8E9D
        tay                                     ; 8EA0
        jmp     L8EE3                           ; 8EA1

; ----------------------------------------------------------------------------
L8EA4:  lda     L832A                           ; 8EA4
        beq     L8EB9                           ; 8EA7
        dec     L832A                           ; 8EA9
        txa                                     ; 8EAC
        adc     L8314                           ; 8EAD
        tax                                     ; 8EB0
        tya                                     ; 8EB1
        adc     L8315                           ; 8EB2
        tay                                     ; 8EB5
        jmp     L8EE3                           ; 8EB6

; ----------------------------------------------------------------------------
L8EB9:  lda     L832B                           ; 8EB9
        beq     L8ECE                           ; 8EBC
        dec     L832B                           ; 8EBE
L8EC1:  txa                                     ; 8EC1
        adc     L8316                           ; 8EC2
        tax                                     ; 8EC5
        tya                                     ; 8EC6
        adc     L8317                           ; 8EC7
        tay                                     ; 8ECA
        jmp     L8EE3                           ; 8ECB

; ----------------------------------------------------------------------------
L8ECE:  lda     L831D                           ; 8ECE
        and     #$81                            ; 8ED1
        beq     L8EE3                           ; 8ED3
        bpl     L8EDD                           ; 8ED5
        jsr     L81D9                           ; 8ED7
        jmp     L8E7A                           ; 8EDA

; ----------------------------------------------------------------------------
L8EDD:  jsr     L81E5                           ; 8EDD
        jmp     L8E7A                           ; 8EE0

; ----------------------------------------------------------------------------
L8EE3:  cpx     L8326                           ; 8EE3
        stx     L8326                           ; 8EE6
        bne     L8EF0                           ; 8EE9
        cpy     L8327                           ; 8EEB
        beq     L8EF5                           ; 8EEE
L8EF0:  lda     #$80                            ; 8EF0
        jsr     L80E9                           ; 8EF2
L8EF5:  sty     L8327                           ; 8EF5
L8EF8:  ldx     L8322                           ; 8EF8
        ldy     L832E                           ; 8EFB
        iny                                     ; 8EFE
        beq     L8F32                           ; 8EFF
        iny                                     ; 8F01
        beq     L8F46                           ; 8F02
        iny                                     ; 8F04
        beq     L8F50                           ; 8F05
        txa                                     ; 8F07
        clc                                     ; 8F08
        adc     L831E                           ; 8F09
        bcc     L8F10                           ; 8F0C
        lda     #$FF                            ; 8F0E
L8F10:  cmp     L8323                           ; 8F10
        bcc     L8F1B                           ; 8F13
        lda     L8323                           ; 8F15
L8F18:  inc     L832E                           ; 8F18
L8F1B:  tax                                     ; 8F1B
        dec     L8324                           ; 8F1C
        bne     L8F29                           ; 8F1F
        ldx     L8320                           ; 8F21
        lda     #$FF                            ; 8F24
        sta     L832E                           ; 8F26
L8F29:  stx     L8322                           ; 8F29
        txa                                     ; 8F2C
        ldx     #$90                            ; 8F2D
        jmp     set_channel_atten               ; 8F2F

; ----------------------------------------------------------------------------
L8F32:  sec                                     ; 8F32
        txa                                     ; 8F33
        sbc     L8321                           ; 8F34
        bcc     L8F3F                           ; 8F37
        tax                                     ; 8F39
        dec     ch_atten_shadow3                ; 8F3A
        bne     L8F29                           ; 8F3D
L8F3F:  ldx     #$00                            ; 8F3F
        stx     ch_atten_shadow3                ; 8F41
        beq     L8F29                           ; 8F44
L8F46:  dec     L8324                           ; 8F46
        bne     L8F29                           ; 8F49
        inc     L832E                           ; 8F4B
        bne     L8F29                           ; 8F4E
L8F50:  txa                                     ; 8F50
        sec                                     ; 8F51
        sbc     L831F                           ; 8F52
        bcs     L8F5B                           ; 8F55
        lda     #$00                            ; 8F57
        beq     L8F18                           ; 8F59
L8F5B:  cmp     L8320                           ; 8F5B
        bcs     L8F1B                           ; 8F5E
        lda     L8320                           ; 8F60
        jmp     L8F18                           ; 8F63

; ----------------------------------------------------------------------------
L8F66:  inc     L82AE                           ; 8F66
        ldy     L82AE                           ; 8F69
        ldx     L83D7,y                         ; 8F6C
        lda     L83DF,y                         ; 8F6F
        bne     L8FAD                           ; 8F72
L8F74:  ldy     #$07                            ; 8F74
        ldx     #$15                            ; 8F76
L8F78:  lda     ($88),y                         ; 8F78
        sta     L83B9,x                         ; 8F7A
        dex                                     ; 8F7D
        dey                                     ; 8F7E
        bpl     L8F78                           ; 8F7F
        jmp     L8D16                           ; 8F81

; ----------------------------------------------------------------------------
L8F84:  ldx     #$0D                            ; 8F84
        ldy     #$0D                            ; 8F86
        bne     L8F78                           ; 8F88
L8F8A:  stx     L82B2                           ; 8F8A
        tax                                     ; 8F8D
        iny                                     ; 8F8E
        lda     ($86),y                         ; 8F8F
        sta     $89                             ; 8F91
        lda     #$04                            ; 8F93
        .byte   $2C                             ; 8F95
L8F96:  lda     #$03                            ; 8F96
        ldy     L82AE                           ; 8F98
        clc                                     ; 8F9B
        adc     $86                             ; 8F9C
        sta     L83D7,y                         ; 8F9E
        lda     $87                             ; 8FA1
        adc     #$00                            ; 8FA3
        sta     L83DF,y                         ; 8FA5
        dec     L82AE                           ; 8FA8
        lda     $89                             ; 8FAB
L8FAD:  stx     $86                             ; 8FAD
        sta     $87                             ; 8FAF
        jmp     L8D21                           ; 8FB1

; ----------------------------------------------------------------------------
L8FB4:  stx     L82B2                           ; 8FB4
        tya                                     ; 8FB7
        jmp     L8D18                           ; 8FB8

; ----------------------------------------------------------------------------
L8FBB:  sta     L83B9,x                         ; 8FBB
        jmp     L8D16                           ; 8FBE

; ----------------------------------------------------------------------------
L8FC1:  sta     L83B9,x                         ; 8FC1
        iny                                     ; 8FC4
        lda     ($86),y                         ; 8FC5
        sta     L83BA,x                         ; 8FC7
        lda     #$04                            ; 8FCA
        jmp     L8D18                           ; 8FCC

; ----------------------------------------------------------------------------
L8FCF:  sta     L8310,x                         ; 8FCF
        jmp     L8D16                           ; 8FD2

; ----------------------------------------------------------------------------
L8FD5:  sta     L8310,x                         ; 8FD5
        iny                                     ; 8FD8
        lda     ($86),y                         ; 8FD9
        sta     L8311,x                         ; 8FDB
        lda     #$04                            ; 8FDE
        jmp     L8D18                           ; 8FE0

; ----------------------------------------------------------------------------
L8FE3:  ldx     L82AE                           ; 8FE3
        lda     #$02                            ; 8FE6
        clc                                     ; 8FE8
        adc     $86                             ; 8FE9
        sta     L83D7,x                         ; 8FEB
        lda     #$00                            ; 8FEE
        adc     $87                             ; 8FF0
        sta     L83DF,x                         ; 8FF2
        lda     $88                             ; 8FF5
        sta     L83CF,x                         ; 8FF7
        dec     L82AE                           ; 8FFA
        lda     #$02                            ; 8FFD
        .byte   $4C                             ; 8FFF
L9000:  clc                                     ; 9000
L9001:  .byte   $8D                             ; 9001
L9002:  ldx     L82AE                           ; 9002
        dec     L83D0,x                         ; 9005
        beq     L9017                           ; 9008
        ldy     L83D8,x                         ; 900A
        lda     L83E0,x                         ; 900D
        sty     $86                             ; 9010
        sta     $87                             ; 9012
        jmp     L8D21                           ; 9014

; ----------------------------------------------------------------------------
L9017:  inc     L82AE                           ; 9017
        lda     #$01                            ; 901A
        jmp     L8D18                           ; 901C

; ----------------------------------------------------------------------------
        iny                                     ; 901F
        asl     a                               ; 9020
        .byte   $8B                             ; 9021
        .byte   $37                             ; 9022
        iny                                     ; 9023
        .byte   $FF                             ; 9024
        .byte   $04                             ; 9025
        ora     #$C8                            ; 9026
        plp                                     ; 9028
        eor     $6437,y                         ; 9029
        sbc     ($02,x)                         ; 902C
        .byte   $02                             ; 902E
        ora     $1C08,y                         ; 902F
        .byte   $04                             ; 9032
        ora     $1908,y                         ; 9033
L9036:  .byte   $02                             ; 9036
        txa                                     ; 9037
        ora     $1904,y                         ; 9038
        .byte   $02                             ; 903B
        ora     $1C02,y                         ; 903C
        .byte   $02                             ; 903F
        ora     $1904,y                         ; 9040
        .byte   $04                             ; 9043
        txa                                     ; 9044
        .byte   $80                             ; 9045
        sec                                     ; 9046
        bcc     L9062                           ; 9047
        .byte   $02                             ; 9049
        ora     $1C04,y                         ; 904A
        .byte   $02                             ; 904D
        ora     $1902,y                         ; 904E
        .byte   $04                             ; 9051
        txa                                     ; 9052
        .byte   $80                             ; 9053
        sec                                     ; 9054
        bcc     L9070                           ; 9055
        .byte   $02                             ; 9057
        .byte   $1C                             ; 9058
        .byte   $04                             ; 9059
        .byte   $1C                             ; 905A
        .byte   $02                             ; 905B
        ora     $1C02,y                         ; 905C
        .byte   $04                             ; 905F
        txa                                     ; 9060
        .byte   $80                             ; 9061
L9062:  sec                                     ; 9062
        bcc     L9081                           ; 9063
        .byte   $02                             ; 9065
        .byte   $1C                             ; 9066
        .byte   $02                             ; 9067
        ora     $1C02,y                         ; 9068
        .byte   $02                             ; 906B
        .byte   $1C                             ; 906C
        .byte   $02                             ; 906D
        .byte   $19                             ; 906E
        .byte   $02                             ; 906F
L9070:  .byte   $1C                             ; 9070
        .byte   $02                             ; 9071
        txa                                     ; 9072
        .byte   $80                             ; 9073
        sec                                     ; 9074
        bcc     L9093                           ; 9075
        .byte   $04                             ; 9077
        .byte   $1C                             ; 9078
        .byte   $02                             ; 9079
        .byte   $1C                             ; 907A
        .byte   $02                             ; 907B
        .byte   $1C                             ; 907C
        .byte   $02                             ; 907D
        .byte   $1C                             ; 907E
        .byte   $04                             ; 907F
        txa                                     ; 9080
L9081:  ora     $1902,y                         ; 9081
        .byte   $02                             ; 9084
        ora     $1902,y                         ; 9085
        .byte   $02                             ; 9088
        .byte   $1C                             ; 9089
        .byte   $02                             ; 908A
        ora     $1B02,y                         ; 908B
        .byte   $02                             ; 908E
        ora     L8A02,y                         ; 908F
        .byte   $80                             ; 9092
L9093:  .byte   $81                             ; 9093
L9094:  bcc     $901A                           ; 9094
        asl     $848C                           ; 9096
        .byte   $12                             ; 9099
        plp                                     ; 909A
        .byte   $92                             ; 909B
        php                                     ; 909C
        .byte   $1C                             ; 909D
L909E:  ora     ($94,x)                         ; 909E
        .byte   $92                             ; 90A0
        php                                     ; 90A1
        .byte   $1B                             ; 90A2
        ora     ($94,x)                         ; 90A3
        sty     $0E                             ; 90A5
L90A7:  ldy     #$84                            ; 90A7
        .byte   $12                             ; 90A9
        beq     L9036                           ; 90AA
        .byte   $80                             ; 90AC
L90AD:  .byte   $2F                             ; 90AD
        bcc     L90EB                           ; 90AE
        .byte   $02                             ; 90B0
        .byte   $1C                             ; 90B1
        php                                     ; 90B2
L90B3:  .byte   $80                             ; 90B3
        .byte   $2F                             ; 90B4
        bcc     L90F2                           ; 90B5
        .byte   $02                             ; 90B7
        .byte   $1C                             ; 90B8
        .byte   $04                             ; 90B9
        ora     L8004,y                         ; 90BA
        .byte   $2F                             ; 90BD
        bcc     L90FB                           ; 90BE
        .byte   $02                             ; 90C0
        .byte   $1C                             ; 90C1
        php                                     ; 90C2
        .byte   $80                             ; 90C3
        .byte   $2F                             ; 90C4
L90C5:  bcc     L90E0                           ; 90C5
        .byte   $02                             ; 90C7
        .byte   $92                             ; 90C8
        .byte   $02                             ; 90C9
        .byte   $1C                             ; 90CA
        .byte   $02                             ; 90CB
        ora     L9402,y                         ; 90CC
        txa                                     ; 90CF
        .byte   $80                             ; 90D0
        .byte   $FA                             ; 90D1
        bcc     L910F                           ; 90D2
        .byte   $02                             ; 90D4
        .byte   $1C                             ; 90D5
        .byte   $04                             ; 90D6
        .byte   $80                             ; 90D7
        asl     $91                             ; 90D8
        .byte   $80                             ; 90DA
        .byte   $FA                             ; 90DB
L90DC:  bcc     L9119                           ; 90DC
        .byte   $02                             ; 90DE
        .byte   $1C                             ; 90DF
L90E0:  .byte   $04                             ; 90E0
        ora     L8004,y                         ; 90E1
        .byte   $FA                             ; 90E4
        bcc     L9122                           ; 90E5
        .byte   $02                             ; 90E7
        .byte   $1C                             ; 90E8
        .byte   $04                             ; 90E9
        .byte   $80                             ; 90EA
L90EB:  asl     $91                             ; 90EB
        .byte   $80                             ; 90ED
        .byte   $FA                             ; 90EE
        bcc     L910A                           ; 90EF
        .byte   $02                             ; 90F1
L90F2:  .byte   $92                             ; 90F2
        .byte   $02                             ; 90F3
        .byte   $1C                             ; 90F4
        .byte   $02                             ; 90F5
        ora     L9402,y                         ; 90F6
        txa                                     ; 90F9
        .byte   $19                             ; 90FA
L90FB:  .byte   $04                             ; 90FB
        .byte   $80                             ; 90FC
        asl     $91                             ; 90FD
        .byte   $1C                             ; 90FF
        .byte   $04                             ; 9100
        ora     $1908,y                         ; 9101
        .byte   $02                             ; 9104
        txa                                     ; 9105
        bcc     L912F                           ; 9106
        bcc     L9126                           ; 9108
L910A:  .byte   $02                             ; 910A
        bcc     L9134                           ; 910B
        bcc     L912B                           ; 910D
L910F:  .byte   $02                             ; 910F
        bcc     L9131                           ; 9110
        bcc     L909E                           ; 9112
        bcc     L913D                           ; 9114
        bcc     L9134                           ; 9116
        .byte   $02                             ; 9118
L9119:  bcc     L913A                           ; 9119
        bcc     L90A7                           ; 911B
        bcc     L913E                           ; 911D
        bcc     L90B3                           ; 911F
        clc                                     ; 9121
L9122:  .byte   $80                             ; 9122
        ldy     L9490                           ; 9123
L9126:  .byte   $80                             ; 9126
        eor     $90                             ; 9127
        .byte   $80                             ; 9129
        .byte   $53                             ; 912A
L912B:  bcc     L90AD                           ; 912B
        adc     ($90,x)                         ; 912D
L912F:  .byte   $80                             ; 912F
        .byte   $73                             ; 9130
L9131:  bcc     L90C5                           ; 9131
        php                                     ; 9133
L9134:  .byte   $80                             ; 9134
        ldy     L9490                           ; 9135
        .byte   $92                             ; 9138
        .byte   $79                             ; 9139
L913A:  .byte   $3B                             ; 913A
        .byte   $02                             ; 913B
        .byte   $94                             ; 913C
L913D:  .byte   $1C                             ; 913D
L913E:  .byte   $04                             ; 913E
        .byte   $1C                             ; 913F
        .byte   $02                             ; 9140
        .byte   $1C                             ; 9141
        .byte   $02                             ; 9142
        .byte   $1C                             ; 9143
        .byte   $02                             ; 9144
        .byte   $1C                             ; 9145
        .byte   $04                             ; 9146
        .byte   $92                             ; 9147
        asl     a                               ; 9148
        .byte   $80                             ; 9149
        bne     L90DC                           ; 914A
        sty     $92,x                           ; 914C
        asl     $0819                           ; 914E
        sty     $19,x                           ; 9151
        asl     $19                             ; 9153
        asl     $19                             ; 9155
        .byte   $04                             ; 9157
        .byte   $92                             ; 9158
        .byte   $0F                             ; 9159
        ora     L9408,y                         ; 915A
        .byte   $1C                             ; 915D
        .byte   $02                             ; 915E
        .byte   $1C                             ; 915F
        .byte   $02                             ; 9160
        .byte   $1C                             ; 9161
        .byte   $04                             ; 9162
        .byte   $92                             ; 9163
        bpl     L917F                           ; 9164
        .byte   $04                             ; 9166
        .byte   $80                             ; 9167
        asl     $91                             ; 9168
        sty     $92,x                           ; 916A
        asl     $19                             ; 916C
        .byte   $02                             ; 916E
        .byte   $80                             ; 916F
        asl     $91                             ; 9170
        ora     L8002,y                         ; 9172
        asl     $91                             ; 9175
        ora     L8002,y                         ; 9177
        .byte   $0B                             ; 917A
        sta     ($94),y                         ; 917B
        .byte   $19                             ; 917D
        .byte   $02                             ; 917E
L917F:  ora     $1901,y                         ; 917F
        ora     ($1C,x)                         ; 9182
        .byte   $02                             ; 9184
        .byte   $1C                             ; 9185
        .byte   $02                             ; 9186
        .byte   $1C                             ; 9187
        .byte   $02                             ; 9188
        .byte   $92                             ; 9189
        .byte   $03                             ; 918A
        .byte   $1C                             ; 918B
        .byte   $02                             ; 918C
        .byte   $80                             ; 918D
        .byte   $14                             ; 918E
        sta     ($94),y                         ; 918F
        .byte   $1C                             ; 9191
        .byte   $02                             ; 9192
        .byte   $1C                             ; 9193
        .byte   $02                             ; 9194
        .byte   $80                             ; 9195
        .byte   $14                             ; 9196
        sta     ($1B),y                         ; 9197
        .byte   $02                             ; 9199
        .byte   $1B                             ; 919A
        .byte   $02                             ; 919B
        dey                                     ; 919C
        ora     $DC91,x                         ; 919D
        asl     a                               ; 91A0
        sei                                     ; 91A1
        asl     a                               ; 91A2
        asl     $DC                             ; 91A3
        .byte   $04                             ; 91A5
        asl     $09DC,x                         ; 91A6
        bvs     L91AD                           ; 91A9
        .byte   $8C                             ; 91AB
        txs                                     ; 91AC
L91AD:  .byte   $63                             ; 91AD
        .byte   $FA                             ; 91AE
        .byte   $DC                             ; 91AF
        ora     $A0                             ; 91B0
        .byte   $03                             ; 91B2
        sei                                     ; 91B3
        .byte   $FF                             ; 91B4
        .byte   $04                             ; 91B5
        .byte   $FA                             ; 91B6
        .byte   $DC                             ; 91B7
        asl     $C8                             ; 91B8
        .byte   $02                             ; 91BA
        sei                                     ; 91BB
        .byte   $FF                             ; 91BC
        asl     a                               ; 91BD
        .byte   $FA                             ; 91BE
        brk                                     ; 91BF
        brk                                     ; 91C0
        brk                                     ; 91C1
        brk                                     ; 91C2
        ora     ($00,x)                         ; 91C3
        ora     ($00,x)                         ; 91C5
        .byte   $DB                             ; 91C7
        sta     ($03),y                         ; 91C8
        .byte   $03                             ; 91CA
        brk                                     ; 91CB
        php                                     ; 91CC
        .byte   $02                             ; 91CD
        brk                                     ; 91CE
        brk                                     ; 91CF
        brk                                     ; 91D0
        brk                                     ; 91D1
        brk                                     ; 91D2
        brk                                     ; 91D3
        brk                                     ; 91D4
        ora     $05                             ; 91D5
        brk                                     ; 91D7
        brk                                     ; 91D8
        asl     a                               ; 91D9
        sta     $00                             ; 91DA
        .byte   $04                             ; 91DC
        .byte   $07                             ; 91DD
        .byte   $0C                             ; 91DE
        brk                                     ; 91DF
        .byte   $02                             ; 91E0
        .byte   $07                             ; 91E1
        .byte   $0C                             ; 91E2
        brk                                     ; 91E3
        ora     $07                             ; 91E4
        .byte   $0C                             ; 91E6
        brk                                     ; 91E7
        ora     $09                             ; 91E8
        .byte   $0C                             ; 91EA
        inc     $0704,x                         ; 91EB
        .byte   $0C                             ; 91EE
        inc     $0702,x                         ; 91EF
        .byte   $0C                             ; 91F2
        inc     $0705,x                         ; 91F3
        .byte   $0C                             ; 91F6
        brk                                     ; 91F7
        .byte   $03                             ; 91F8
        ora     #$0C                            ; 91F9
        .byte   $1F                             ; 91FB
        .byte   $02                             ; 91FC
        .byte   $13                             ; 91FD
        .byte   $02                             ; 91FE
        .byte   $13                             ; 91FF
L9200:  .byte   $02                             ; 9200
        .byte   $1F                             ; 9201
        .byte   $02                             ; 9202
        .byte   $13                             ; 9203
L9204:  .byte   $02                             ; 9204
        .byte   $13                             ; 9205
        .byte   $02                             ; 9206
        .byte   $1F                             ; 9207
L9208:  .byte   $02                             ; 9208
        .byte   $13                             ; 9209
        .byte   $02                             ; 920A
        txa                                     ; 920B
        ora     $1302,x                         ; 920C
        .byte   $02                             ; 920F
        ora     $1302,x                         ; 9210
        .byte   $02                             ; 9213
        and     ($02,x)                         ; 9214
        and     ($02,x)                         ; 9216
        and     ($02,x)                         ; 9218
        .byte   $13                             ; 921A
        .byte   $02                             ; 921B
        txa                                     ; 921C
        .byte   $1A                             ; 921D
        .byte   $02                             ; 921E
        .byte   $13                             ; 921F
        .byte   $02                             ; 9220
        .byte   $1A                             ; 9221
        .byte   $02                             ; 9222
        .byte   $13                             ; 9223
        .byte   $02                             ; 9224
        .byte   $1A                             ; 9225
        .byte   $02                             ; 9226
        .byte   $1A                             ; 9227
        .byte   $02                             ; 9228
        .byte   $1A                             ; 9229
        .byte   $02                             ; 922A
        .byte   $13                             ; 922B
        .byte   $02                             ; 922C
        txa                                     ; 922D
        .byte   $1F                             ; 922E
        .byte   $02                             ; 922F
        ora     ($02),y                         ; 9230
        ora     ($02),y                         ; 9232
        .byte   $1F                             ; 9234
        .byte   $02                             ; 9235
        ora     ($02),y                         ; 9236
        ora     ($02),y                         ; 9238
        .byte   $1F                             ; 923A
        .byte   $02                             ; 923B
        ora     ($02),y                         ; 923C
        txa                                     ; 923E
        ora     $1102,x                         ; 923F
        .byte   $02                             ; 9242
        ora     $1102,x                         ; 9243
        .byte   $02                             ; 9246
        and     ($02,x)                         ; 9247
        and     ($02,x)                         ; 9249
        and     ($02,x)                         ; 924B
        ora     ($02),y                         ; 924D
        txa                                     ; 924F
        .byte   $1A                             ; 9250
        .byte   $02                             ; 9251
        ora     ($02),y                         ; 9252
        .byte   $1A                             ; 9254
        .byte   $02                             ; 9255
        ora     ($02),y                         ; 9256
        .byte   $1A                             ; 9258
        .byte   $02                             ; 9259
        .byte   $1A                             ; 925A
        .byte   $02                             ; 925B
        .byte   $1A                             ; 925C
        .byte   $02                             ; 925D
        ora     ($02),y                         ; 925E
        txa                                     ; 9260
        stx     $08,y                           ; 9261
        .byte   $DB                             ; 9263
        sta     ($13),y                         ; 9264
        asl     $13                             ; 9266
        asl     $13                             ; 9268
        .byte   $04                             ; 926A
        stx     $08,y                           ; 926B
        .byte   $E3                             ; 926D
        sta     ($13),y                         ; 926E
        .byte   $04                             ; 9270
        .byte   $13                             ; 9271
        .byte   $04                             ; 9272
        stx     $08,y                           ; 9273
        .byte   $DF                             ; 9275
        sta     ($13),y                         ; 9276
        .byte   $02                             ; 9278
        .byte   $13                             ; 9279
L927A:  .byte   $02                             ; 927A
        .byte   $13                             ; 927B
        .byte   $04                             ; 927C
        stx     $08,y                           ; 927D
        .byte   $DB                             ; 927F
        sta     ($13),y                         ; 9280
        asl     $13                             ; 9282
        asl     $13                             ; 9284
        .byte   $04                             ; 9286
        stx     $08,y                           ; 9287
        .byte   $E7                             ; 9289
        sta     ($0E),y                         ; 928A
        .byte   $04                             ; 928C
        asl     $0E04                           ; 928D
        .byte   $02                             ; 9290
L9291:  asl     $0E02                           ; 9291
L9294:  .byte   $04                             ; 9294
        txa                                     ; 9295
L9296:  stx     $08,y                           ; 9296
        .byte   $EB                             ; 9298
        sta     ($13),y                         ; 9299
        asl     $13                             ; 929B
        asl     $13                             ; 929D
        .byte   $04                             ; 929F
        stx     $08,y                           ; 92A0
        .byte   $F3                             ; 92A2
        sta     ($13),y                         ; 92A3
        .byte   $04                             ; 92A5
        .byte   $13                             ; 92A6
        .byte   $04                             ; 92A7
        stx     $08,y                           ; 92A8
        .byte   $EF                             ; 92AA
        sta     ($13),y                         ; 92AB
        .byte   $02                             ; 92AD
        .byte   $13                             ; 92AE
        .byte   $02                             ; 92AF
        .byte   $13                             ; 92B0
        .byte   $04                             ; 92B1
        stx     $08,y                           ; 92B2
        .byte   $EB                             ; 92B4
        sta     ($13),y                         ; 92B5
        .byte   $06                             ; 92B7
L92B8:  .byte   $13                             ; 92B8
        asl     $13                             ; 92B9
        .byte   $04                             ; 92BB
        stx     $08,y                           ; 92BC
        .byte   $F7                             ; 92BE
        sta     ($0E),y                         ; 92BF
        .byte   $04                             ; 92C1
        asl     $0E04                           ; 92C2
        .byte   $02                             ; 92C5
        asl     $0E02                           ; 92C6
        .byte   $04                             ; 92C9
L92CA:  txa                                     ; 92CA
        .byte   $92                             ; 92CB
        .byte   $02                             ; 92CC
        .byte   $80                             ; 92CD
        .byte   $FB                             ; 92CE
        .byte   $91                             ; 92CF
L92D0:  .byte   $80                             ; 92D0
        .byte   $0C                             ; 92D1
        .byte   $92                             ; 92D2
        .byte   $80                             ; 92D3
        .byte   $FB                             ; 92D4
        sta     ($80),y                         ; 92D5
        ora     L9492,x                         ; 92D7
        .byte   $92                             ; 92DA
        .byte   $02                             ; 92DB
        .byte   $80                             ; 92DC
        rol     L8092                           ; 92DD
        .byte   $3F                             ; 92E0
        .byte   $92                             ; 92E1
        .byte   $80                             ; 92E2
        rol     L8092                           ; 92E3
        bvc     L927A                           ; 92E6
        sty     $8A,x                           ; 92E8
        .byte   $92                             ; 92EA
        .byte   $02                             ; 92EB
        brk                                     ; 92EC
        .byte   $0C                             ; 92ED
        brk                                     ; 92EE
        .byte   $14                             ; 92EF
        brk                                     ; 92F0
        .byte   $0C                             ; 92F1
        brk                                     ; 92F2
        php                                     ; 92F3
        brk                                     ; 92F4
        .byte   $04                             ; 92F5
        .byte   $0C                             ; 92F6
        .byte   $02                             ; 92F7
        brk                                     ; 92F8
        asl     $94                             ; 92F9
        txa                                     ; 92FB
        .byte   $3B                             ; 92FC
        jsr     L9F90                           ; 92FD
        sta     ($92),y                         ; 9300
        .byte   $03                             ; 9302
        .byte   $3B                             ; 9303
        jsr     L9294                           ; 9304
        ora     $80                             ; 9307
        .byte   $CB                             ; 9309
        .byte   $92                             ; 930A
        sty     $90,x                           ; 930B
        .byte   $A7                             ; 930D
        sta     ($86),y                         ; 930E
        txs                                     ; 9310
        .byte   $93                             ; 9311
        .byte   $3B                             ; 9312
        jsr     L083B                           ; 9313
        .byte   $80                             ; 9316
        .byte   $D7                             ; 9317
        .byte   $93                             ; 9318
        bcc     L92CA                           ; 9319
        sta     ($86),y                         ; 931B
        .byte   $BF                             ; 931D
        sta     ($92),y                         ; 931E
        .byte   $04                             ; 9320
        .byte   $3B                             ; 9321
        bpl     L92B8                           ; 9322
        .byte   $92                             ; 9324
        .byte   $03                             ; 9325
        .byte   $80                             ; 9326
        adc     ($92,x)                         ; 9327
        .byte   $80                             ; 9329
        adc     ($92,x)                         ; 932A
        .byte   $80                             ; 932C
        stx     $92,y                           ; 932D
        .byte   $80                             ; 932F
        stx     $92,y                           ; 9330
        sty     $84,x                           ; 9332
L9334:  ora     L9000                           ; 9334
        .byte   $9F                             ; 9337
        sta     ($80),y                         ; 9338
        .byte   $CB                             ; 933A
        .byte   $92                             ; 933B
        bcc     L92D0                           ; 933C
        .byte   $93                             ; 933E
        stx     $87                             ; 933F
        stx     $92,y                           ; 9341
        php                                     ; 9343
        .byte   $3B                             ; 9344
        jsr     L1C94                           ; 9345
        jsr     L0392                           ; 9348
        .byte   $3B                             ; 934B
        jsr     L9094                           ; 934C
        .byte   $B7                             ; 934F
        sta     ($86),y                         ; 9350
        cmp     L9291                           ; 9352
        asl     a                               ; 9355
        .byte   $82                             ; 9356
        .byte   $07                             ; 9357
        nop                                     ; 9358
        .byte   $92                             ; 9359
        .byte   $82                             ; 935A
        ora     $EA                             ; 935B
        .byte   $92                             ; 935D
        sty     $3B,x                           ; 935E
        .byte   $02                             ; 9360
        .byte   $82                             ; 9361
        .byte   $F4                             ; 9362
        sei                                     ; 9363
        tya                                     ; 9364
        stx     L8600                           ; 9365
        txs                                     ; 9368
        .byte   $93                             ; 9369
        bcc     L93DE                           ; 936A
        .byte   $93                             ; 936C
        .byte   $1A                             ; 936D
        jsr     LFE88                           ; 936E
        .byte   $92                             ; 9371
        .byte   $DC                             ; 9372
        php                                     ; 9373
        tsx                                     ; 9374
        .byte   $02                             ; 9375
        lsr     $FF                             ; 9376
        .byte   $64                             ; 9378
        inc     $0A8C,x                         ; 9379
        iny                                     ; 937C
        ora     #$00                            ; 937D
        .byte   $FF                             ; 937F
        asl     $50                             ; 9380
        .byte   $DC                             ; 9382
        ora     #$8C                            ; 9383
        .byte   $03                             ; 9385
        ldy     #$FF                            ; 9386
        .byte   $03                             ; 9388
        .byte   $32                             ; 9389
        .byte   $DC                             ; 938A
        ora     #$64                            ; 938B
        .byte   $03                             ; 938D
        ldy     #$C8                            ; 938E
        .byte   $03                             ; 9390
        .byte   $32                             ; 9391
        ora     $03                             ; 9392
        inc     $01                             ; 9394
        .byte   $03                             ; 9396
        beq     L9334                           ; 9397
        .byte   $FF                             ; 9399
        .byte   $02                             ; 939A
        brk                                     ; 939B
        inc     $02FF,x                         ; 939C
        brk                                     ; 939F
        brk                                     ; 93A0
        brk                                     ; 93A1
        .byte   $02                             ; 93A2
        .byte   $04                             ; 93A3
        .byte   $02                             ; 93A4
        brk                                     ; 93A5
        ora     #$05                            ; 93A6
        .byte   $02                             ; 93A8
        brk                                     ; 93A9
        brk                                     ; 93AA
        brk                                     ; 93AB
        brk                                     ; 93AC
        brk                                     ; 93AD
        brk                                     ; 93AE
        brk                                     ; 93AF
        php                                     ; 93B0
        brk                                     ; 93B1
        brk                                     ; 93B2
        brk                                     ; 93B3
        ora     $85                             ; 93B4
        .byte   $23                             ; 93B6
        asl     $23                             ; 93B7
        asl     $23                             ; 93B9
        .byte   $04                             ; 93BB
        and     ($04,x)                         ; 93BC
        and     ($04,x)                         ; 93BE
        bit     $02                             ; 93C0
        bit     $02                             ; 93C2
        bit     $04                             ; 93C4
        .byte   $23                             ; 93C6
        asl     $23                             ; 93C7
        asl     $23                             ; 93C9
        .byte   $04                             ; 93CB
        .byte   $1F                             ; 93CC
        .byte   $04                             ; 93CD
        .byte   $1F                             ; 93CE
        .byte   $04                             ; 93CF
        .byte   $1F                             ; 93D0
        .byte   $02                             ; 93D1
        .byte   $1F                             ; 93D2
        .byte   $02                             ; 93D3
        .byte   $1F                             ; 93D4
        .byte   $04                             ; 93D5
        txa                                     ; 93D6
        .byte   $1A                             ; 93D7
        php                                     ; 93D8
        .byte   $1F                             ; 93D9
        php                                     ; 93DA
        and     ($08,x)                         ; 93DB
        .byte   $23                             ; 93DD
L93DE:  .byte   $0C                             ; 93DE
        bit     $02                             ; 93DF
        rol     $02                             ; 93E1
        bit     $08                             ; 93E3
        and     ($08,x)                         ; 93E5
        .byte   $23                             ; 93E7
        jsr     L143B                           ; 93E8
        .byte   $92                             ; 93EB
L93EC:  .byte   $03                             ; 93EC
        .byte   $23                             ; 93ED
        .byte   $02                             ; 93EE
        bit     $02                             ; 93EF
        sty     $23,x                           ; 93F1
        .byte   $14                             ; 93F3
        and     ($04,x)                         ; 93F4
        .byte   $1F                             ; 93F6
        php                                     ; 93F7
L93F8:  ora     $3B20,x                         ; 93F8
        php                                     ; 93FB
        and     ($10,x)                         ; 93FC
        .byte   $23                             ; 93FE
        php                                     ; 93FF
        bit     $10                             ; 9400
L9402:  plp                                     ; 9402
        bpl     L942B                           ; 9403
        jsr     L078A                           ; 9405
L9408:  jsr     L203B                           ; 9408
        .byte   $3B                             ; 940B
        jsr     L203B                           ; 940C
        ora     $20                             ; 940F
        .byte   $3B                             ; 9411
        jsr     L203B                           ; 9412
        .byte   $3B                             ; 9415
        .byte   $04                             ; 9416
        txa                                     ; 9417
L9418:  .byte   $92                             ; 9418
        .byte   $02                             ; 9419
L941A:  .byte   $07                             ; 941A
        .byte   $04                             ; 941B
        .byte   $92                             ; 941C
        .byte   $04                             ; 941D
        .byte   $07                             ; 941E
        ora     ($94,x)                         ; 941F
        .byte   $13                             ; 9421
        .byte   $04                             ; 9422
        .byte   $92                             ; 9423
        .byte   $02                             ; 9424
L9425:  .byte   $07                             ; 9425
        .byte   $02                             ; 9426
        .byte   $07                             ; 9427
        .byte   $04                             ; 9428
        sty     $13,x                           ; 9429
L942B:  .byte   $04                             ; 942B
        .byte   $07                             ; 942C
        .byte   $04                             ; 942D
        .byte   $07                             ; 942E
        .byte   $04                             ; 942F
        .byte   $92                             ; 9430
        .byte   $04                             ; 9431
        .byte   $07                             ; 9432
        ora     ($94,x)                         ; 9433
        .byte   $13                             ; 9435
        .byte   $04                             ; 9436
        .byte   $07                             ; 9437
        .byte   $02                             ; 9438
        .byte   $07                             ; 9439
        .byte   $04                             ; 943A
L943B:  .byte   $07                             ; 943B
        .byte   $02                             ; 943C
        .byte   $07                             ; 943D
        .byte   $02                             ; 943E
        .byte   $1F                             ; 943F
        .byte   $02                             ; 9440
        .byte   $2B                             ; 9441
        .byte   $02                             ; 9442
        .byte   $02                             ; 9443
        .byte   $02                             ; 9444
        .byte   $05                             ; 9445
L9446:  .byte   $04                             ; 9446
        sty     $8A,x                           ; 9447
        .byte   $92                             ; 9449
        .byte   $04                             ; 944A
        .byte   $80                             ; 944B
        .byte   $57                             ; 944C
        sty     $0C,x                           ; 944D
        .byte   $02                             ; 944F
        .byte   $80                             ; 9450
        .byte   $57                             ; 9451
        sty     $00,x                           ; 9452
        .byte   $02                             ; 9454
        sty     $8A,x                           ; 9455
        .byte   $0C                             ; 9457
        .byte   $02                             ; 9458
        brk                                     ; 9459
        .byte   $02                             ; 945A
        .byte   $0C                             ; 945B
        .byte   $02                             ; 945C
        .byte   $0C                             ; 945D
        .byte   $02                             ; 945E
        .byte   $0C                             ; 945F
        .byte   $02                             ; 9460
        brk                                     ; 9461
        .byte   $02                             ; 9462
        brk                                     ; 9463
        .byte   $02                             ; 9464
        txa                                     ; 9465
        .byte   $92                             ; 9466
        .byte   $02                             ; 9467
        bcc     L93EC                           ; 9468
        .byte   $93                             ; 946A
        .byte   $13                             ; 946B
        ora     ($90,x)                         ; 946C
        txa                                     ; 946E
        .byte   $93                             ; 946F
        .byte   $13                             ; 9470
        ora     ($92,x)                         ; 9471
        .byte   $02                             ; 9473
        bcc     L93F8                           ; 9474
        .byte   $93                             ; 9476
        .byte   $07                             ; 9477
        ora     ($90,x)                         ; 9478
        txa                                     ; 947A
        .byte   $93                             ; 947B
        .byte   $07                             ; 947C
        ora     ($94,x)                         ; 947D
        sty     $90,x                           ; 947F
        .byte   $82                             ; 9481
        .byte   $93                             ; 9482
        .byte   $13                             ; 9483
        ora     ($90,x)                         ; 9484
        txa                                     ; 9486
        .byte   $93                             ; 9487
        .byte   $13                             ; 9488
        ora     ($90,x)                         ; 9489
        .byte   $82                             ; 948B
        .byte   $93                             ; 948C
        .byte   $07                             ; 948D
        ora     ($90,x)                         ; 948E
L9490:  txa                                     ; 9490
        .byte   $93                             ; 9491
L9492:  .byte   $07                             ; 9492
        ora     ($92,x)                         ; 9493
        .byte   $02                             ; 9495
        bcc     L941A                           ; 9496
        .byte   $93                             ; 9498
        .byte   $13                             ; 9499
        ora     ($90,x)                         ; 949A
        txa                                     ; 949C
        .byte   $93                             ; 949D
        .byte   $13                             ; 949E
        ora     ($94,x)                         ; 949F
        bcc     L9425                           ; 94A1
        .byte   $93                             ; 94A3
        .byte   $07                             ; 94A4
        ora     ($90,x)                         ; 94A5
        txa                                     ; 94A7
L94A8:  .byte   $93                             ; 94A8
        .byte   $07                             ; 94A9
        ora     ($90,x)                         ; 94AA
        .byte   $82                             ; 94AC
        .byte   $93                             ; 94AD
        .byte   $13                             ; 94AE
        ora     ($90,x)                         ; 94AF
        txa                                     ; 94B1
        .byte   $93                             ; 94B2
        .byte   $13                             ; 94B3
        ora     ($92,x)                         ; 94B4
        .byte   $02                             ; 94B6
        bcc     L943B                           ; 94B7
        .byte   $93                             ; 94B9
        .byte   $07                             ; 94BA
        ora     ($90,x)                         ; 94BB
        txa                                     ; 94BD
        .byte   $93                             ; 94BE
        .byte   $07                             ; 94BF
        ora     ($94,x)                         ; 94C0
        bcc     L9446                           ; 94C2
        .byte   $93                             ; 94C4
        .byte   $13                             ; 94C5
        ora     ($90,x)                         ; 94C6
        txa                                     ; 94C8
        .byte   $93                             ; 94C9
        .byte   $13                             ; 94CA
        ora     ($90,x)                         ; 94CB
        .byte   $82                             ; 94CD
        .byte   $93                             ; 94CE
        .byte   $07                             ; 94CF
        ora     ($90,x)                         ; 94D0
        txa                                     ; 94D2
        .byte   $93                             ; 94D3
        .byte   $07                             ; 94D4
        ora     ($8A,x)                         ; 94D5
        .byte   $3B                             ; 94D7
        jsr     L7290                           ; 94D8
        .byte   $93                             ; 94DB
        stx     $9A                             ; 94DC
        .byte   $93                             ; 94DE
        .byte   $92                             ; 94DF
        .byte   $0B                             ; 94E0
        .byte   $3B                             ; 94E1
        jsr     L3B94                           ; 94E2
        php                                     ; 94E5
        .byte   $80                             ; 94E6
        .byte   $D7                             ; 94E7
        .byte   $93                             ; 94E8
        .byte   $3B                             ; 94E9
        jsr     L9F90                           ; 94EA
        sta     ($80),y                         ; 94ED
        ldx     $93,y                           ; 94EF
        .byte   $80                             ; 94F1
        ldx     $93,y                           ; 94F2
        .byte   $80                             ; 94F4
        ldx     $93,y                           ; 94F5
        bcc     L956B                           ; 94F7
        .byte   $93                             ; 94F9
        .byte   $3B                             ; 94FA
        php                                     ; 94FB
        .byte   $80                             ; 94FC
        .byte   $D7                             ; 94FD
        .byte   $93                             ; 94FE
        .byte   $92                             ; 94FF
        .byte   $07                             ; 9500
        .byte   $3B                             ; 9501
        jsr     L3B94                           ; 9502
        php                                     ; 9505
        .byte   $80                             ; 9506
        .byte   $D7                             ; 9507
        .byte   $93                             ; 9508
        bcc     L957A                           ; 9509
        stx     $86,y                           ; 950B
        .byte   $87                             ; 950D
        stx     $92,y                           ; 950E
        .byte   $07                             ; 9510
        .byte   $3B                             ; 9511
        bpl     L94A8                           ; 9512
        .byte   $80                             ; 9514
L9515:  .byte   $07                             ; 9515
        sty     $3B,x                           ; 9516
        .byte   $1C                             ; 9518
        .byte   $80                             ; 9519
        .byte   $07                             ; 951A
        sty     $90,x                           ; 951B
        .byte   $7A                             ; 951D
        .byte   $93                             ; 951E
        stx     $9A                             ; 951F
        .byte   $93                             ; 9521
        sty     $0C                             ; 9522
        ora     $02                             ; 9524
        .byte   $04                             ; 9526
        ora     $08                             ; 9527
L9529:  .byte   $92                             ; 9529
        .byte   $03                             ; 952A
        .byte   $82                             ; 952B
L952C:  brk                                     ; 952C
        clc                                     ; 952D
        sty     $82,x                           ; 952E
        inc     L9418,x                         ; 9530
        sty     $86,x                           ; 9533
        .byte   $87                             ; 9535
        stx     $90,y                           ; 9536
        .byte   $92                             ; 9538
        .byte   $93                             ; 9539
        .byte   $23                             ; 953A
        jsr     L0992                           ; 953B
        .byte   $3B                             ; 953E
        jsr     L9094                           ; 953F
        .byte   $AF                             ; 9542
        sta     ($82),y                         ; 9543
        .byte   $13                             ; 9545
        .byte   $57                             ; 9546
        sty     $0C,x                           ; 9547
        .byte   $02                             ; 9549
        .byte   $80                             ; 954A
        .byte   $57                             ; 954B
        sty     $00,x                           ; 954C
        .byte   $02                             ; 954E
        .byte   $82                             ; 954F
        ora     ($57),y                         ; 9550
        sty     $0C,x                           ; 9552
        .byte   $02                             ; 9554
        .byte   $80                             ; 9555
        .byte   $57                             ; 9556
        sty     $00,x                           ; 9557
        .byte   $02                             ; 9559
        .byte   $92                             ; 955A
L955B:  .byte   $03                             ; 955B
        .byte   $82                             ; 955C
        .byte   $13                             ; 955D
L955E:  eor     #$94                            ; 955E
        stx     L9200                           ; 9560
        .byte   $04                             ; 9563
        ora     $1102,x                         ; 9564
        .byte   $02                             ; 9567
        jsr     L1D02                           ; 9568
L956B:  .byte   $02                             ; 956B
        jsr     L1402                           ; 956C
        .byte   $02                             ; 956F
        ora     ($02),y                         ; 9570
        ora     $2002,x                         ; 9572
        .byte   $02                             ; 9575
        .byte   $14                             ; 9576
        .byte   $02                             ; 9577
        .byte   $1D                             ; 9578
        .byte   $02                             ; 9579
L957A:  jsr     L1D02                           ; 957A
        .byte   $02                             ; 957D
        ora     ($02),y                         ; 957E
        .byte   $14                             ; 9580
        .byte   $02                             ; 9581
        ora     ($02),y                         ; 9582
        sty     $94,x                           ; 9584
L9586:  .byte   $82                             ; 9586
        .byte   $13                             ; 9587
        eor     #$94                            ; 9588
        stx     L8400                           ; 958A
        ora     L9200                           ; 958D
        .byte   $04                             ; 9590
        bcc     L9515                           ; 9591
        .byte   $93                             ; 9593
        ora     L9001,x                         ; 9594
        txa                                     ; 9597
        .byte   $93                             ; 9598
        ora     L9001,x                         ; 9599
        .byte   $82                             ; 959C
        .byte   $93                             ; 959D
        ora     ($01),y                         ; 959E
        .byte   $90                             ; 95A0
L95A1:  txa                                     ; 95A1
        .byte   $93                             ; 95A2
        .byte   $11                             ; 95A3
L95A4:  ora     ($90,x)                         ; 95A4
        .byte   $82                             ; 95A6
        .byte   $93                             ; 95A7
        jsr     L9001                           ; 95A8
        txa                                     ; 95AB
        .byte   $93                             ; 95AC
        jsr     L9001                           ; 95AD
        .byte   $82                             ; 95B0
        .byte   $93                             ; 95B1
        ora     L9001,x                         ; 95B2
        txa                                     ; 95B5
        .byte   $93                             ; 95B6
        .byte   $1D                             ; 95B7
L95B8:  ora     ($90,x)                         ; 95B8
        .byte   $82                             ; 95BA
        .byte   $93                             ; 95BB
        jsr     L9001                           ; 95BC
        txa                                     ; 95BF
        .byte   $93                             ; 95C0
        jsr     L9001                           ; 95C1
        .byte   $82                             ; 95C4
        .byte   $93                             ; 95C5
        .byte   $14                             ; 95C6
        ora     ($90,x)                         ; 95C7
        txa                                     ; 95C9
        .byte   $93                             ; 95CA
        .byte   $14                             ; 95CB
        ora     ($90,x)                         ; 95CC
        .byte   $82                             ; 95CE
        .byte   $93                             ; 95CF
        ora     ($01),y                         ; 95D0
        bcc     L955E                           ; 95D2
        .byte   $93                             ; 95D4
        ora     ($01),y                         ; 95D5
        bcc     L955B                           ; 95D7
        .byte   $93                             ; 95D9
        ora     L9001,x                         ; 95DA
        txa                                     ; 95DD
        .byte   $93                             ; 95DE
        ora     L9001,x                         ; 95DF
        .byte   $82                             ; 95E2
        .byte   $93                             ; 95E3
        jsr     L9001                           ; 95E4
        txa                                     ; 95E7
        .byte   $93                             ; 95E8
        jsr     L9001                           ; 95E9
        .byte   $82                             ; 95EC
        .byte   $93                             ; 95ED
        .byte   $14                             ; 95EE
        ora     ($90,x)                         ; 95EF
        txa                                     ; 95F1
        .byte   $93                             ; 95F2
        .byte   $14                             ; 95F3
        ora     ($90,x)                         ; 95F4
        .byte   $82                             ; 95F6
        .byte   $93                             ; 95F7
        ora     L9001,x                         ; 95F8
        txa                                     ; 95FB
        .byte   $93                             ; 95FC
        ora     L9001,x                         ; 95FD
        .byte   $82                             ; 9600
        .byte   $93                             ; 9601
        jsr     L9001                           ; 9602
        txa                                     ; 9605
        .byte   $93                             ; 9606
        jsr     L9001                           ; 9607
        .byte   $82                             ; 960A
        .byte   $93                             ; 960B
        ora     L9001,x                         ; 960C
        txa                                     ; 960F
        .byte   $93                             ; 9610
        ora     L9001,x                         ; 9611
        .byte   $82                             ; 9614
        .byte   $93                             ; 9615
        ora     ($01),y                         ; 9616
        bcc     L95A4                           ; 9618
        .byte   $93                             ; 961A
        ora     ($01),y                         ; 961B
        bcc     L95A1                           ; 961D
        .byte   $93                             ; 961F
        .byte   $14                             ; 9620
        ora     ($90,x)                         ; 9621
        txa                                     ; 9623
        .byte   $93                             ; 9624
        .byte   $14                             ; 9625
        ora     ($90,x)                         ; 9626
        .byte   $82                             ; 9628
        .byte   $93                             ; 9629
        ora     ($01),y                         ; 962A
        bcc     L95B8                           ; 962C
        .byte   $93                             ; 962E
        ora     ($01),y                         ; 962F
        sty     $92,x                           ; 9631
        ora     $92                             ; 9633
        .byte   $04                             ; 9635
        .byte   $82                             ; 9636
        brk                                     ; 9637
        ror     $94                             ; 9638
        sty     $92,x                           ; 963A
        .byte   $02                             ; 963C
        .byte   $82                             ; 963D
        .byte   $02                             ; 963E
        ror     $94                             ; 963F
        sty     $92,x                           ; 9641
        .byte   $02                             ; 9643
        .byte   $82                             ; 9644
        ora     $66                             ; 9645
        sty     $94,x                           ; 9647
        sty     $82,x                           ; 9649
        .byte   $F4                             ; 964B
        sei                                     ; 964C
        tya                                     ; 964D
        .byte   $82                             ; 964E
        .byte   $F4                             ; 964F
        dec     L8E99,x                         ; 9650
        brk                                     ; 9653
        stx     $9A                             ; 9654
        .byte   $93                             ; 9656
        bcc     L96CB                           ; 9657
        .byte   $93                             ; 9659
        .byte   $17                             ; 965A
        jsr     LDF88                           ; 965B
        sty     $64,x                           ; 965E
        ora     #$45                            ; 9660
        .byte   $04                             ; 9662
        asl     $78                             ; 9663
        .byte   $04                             ; 9665
        .byte   $64                             ; 9666
        sty     L9208                           ; 9667
        .byte   $02                             ; 966A
        stx     $BE,y                           ; 966B
        .byte   $63                             ; 966D
        .byte   $FA                             ; 966E
        .byte   $02                             ; 966F
        .byte   $02                             ; 9670
        .byte   $FF                             ; 9671
        ora     ($00,x)                         ; 9672
        .byte   $FF                             ; 9674
        .byte   $FF                             ; 9675
        .byte   $FF                             ; 9676
        .byte   $82                             ; 9677
        .byte   $07                             ; 9678
        ldx     L8C01,y                         ; 9679
        .byte   $FF                             ; 967C
        sty     $A0FF                           ; 967D
        .byte   $04                             ; 9680
        .byte   $C7                             ; 9681
        .byte   $04                             ; 9682
        ldy     #$FF                            ; 9683
        .byte   $04                             ; 9685
        .byte   $32                             ; 9686
        .byte   $02                             ; 9687
        brk                                     ; 9688
        inc     $02FF,x                         ; 9689
        brk                                     ; 968C
        brk                                     ; 968D
        brk                                     ; 968E
        .byte   $03                             ; 968F
        asl     $03                             ; 9690
        brk                                     ; 9692
        .byte   $32                             ; 9693
        ora     $FE                             ; 9694
        .byte   $FF                             ; 9696
        inc     $02FF,x                         ; 9697
        brk                                     ; 969A
        brk                                     ; 969B
        brk                                     ; 969C
        .byte   $07                             ; 969D
        brk                                     ; 969E
        brk                                     ; 969F
        brk                                     ; 96A0
        php                                     ; 96A1
        .byte   $04                             ; 96A2
        .byte   $02                             ; 96A3
        brk                                     ; 96A4
        inc     $02FF,x                         ; 96A5
        brk                                     ; 96A8
        brk                                     ; 96A9
        brk                                     ; 96AA
        ora     #$00                            ; 96AB
        brk                                     ; 96AD
        brk                                     ; 96AE
        php                                     ; 96AF
        .byte   $04                             ; 96B0
        .byte   $FF                             ; 96B1
        .byte   $FF                             ; 96B2
        inc     $02FF,x                         ; 96B3
        brk                                     ; 96B6
        brk                                     ; 96B7
        brk                                     ; 96B8
        .byte   $0B                             ; 96B9
        brk                                     ; 96BA
        brk                                     ; 96BB
        brk                                     ; 96BC
        asl     $04                             ; 96BD
        .byte   $07                             ; 96BF
        brk                                     ; 96C0
        brk                                     ; 96C1
        brk                                     ; 96C2
        brk                                     ; 96C3
        brk                                     ; 96C4
        brk                                     ; 96C5
        brk                                     ; 96C6
        .byte   $0C                             ; 96C7
        brk                                     ; 96C8
        brk                                     ; 96C9
        brk                                     ; 96CA
L96CB:  brk                                     ; 96CB
        sta     $1F                             ; 96CC
        php                                     ; 96CE
        .byte   $23                             ; 96CF
        php                                     ; 96D0
        bit     $08                             ; 96D1
        rol     $0C                             ; 96D3
        plp                                     ; 96D5
        .byte   $02                             ; 96D6
        and     #$02                            ; 96D7
        plp                                     ; 96D9
        php                                     ; 96DA
L96DB:  bit     $08                             ; 96DB
        rol     $20                             ; 96DD
        .byte   $3B                             ; 96DF
        .byte   $14                             ; 96E0
        .byte   $92                             ; 96E1
        .byte   $03                             ; 96E2
        rol     $02                             ; 96E3
        plp                                     ; 96E5
        .byte   $02                             ; 96E6
        sty     $26,x                           ; 96E7
        .byte   $14                             ; 96E9
        bit     $04                             ; 96EA
        .byte   $23                             ; 96EC
        php                                     ; 96ED
        and     ($20,x)                         ; 96EE
        .byte   $3B                             ; 96F0
        php                                     ; 96F1
        bit     $10                             ; 96F2
        rol     $08                             ; 96F4
        plp                                     ; 96F6
        bpl     L9724                           ; 96F7
        bpl     L9724                           ; 96F9
        jsr     L868A                           ; 96FB
        sta     $96,x                           ; 96FE
        bit     $08                             ; 9700
        tya                                     ; 9702
        brk                                     ; 9703
        .byte   $02                             ; 9704
        brk                                     ; 9705
        sty     $0208                           ; 9706
        sty     $0409                           ; 9709
        sty     $020A                           ; 970C
        sty     a:$0B                           ; 970F
        sty     $050D                           ; 9712
        txa                                     ; 9715
        stx     $A3                             ; 9716
        stx     $29,y                           ; 9718
        php                                     ; 971A
        dey                                     ; 971B
        .byte   $02                             ; 971C
        .byte   $97                             ; 971D
        .byte   $3B                             ; 971E
        jsr     L5F90                           ; 971F
        stx     $92,y                           ; 9722
L9724:  .byte   $03                             ; 9724
        .byte   $3B                             ; 9725
        jsr     L3B94                           ; 9726
        .byte   $03                             ; 9729
        .byte   $92                             ; 972A
        .byte   $03                             ; 972B
        .byte   $92                             ; 972C
        .byte   $02                             ; 972D
        .byte   $80                             ; 972E
        .byte   $FB                             ; 972F
        sta     ($80),y                         ; 9730
        .byte   $0C                             ; 9732
        .byte   $92                             ; 9733
        .byte   $80                             ; 9734
        .byte   $FB                             ; 9735
        sta     ($80),y                         ; 9736
        ora     L9492,x                         ; 9738
        .byte   $92                             ; 973B
        .byte   $02                             ; 973C
        .byte   $80                             ; 973D
        rol     L8092                           ; 973E
        .byte   $3F                             ; 9741
        .byte   $92                             ; 9742
        .byte   $80                             ; 9743
        rol     L8092                           ; 9744
        bvc     L96DB                           ; 9747
        sty     $94,x                           ; 9749
        bcc     L97BF                           ; 974B
        .byte   $93                             ; 974D
        stx     $9A                             ; 974E
        .byte   $93                             ; 9750
        .byte   $3B                             ; 9751
        ora     $80                             ; 9752
        cmp     L9296                           ; 9754
        .byte   $07                             ; 9757
        .byte   $3B                             ; 9758
        jsr     L9094                           ; 9759
        .byte   $67                             ; 975C
        stx     $3B,y                           ; 975D
        clc                                     ; 975F
        .byte   $80                             ; 9760
        .byte   $D7                             ; 9761
        .byte   $93                             ; 9762
        bcc     L97D4                           ; 9763
        stx     $86,y                           ; 9765
        .byte   $87                             ; 9767
        stx     $92,y                           ; 9768
        ora     #$3B                            ; 976A
        php                                     ; 976C
        sty     $92,x                           ; 976D
        .byte   $02                             ; 976F
        .byte   $13                             ; 9770
        jsr     L203B                           ; 9771
        .byte   $3B                             ; 9774
        jsr     L203B                           ; 9775
        ora     ($20),y                         ; 9778
        .byte   $3B                             ; 977A
        jsr     L203B                           ; 977B
        .byte   $3B                             ; 977E
        jsr     L9094                           ; 977F
        .byte   $77                             ; 9782
        stx     $86,y                           ; 9783
        txs                                     ; 9785
        .byte   $93                             ; 9786
        sty     $0C                             ; 9787
        clc                                     ; 9789
        .byte   $3B                             ; 978A
        php                                     ; 978B
        .byte   $1F                             ; 978C
        jsr     L183B                           ; 978D
        and     ($08,x)                         ; 9790
        .byte   $23                             ; 9792
        jsr     LFD80                           ; 9793
        stx     $3B,y                           ; 9796
        .byte   $04                             ; 9798
        .byte   $80                             ; 9799
        sbc     $3B96,x                         ; 979A
        .byte   $04                             ; 979D
        .byte   $80                             ; 979E
        sbc     L8096,x                         ; 979F
        sbc     $3B96,x                         ; 97A2
        clc                                     ; 97A5
        stx     $9A                             ; 97A6
        .byte   $93                             ; 97A8
        sty     $0C                             ; 97A9
        clc                                     ; 97AB
        .byte   $3B                             ; 97AC
        asl     $0126                           ; 97AD
        plp                                     ; 97B0
        ora     ($26,x)                         ; 97B1
        .byte   $04                             ; 97B3
        bit     $04                             ; 97B4
        .byte   $23                             ; 97B6
        php                                     ; 97B7
        and     ($08,x)                         ; 97B8
        and     ($01,x)                         ; 97BA
        .byte   $22                             ; 97BC
        ora     ($23,x)                         ; 97BD
L97BF:  .byte   $02                             ; 97BF
        .byte   $1F                             ; 97C0
        .byte   $14                             ; 97C1
        .byte   $3B                             ; 97C2
        jsr     L1680                           ; 97C3
        .byte   $97                             ; 97C6
        .byte   $3B                             ; 97C7
        .byte   $04                             ; 97C8
        .byte   $80                             ; 97C9
        asl     $97,x                           ; 97CA
        .byte   $3B                             ; 97CC
        .byte   $04                             ; 97CD
        .byte   $80                             ; 97CE
        asl     $97,x                           ; 97CF
        stx     $B1                             ; 97D1
        .byte   $96                             ; 97D3
L97D4:  and     #$08                            ; 97D4
        .byte   $80                             ; 97D6
        .byte   $02                             ; 97D7
        .byte   $97                             ; 97D8
        .byte   $3B                             ; 97D9
        clc                                     ; 97DA
        stx     $9A                             ; 97DB
        .byte   $93                             ; 97DD
        .byte   $3B                             ; 97DE
        jsr     L082E                           ; 97DF
        and     $2B08                           ; 97E2
        php                                     ; 97E5
        and     #$08                            ; 97E6
        .byte   $2B                             ; 97E8
        jsr     L183B                           ; 97E9
        rol     $2E08                           ; 97EC
        .byte   $04                             ; 97EF
        and     $2908                           ; 97F0
        php                                     ; 97F3
        bit     $08                             ; 97F4
        .byte   $22                             ; 97F6
        .byte   $04                             ; 97F7
        and     ($10,x)                         ; 97F8
        bit     $10                             ; 97FA
        .byte   $92                             ; 97FC
        php                                     ; 97FD
        .byte   $23                             ; 97FE
        .byte   $04                             ; 97FF
        bit     $04                             ; 9800
        sty     $23,x                           ; 9802
        .byte   $03                             ; 9804
        bit     $03                             ; 9805
L9807:  .byte   $23                             ; 9807
        .byte   $03                             ; 9808
        bit     $03                             ; 9809
        .byte   $92                             ; 980B
        .byte   $04                             ; 980C
        .byte   $23                             ; 980D
        .byte   $02                             ; 980E
        bit     $02                             ; 980F
        sty     $92,x                           ; 9811
        .byte   $12                             ; 9813
L9814:  .byte   $23                             ; 9814
L9815:  ora     ($24,x)                         ; 9815
        ora     ($94,x)                         ; 9817
        .byte   $23                             ; 9819
        jsr     L203B                           ; 981A
        and     ($20,x)                         ; 981D
        .byte   $3B                             ; 981F
        jsr     L201F                           ; 9820
        .byte   $92                             ; 9823
        .byte   $07                             ; 9824
        .byte   $3B                             ; 9825
        jsr     L8694                           ; 9826
L9829:  .byte   $BF                             ; 9829
        stx     $90,y                           ; 982A
L982C:  .byte   $7F                             ; 982C
        stx     $92,y                           ; 982D
        ora     ($3B),y                         ; 982F
        php                                     ; 9831
        plp                                     ; 9832
        bpl     L9858                           ; 9833
        bpl     L9855                           ; 9835
        bpl     L9852                           ; 9837
        php                                     ; 9839
        sty     $3B,x                           ; 983A
        php                                     ; 983C
        plp                                     ; 983D
        bpl     L9863                           ; 983E
        php                                     ; 9840
        and     $2D02                           ; 9841
L9844:  .byte   $04                             ; 9844
L9845:  and     $2D02                           ; 9845
        .byte   $04                             ; 9848
        plp                                     ; 9849
        .byte   $02                             ; 984A
        plp                                     ; 984B
        .byte   $04                             ; 984C
        .byte   $23                             ; 984D
        .byte   $02                             ; 984E
        .byte   $23                             ; 984F
        .byte   $04                             ; 9850
L9851:  .byte   $1E                             ; 9851
L9852:  .byte   $02                             ; 9852
        .byte   $1E                             ; 9853
        .byte   $02                             ; 9854
L9855:  ora     L9204,y                         ; 9855
L9858:  .byte   $04                             ; 9858
        .byte   $3B                             ; 9859
        php                                     ; 985A
        plp                                     ; 985B
        bpl     L9881                           ; 985C
L985E:  bpl     L987E                           ; 985E
        bpl     L987B                           ; 9860
        php                                     ; 9862
L9863:  sty     $80,x                           ; 9863
        sei                                     ; 9865
        tya                                     ; 9866
        .byte   $80                             ; 9867
        dec     L8099,x                         ; 9868
L986B:  and     ($9A,x)                         ; 986B
        .byte   $80                             ; 986D
        and     ($9A,x)                         ; 986E
        stx     $9A                             ; 9870
        .byte   $93                             ; 9872
        .byte   $1F                             ; 9873
L9874:  jsr     L2088                           ; 9874
        .byte   $97                             ; 9877
        sty     $0D                             ; 9878
        brk                                     ; 987A
L987B:  .byte   $80                             ; 987B
        sta     ($98,x)                         ; 987C
L987E:  .byte   $80                             ; 987E
        .byte   $DE                             ; 987F
        .byte   $99                             ; 9880
L9881:  .byte   $92                             ; 9881
L9882:  .byte   $04                             ; 9882
        bcc     L9807                           ; 9883
        .byte   $93                             ; 9885
        rol     $01                             ; 9886
        bcc     L9814                           ; 9888
        .byte   $93                             ; 988A
        rol     $01                             ; 988B
        rol     $01                             ; 988D
        rol     $01                             ; 988F
        bcc     L9815                           ; 9891
        .byte   $93                             ; 9893
        .byte   $23                             ; 9894
        .byte   $01                             ; 9895
L9896:  bcc     $9822                           ; 9896
        .byte   $93                             ; 9898
L9899:  .byte   $23                             ; 9899
        ora     ($90,x)                         ; 989A
        .byte   $82                             ; 989C
        .byte   $93                             ; 989D
        rol     $01                             ; 989E
        bcc     L982C                           ; 98A0
        .byte   $93                             ; 98A2
L98A3:  .byte   $26                             ; 98A3
L98A4:  ora     ($90,x)                         ; 98A4
        .byte   $82                             ; 98A6
        .byte   $93                             ; 98A7
        .byte   $23                             ; 98A8
        ora     ($90,x)                         ; 98A9
        txa                                     ; 98AB
        .byte   $93                             ; 98AC
        .byte   $23                             ; 98AD
L98AE:  ora     ($23,x)                         ; 98AE
        .byte   $01                             ; 98B0
L98B1:  .byte   $23                             ; 98B1
        ora     ($90,x)                         ; 98B2
        .byte   $82                             ; 98B4
        .byte   $93                             ; 98B5
        rol     $01                             ; 98B6
        bcc     L9844                           ; 98B8
L98BA:  .byte   $93                             ; 98BA
        rol     $01                             ; 98BB
        rol     $01                             ; 98BD
        rol     $01                             ; 98BF
        bcc     L9845                           ; 98C1
        .byte   $93                             ; 98C3
        rol     $01                             ; 98C4
        .byte   $90                             ; 98C6
L98C7:  txa                                     ; 98C7
L98C8:  .byte   $93                             ; 98C8
        rol     $01                             ; 98C9
        .byte   $92                             ; 98CB
        .byte   $02                             ; 98CC
        bcc     L9851                           ; 98CD
        .byte   $93                             ; 98CF
        .byte   $23                             ; 98D0
        .byte   $01                             ; 98D1
L98D2:  bcc     L985E                           ; 98D2
        .byte   $93                             ; 98D4
L98D5:  .byte   $23                             ; 98D5
        ora     ($94,x)                         ; 98D6
        .byte   $92                             ; 98D8
        .byte   $02                             ; 98D9
        bcc     L985E                           ; 98DA
L98DC:  .byte   $93                             ; 98DC
        rol     $01                             ; 98DD
L98DF:  bcc     L986B                           ; 98DF
        .byte   $93                             ; 98E1
        rol     $01                             ; 98E2
        sty     $90,x                           ; 98E4
        .byte   $82                             ; 98E6
        .byte   $93                             ; 98E7
        .byte   $23                             ; 98E8
L98E9:  .byte   $01                             ; 98E9
L98EA:  bcc     $9876                           ; 98EA
        .byte   $93                             ; 98EC
        .byte   $23                             ; 98ED
        ora     ($94,x)                         ; 98EE
        bcc     L9874                           ; 98F0
        .byte   $93                             ; 98F2
        rol     $01                             ; 98F3
        bcc     L9881                           ; 98F5
L98F7:  .byte   $93                             ; 98F7
L98F8:  rol     $01                             ; 98F8
        rol     $01                             ; 98FA
        rol     $01                             ; 98FC
        .byte   $90                             ; 98FE
L98FF:  .byte   $82                             ; 98FF
        .byte   $93                             ; 9900
        .byte   $23                             ; 9901
        ora     ($90,x)                         ; 9902
L9904:  txa                                     ; 9904
L9905:  .byte   $93                             ; 9905
        .byte   $23                             ; 9906
        ora     ($90,x)                         ; 9907
        .byte   $82                             ; 9909
        .byte   $93                             ; 990A
        rol     $01                             ; 990B
        bcc     L9899                           ; 990D
        .byte   $93                             ; 990F
        .byte   $26                             ; 9910
L9911:  ora     ($90,x)                         ; 9911
        .byte   $82                             ; 9913
        .byte   $93                             ; 9914
        rol     $01                             ; 9915
        bcc     L98A3                           ; 9917
        .byte   $93                             ; 9919
        rol     $01                             ; 991A
        rol     $01                             ; 991C
L991E:  rol     $01                             ; 991E
        bcc     L98A4                           ; 9920
        .byte   $93                             ; 9922
        rol     $01                             ; 9923
        bcc     L98B1                           ; 9925
        .byte   $93                             ; 9927
        .byte   $26                             ; 9928
L9929:  ora     ($90,x)                         ; 9929
        .byte   $82                             ; 992B
        .byte   $93                             ; 992C
        .byte   $23                             ; 992D
        ora     ($90,x)                         ; 992E
        txa                                     ; 9930
        .byte   $93                             ; 9931
        .byte   $23                             ; 9932
        .byte   $01                             ; 9933
L9934:  .byte   $92                             ; 9934
L9935:  .byte   $04                             ; 9935
        bcc     L98BA                           ; 9936
        .byte   $93                             ; 9938
        rol     $01                             ; 9939
        bcc     L98C7                           ; 993B
        .byte   $93                             ; 993D
        .byte   $26                             ; 993E
L993F:  ora     ($26,x)                         ; 993F
        .byte   $01                             ; 9941
L9942:  rol     $01                             ; 9942
        bcc     L98C8                           ; 9944
        .byte   $93                             ; 9946
        bit     $01                             ; 9947
L9949:  bcc     L98D5                           ; 9949
        .byte   $93                             ; 994B
L994C:  bit     $01                             ; 994C
        bcc     L98D2                           ; 994E
        .byte   $93                             ; 9950
        rol     $01                             ; 9951
        bcc     L98DF                           ; 9953
        .byte   $93                             ; 9955
L9956:  .byte   $26                             ; 9956
L9957:  ora     ($90,x)                         ; 9957
        .byte   $82                             ; 9959
        .byte   $93                             ; 995A
        bit     $01                             ; 995B
        bcc     L98E9                           ; 995D
        .byte   $93                             ; 995F
        bit     $01                             ; 9960
L9962:  bit     $01                             ; 9962
L9964:  bit     $01                             ; 9964
        bcc     L98EA                           ; 9966
        .byte   $93                             ; 9968
        rol     $01                             ; 9969
        bcc     L98F7                           ; 996B
        .byte   $93                             ; 996D
        .byte   $26                             ; 996E
L996F:  ora     ($26,x)                         ; 996F
        ora     ($26,x)                         ; 9971
        ora     ($90,x)                         ; 9973
        .byte   $82                             ; 9975
        .byte   $93                             ; 9976
        bit     $01                             ; 9977
        bcc     L9905                           ; 9979
        .byte   $93                             ; 997B
        bit     $01                             ; 997C
        .byte   $92                             ; 997E
        .byte   $02                             ; 997F
        bcc     L9904                           ; 9980
        .byte   $93                             ; 9982
        and     ($01,x)                         ; 9983
        bcc     L9911                           ; 9985
        .byte   $93                             ; 9987
        and     ($01,x)                         ; 9988
        sty     $92,x                           ; 998A
        .byte   $02                             ; 998C
        bcc     L9911                           ; 998D
        .byte   $93                             ; 998F
        bit     $01                             ; 9990
        bcc     L991E                           ; 9992
        .byte   $93                             ; 9994
        bit     $01                             ; 9995
        sty     $90,x                           ; 9997
        .byte   $82                             ; 9999
        .byte   $93                             ; 999A
        and     ($01,x)                         ; 999B
        bcc     L9929                           ; 999D
        .byte   $93                             ; 999F
        and     ($01,x)                         ; 99A0
        sty     $90,x                           ; 99A2
        .byte   $82                             ; 99A4
        .byte   $93                             ; 99A5
        rol     $01                             ; 99A6
        bcc     L9934                           ; 99A8
        .byte   $93                             ; 99AA
        rol     $01                             ; 99AB
        rol     $01                             ; 99AD
        rol     $01                             ; 99AF
        bcc     L9935                           ; 99B1
        .byte   $93                             ; 99B3
        and     ($01,x)                         ; 99B4
        bcc     L9942                           ; 99B6
        .byte   $93                             ; 99B8
        and     ($01,x)                         ; 99B9
        bcc     L993F                           ; 99BB
        .byte   $93                             ; 99BD
        rol     $01                             ; 99BE
        bcc     L994C                           ; 99C0
        .byte   $93                             ; 99C2
        rol     $01                             ; 99C3
        bcc     L9949                           ; 99C5
        .byte   $93                             ; 99C7
        rol     $01                             ; 99C8
        bcc     L9956                           ; 99CA
        .byte   $93                             ; 99CC
        rol     $01                             ; 99CD
        rol     $01                             ; 99CF
        rol     $01                             ; 99D1
        bcc     L9957                           ; 99D3
        .byte   $93                             ; 99D5
        bit     $01                             ; 99D6
        bcc     L9964                           ; 99D8
        .byte   $93                             ; 99DA
        bit     $01                             ; 99DB
        txa                                     ; 99DD
        bcc     L9962                           ; 99DE
        .byte   $93                             ; 99E0
        and     ($01,x)                         ; 99E1
        bcc     L996F                           ; 99E3
        .byte   $93                             ; 99E5
        and     ($01,x)                         ; 99E6
        txa                                     ; 99E8
        inc     a:$FF,x                         ; 99E9
        brk                                     ; 99EC
        .byte   $02                             ; 99ED
        brk                                     ; 99EE
        brk                                     ; 99EF
        brk                                     ; 99F0
        asl     $09                             ; 99F1
        asl     $00                             ; 99F3
        .byte   $02                             ; 99F5
        .byte   $04                             ; 99F6
        sbc     a:$FF,x                         ; 99F7
        brk                                     ; 99FA
        ora     $00                             ; 99FB
        brk                                     ; 99FD
        brk                                     ; 99FE
        asl     $1E                             ; 99FF
        .byte   $0F                             ; 9A01
        brk                                     ; 9A02
        .byte   $03                             ; 9A03
        .byte   $04                             ; 9A04
        .byte   $FC                             ; 9A05
        .byte   $FF                             ; 9A06
        brk                                     ; 9A07
        brk                                     ; 9A08
        .byte   $04                             ; 9A09
        brk                                     ; 9A0A
        brk                                     ; 9A0B
        brk                                     ; 9A0C
        ora     $0A                             ; 9A0D
        ora     $00                             ; 9A0F
        .byte   $02                             ; 9A11
        .byte   $04                             ; 9A12
        .byte   $02                             ; 9A13
        brk                                     ; 9A14
        inc     $02FF,x                         ; 9A15
        brk                                     ; 9A18
        .byte   $FF                             ; 9A19
        .byte   $FF                             ; 9A1A
        .byte   $02                             ; 9A1B
        .byte   $04                             ; 9A1C
        .byte   $02                             ; 9A1D
        brk                                     ; 9A1E
L9A1F:  .byte   $12                             ; 9A1F
        .byte   $07                             ; 9A20
        bcc     L9A95                           ; 9A21
        .byte   $93                             ; 9A23
        stx     $9A                             ; 9A24
        .byte   $93                             ; 9A26
        .byte   $1F                             ; 9A27
        clc                                     ; 9A28
        tya                                     ; 9A29
        asl     $01                             ; 9A2A
        brk                                     ; 9A2C
        sty     $070D                           ; 9A2D
        sty     $140C                           ; 9A30
        sty     $3214                           ; 9A33
        .byte   $3B                             ; 9A36
        clc                                     ; 9A37
        and     ($10,x)                         ; 9A38
        .byte   $23                             ; 9A3A
        jsr     L9586                           ; 9A3B
        stx     $3B,y                           ; 9A3E
        bpl     L9A66                           ; 9A40
        php                                     ; 9A42
        .byte   $80                             ; 9A43
        .byte   $02                             ; 9A44
        .byte   $97                             ; 9A45
        bit     $08                             ; 9A46
        .byte   $80                             ; 9A48
        .byte   $02                             ; 9A49
        .byte   $97                             ; 9A4A
        stx     $E9                             ; 9A4B
        sta     $0C26,y                         ; 9A4D
        stx     $9A                             ; 9A50
        .byte   $93                             ; 9A52
        bit     $02                             ; 9A53
        .byte   $23                             ; 9A55
        .byte   $02                             ; 9A56
        bit     $1C                             ; 9A57
        .byte   $24                             ; 9A59
L9A5A:  ora     ($26,x)                         ; 9A5A
        ora     ($24,x)                         ; 9A5C
        ora     ($26,x)                         ; 9A5E
        ora     ($24,x)                         ; 9A60
        .byte   $04                             ; 9A62
        .byte   $23                             ; 9A63
        .byte   $04                             ; 9A64
        .byte   $21                             ; 9A65
L9A66:  .byte   $04                             ; 9A66
        .byte   $1F                             ; 9A67
        .byte   $04                             ; 9A68
        ora     L8620,x                         ; 9A69
        .byte   $F7                             ; 9A6C
        sta     $101F,y                         ; 9A6D
        sty     $6414                           ; 9A70
        .byte   $3B                             ; 9A73
        php                                     ; 9A74
        .byte   $80                             ; 9A75
        .byte   $02                             ; 9A76
        .byte   $97                             ; 9A77
        tya                                     ; 9A78
        brk                                     ; 9A79
        .byte   $03                             ; 9A7A
        brk                                     ; 9A7B
        tya                                     ; 9A7C
        .byte   $02                             ; 9A7D
        sbc     L98FF,x                         ; 9A7E
        .byte   $04                             ; 9A81
        .byte   $03                             ; 9A82
        brk                                     ; 9A83
        .byte   $3B                             ; 9A84
        php                                     ; 9A85
L9A86:  .byte   $3B                             ; 9A86
        bpl     L9AC4                           ; 9A87
        bpl     L9AC6                           ; 9A89
        bpl     L9AC8                           ; 9A8B
        bpl     L9ACA                           ; 9A8D
        bpl     L9AB0                           ; 9A8F
        bpl     L9A1F                           ; 9A91
        .byte   $14                             ; 9A93
        .byte   $64                             ; 9A94
L9A95:  .byte   $3B                             ; 9A95
        php                                     ; 9A96
        .byte   $80                             ; 9A97
        .byte   $02                             ; 9A98
        .byte   $97                             ; 9A99
        tya                                     ; 9A9A
        brk                                     ; 9A9B
        .byte   $03                             ; 9A9C
        brk                                     ; 9A9D
        tya                                     ; 9A9E
        .byte   $02                             ; 9A9F
        sbc     L98FF,x                         ; 9AA0
        .byte   $04                             ; 9AA3
        .byte   $03                             ; 9AA4
        brk                                     ; 9AA5
        stx     $9A                             ; 9AA6
        .byte   $93                             ; 9AA8
        .byte   $3B                             ; 9AA9
        php                                     ; 9AAA
        .byte   $1C                             ; 9AAB
        php                                     ; 9AAC
        ora     L8608,x                         ; 9AAD
L9AB0:  ora     $9A                             ; 9AB0
        ora     L860C,x                         ; 9AB2
        txs                                     ; 9AB5
        .byte   $93                             ; 9AB6
        .byte   $1C                             ; 9AB7
        .byte   $02                             ; 9AB8
        ora     L8602,x                         ; 9AB9
        .byte   $13                             ; 9ABC
        txs                                     ; 9ABD
        .byte   $1F                             ; 9ABE
        jsr     L9A86                           ; 9ABF
        .byte   $93                             ; 9AC2
        .byte   $3B                             ; 9AC3
L9AC4:  php                                     ; 9AC4
        .byte   $26                             ; 9AC5
L9AC6:  php                                     ; 9AC6
        .byte   $24                             ; 9AC7
L9AC8:  bpl     L9AED                           ; 9AC8
L9ACA:  bpl     L9AED                           ; 9ACA
        bpl     L9AEB                           ; 9ACC
        bpl     L9A5A                           ; 9ACE
L9AD0:  brk                                     ; 9AD0
        brk                                     ; 9AD1
        brk                                     ; 9AD2
        brk                                     ; 9AD3
        brk                                     ; 9AD4
        brk                                     ; 9AD5
        brk                                     ; 9AD6
        brk                                     ; 9AD7
        brk                                     ; 9AD8
        brk                                     ; 9AD9
        brk                                     ; 9ADA
        brk                                     ; 9ADB
        brk                                     ; 9ADC
        brk                                     ; 9ADD
        brk                                     ; 9ADE
        brk                                     ; 9ADF
        brk                                     ; 9AE0
        brk                                     ; 9AE1
        brk                                     ; 9AE2
        brk                                     ; 9AE3
        brk                                     ; 9AE4
        brk                                     ; 9AE5
        brk                                     ; 9AE6
        brk                                     ; 9AE7
        ora     ($01,x)                         ; 9AE8
        .byte   $01                             ; 9AEA
L9AEB:  ora     ($01,x)                         ; 9AEB
L9AED:  ora     ($01,x)                         ; 9AED
        ora     ($00,x)                         ; 9AEF
        brk                                     ; 9AF1
        brk                                     ; 9AF2
        brk                                     ; 9AF3
        brk                                     ; 9AF4
        brk                                     ; 9AF5
        ora     ($01,x)                         ; 9AF6
        ora     ($01,x)                         ; 9AF8
        ora     ($02,x)                         ; 9AFA
        .byte   $02                             ; 9AFC
        .byte   $02                             ; 9AFD
        .byte   $02                             ; 9AFE
        .byte   $02                             ; 9AFF
        brk                                     ; 9B00
        brk                                     ; 9B01
        brk                                     ; 9B02
        brk                                     ; 9B03
        ora     ($01,x)                         ; 9B04
        ora     ($01,x)                         ; 9B06
        .byte   $02                             ; 9B08
        .byte   $02                             ; 9B09
        .byte   $02                             ; 9B0A
        .byte   $02                             ; 9B0B
        .byte   $03                             ; 9B0C
        .byte   $03                             ; 9B0D
        .byte   $03                             ; 9B0E
        .byte   $03                             ; 9B0F
        brk                                     ; 9B10
        brk                                     ; 9B11
        brk                                     ; 9B12
        brk                                     ; 9B13
        ora     ($01,x)                         ; 9B14
        ora     ($02,x)                         ; 9B16
        .byte   $02                             ; 9B18
        .byte   $02                             ; 9B19
        .byte   $03                             ; 9B1A
        .byte   $03                             ; 9B1B
        .byte   $03                             ; 9B1C
        .byte   $04                             ; 9B1D
        .byte   $04                             ; 9B1E
        .byte   $04                             ; 9B1F
        brk                                     ; 9B20
        brk                                     ; 9B21
        brk                                     ; 9B22
        ora     ($01,x)                         ; 9B23
        ora     ($02,x)                         ; 9B25
        .byte   $02                             ; 9B27
        .byte   $03                             ; 9B28
        .byte   $03                             ; 9B29
        .byte   $03                             ; 9B2A
        .byte   $04                             ; 9B2B
        .byte   $04                             ; 9B2C
        .byte   $04                             ; 9B2D
        ora     $05                             ; 9B2E
        brk                                     ; 9B30
        brk                                     ; 9B31
        brk                                     ; 9B32
        ora     ($01,x)                         ; 9B33
        .byte   $02                             ; 9B35
        .byte   $02                             ; 9B36
        .byte   $03                             ; 9B37
        .byte   $03                             ; 9B38
        .byte   $03                             ; 9B39
        .byte   $04                             ; 9B3A
        .byte   $04                             ; 9B3B
        ora     $05                             ; 9B3C
        asl     $06                             ; 9B3E
        brk                                     ; 9B40
        brk                                     ; 9B41
        ora     ($01,x)                         ; 9B42
        .byte   $02                             ; 9B44
        .byte   $02                             ; 9B45
        .byte   $03                             ; 9B46
        .byte   $03                             ; 9B47
        .byte   $04                             ; 9B48
        .byte   $04                             ; 9B49
        ora     $05                             ; 9B4A
        asl     $06                             ; 9B4C
        .byte   $07                             ; 9B4E
        .byte   $07                             ; 9B4F
        brk                                     ; 9B50
        brk                                     ; 9B51
        ora     ($01,x)                         ; 9B52
        .byte   $02                             ; 9B54
        .byte   $02                             ; 9B55
        .byte   $03                             ; 9B56
        .byte   $03                             ; 9B57
        .byte   $04                             ; 9B58
        ora     $05                             ; 9B59
        asl     $06                             ; 9B5B
        .byte   $07                             ; 9B5D
        .byte   $07                             ; 9B5E
        php                                     ; 9B5F
        brk                                     ; 9B60
        brk                                     ; 9B61
        ora     ($01,x)                         ; 9B62
        .byte   $02                             ; 9B64
        .byte   $03                             ; 9B65
        .byte   $03                             ; 9B66
        .byte   $04                             ; 9B67
        ora     $05                             ; 9B68
        asl     $06                             ; 9B6A
        .byte   $07                             ; 9B6C
        php                                     ; 9B6D
        php                                     ; 9B6E
        ora     #$00                            ; 9B6F
        brk                                     ; 9B71
        ora     ($02,x)                         ; 9B72
        .byte   $02                             ; 9B74
        .byte   $03                             ; 9B75
        .byte   $04                             ; 9B76
        .byte   $04                             ; 9B77
        ora     $06                             ; 9B78
        asl     $07                             ; 9B7A
        php                                     ; 9B7C
        php                                     ; 9B7D
        ora     #$0A                            ; 9B7E
        brk                                     ; 9B80
        brk                                     ; 9B81
        ora     ($02,x)                         ; 9B82
        .byte   $03                             ; 9B84
        .byte   $03                             ; 9B85
        .byte   $04                             ; 9B86
        ora     $06                             ; 9B87
        asl     $07                             ; 9B89
        php                                     ; 9B8B
        ora     #$09                            ; 9B8C
        asl     a                               ; 9B8E
        .byte   $0B                             ; 9B8F
        brk                                     ; 9B90
        brk                                     ; 9B91
        ora     ($02,x)                         ; 9B92
        .byte   $03                             ; 9B94
        .byte   $04                             ; 9B95
        .byte   $04                             ; 9B96
        ora     $06                             ; 9B97
        .byte   $07                             ; 9B99
        php                                     ; 9B9A
        php                                     ; 9B9B
        ora     #$0A                            ; 9B9C
        .byte   $0B                             ; 9B9E
        .byte   $0C                             ; 9B9F
        brk                                     ; 9BA0
        brk                                     ; 9BA1
        ora     ($02,x)                         ; 9BA2
        .byte   $03                             ; 9BA4
        .byte   $04                             ; 9BA5
        ora     $06                             ; 9BA6
        .byte   $07                             ; 9BA8
        .byte   $07                             ; 9BA9
        php                                     ; 9BAA
        ora     #$0A                            ; 9BAB
        .byte   $0B                             ; 9BAD
        .byte   $0C                             ; 9BAE
        ora     a:$00                           ; 9BAF
        ora     ($02,x)                         ; 9BB2
        .byte   $03                             ; 9BB4
        .byte   $04                             ; 9BB5
        ora     $06                             ; 9BB6
        .byte   $07                             ; 9BB8
        php                                     ; 9BB9
        ora     #$0A                            ; 9BBA
        .byte   $0B                             ; 9BBC
        .byte   $0C                             ; 9BBD
        ora     a:$0E                           ; 9BBE
        ora     ($02,x)                         ; 9BC1
        .byte   $03                             ; 9BC3
        .byte   $04                             ; 9BC4
        ora     $06                             ; 9BC5
        .byte   $07                             ; 9BC7
        php                                     ; 9BC8
        ora     #$0A                            ; 9BC9
        .byte   $0B                             ; 9BCB
        .byte   $0C                             ; 9BCC
        ora     $0F0E                           ; 9BCD
