# =====================================================================
# CE119 Lab 05 - Nhom 2 - TV3 (Le Thuan Phat): COMPILE, BAO LOI, GIAO DIEN
#   .data chung (vars, code, bien toan cuc), main, process_line,
#   handle_stmt, compile, raise_error, print_error, print_code, run_code
# Can tu file khac: peek, advance, cur_col, expr (TV2); gen_end (TV1)
# Cai dat MARS: Self-modifying code BAT, Delayed branching TAT,
#               Initialize Program Counter to global 'main' BAT.
# =====================================================================
        .globl  vars, code, g_pos, g_start, g_code, g_d, g_o1, g_sp
        .globl  main, compile, compile_exit, raise_error
        .globl  print_error, print_code, run_code

        .data
        .align  2
vars:   .word   18, 25, 3, 92, 0, 0, 0, 0   # a..h, bien k o offset 4k
code:   .space  512                         # vung ma sinh ra, toi da 128 lenh

# ---- ba bien toan cuc cua de: vi tri doc, vi tri ghi ma, d ----
g_pos:  .word   0       # dia chi ky tu dang doc
g_code: .word   0       # dia chi o ke tiep trong 'code' se ghi lenh
g_d:    .word   0       # so thanh ghi tam dang chua gia tri (0..8)
# ---- bien phu cua nhom ----
g_start: .word  0       # dia chi dau cau (de tinh cot)
g_o1:   .word   0       # co toi uu O1 (lenh '!' dao)
g_sp:   .word   0       # $sp sau khi compile day khung (raise_error dung)

buf:    .space  84
s_prompt: .asciiz "> "
s_loi:  .asciiz "Loi E"
s_cot:  .asciiz " tai cot "
s_eq:   .asciiz " = "
s_o1:   .asciiz "O1 = "

demo1:  .asciiz "e = a + 5"
demo2:  .asciiz "e = a + (b - 3)"
demo3:  .asciiz "f = d - b - c"
demo4:  .asciiz "g = a + b < d - 70"
demo5:  .asciiz "h = (a < b) + (c < d) - 1"
demo6:  .asciiz "e = e + 1"
        .align  2
demo_tab: .word demo1, demo2, demo3, demo4, demo5, demo6

        .text
# ---------------------------------------------------------------------
# main: vong lap doc dong va xu ly
# ---------------------------------------------------------------------
main:
        li      $v0, 4
        la      $a0, s_prompt
        syscall
        li      $v0, 8                  # doc chuoi
        la      $a0, buf
        li      $a1, 82
        syscall
        la      $a0, buf
        jal     process_line
        j       main

# ---------------------------------------------------------------------
# process_line: $a0 = dia chi dong vua doc
#   dong trong -> thoat; '!' -> dao O1; '#' -> demo 6 cau; con lai -> cau gan
#   Khung: 0 = $ra, 4 = $s0, 8 = dia chi dau dong
# ---------------------------------------------------------------------
process_line:
        addi    $sp, $sp, -12
        sw      $ra, 0($sp)
        sw      $s0, 4($sp)
        sw      $a0, 8($sp)
        move    $s0, $a0
pl_skip:
        lb      $t0, 0($s0)
        li      $t1, 32
        bne     $t0, $t1, pl_check
        addi    $s0, $s0, 1
        j       pl_skip
pl_check:
        beq     $t0, $zero, pl_exit
        li      $t1, 10
        beq     $t0, $t1, pl_exit
        li      $t1, 13
        beq     $t0, $t1, pl_exit
        li      $t1, 33                 # '!'
        beq     $t0, $t1, pl_bang
        li      $t1, 35                 # '#'
        beq     $t0, $t1, pl_demo
        lw      $a0, 8($sp)             # cau gan: cot tinh tu dau dong
        jal     handle_stmt
        j       pl_ret

pl_exit:
        li      $v0, 10
        syscall

pl_bang:                                # dao co O1 va in "O1 = x"
        la      $t0, g_o1
        lw      $t1, 0($t0)
        xori    $t1, $t1, 1
        sw      $t1, 0($t0)
        li      $v0, 4
        la      $a0, s_o1
        syscall
        li      $v0, 1
        move    $a0, $t1
        syscall
        li      $v0, 11
        li      $a0, 10
        syscall
        j       pl_ret

pl_demo:                                # chay lan luot 6 cau mau
        li      $s0, 0                  # $s0 = chi so cau
pd_loop:
        li      $t0, 6
        beq     $s0, $t0, pl_ret
        sll     $t1, $s0, 2
        la      $t2, demo_tab
        add     $t2, $t2, $t1
        lw      $a0, 0($t2)
        li      $v0, 4                  # in cau dang chay
        syscall
        li      $v0, 11
        li      $a0, 10
        syscall
        sll     $t1, $s0, 2
        la      $t2, demo_tab
        add     $t2, $t2, $t1
        lw      $a0, 0($t2)
        jal     handle_stmt
        addi    $s0, $s0, 1
        j       pd_loop

pl_ret:
        lw      $s0, 4($sp)
        lw      $ra, 0($sp)
        addi    $sp, $sp, 12
        jr      $ra

# ---------------------------------------------------------------------
# handle_stmt: $a0 = dia chi cau gan
#   compile -> thanh cong: in ma, chay, in ket qua; loi: in loi
#   Khung: 0 = $ra, 4 = k
# ---------------------------------------------------------------------
handle_stmt:
        addi    $sp, $sp, -8
        sw      $ra, 0($sp)
        jal     compile
        bne     $v0, $zero, hs_err
        sw      $v1, 4($sp)             # k
        jal     print_code
        lw      $a0, 4($sp)
        jal     run_code
        j       hs_ret
