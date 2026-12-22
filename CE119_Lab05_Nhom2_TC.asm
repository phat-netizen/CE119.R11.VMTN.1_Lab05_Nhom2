# =====================================================================
# CE119 Lab 05 - Nhom 2 - BAN TC2 (bien dich nguoc): TV3 + TV2 + TV1 + TV4
#   TV1 Nguyen Tan Tai   : enc_r, enc_i, emit, gen_*, toi uu O1
#   TV2 Le Viet Phat     : peek, advance, cur_col, expr, sum, factor
#   TV3 Le Thuan Phat    : main, process_line, handle_stmt, compile,
#                          raise_error, print_error, print_code, run_code
#   TV4 Nguyen Hoang Phat: disasm (TC2, file _TC), chuong trinh do (_Do)
# Bien toan cuc dat trong .data: g_pos, g_code, g_d (+ g_start, g_o1, g_sp)
# MARS: Self-modifying code BAT, Delayed branching TAT,
#       Initialize Program Counter to global 'main' BAT.
# =====================================================================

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
        jal     disasm              # TC2: in ma may + hop ngu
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

# =====================================================================
# CE119 Lab 05 - Nhom 2 - TV1 (Nguyen Tan Tai): BO SINH MA
#   enc_r, enc_i, emit, gen_const, gen_var, gen_op (+ toi uu O1), gen_end
# Can tu file khac: g_code, g_d, g_o1 (TV3 khai bao)
# =====================================================================
        .globl  enc_r, enc_i, emit, gen_const, gen_var, gen_op, gen_end
        .text
# Ma hoa lenh loai R: $a0=rs, $a1=rt, $a2=rd, $a3=funct -> $v0
enc_r:
    sll  $v0, $a0, 21
    sll  $t0, $a1, 16
    or   $v0, $v0, $t0
    sll  $t0, $a2, 11
    or   $v0, $v0, $t0
    or   $v0, $v0, $a3
    jr   $ra

# Ma hoa lenh loai I: $a0=op, $a1=rs, $a2=rt, $a3=imm -> $v0
enc_i:
    sll  $v0, $a0, 26
    sll  $t0, $a1, 21
    or   $v0, $v0, $t0
    sll  $t0, $a2, 16
    or   $v0, $v0, $t0
    andi $t0, $a3, 0xFFFF       # cat lay 16 bit thap de tranh tran bit dau khi so am
    or   $v0, $v0, $t0
    jr   $ra

# Ghi ma lenh 32-bit ($a0) vao vung code va tang con tro
emit:
    lw   $t0, g_code
    sw   $a0, 0($t0)
    addi $t0, $t0, 4
    sw   $t0, g_code
    jr   $ra

# Sinh lenh nap hang so: addi $t(d), $zero, n
gen_const:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    move $a3, $a0               # imm = n
    lw   $t0, g_d
    addi $a2, $t0, 8            # rt = 8 + d (tuong ung $t0 -> $t7)
    li   $a1, 0                 # rs = $zero
    li   $a0, 8                 # opcode addi
    jal  enc_i
    
    move $a0, $v0
    jal  emit

    lw   $t0, g_d               # tang bien dem thanh ghi
    addi $t0, $t0, 1
    sw   $t0, g_d

    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# Sinh lenh doc bien tu mang vars: lw $t(d), 4k($a0)
gen_var:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    sll  $a3, $a0, 2            # offset = k * 4
    lw   $t0, g_d
    addi $a2, $t0, 8            # rt = 8 + d
    li   $a1, 4                 # rs = 4 ($a0)
    li   $a0, 35                # opcode lw
    jal  enc_i
    
    move $a0, $v0
    jal  emit

    lw   $t0, g_d
    addi $t0, $t0, 1
    sw   $t0, g_d

    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# Sinh lenh tinh toan (+, -, <) co ho tro toi uu O1
gen_op:
    addi $sp, $sp, -12
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)
    sw   $s1, 8($sp)

    move $s0, $a0               # luu toan tu
    lw   $s1, g_d               # luu d hien tai

    # Kiem tra xem co bat toi uu O1 khong
    lw   $t0, g_o1
    beq  $t0, $zero, sinh_lenh_r
    beq  $s0, '+', check_o1
    beq  $s0, '-', check_o1
    j    sinh_lenh_r            # phep '<' khong toi uu

check_o1:
    lw   $t1, g_code
    lw   $t2, -4($t1)           # doc lai lenh vua ghi ngay truoc do

    # Kiem tra lenh truoc co phai la "addi $t(d-1), $zero, imm" khong
    srl  $t3, $t2, 26
    bne  $t3, 8, sinh_lenh_r    # check opcode == 8 (addi)
    
    srl  $t3, $t2, 21
    andi $t3, $t3, 31
    bne  $t3, $zero, sinh_lenh_r # check rs == $zero
    
    srl  $t3, $t2, 16
    andi $t3, $t3, 31
    addi $t4, $s1, 7            # 8 + (d - 1)
    bne  $t3, $t4, sinh_lenh_r  # check rt == $t(d-1)

    # Neu dung -> lui con tro g_code lai 4 byte de ghi de lenh cu
    addi $t1, $t1, -4
    sw   $t1, g_code

    # Lay gia tri imm tu lenh cu (mo rong dau 16 bit)
    sll  $a3, $t2, 16
    sra  $a3, $a3, 16
    bne  $s0, '-', ghi_lenh_o1
    sub  $a3, $zero, $a3        # neu la phep '-' thi doi dau hang so

ghi_lenh_o1:
    addi $a1, $s1, 6            # rs = $t(d-2)
    move $a2, $a1               # rt = $t(d-2)
    li   $a0, 8                 # opcode addi
    jal  enc_i
    move $a0, $v0
    jal  emit
    j    giam_gd

sinh_lenh_r:
    li   $a3, 0x20              # funct add
    bne  $s0, '-', check_slt
    li   $a3, 0x22              # funct sub
check_slt:
    bne  $s0, '<', tao_ma_r
    li   $a3, 0x2A              # funct slt

tao_ma_r:
    addi $a0, $s1, 6            # rs = $t(d-2)
    addi $a1, $s1, 7            # rt = $t(d-1)
    move $a2, $a0               # rd = $t(d-2)
    jal  enc_r
    move $a0, $v0
    jal  emit

giam_gd:
    addi $s1, $s1, -1           # giam so thanh ghi dang dung
    sw   $s1, g_d

    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    lw   $s1, 8($sp)
    addi $sp, $sp, 12
    jr   $ra

# Ket thuc: luu ket qua vao mang vars, chuyen vao $v0 va nhay ve main
gen_end:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)

    sll  $s0, $a0, 2            # offset = k * 4

    # 1. sw $t0, 4k($a0)
    li   $a0, 43                # opcode sw
    li   $a1, 4                 # rs = $a0
    li   $a2, 8                 # rt = $t0
    move $a3, $s0
    jal  enc_i
    move $a0, $v0
    jal  emit

    # 2. add $v0, $t0, $zero
    li   $a0, 8                 # rs = $t0
    li   $a1, 0                 # rt = $zero
    li   $a2, 2                 # rd = $v0
    li   $a3, 0x20              # funct add
    jal  enc_r
    move $a0, $v0
    jal  emit

    # 3. jr $ra
    li   $a0, 31                # rs = $ra
    li   $a1, 0
    li   $a2, 0
    li   $a3, 0x08              # funct jr
    jal  enc_r
    move $a0, $v0
    jal  emit

    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    addi $sp, $sp, 8
    jr   $ra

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
