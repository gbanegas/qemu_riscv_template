/* startup_riscv.S
 * Minimal RISC-V 32 bare-metal startup for the QEMU "virt" machine.
 *
 * Memory layout (virt machine):
 *   0x00100000  SiFive test device  (write 0x5555=PASS, 0x3333=FAIL)
 *   0x10000000  NS16550A UART
 *   0x80000000  DRAM (128 MiB) — we are loaded here
 */

    .section .text.entry, "ax", @progbits
    .global  _start
    .type    _start, @function

_start:
    /* Install trap handler before touching anything else */
    la   t0, _trap_handler
    csrw mtvec, t0

    /* Disable all machine-mode interrupts */
    csrw mie, zero

    /* -------------------------------------------------------
     * Set up the global pointer.
     * The .option norelax pair prevents the assembler from
     * optimising this la itself via GP (which would be circular).
     * ------------------------------------------------------- */
    .option push
    .option norelax
    la   gp, __global_pointer$
    .option pop

    /* Set up the stack pointer (grows downward from __stack_top) */
    la   sp, __stack_top

    /* -------------------------------------------------------
     * Zero-initialise BSS
     * ------------------------------------------------------- */
    la   a0, __bss_start__
    la   a1, __bss_end__
    bgeu a0, a1, .Lbss_done
.Lbss_loop:
    sw   zero, 0(a0)
    addi a0, a0, 4
    bltu a0, a1, .Lbss_loop
.Lbss_done:

    /* Run newlib/C++ global constructors */
    call __libc_init_array

    /* Jump to user code */
    li   a0, 0          /* argc = 0 */
    li   a1, 0          /* argv = NULL */
    call main

    /* -------------------------------------------------------
     * main() returned — signal PASS to QEMU and halt.
     * Writing 0x5555 to the SiFive test device causes QEMU
     * to exit with code 0.
     * ------------------------------------------------------- */
    li   t0, 0x100000
    li   t1, 0x5555
    sw   t1, 0(t0)

.Lhang:
    j    .Lhang          /* should never reach here */

    .size _start, . - _start


/* -----------------------------------------------------------------------
 * Trap handler — any unexpected exception signals FAIL and halts QEMU.
 * Writing 0x3333 to the SiFive test device exits with a non-zero code.
 * ----------------------------------------------------------------------- */
    .section .text, "ax", @progbits
    .global  _trap_handler
    .type    _trap_handler, @function
    .align   2

_trap_handler:
    li   t0, 0x100000
    li   t1, 0x3333     /* FAIL */
    sw   t1, 0(t0)
    j    .              /* halt */

    .size _trap_handler, . - _trap_handler
