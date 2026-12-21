#####################################################################
# CE119 LAB05 - Nhom 7 - TV1 (Duong Gia Thinh): BO SINH MA
#   enc_r, enc_i, emit, gen_const, gen_var, gen_op (co toi uu O1), gen_end
# File chay doc lap de thu bo sinh ma (khong can bo phan tich cua TV2).
#
# Nhom m = 1: OP = '|' (lenh or, funct 0x25), TR(d) = 15 - d ($t7 -> $t0)
# Thanh ghi danh rieng: $s0 = vi tri doc, $s1 = vi tri ghi code, $s2 = d
#
# MARS: bat Self-modifying code, tat Delayed branching,
#       bat Initialize Program Counter to global 'main'.
#####################################################################
.eqv TR_BASE  15                # TR(d) = TR_BASE - d
.eqv MAX_TR   8                 # toi da 8 thanh ghi tam
.eqv OP_CHAR  124               # '|'
.eqv OP_FUNCT 0x25              # or

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0   # a = 10 + m, b, c, d = 100 - m, e..h
code:    .space 512                        # vung ma may, toi da 128 lenh
o1_on:   .word 1                           # co O1: 1 = bat (de thu O1), 0 = tat

.text
.globl main
#####################################################################
# main: thu bo sinh ma voi cau e = 3 - 4 khi O1 BAT
#   goi gen_* theo thu tu hau to: 3, 4, -, roi gen_end(e)
#   Ky vong in 5 lenh:
#     0x200f0003  addi $t7, $zero, 3
#     0x21effffc  addi $t7, $t7, -4   (O1 gop addi $t6,$zero,4 + sub)
#     0xac8f0010  sw   $t7, 16($a0)
#     0x01e01020  add  $v0, $t7, $zero
#     0x03e00008  jr   $ra
#   roi in ket qua -1.  (Dat o1_on = 0 thi in 6 lenh, van ra -1.)
#####################################################################
main:
    la   $s1, code              # vi tri ghi = dau vung code
    move $s2, $zero             # d = 0
    li   $a0, 3                 # hang so 3
    jal  gen_const
    li   $a0, 4                 # hang so 4
    jal  gen_const
    li   $a0, '-'
    jal  gen_op                 # O1 bat: gop thanh addi $t7, $t7, -4
    li   $a0, 4                 # gan vao e (bien thu 4)
    jal  gen_end
    la   $t0, code              # in tung lenh dang hexa, tu code toi $s1
m_print:
    beq  $t0, $s1, m_run
    lw   $a0, 0($t0)
    li   $v0, 34
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    addi $t0, $t0, 4
    j    m_print
m_run:
    la   $t0, code              # chua sinh lenh nao thi khong chay
    beq  $s1, $t0, m_end
    la   $a0, vars              # ma sinh ra nhan $a0 = dia chi vars
    la   $t9, code
    jalr $t9                    # chay ma vua sinh
    move $a0, $v0
    li   $v0, 1                 # in ket qua: phai la -1
    syscall
m_end:
    li   $v0, 10
    syscall

# ================= TV1: bo sinh ma (enc_r, enc_i, emit, gen_*, O1) =====
#####################################################################
# enc_r: ghep lenh dinh dang R (op = 0, shamt = 0 nen khong can ghep)
#   vao : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#   ra  : $v0 = ma may 32 bit
#   doi : $v0, $t0
#   khung: 0 byte (thu tuc la)
#####################################################################
enc_r:
    sll  $v0, $a0, 21           # rs -> bit 25-21
    sll  $t0, $a1, 16           # rt -> bit 20-16
    or   $v0, $v0, $t0
    sll  $t0, $a2, 11           # rd -> bit 15-11
    or   $v0, $v0, $t0
    or   $v0, $v0, $a3          # funct -> bit 5-0
    jr   $ra

