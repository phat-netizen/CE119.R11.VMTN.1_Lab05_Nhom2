# CE119 - Lab 05 - Nhom 2 - TV1 (Tai)
# Luu y MARS: Bat "Self-modifying code", tat "Delayed branching"

.data
    g_code: .word 0                 # con tro vi tri ghi lenh tiep theo
    g_d:    .word 0                 # do sau stack thanh ghi tam ($t0 -> $t7)
    g_o1:   .word 0                 # co bat/tat toi uu O1 (1: bat, 0: tat)
    vars:   .word 18, 25, 0, 0, 0   # mang bien: a, b, c, d, e
    code:   .space 512              # bo nho dem chua ma may sinh ra
    str_e:  .asciiz "e = "
    endl:   .asciiz "\n"

.text
.globl main

# Test moc 1: e = a + (b - 3) -> hau to: a b 3 - +
main:
    la   $t0, code
    sw   $t0, g_code            # khoi tao con tro vung code
    sw   $zero, g_d             # reset bien dem thanh ghi tam

    # Sinh ma may cho bieu thuc: a b 3 - +
    li   $a0, 0                 # lay bien a (index 0)
    jal  gen_var
    li   $a0, 1                 # lay bien b (index 1)
    jal  gen_var
    li   $a0, 3                 # nap hang so 3
    jal  gen_const
    li   $a0, '-'               # phep tru
    jal  gen_op
    li   $a0, '+'               # phep cong
    jal  gen_op
    li   $a0, 4                 # luu ket qua vao e (index 4)
    jal  gen_end

    # Duyet mang code va in ma may dang hex
    la   $s0, code
    lw   $s1, g_code
in_hex:
    beq  $s0, $s1, chay_code
    lw   $a0, 0($s0)
    li   $v0, 34                # syscall in so hex
    syscall
    
    la   $a0, endl
    li   $v0, 4
    syscall
    
    addi $s0, $s0, 4
    j    in_hex

chay_code:
    la   $a0, vars              # truyen dia chi mang bien vao $a0 cho ham vua sinh
    la   $t9, code
    jalr $t9                    # nhay den vung nho code de thuc thi
    move $s2, $v0               # giu lai ket qua tra ve

    # In ket qua e ra man hinh
    la   $a0, str_e
    li   $v0, 4
    syscall
    move $a0, $s2
    li   $v0, 1
    syscall
    la   $a0, endl
    li   $v0, 4
    syscall

    li   $v0, 10
    syscall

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
