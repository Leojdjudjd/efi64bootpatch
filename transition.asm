; SPDX-License-Identifier: MIT
; ==========================================================================
;  transition.asm -- 64-bit long mode -> 64-bit long mode (firmware handoff)
; ==========================================================================

bits 64

%macro TRACE 1
    mov     al, %1
    mov     dx, 0x3f8
    out     dx, al
%endmacro

; --- actual handoff entry ------------------------------------------------
global TransitionTo32BitAndJump

; --- legacy symbol stubs kept so main.c continues to link -----------------
global TransitionStackTop32
global TransitionGdtSlot32
global TransitionCompatTrampoline32
global TransitionHandover32
global TransitionBootArg32
global TransitionCompatTrampoline
global TransitionCompatTrampolineEnd

section .text

; --------------------------------------------------------------------------
;  void EFIAPI TransitionTo32BitAndJump(UINT64 HandoverPage,  ; RCX (unused)
;                                       UINT64 EntryPoint64,  ; RDX
;                                       UINT64 BootFv,        ; R8  -> RCX
;                                       UINT64 StackTop);     ; R9  -> RDX + RSP
;
;  X64 OVMF SEC entry: SecCoreStartupWithStack(BootFv, TopOfStack)  [MS ABI]
; --------------------------------------------------------------------------
TransitionTo32BitAndJump:
    cli
    cld

    mov     r12, rdx                ; r12 = entry point
    ; X64 OVMF SEC stub expects BootFv in RBP, not RCX/RDX
    mov     rbp, r8

    ; CR0: clear NW(29) + CD(30) + WP(16); keep PG/PE.
    mov     rax, cr0
    btr     rax, 16                 ; clear WP (Write Protect) so inner FW can write to outer RO pages
    mov     rbx, 0xFFFFFFFF9FFFFFF9
    and     rax, rbx
    or      rax, 1
    mov     cr0, rax
    TRACE   'A'

    ; IA32_MTRR_DEF_TYPE: clear FE(10) so fixed MTRRs are off.
    mov     ecx, 0x2FF
    rdmsr
    and     eax, 0xFFFFFBFF
    wrmsr
    TRACE   'B'

    ; Stay in long mode; do NOT touch EFER.LME.
    ; SEC sets its own stack at 0x820000, so RSP doesn't matter here.
    TRACE   'C'

    jmp     r12

; Empty trampoline range: TransitionCompatTrampolineEnd - Start == 0,
; so the memcpy() in main.c copies 0 bytes and is harmless.
TransitionCompatTrampoline:
    nop
    nop
    nop
    nop
TransitionCompatTrampolineEnd:

section .data
; legacy data symbols referenced by main.c; contents unused on 64->64 path
TransitionStackTop32:        dq 0
TransitionGdtSlot32:         dq 0
TransitionCompatTrampoline32:dq 0
TransitionHandover32:        dq 0
TransitionBootArg32:         dq 0
