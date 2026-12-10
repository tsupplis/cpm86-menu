CC     = aztec43_acc
AR     = aztec43_lib
LD     = aztec43_acc
ASM86  = cpm86_asm86
GENCMD = cpm86_gencmd

# Flags common to both CP/M-86 builds
CFLAGS = -I. -squeeze

# --------------------------------------------------------------------
# Top-level targets
# --------------------------------------------------------------------
all: menu.lib tstapmnu.cmd menu.cmd msub.cmd hello.cmd mclean.cmd mcheck.cmd

# --------------------------------------------------------------------
# Link targets
# --------------------------------------------------------------------
MENU_OBJ = menu.o menudat.o menuexec.o menusub.o menuexe.o

menu.cmd: $(MENU_OBJ) subretry.o menu.lib util.lib
	$(LD) -o $@ $(MENU_OBJ) subretry.o menu.lib util.lib

msub.cmd: msub.o subretry.o util.lib
	$(LD) -o $@ msub.o subretry.o util.lib

hello.cmd: hello.o util.lib
	$(LD) -o $@ hello.o util.lib

# MCHECK: the MENU parser built with -DMCHECK (reports what it skips)
# util.lib twice: subfile.o (sub_readln) needs sub_append from sub.o, which
# the one-pass linker has already passed
mcheck.cmd: mcheck.o menudatk.o util.lib
	$(LD) -o $@ mcheck.o menudatk.o util.lib util.lib

menu.o menukey.o: menukey.h
menukey.o: conio.h
$(MENU_OBJ): menudat.h
menu.o menuexec.o menusub.o menuexe.o: menuexec.h
menuexec.o menusub.o menuexe.o: util.h
menuexec.o menusub.o: sub.h

menudatk.o: menudat.c menudat.h
	$(CC) $(CFLAGS) -DMCHECK -c -o $@ menudat.c

# MCLEAN is assembler, 8080 model (CS = DS = ES = SS)
mclean.cmd: mclean.h86
	$(GENCMD) $< 8080

mclean.h86: mclean.a86
	$(ASM86) $<

# --------------------------------------------------------------------
# Compile rules
# --------------------------------------------------------------------
%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

os.o: os.asm
	$(CC) -c -o $@ $<

# --------------------------------------------------------------------
# Test image
# --------------------------------------------------------------------
MENU_PROGRAMS = menu.cmd msub.cmd hello.cmd mclean.cmd mcheck.cmd tstapmnu.cmd
USER0_FILES = $(MENU_PROGRAMS) menu.dat menu1.dat menu2.dat batch.sub nest.sub $(wildcard tests/soak/*)
# The nested user-hop launches MENU and MCLEAN in user 4.
USER4_FILES = hello.cmd menu.cmd mclean.cmd $(wildcard tests/soak4/*)

cpmtest.img: $(USER0_FILES) $(USER4_FILES) Makefile diskdefs ref/bootsect.bin ref/loader.bin tools/pack_floppy_320.py tools/pack_floppy_order.py
	@set -e; work=$$(mktemp -d ./.media.XXXXXXXX); trap 'rm -rf "$$work"' EXIT; \
	python3 tools/pack_floppy_320.py "$$work/logical.img" --format cpm86-320 --boot ref/bootsect.bin --loader ref/loader.bin; \
	cpmcp -f cpm86-320 "$$work/logical.img" $(USER0_FILES) 0:; \
	cpmcp -f cpm86-320 "$$work/logical.img" $(USER4_FILES) 4:; \
	python3 tools/pack_floppy_order.py twist "$$work/logical.img" "$$work/physical.img"; \
	mv "$$work/physical.img" $@

# --------------------------------------------------------------------
# Binary zip
# --------------------------------------------------------------------
# Programs, the sample menus/jobs they use (HELLO is the demo program the
# samples launch), and the soak test. -j: flat archive, no tests/soak folder.
DIST_CMD  = $(MENU_PROGRAMS)
DIST_DAT  = menu.dat menu1.dat menu2.dat tests/soak/soak.dat
DIST_SUB  = batch.sub nest.sub tests/soak/soak.sub tests/soak/soaka.sub tests/soak/soakb.sub tests/soak/soakm.sub

dist: menu.zip msub.zip

menu.zip msub.zip: $(DIST_CMD) $(DIST_DAT) $(DIST_SUB) menu.lib menu.h
	rm -f $@
	zip -j $@ $^

# --------------------------------------------------------------------
# Utility
# --------------------------------------------------------------------
clean:
	$(RM) apitest.cmd cpmtest.img *.o *.h86 *.lst *.sym menu.cmd msub.cmd hello.cmd mclean.cmd mcheck.cmd tstapmnu.cmd menu.lib menu.zip msub.zip

apitest.o: tests/apitest.c menu.h
	$(CC) $(CFLAGS) -c -o $@ $<

apitest.cmd: apitest.o menu.lib util.lib
	$(LD) -o $@ $^

test-runtime: all apitest.cmd
	python3 tools/runtime.py

.PHONY: test test-runtime cpm86test
test: test-runtime

cpm86test: cpmtest.img
	./cpm86

menusub.o msub.o subretry.o: subretry.h

menu.lib: menulib.o menukey.o
	$(RM) $@
	$(AR) $@ $^

menu.o menulib.o tstapmnu.o: menu.h
menulib.o: conio.h menukey.h

tstapmnu.cmd: tstapmnu.o menu.lib util.lib
	$(LD) -o $@ $^