#####################################################################
# enc_i: ghep lenh dinh dang I
#   vao : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate (co the am)
#   ra  : $v0 = ma may 32 bit
#   doi : $v0, $t0
#   khung: 0 byte (thu tuc la)
#####################################################################
enc_i:
    sll  $v0, $a0, 26           # op -> bit 31-26
    sll  $t0, $a1, 21           # rs -> bit 25-21
    or   $v0, $v0, $t0
    sll  $t0, $a2, 16           # rt -> bit 20-16
    or   $v0, $v0, $t0
    andi $t0, $a3, 0xFFFF       # giu 16 bit thap: so am khong de len op/rs/rt (Cau 1)
    or   $v0, $v0, $t0
    jr   $ra

#####################################################################
# emit: ghi 1 lenh vao vi tri ke tiep cua vung code
#   vao : $a0 = lenh 32 bit, $s1 = vi tri ghi
#   ra  : $s1 tang 4 (tro o trong ke tiep)
#   doi : $s1
#   khung: 0 byte (thu tuc la)
#####################################################################
emit:
    sw   $a0, 0($s1)
    addi $s1, $s1, 4
    jr   $ra

#####################################################################
# gen_const: sinh addi TR(d), $zero, n ; d = d + 1
#   vao : $a0 = n (0..32767)
#   ra  : $v0 = 0, hoac 3 neu d da bang 8 (E3: khong sinh lenh)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
#   khung: 4 byte = [$ra] (vi goi enc_i, emit)
#####################################################################
gen_const:
    li   $t0, 8
    beq  $s2, $t0, gc_err       # kiem tra E3 TRUOC khi dung ngan xep
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    move $a3, $a0               # imm = n (lam truoc khi ghi de $a0)
    li   $a0, 8                 # op cua addi
    li   $a1, 0                 # rs = $zero
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d) = 15 - d
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1            # d = d + 1
    li   $v0, 0                 # thanh cong
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gc_err: li   $v0, 3             # E3: ngan xep chua dung toi nen thoat thang
    jr   $ra

#####################################################################
# gen_var: sinh lw TR(d), 4k($a0) ; d = d + 1
#   vao : $a0 = k (a = 0 ... h = 7)
#   ra  : $v0 = 0, hoac 3 neu d da bang 8 (E3: khong sinh lenh)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
#   khung: 4 byte = [$ra]
#####################################################################
gen_var:
    li   $t0, 8
    beq  $s2, $t0, gv_err       # kiem tra E3 TRUOC khi dung ngan xep
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    sll  $a3, $a0, 2            # imm = 4k = offset cua bien k (lam truoc khi ghi de $a0)
    li   $a0, 35                # op cua lw
    li   $a1, 4                 # rs = $a0 cua MA SINH RA (dia chi vars luc chay)
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d) = 15 - d
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1            # d = d + 1
    li   $v0, 0                 # thanh cong
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gv_err: li   $v0, 3             # E3: ngan xep chua dung toi nen thoat thang
    jr   $ra

#####################################################################
# gen_op: sinh TR(d-2) = TR(d-2) phep TR(d-1) ; d = d - 1
#   '+' -> add (0x20), '-' -> sub (0x22), OP_CHAR -> OP_FUNCT
#   O1 (o1_on = 1, chi '+' va '-'): neu lenh vua sinh la
#     addi TR(d-1), $zero, n thi xoa no va sinh addi TR(d-2), TR(d-2), +-n
#   vao : $a0 = ky tu phep toan
#   ra  : $v0 = 0, hoac 1 neu ky tu khong hop le (khong sinh lenh)
#   doi : $v0, $a0-$a3, $t0-$t3, $s1, $s2
#   khung: 4 byte = [$ra] (chi cap khi chac chan goi jal)
#   TR(d-2) = 17 - d, TR(d-1) = 16 - d
#####################################################################
gen_op:
    li   $t0, '+'
    li   $a3, 0x20              # gan funct TRUOC khi nhay
    beq  $a0, $t0, go_pm
    li   $t0, '-'
    li   $a3, 0x22
    beq  $a0, $t0, go_pm
    li   $t0, OP_CHAR
    li   $a3, OP_FUNCT
    beq  $a0, $t0, go_enc       # OP cua nhom: khong ap dung O1
    li   $v0, 1                 # ky tu sai: bao loi, khong sinh lenh
    jr   $ra                    # chua dung ngan xep nen thoat thang

