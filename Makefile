# Crazee Rider: BBC Micro original and C64 port.
#
# BBC:  src/*.6502 + Master.mak/Prebuild.mak    (beebasm)
# C64:  src-c64/*.asm + Master-c64.mak.asm      (cc65)
# object/ is shared by both; object-c64/ holds the C64-converted graphics.

# --- External tools (outside this repo) -------------------------------
# tools.cfg (not checked in - copy tools.cfg.tmpl) can set any of them;
# anything not set is run by its plain name from PATH. One NAME=value a
# line, so make and the shell read it the same.
-include tools.cfg
# a leading ~ - which the shell expands but make and cc65 don't
tilde = $(patsubst ~%,$(HOME)%,$(1))
# the shared rad-tools folder: tools.cfg, else a tools/rad-tools or rad-tools folder beside the ports
RAD_TOOLS ?= $(firstword $(wildcard ../tools/rad-tools ../../tools/rad-tools ../../../tools/rad-tools ../rad-tools))
override RAD_TOOLS := $(call tilde,$(RAD_TOOLS))
# cc65 finds its asminc/ and lib/ (c64.lib) through CC65_HOME
ifneq ($(strip $(CC65_HOME)),)
CC65_HOME := $(call tilde,$(CC65_HOME))
export CC65_HOME
CA65     ?= $(CC65_HOME)/bin/ca65
LD65     ?= $(CC65_HOME)/bin/ld65
C64LIB   := $(CC65_HOME)/lib/c64.lib
endif
CA65     ?= ca65
LD65     ?= ld65
C64LIB   ?= c64.lib
BEEBASM  ?= beebasm
X64SC    ?= x64sc
X64FLAGS ?= -autostartprgmode 1 -VICIIfilter 0
PYTHON   ?= python3
ZIP      ?= zip
BEM     ?= b-em
BEM_DIR  ?=
override CA65    := $(call tilde,$(CA65))
override LD65    := $(call tilde,$(LD65))
override BEEBASM := $(call tilde,$(BEEBASM))
override X64SC   := $(call tilde,$(X64SC))
override BEM     := $(call tilde,$(BEM))
override BEM_DIR := $(call tilde,$(BEM_DIR))

BBC := build/bbc
C64 := build/c64

BBC_SSD   := $(BBC)/CrazeeRiderBBC.ssd
C64_PRG   := $(C64)/CrazeeRider-c64.PRG
ATTRACT_BIN := $(C64)/attract_e000.bin
ART_PIC     := $(C64)/attract_pic.bin
ART_FLAG    := $(C64)/attract_flag.bin
PANEL_PACK  := $(C64)/panel_pack.bin
NATIVE_PRG := $(C64)/AttractNative-c64.PRG
INTRO_PRG  := $(C64)/intro.PRG
C64_D64    := $(C64)/CrazeeRider-c64.d64

