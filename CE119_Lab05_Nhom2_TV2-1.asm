# =====================================================================
# CE119 Lab 05 - Nhom 2 - TV2 (Le Viet Phat): BO PHAN TICH
#   peek, advance, cur_col, expr, sum, factor
# Ngu phap:  expr   -> sum { '<' sum }
#            sum    -> factor { ('+'|'-') factor }
#            factor -> so | bien a..h | '(' expr ')'
# Can tu file khac: g_pos, g_start, g_d (TV3 khai bao)
#                   gen_const, gen_var, gen_op (TV1), raise_error (TV3)
# Quy uoc: moi thu tuc chi dung $t, $a, $v va ngan xep (khong dung $s).
# =====================================================================
        .globl  peek, advance, cur_col, expr, sum, factor
        .text

# ---------------------------------------------------------------------
# peek: bo qua dau cach, tra ky tu hien tai (CHUA doc qua no)
#   Vao : khong     Ra: $v0 = ky tu, hoac 0 neu het dong ('\0', '\n', '\r')
#   Doi : $t0-$t3, g_pos (tro vao ky tu khac dau cach dau tien)
# ---------------------------------------------------------------------
peek:
        la      $t0, g_pos
        lw      $t1, 0($t0)             # $t1 = dia chi ky tu dang doc
peek_skip:
        lb      $t2, 0($t1)
        li      $t3, 32                 # ' '
        bne     $t2, $t3, peek_found
        addi    $t1, $t1, 1
        j       peek_skip
peek_found:
        sw      $t1, 0($t0)             # ghi lai g_pos da bo dau cach
        li      $t3, 10                 # '\n'
        beq     $t2, $t3, peek_eol
        li      $t3, 13                 # '\r'
        beq     $t2, $t3, peek_eol
        move    $v0, $t2
        jr      $ra
peek_eol:
        move    $v0, $zero
        jr      $ra

# ---------------------------------------------------------------------
# advance: doc qua mot ky tu (g_pos = g_pos + 1)
#   Doi : $t0, $t1
# ---------------------------------------------------------------------
advance:
        la      $t0, g_pos
        lw      $t1, 0($t0)
        addi    $t1, $t1, 1
        sw      $t1, 0($t0)
        jr      $ra

# ---------------------------------------------------------------------
# cur_col: cot cua ky tu hien tai, dem tu 1
#   Ra  : $v0 = g_pos - g_start + 1     Doi: $t0-$t2
# ---------------------------------------------------------------------
cur_col:
        la      $t0, g_pos
        lw      $t1, 0($t0)
        la      $t0, g_start
        lw      $t2, 0($t0)
        sub     $v0, $t1, $t2
        addi    $v0, $v0, 1
        jr      $ra

# ---------------------------------------------------------------------
# expr -> sum { '<' sum }
#   Khung: 0($sp) = $ra
# ---------------------------------------------------------------------
expr:
        addi    $sp, $sp, -4
        sw      $ra, 0($sp)
        jal     sum
expr_loop:
        jal     peek
        li      $t0, 60                 # '<'
        bne     $v0, $t0, expr_ret
        jal     advance
        jal     sum
        li      $a0, 60
        jal     gen_op                  # TR(d-2) = TR(d-2) < TR(d-1)
        j       expr_loop
expr_ret:
        lw      $ra, 0($sp)
        addi    $sp, $sp, 4
        jr      $ra

# ---------------------------------------------------------------------
# sum -> factor { ('+'|'-') factor }   (tinh tu trai sang phai)
#   Khung: 0($sp) = $ra, 4($sp) = dau dang xu ly
#   Dau phai cat vao ngan xep vi factor goi long nhieu tang, $t khong giu duoc.
# ---------------------------------------------------------------------
sum:
        addi    $sp, $sp, -8
        sw      $ra, 0($sp)
        jal     factor
sum_loop:
        jal     peek
        li      $t0, 43                 # '+'
        beq     $v0, $t0, sum_op
        li      $t0, 45                 # '-'
        beq     $v0, $t0, sum_op
        j       sum_ret
sum_op:
        sw      $v0, 4($sp)             # nho dau
        jal     advance
        jal     factor
        lw      $a0, 4($sp)
        jal     gen_op                  # goi ngay => trai sang phai
        j       sum_loop
sum_ret:
        lw      $ra, 0($sp)
        addi    $sp, $sp, 8
        jr      $ra

# ---------------------------------------------------------------------
# factor -> so | bien | '(' expr ')'
#   Khung: 0($sp) = $ra, 4($sp) = ky tu dau / cot chu so dau
#   Loi:  E1 cu phap (cot ky tu sai), E2 so > 32767 (cot chu so dau),
#         E3 can thanh ghi thu 9 (cot ky tu dau cua toan hang)
# ---------------------------------------------------------------------
factor:
        addi    $sp, $sp, -8
        sw      $ra, 0($sp)
        jal     peek
        sw      $v0, 4($sp)
        li      $t0, 40                 # '('
        beq     $v0, $t0, f_paren
        li      $t0, 48                 # '0'
        blt     $v0, $t0, f_notdigit
        li      $t0, 57                 # '9'
        ble     $v0, $t0, f_number
f_notdigit:
        li      $t0, 97                 # 'a'
        blt     $v0, $t0, f_err1
        li      $t0, 104                # 'h'
        bgt     $v0, $t0, f_err1

# --- bien a..h ---
        jal     cur_col
        move    $a1, $v0                # cot (dung neu bao E3)
        la      $t0, g_d
        lw      $t1, 0($t0)
        li      $t2, 8
        beq     $t1, $t2, f_err3        # da dung du 8 thanh ghi
        lw      $t3, 4($sp)
        addi    $a0, $t3, -97           # k = ky tu - 'a'
        jal     advance                 # advance khong doi $a0
        jal     gen_var
        j       f_ret

# --- so ---
f_number:
        jal     cur_col
        sw      $v0, 4($sp)             # cot chu so dau
        la      $t0, g_pos
        lw      $t1, 0($t0)             # con tro doc
        li      $t4, 0                  # n
        li      $t5, 10
f_digit:
        lb      $t2, 0($t1)
        li      $t3, 48
        blt     $t2, $t3, f_digit_end
        li      $t3, 57
        bgt     $t2, $t3, f_digit_end
        mul     $t4, $t4, $t5
        addi    $t2, $t2, -48
        add     $t4, $t4, $t2           # n = n*10 + chu so
        li      $t3, 32767
        bgt     $t4, $t3, f_err2        # kiem tra sau MOI chu so
        addi    $t1, $t1, 1
        j       f_digit
f_digit_end:
        sw      $t1, 0($t0)             # g_pos qua het so
        la      $t0, g_d
        lw      $t1, 0($t0)
        li      $t2, 8
        beq     $t1, $t2, f_err3num
        move    $a0, $t4
        jal     gen_const
        j       f_ret

# --- ( expr ) ---
f_paren:
        jal     advance
        jal     expr
        jal     peek
        li      $t0, 41                 # ')'
        bne     $v0, $t0, f_err1
        jal     advance
f_ret:
        lw      $ra, 0($sp)
        addi    $sp, $sp, 8
        jr      $ra

# --- bao loi (raise_error khong quay lai) ---
f_err1:
        jal     cur_col
        move    $a1, $v0
        li      $a0, 1
        j       raise_error
f_err2:
        li      $a0, 2
        lw      $a1, 4($sp)
        j       raise_error
f_err3num:
        lw      $a1, 4($sp)
f_err3:
        li      $a0, 3
        j       raise_error
