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
TEST_PRG  := $(C64)/AttractTest-c64.PRG
IDIOM_PRG := $(C64)/AttractIdiom-c64.PRG

C64_DEPS := $(wildcard src-c64/*.asm src-c64/*.inc object/O.* object-c64/O.*)

.PHONY: all bbc c64 attract-test attract-idiom run run-c64 \
        run-attract-test run-attract-idiom clean help
.DELETE_ON_ERROR:

all: bbc c64

help:
	@echo "make [all]             build BBC disc image and C64 PRG"
	@echo "make bbc               $(BBC_SSD)"
	@echo "make c64               $(C64_PRG)"
	@echo "make run (run-c64)     build and run the C64 game in VICE"
	@echo "make attract-test      C64 attract music test harness"
	@echo "make attract-idiom     C64 'idiomatic SID' music test harness"
	@echo "make run-attract-test / run-attract-idiom"
	@echo "make clean             remove build output"

bbc: $(BBC_SSD)
c64: $(C64_PRG)
attract-test: $(TEST_PRG)
attract-idiom: $(IDIOM_PRG)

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

$(eval $(call c64_program,$(C64_PRG),Master-c64.mak.asm,crazeerider-c64.cfg))
$(eval $(call c64_program,$(TEST_PRG),Attract-test-c64.mak.asm,attract-test-c64.cfg))
$(eval $(call c64_program,$(IDIOM_PRG),AttractIdiom-test-c64.mak.asm,attract-test-c64.cfg))

$(BBC) $(C64):
	mkdir -p $@

run: run-c64
run-c64: $(C64_PRG)
	$(X64) $(X64FLAGS) $<
run-attract-test: $(TEST_PRG)
	$(X64) $(X64FLAGS) $<
run-attract-idiom: $(IDIOM_PRG)
	$(X64) $(X64FLAGS) $<

clean:
	rm -rf build O.DOWN
