# Makefile — RISC-V 32 QEMU bare-metal template
#
# Toolchain: riscv64-unknown-elf-* (handles RV32 via -march=rv32...)
# Install on Debian/Ubuntu:  sudo apt install gcc-riscv64-unknown-elf binutils-riscv64-unknown-elf
# QEMU:                      sudo apt install qemu-system-misc
#
# Typical workflow:
#   make          — build everything
#   make run      — build + run under QEMU

PREFIX  ?= riscv64-unknown-elf
CC      = $(PREFIX)-gcc
LD      = $(PREFIX)-gcc
AR      = $(PREFIX)-ar
OBJCOPY = $(PREFIX)-objcopy
OBJDUMP = $(PREFIX)-objdump
GDB     = $(PREFIX)-gdb


include qemu.mk


CFLAGS += -c -fdump-rtl-dfinish -fstack-usage


# All C and asm sources in this directory
SRCS_C := $(wildcard *.c)
SRCS_S := $(wildcard *.s *.S)

# Map foo.c -> obj/foo.c.o, foo.S -> obj/foo.S.o
OBJS   := $(patsubst %.c,obj/%.c.o,$(SRCS_C)) \
          $(patsubst %.s,obj/%.s.o,$(SRCS_S)) \
          $(patsubst %.S,obj/%.S.o,$(SRCS_S))


LINKDEPS += $(OBJS)


obj/_ELFNAME_%.o: $(LINKDEPS)
	@echo "  GEN     $@"
	$(Q)echo "const char _elf_name[] = \"$(ELFNAME)\";" | \
		$(CC) -x c -c -o $@ $(filter-out -g3,$(CFLAGS)) -

elf/%.elf: obj/_ELFNAME_%.elf.o $(LINKDEPS)
	@echo "  LD      $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(LD) $(LDFLAGS) -o $@ $(filter %.o,$^) -Wl,--start-group $(LDLIBS) -Wl,--end-group

obj/%.a:
	@echo "  AR      $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(AR) rcs $@ $(filter %.o,$^)

bin/%.bin: elf/%.elf
	@echo "  OBJCOPY $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(OBJCOPY) -Obinary $< $@

bin/%.hex: elf/%.elf
	@echo "  OBJCOPY $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(OBJCOPY) -Oihex $< $@

obj/%.c.o: %.c
	@echo "  CC      $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(CC) -c -o $@ $(CFLAGS) $<

obj/%.S.o: %.S
	@echo "  AS      $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(CC) -c -o $@ $(CFLAGS) $<

obj/%.s.o: %.s
	@echo "  AS      $@"
	$(Q)[ -d $(@D) ] || mkdir -p $(@D)
	$(Q)$(CC) -c -o $@ $(CFLAGS) $<


clean:
	find . -name \*.o   -type f -exec rm -f {} \;
	find . -name \*.d   -type f -exec rm -f {} \;
	find . -name \*.su  -type f -exec rm -f {} \;
	find . -name \*.dfinish -type f -exec rm -f {} \;
	rm -rf obj/ bin/ elf/