go_pm:                          # '+' hoac '-': thu ap dung O1
    lw   $t0, o1_on
    beq  $t0, $zero, go_enc     # O1 tat -> sinh add/sub binh thuong
    lw   $t1, -4($s1)           # doc lai lenh vua sinh
    srl  $t2, $t1, 26           # tach op
    li   $t3, 8
    bne  $t2, $t3, go_enc       # khong phai addi
    srl  $t2, $t1, 21           # tach rs
    andi $t2, $t2, 0x1F
    bne  $t2, $zero, go_enc     # rs khac $zero (vd addi TR,TR,n do O1 sinh truoc do)
    srl  $t2, $t1, 16           # tach rt
    andi $t2, $t2, 0x1F
    li   $t3, 16
    sub  $t3, $t3, $s2          # $t3 = TR(d-1) = 16 - d
    bne  $t2, $t3, go_enc       # hang so khong nam o dinh ngan xep thanh ghi
    sll  $t2, $t1, 16
    sra  $t2, $t2, 16           # $t2 = n (16 bit thap, mo rong dau)
    li   $t3, 0x22
    bne  $a3, $t3, o1_go        # '+': giu n
    sub  $t2, $zero, $t2        # '-': n = -n

o1_go:
    addi $s1, $s1, -4           # xoa lenh addi cu (lenh moi ghi de len o do)
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 8                 # op cua addi
    li   $a1, 17
    sub  $a1, $a1, $s2          # rs = TR(d-2) = 17 - d
    li   $a2, 17
    sub  $a2, $a2, $s2          # rt = TR(d-2)
    add  $a3, $zero, $t2        # imm = +-n
    jal  enc_i
    move $a0, $v0
    jal  emit
    j    go_Done

go_enc:                         # sinh add/sub/or binh thuong
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 17
    sub  $a0, $a0, $s2          # rs = TR(d-2) = 17 - d
    li   $t0, 16
    sub  $a1, $t0, $s2          # rt = TR(d-1) = 16 - d
    move $a2, $a0               # rd = rs
    jal  enc_r
    move $a0, $v0
    jal  emit

go_Done:                        # phan ket thuc chung cua hai nhanh
    addi $s2, $s2, -1           # d = d - 1 (2 gia tri gop thanh 1)
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# gen_end: sinh 3 lenh cuoi (Bang 6)
#   sw TR(0), 4k($a0) ; add $v0, TR(0), $zero ; jr $ra
#   (luc nay d = 1 nen ket qua nam o TR(0) = $t7)
#   vao : $a0 = k (chi so bien ben trai dau '=')
#   ra  : $v0 = 0
#   doi : $v0, $a0-$a3, $t0, $s1
#   khung: 4 byte = [$ra]
#####################################################################
gen_end:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    sll  $a3, $a0, 2            # imm = 4k (lam truoc khi ghi de $a0)
    li   $a0, 43                # op cua sw
    li   $a1, 4                 # rs = $a0 cua ma sinh ra
    li   $a2, TR_BASE           # rt = TR(0) = $t7
    jal  enc_i                  # sw $t7, 4k($a0)
    move $a0, $v0
    jal  emit
    li   $a0, 15                # rs = $t7
    li   $a1, 0                 # rt = $zero
    li   $a2, 2                 # rd = $v0
    li   $a3, 32                # funct add = 0x20
    jal  enc_r                  # add $v0, $t7, $zero
    move $a0, $v0
    jal  emit
    li   $a0, 0x03E00008        # jr $ra (ma co dinh)
    jal  emit
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra