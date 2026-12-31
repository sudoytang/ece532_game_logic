.section .vectors.reset,"ax"
.global _start
_start:
    brai boot
.section .vectors.interrupt,"ax"
    brai _interrupt_handler
.section .vectors.sw_exception,"ax"
    bri 0
.section .vectors.hw_exception,"ax"
    bri 0
.text
boot:
    addik r1, r0, _stack-32
    addik r2, r0, _SDA2_BASE_
    addik r13, r0, _SDA_BASE_
    brlid r15, run_game
    nop
    bri 0
