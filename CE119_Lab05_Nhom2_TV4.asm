# =====================================================================
# CE119 Lab 05 - Nhom 2 - TV4 (Nguyen Hoang Phat): TC2 BIEN DICH NGUOC
#   disasm: in tung lenh trong vung 'code' dang hexa + hop ngu
#   Vi du dong in ra: 0x2129fffd addi $t1, $t1, -3
# Can tu file khac: code, g_code (TV3)
# Ban TC (CE119_Lab05_Nhom2_TC.asm): trong handle_stmt cua TV3 doi
#   "jal print_code" thanh "jal disasm".
# Nhan dang: add, sub, slt, jr (R); addi, lw, sw (I). Lenh khac in "?".
# =====================================================================
        .globl  disasm
        .data
r_zero: .asciiz "$zero"
r_at:   .asciiz "$at"
r_v0:   .asciiz "$v0"
r_v1:   .asciiz "$v1"
r_a0:   .asciiz "$a0"
r_a1:   .asciiz "$a1"
r_a2:   .asciiz "$a2"
r_a3:   .asciiz "$a3"
r_t0:   .asciiz "$t0"
r_t1:   .asciiz "$t1"
r_t2:   .asciiz "$t2"
r_t3:   .asciiz "$t3"
r_t4:   .asciiz "$t4"
r_t5:   .asciiz "$t5"
r_t6:   .asciiz "$t6"
r_t7:   .asciiz "$t7"
r_s0:   .asciiz "$s0"
r_s1:   .asciiz "$s1"
r_s2:   .asciiz "$s2"
r_s3:   .asciiz "$s3"
r_s4:   .asciiz "$s4"
r_s5:   .asciiz "$s5"
r_s6:   .asciiz "$s6"
r_s7:   .asciiz "$s7"
r_t8:   .asciiz "$t8"
r_t9:   .asciiz "$t9"
r_k0:   .asciiz "$k0"
r_k1:   .asciiz "$k1"
r_gp:   .asciiz "$gp"
r_sp:   .asciiz "$sp"
r_fp:   .asciiz "$fp"
r_ra:   .asciiz "$ra"
        .align  2
reg_tab: .word  r_zero, r_at, r_v0, r_v1, r_a0, r_a1, r_a2, r_a3
         .word  r_t0, r_t1, r_t2, r_t3, r_t4, r_t5, r_t6, r_t7
         .word  r_s0, r_s1, r_s2, r_s3, r_s4, r_s5, r_s6, r_s7
         .word  r_t8, r_t9, r_k0, r_k1, r_gp, r_sp, r_fp, r_ra
m_add:  .asciiz "add "
m_sub:  .asciiz "sub "
m_slt:  .asciiz "slt "
m_jr:   .asciiz "jr "
m_addi: .asciiz "addi "
m_lw:   .asciiz "lw "
m_sw:   .asciiz "sw "
m_unk:  .asciiz "?"
s_cm:   .asciiz ", "
s_lp:   .asciiz "("
s_rp:   .asciiz ")"

        .text
# ---------------------------------------------------------------------
# disasm: duyet tu 'code' den g_code.
#   Khung 16: 0 = $ra, 4 = $s0 (con tro), 8 = $s1 (diem dung), 12 = $s2 (lenh)
#   Lenh dang xu ly giu trong $s2 vi print_reg/print_comma doi $t, $a0, $v0.
# ---------------------------------------------------------------------
disasm:
        addi    $sp, $sp, -16
        sw      $ra, 0($sp)
        sw      $s0, 4($sp)
        sw      $s1, 8($sp)
        sw      $s2, 12($sp)
        la      $s0, code
        la      $t0, g_code
        lw      $s1, 0($t0)
d_loop:
        beq     $s0, $s1, d_ret
        lw      $s2, 0($s0)
        li      $v0, 34                 # in hexa
        move    $a0, $s2
        syscall
        li      $v0, 11
        li      $a0, 32                 # ' '
        syscall

        srl     $t0, $s2, 26            # op
        beq     $t0, $zero, d_rtype
        li      $t1, 8
        beq     $t0, $t1, d_addi
        li      $t1, 35
        beq     $t0, $t1, d_lw
        li      $t1, 43
        beq     $t0, $t1, d_sw
        j       d_unknown

