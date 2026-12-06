# Crazee Rider: BBC Micro original and C64 port.
#
# BBC:  src/*.6502 + Master.mak/Prebuild.mak    (beebasm)
# C64:  src-c64/*.asm + Master-c64.mak.asm      (cc65)
# object/ is shared by both; object-c64/ holds the C64-converted graphics.

CC65     ?= /home/peter/retro/emulators/cc65
CA65     := $(CC65)/bin/ca65
LD65     := $(CC65)/bin/ld65
C64LIB   := $(CC65)/lib/c64.lib
BEEBASM  ?= beebasm
X64      ?= x64sc
X64FLAGS ?= -autostartprgmode 1 -VICIIfilter 0

BBC := build/bbc
C64 := build/c64

BBC_SSD   := $(BBC)/CrazeeRiderBBC.ssd
C64_PRG   := $(C64)/CrazeeRider-c64.PRG
ATTRACT_BIN := $(C64)/attract_e000.bin
ART_PIC     := $(C64)/attract_pic.bin
ART_FLAG    := $(C64)/attract_flag.bin
PANEL_PACK  := $(C64)/panel_pack.bin
NATIVE_PRG := $(C64)/AttractNative-c64.PRG

C64_DEPS := $(wildcard src-c64/*.asm src-c64/*.inc object/O.* object-c64/O.*) \
            disasm/enhanced/raw/36_MCRsr6

.PHONY: all bbc c64 run run-c64 attract-native run-attract-native clean help
.DELETE_ON_ERROR:

all: bbc c64

help:
	@echo "make [all]             build BBC disc image and C64 PRG"
	@echo "make bbc               $(BBC_SSD)"
	@echo "make c64               $(C64_PRG)"
	@echo "make run (run-c64)     build and run the C64 game in VICE"
	@echo "make attract-native    attract tune listening test"
	@echo "make run-attract-native"
	@echo "make clean             remove build output"

bbc: $(BBC_SSD)
c64: $(C64_PRG)
attract-native: $(NATIVE_PRG)

# Prebuild writes O.DOWN to the project root, where Master.mak INCBINs it.
$(BBC_SSD): Master.mak Prebuild.mak CR_BLANK.SSD bas_extra/LOADER.bas.txt \
            $(wildcard src/*.6502 object/O.*) | $(BBC)
	$(BEEBASM) -i Prebuild.mak
	$(BEEBASM) -i Master.mak -di CR_BLANK.SSD -do $@

# $(1) PRG, $(2) top-level source, $(3) linker config
define c64_program
$(1): $(2) $(3) $$(C64_DEPS) | $$(C64)
	$$(CA65) -t c64 -l $$(@:.PRG=.list) -o $$(@:.PRG=.o) $(2)
	$$(LD65) -C $(3) -m $$(@:.PRG=.map) -o $$@ $$(@:.PRG=.o) $$(C64LIB)
endef

# The attract tune engine, moved to where the game can run it (takes a while).
$(ATTRACT_BIN): tools/relocate_attract.py disasm/tools/cpu6502.py \
                disasm/enhanced/raw/36_MCRsr6 | $(C64)
	python3 tools/relocate_attract.py $@

# The attract picture and flag frames, from the Enhanced disc.
$(ART_PIC) $(ART_FLAG) &: tools/gen_attract_art.py tools/bbc_gfx_to_c64.py \
                tools/mos6502.py disasm/enhanced/raw/36_MCRsr5 | $(C64)
	python3 tools/gen_attract_art.py $(ART_PIC) $(ART_FLAG)

# The dashboard panel: the 5 rows of it that fit.
$(PANEL_PACK): object-c64/O.NEWPANL tools/pack_gfx.py tools/gen_attract_art.py | $(C64)
	python3 tools/pack_gfx.py $< 1600 $@

$(C64_PRG): $(ATTRACT_BIN) $(ART_PIC) $(ART_FLAG) $(PANEL_PACK)
$(eval $(call c64_program,$(C64_PRG),Master-c64.mak.asm,crazeerider-c64.cfg))
$(eval $(call c64_program,$(NATIVE_PRG),AttractNative-test-c64.mak.asm,crazeerider-c64.cfg))

$(BBC) $(C64):
	mkdir -p $@

run: run-c64
run-c64: $(C64_PRG)
	$(X64) $(X64FLAGS) $<
run-attract-native: $(NATIVE_PRG)
	$(X64) $(X64FLAGS) $<

clean:
	rm -rf build O.DOWN
