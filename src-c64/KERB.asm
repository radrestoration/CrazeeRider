;\
;\ Crazee Rider ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm
;\ (c) Kevin Edwards 1986-2018
;\ Twitter @KevEdwardsRetro

;\ REM SAVE"KERB"
;\ B%=P%
;\ [OPT pass

kerb_width:
;\ OPT FNloaddata("O.KERB",road_height*2)
.incbin "object/O.KERB"  ;\ MISMATCH!!!!! File is 80 bytes, road_height is 80*2!

kerb_col:
;\ OPT FNloaddata("O.KERBCOL",road_height*5)
.incbin "object/O.KERBCOL"

mount_gra:
;\ OPT FNloaddata("O.MOUNTIN",&200)
.incbin "object-c64/O.MOUNTIN"

digits:
;\ OPT FNloaddata("O.DIGITS",&140)
.incbin "object-c64/O.DIGITS"

lightgra:
;\ OPT FNloaddata("O.LIGHTS",&C0)
.incbin "object-c64/O.LIGHTS"

hitsgra:
;\ OPT FNloaddata("O.HITS",&80)
.incbin "object-c64/O.HITS"

chqflag:
;\ OPT FNloaddata("O.FLAGDAT",&100)
.incbin "object-c64/O.FLAGDAT"

; High score table: 6 entries of 6 score digits + 16 name chars (the
; BBC's own character encoding, ASCII-32), directly below the charset
; exactly as the original loader laid them out (DOWN.6502).
hsbase:
.incbin "object/O.ENTRIES"

charset:
.incbin "object/O.CHARDAT"

; Static HUD graphics the BBC loader put straight on screen: the SCORE
; label (80 bytes each for bitmap rows 0 and 1) and the dashboard panel
; (compressed; only its top 5 rows fit the C64's 40-line dashboard).
score_gra:
.incbin "object-c64/O.SCORE"
panel_packed:
.incbin "build/c64/panel_pack.bin"

;\ ]
;\ PRINT"Kerb etc.  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
;\ PAGE=PG%
;\ RETURN

;\ DEF FNloaddata(filfsp$,size%)
;\  IF pass>4 O%=O%+size%:P%=P%+size%:=pass
;\  OSCLI("LOAD "+filfsp$+" "+STR$~(O%))
;\  O%=O%+size%:P%=P%+size%
;\ =pass