C64_DEPS := $(wildcard src-c64/*.asm src-c64/*.inc object/O.* object-c64/O.*) \
            disasm/enhanced/raw/36_MCRsr6

.PHONY: all bbc c64 d64 run run-prg run-bbc run-c64 attract-native run-attract-native zip release publish check-release clean help
.DELETE_ON_ERROR:

all: bbc c64 d64

help:
	@echo "make [all]             build BBC disc image and C64 PRG"
	@echo "make bbc               $(BBC_SSD)"
	@echo "make c64               $(C64_PRG)"
	@echo "make d64               $(C64_D64): loading screen + game (LOAD\"*\",8,1)"
	@echo "make run (run-c64)     build the disk and run it in VICE, loading screen first"
	@echo "make run-prg           run the game PRG alone in VICE"
	@echo "make run-bbc           build and run the BBC disc in b-em (Master 128)"
	@echo "make attract-native    attract tune listening test"
	@echo "make run-attract-native"
	@echo "make zip               build/CrazeeRider-C64.zip: the disk, the game PRG alone, README.md"
	@printf '%b\n' "$(RELEASE_HELP)"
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
$(ATTRACT_BIN): tools/relocate_attract.py disasm/enhanced/raw/36_MCRsr6 | $(C64)
	$(PYTHON) tools/relocate_attract.py $@

# The attract picture and flag frames, from the Enhanced disc.
$(ART_PIC) $(ART_FLAG) &: tools/gen_attract_art.py tools/bbc_gfx_to_c64.py \
                disasm/enhanced/raw/36_MCRsr5 | $(C64)
	$(PYTHON) tools/gen_attract_art.py $(ART_PIC) $(ART_FLAG)

# The dashboard panel: the 5 rows of it that fit.
$(PANEL_PACK): object-c64/O.NEWPANL tools/pack_gfx.py tools/gen_attract_art.py | $(C64)
	$(PYTHON) tools/pack_gfx.py $< 1600 $@

$(C64_PRG): $(ATTRACT_BIN) $(ART_PIC) $(ART_FLAG) $(PANEL_PACK)
$(eval $(call c64_program,$(C64_PRG),Master-c64.mak.asm,crazeerider-c64.cfg))
$(INTRO_PRG): $(ART_PIC)
$(eval $(call c64_program,$(INTRO_PRG),intro/intro.asm,intro/intro.cfg))
$(eval $(call c64_program,$(NATIVE_PRG),AttractNative-test-c64.mak.asm,crazeerider-c64.cfg))

$(BBC) $(C64):
	mkdir -p $@

d64: $(C64_D64)
$(C64_D64): $(INTRO_PRG) $(C64_PRG)
	$(RAD_D64) $@ "crazee rider,cr" $(INTRO_PRG) crazeerider $(C64_PRG) game

# the loading screen is autostarted; the game loads from the disk as device 8
run: run-c64
run-c64: $(C64_D64)
	$(X64SC) $(X64FLAGS) -virtualdev8 +drive8truedrive +autostart-handle-tde -8 $< $(INTRO_PRG)
run-prg: $(C64_PRG)
	$(X64SC) $(X64FLAGS) $<
run-bbc: $(BBC_SSD)
	$(if $(BEM_DIR),cd $(BEM_DIR) && )$(BEM) -m10 -disc $(abspath $<) -autoboot
run-attract-native: $(NATIVE_PRG)
	$(X64SC) $(X64FLAGS) $<

# --- Releases ------------------------------------------------------------
# the C64 release: the disk (loading screen, then the game), the game alone, the README
C64_ZIP := build/CrazeeRider-C64.zip
STAGE   := build/zip
zip: $(C64_ZIP)
$(C64_ZIP): $(C64_D64) $(C64_PRG) README.md
	@mkdir -p $(STAGE)
	cp $(C64_D64) $(STAGE)/CrazeeRider-C64.d64
	cp $(C64_PRG) $(STAGE)/CrazeeRider-C64-game-only.prg
	cp README.md $(STAGE)/README.md
	rm -f $@
	cd $(STAGE) && $(ZIP) -q -X ../$(@F) CrazeeRider-C64.d64 CrazeeRider-C64-game-only.prg README.md

# --- Releases: the shared rules in rad-tools/release.mk (make release, make publish TAG=vX.Y.Z; see its header) ---
RELEASE_NAME    := CrazeeRider-C64
RELEASE_ZIPS    := $(C64_ZIP)
RELEASE_ZIPCMD  := $(ZIP)
-include $(RAD_TOOLS)/mk/port.mk
ifndef RAD_PORT_MK
release publish check-release:
	@echo "$@: needs rad-tools (RAD_TOOLS=/path/to/rad-tools in tools.cfg, or a tools/rad-tools folder beside the ports)" >&2; exit 1
endif
# the disk image is written by rad-tools c64/d64.py (the bytes c1541 writes)
RAD_D64 ?= $(error make d64 needs rad-tools with c64/d64.py (RAD_TOOLS=/path/to/rad-tools in tools.cfg))

clean:
	rm -rf build O.DOWN
