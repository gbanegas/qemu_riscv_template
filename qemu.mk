all: bin/qemu-test.bin

LDSCRIPT   = common/riscv/virt.ld

# -march=rv32imac_zicsr  — RV32 base + M(mul/div) + A(atomics) + C(compressed)
#                          + Zicsr (CSR instructions, explicit since GCC 12).
#                          Drop _zicsr if your toolchain is GCC ≤ 11.
# -mabi=ilp32            — 32-bit integer ABI, no hardware float.
ARCH_FLAGS += -march=rv32imac_zicsr -mabi=ilp32

CFLAGS += \
	$(ARCH_FLAGS) \
	--specs=nosys.specs \
	-Icommon \
	-Icommon/riscv

CPPFLAGS += \
	-DRISCV_VIRT

LDFLAGS += \
	-fuse-ld=bfd \
	--specs=nosys.specs \
	-nostartfiles \
	-Wl,--wrap=_sbrk \
	-Wl,--no-warn-rwx-segments \
	-ffreestanding \
	-Lobj \
	$(ARCH_FLAGS) \
	-T$(LDSCRIPT)

LIBHAL_SRC := \
	common/riscv/startup_riscv.S \
	common/hal-riscv.c \
	common/randombytes.c

objs = $(addprefix obj/,$(addsuffix .o,$(1)))
obj/libriscvhal.a: $(call objs,$(LIBHAL_SRC))

LDLIBS  += -lriscvhal
LIBDEPS += obj/libriscvhal.a

LINKDEPS += $(LDSCRIPT) $(LIBDEPS) obj/test.c.o

# -----------------------------------------------------------------------
# QEMU settings
#   -machine virt   : generic RISC-V virtual board
#   -bios none      : skip OpenSBI / U-Boot; jump straight to our binary
#   -nographic      : redirect UART0 to the terminal
#
# run: uses the ELF (not the raw .bin) so QEMU resolves the correct load
# address from the ELF headers — more reliable than a raw binary.
# -----------------------------------------------------------------------
ENABLE_QEMU_TESTS = 1
QEMU      = qemu-system-riscv32
QEMUFLAGS = -machine virt -bios none -nographic

run: elf/qemu-test.elf
	$(QEMU) $(QEMUFLAGS) -kernel elf/qemu-test.elf