hs_err:
        move    $a0, $v0
        move    $a1, $v1
        jal     print_error
hs_ret:
        lw      $ra, 0($sp)
        addi    $sp, $sp, 8
        jr      $ra

# ---------------------------------------------------------------------
# compile: $a0 = dia chi chuoi nguon. KHONG in gi.
#   Thanh cong: $v0 = 0, $v1 = chi so bien vua gan
#   Loi       : $v0 = 1/2/3 (E1/E2/E3), $v1 = cot
#   Khung 40 byte: 0 = $ra, 4..32 = $s0..$s7, 36 = k
#   Cat ca $s0..$s7 vi raise_error nhay thang ve compile_exit,
#   cac thu tuc ben trong khong kip khoi phuc thanh ghi cua chung.
# ---------------------------------------------------------------------
compile:
        addi    $sp, $sp, -40
        sw      $ra, 0($sp)
        sw      $s0, 4($sp)
        sw      $s1, 8($sp)
        sw      $s2, 12($sp)
        sw      $s3, 16($sp)
        sw      $s4, 20($sp)
        sw      $s5, 24($sp)
        sw      $s6, 28($sp)
        sw      $s7, 32($sp)
        la      $t0, g_sp
        sw      $sp, 0($t0)             # moc de raise_error quay ve

        la      $t0, g_pos              # dat lai trang thai cho cau moi
        sw      $a0, 0($t0)
        la      $t0, g_start
        sw      $a0, 0($t0)
        la      $t0, code
        la      $t1, g_code
        sw      $t0, 0($t1)
        la      $t0, g_d
        sw      $zero, 0($t0)

        jal     peek                    # bien dich: a..h
        li      $t0, 97
        blt     $v0, $t0, c_err1
        li      $t0, 104
        bgt     $v0, $t0, c_err1
        addi    $t1, $v0, -97
        sw      $t1, 36($sp)            # k
        jal     advance

        jal     peek                    # dau '='
        li      $t0, 61
        bne     $v0, $t0, c_err1
        jal     advance

        jal     expr                    # bieu thuc

        jal     peek                    # phai het dong
        bne     $v0, $zero, c_err1

        lw      $a0, 36($sp)
        jal     gen_end                 # sw, add $v0, jr $ra
        li      $v0, 0
        lw      $v1, 36($sp)

compile_exit:                           # loi va thanh cong deu qua day
        lw      $ra, 0($sp)
        lw      $s0, 4($sp)
        lw      $s1, 8($sp)
        lw      $s2, 12($sp)
        lw      $s3, 16($sp)
        lw      $s4, 20($sp)
        lw      $s5, 24($sp)
        lw      $s6, 28($sp)
        lw      $s7, 32($sp)
        addi    $sp, $sp, 40
        jr      $ra

c_err1:
        jal     cur_col
        move    $a1, $v0
        li      $a0, 1
        j       raise_error

# ---------------------------------------------------------------------
# raise_error: $a0 = ma loi (1..3), $a1 = cot. KHONG quay lai.
#   Bo het cac khung ben trong bang cach nap lai $sp tu g_sp,
#   roi nhay ve compile_exit voi $v0 = ma, $v1 = cot.
# ---------------------------------------------------------------------
raise_error:
        move    $v0, $a0
        move    $v1, $a1
        la      $t0, g_sp
        lw      $sp, 0($t0)
        j       compile_exit

# ---------------------------------------------------------------------
# print_error: $a0 = ma loi, $a1 = cot. In "Loi Ex tai cot n". Thu tuc la.
# ---------------------------------------------------------------------
print_error:
        move    $t0, $a0
        move    $t1, $a1
        li      $v0, 4
        la      $a0, s_loi
        syscall
        li      $v0, 1
        move    $a0, $t0
        syscall
        li      $v0, 4
        la      $a0, s_cot
        syscall
        li      $v0, 1
        move    $a0, $t1
        syscall
        li      $v0, 11
        li      $a0, 10
        syscall
        jr      $ra

# ---------------------------------------------------------------------
# print_code: in hexa tung lenh tu 'code' den g_code. Thu tuc la.
# ---------------------------------------------------------------------
print_code:
        la      $t0, code
        la      $t2, g_code
        lw      $t1, 0($t2)
pc_loop:
        beq     $t0, $t1, pc_ret
        lw      $a0, 0($t0)
        li      $v0, 34
        syscall
        li      $v0, 11
        li      $a0, 10
        syscall
        addi    $t0, $t0, 4
        j       pc_loop
pc_ret:
        jr      $ra

# ---------------------------------------------------------------------
# run_code: $a0 = k. Chay ma sinh ra roi in "x = gia tri".
#   Ma sinh ra ghi de $t0..$t7 va $ra (jalr), nen cat $ra va k vao khung.
# ---------------------------------------------------------------------
run_code:
        addi    $sp, $sp, -8
        sw      $ra, 0($sp)
        sw      $a0, 4($sp)
        la      $a0, vars
        la      $t9, code
        jalr    $t9                     # ket qua trong $v0
        move    $t1, $v0
        lw      $t0, 4($sp)
        addi    $a0, $t0, 97            # ten bien
        li      $v0, 11
        syscall
        li      $v0, 4
        la      $a0, s_eq
        syscall
        li      $v0, 1
        move    $a0, $t1
        syscall
        li      $v0, 11
        li      $a0, 10
        syscall
        lw      $ra, 0($sp)
        addi    $sp, $sp, 8
        jr      $ra