d_rtype:
        andi    $t0, $s2, 0x3F          # funct
        li      $t1, 0x20
        la      $a0, m_add
        beq     $t0, $t1, d_r3
        li      $t1, 0x22
        la      $a0, m_sub
        beq     $t0, $t1, d_r3
        li      $t1, 0x2A
        la      $a0, m_slt
        beq     $t0, $t1, d_r3
        li      $t1, 0x08
        beq     $t0, $t1, d_jr
        j       d_unknown

d_r3:                                   # ten $rd, $rs, $rt
        li      $v0, 4
        syscall
        srl     $a0, $s2, 11
        jal     print_reg               # rd
        jal     print_comma
        srl     $a0, $s2, 21
        jal     print_reg               # rs
        jal     print_comma
        srl     $a0, $s2, 16
        jal     print_reg               # rt
        j       d_next

d_jr:                                   # jr $rs
        li      $v0, 4
        la      $a0, m_jr
        syscall
        srl     $a0, $s2, 21
        jal     print_reg
        j       d_next

d_addi:                                 # addi $rt, $rs, imm
        li      $v0, 4
        la      $a0, m_addi
        syscall
        srl     $a0, $s2, 16
        jal     print_reg
        jal     print_comma
        srl     $a0, $s2, 21
        jal     print_reg
        jal     print_comma
        sll     $a0, $s2, 16
        sra     $a0, $a0, 16            # mo rong dau 16 bit
        li      $v0, 1
        syscall
        j       d_next

d_lw:
        li      $v0, 4
        la      $a0, m_lw
        syscall
        j       d_mem
d_sw:
        li      $v0, 4
        la      $a0, m_sw
        syscall
d_mem:                                  # $rt, imm($rs)
        srl     $a0, $s2, 16
        jal     print_reg
        jal     print_comma
        sll     $a0, $s2, 16
        sra     $a0, $a0, 16
        li      $v0, 1
        syscall
        li      $v0, 4
        la      $a0, s_lp
        syscall
        srl     $a0, $s2, 21
        jal     print_reg
        li      $v0, 4
        la      $a0, s_rp
        syscall
        j       d_next

d_unknown:
        li      $v0, 4
        la      $a0, m_unk
        syscall
d_next:
        li      $v0, 11
        li      $a0, 10
        syscall
        addi    $s0, $s0, 4
        j       d_loop
d_ret:
        lw      $ra, 0($sp)
        lw      $s0, 4($sp)
        lw      $s1, 8($sp)
        lw      $s2, 12($sp)
        addi    $sp, $sp, 16
        jr      $ra

# ---------------------------------------------------------------------
# print_reg: $a0 = so thanh ghi (chi lay 5 bit thap), in ten. Thu tuc la.
# ---------------------------------------------------------------------
print_reg:
        andi    $t0, $a0, 31
        sll     $t0, $t0, 2
        la      $t1, reg_tab
        add     $t1, $t1, $t0
        lw      $a0, 0($t1)
        li      $v0, 4
        syscall
        jr      $ra

# print_comma: in ", ". Thu tuc la.
print_comma:
        li      $v0, 4
        la      $a0, s_cm
        syscall
        jr      $ra

# =====================================================================
# CHUONG TRINH DO (_Do.asm): lay file ghep cua nhom, xoa main va
# process_line cua TV3, dan main duoi day vao. Do bang Tools >
# Instruction Counter, chay mot lan voi g_o1 = 0, mot lan voi g_o1 = 1.
#
#         .data
# cau_do: .asciiz "e = a + (b - 3)"     # doi thanh cau de yeu cau do
#         .text
#         .globl main
# main:   la    $a0, cau_do
#         jal   compile
#         li    $v0, 10
#         syscall
# =====================================================================
