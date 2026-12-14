# ==============================================================================
# CE119 - LAB 05 - TV4 - TC1 (Dem so lenh nop tren pipeline 5 tang)
# Nhom: G6 | Tham so m = 1 | OP(1) = | (or) | TR(d) = 15 - d
# Quy uoc nhom:
#   - Khong ghi de $s0, $s1, $s2
#   - Thu tuc tc1 doc vung ma may tu nhan 'code' toi dia chi trong $s1
#   - Luu/khoi phuc $ra va cac thanh ghi $s3-$s6 dung cuc bo
# ==============================================================================

.data
# Vung ma may chuan theo quy uoc nhom (dat san ma cung Moc 1: e = a + (b - 3), O1 tat)
code:
    .word 0x8C8F0000    # lw   $t7, 0($a0)      (a)
    .word 0x8C8E0004    # lw   $t6, 4($a0)      (b)
    .word 0x200D0003    # addi $t5, $zero, 3    (3)
    .word 0x01CD7022    # sub  $t6, $t6, $t5    (b - 3)
    .word 0x01EE7820    # add  $t7, $t7, $t6    (a + (b - 3))
    .word 0xAC8F0010    # sw   $t7, 16($a0)     (e = ...)
    .word 0x01E01020    # add  $v0, $t7, $zero  (tra $v0)
    .word 0x03E00008    # jr   $ra
code_end_m1:

# Test 2: X1 = e = a + (b - 3) khi O1 bat (7 lenh - dung cho Bang 15)
test_x1_o1:
    .word 0x8C8F0000    # lw   $t7, 0($a0)
    .word 0x8C8E0004    # lw   $t6, 4($a0)
    .word 0x21CEFFFD    # addi $t6, $t6, -3     (load-use hazard voi $t6!)
    .word 0x01EE7820    # add  $t7, $t7, $t6
    .word 0xAC8F0010    # sw   $t7, 16($a0)
    .word 0x01E01020    # add  $v0, $t7, $zero
    .word 0x03E00008    # jr   $ra
test_x1_o1_end:

# Test 3: e = b - (c - 1) khi O1 tat (8 lenh - muc tieu ngay thu 3)
test_ngay3:
    .word 0x8C8F0004    # lw   $t7, 4($a0)
    .word 0x8C8E0008    # lw   $t6, 8($a0)
    .word 0x200D0001    # addi $t5, $zero, 1
    .word 0x01CD7022    # sub  $t6, $t6, $t5
    .word 0x01EE7822    # sub  $t7, $t7, $t6
    .word 0xAC8F0010    # sw   $t7, 16($a0)
    .word 0x01E01020    # add  $v0, $t7, $zero
    .word 0x03E00008    # jr   $ra
test_ngay3_end:

# Chuoi in ket qua (ASCII khong dau theo barem B1)
msg_t1:     .asciiz "=== Test 1: e = a + (b - 3) [O1 tat] ===\n"
msg_t2:     .asciiz "\n=== Test 2: e = a + (b - 3) [O1 bat] ===\n"
msg_t3:     .asciiz "\n=== Test 3: e = b - (c - 1) [O1 tat] ===\n"
msg_cnt:    .asciiz "So lenh               : "
msg_nofwd:  .asciiz "NOP (khong forwarding): "
msg_fwd:    .asciiz "NOP (co forwarding)   : "
msg_nl:     .asciiz "\n"

.text
.globl main

# main: chuong trinh kiem thu doc lap cho TC1 tren 3 bo ma cung
#   vao : khong
#   ra  : in ket qua dem nop cua 3 bo test, thoat bang syscall 10
#   doi : $a0, $a1, $v0, $v1, $s1, $t0-$t9
main:
    # --- Test 1: goi dung hop dong nhom (doc tu nhan 'code' toi $s1) ---
    li   $v0, 4
    la   $a0, msg_t1
    syscall

    la   $s1, code_end_m1
    jal  tc1

    # --- Test 2: X1 voi O1 bat ---
    li   $v0, 4
    la   $a0, msg_t2
    syscall

    la   $a0, test_x1_o1
    la   $a1, test_x1_o1_end
    jal  count_nop_range

    # --- Test 3: e = b - (c - 1) voi O1 tat ---
    li   $v0, 4
    la   $a0, msg_t3
    syscall

    la   $a0, test_ngay3
    la   $a1, test_ngay3_end
    jal  count_nop_range

    # Thoat chuong trinh
    li   $v0, 10
    syscall

# ==============================================================================
# tc1: thu tuc giao dien chuan cua nhom, doc ma may tu nhan 'code' toi $s1
#      va in so lenh, so nop (khong forwarding va co forwarding)
#   vao : $s1 = dia chi ngay sau lenh cuoi cung trong vung 'code'
#   ra  : $v0 = so nop khong forwarding, $v1 = so nop co forwarding (va in ra man hinh)
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (giu nguyen $s0-$s2)
# ==============================================================================
tc1:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    la   $a0, code
    move $a1, $s1
    jal  count_nop_range

    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ==============================================================================
# count_nop_range: giai ma tung lenh MIPS 32-bit tu [$a0, $a1) va dem nop
#   vao : $a0 = dia chi dau vung code, $a1 = dia chi cuoi (khong bao gom)
#   ra  : $v0 = so nop khong forwarding, $v1 = so nop co forwarding
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (luu/khoi phuc $s3-$s6, khong dung $s0-$s2)
# ==============================================================================
count_nop_range:
    addi $sp, $sp, -20
    sw   $ra, 0($sp)
    sw   $s3, 4($sp)
    sw   $s4, 8($sp)
    sw   $s5, 12($sp)
    sw   $s6, 16($sp)

    move $t0, $a0           # $t0 = con tro doc hien tai
    move $t1, $a1           # $t1 = dia chi dung
    li   $s3, 0             # $s3 = tong nop (khong forwarding)
    li   $s4, 0             # $s4 = tong nop (co forwarding)
    li   $s5, 0             # $s5 = thanh ghi dich cua lenh lw ngay truoc (0 neu khong phai lw)
    li   $s6, 0             # $s6 = tong so lenh da doc
    li   $t8, 0             # $t8 = prev1_dest (dich cua slot cach 1)
    li   $t9, 0             # $t9 = prev2_dest (dich cua slot cach 2)

cnr_loop:
    bge  $t0, $t1, cnr_done

    lw   $t2, 0($t0)        # doc ma may 32-bit
    addi $s6, $s6, 1        # tang bo dem so lenh

    # Tach opcode, rs, rt
    srl  $t3, $t2, 26       # $t3 = opcode (6 bit cao)
    srl  $t4, $t2, 21
    andi $t4, $t4, 31       # $t4 = rs (mac dinh la src1)
    srl  $t5, $t2, 16
    andi $t5, $t5, 31       # $t5 = rt
    li   $t6, 0             # $t6 = dest (mac dinh 0 = khong ghi)
    li   $t7, 0             # $t7 = is_lw (mac dinh 0)

    # --- Phan loai lenh ---
    bne  $t3, $zero, cnr_not_r

    # Lenh dinh dang R (opcode == 0): add, sub, or, jr ...
    andi $a2, $t2, 63       # $a2 = funct
    li   $a3, 8             # funct cua jr = 8
    beq  $a2, $a3, cnr_is_jr

    # R-type tinh toan (add, sub, or...): doc rs ($t4), rt ($t5), ghi rd ($t6)
    srl  $t6, $t2, 11
    andi $t6, $t6, 31       # $t6 = rd
    j    cnr_check

cnr_is_jr:
    # jr rs: chi doc rs ($t4), src2 = 0, dest = 0
    li   $t5, 0
    j    cnr_check

cnr_not_r:
    # Kiem tra lw (opcode == 35)
    li   $a2, 35
    bne  $t3, $a2, cnr_not_lw
    move $t6, $t5           # dest = rt
    li   $t5, 0             # src2 = 0
    li   $t7, 1             # is_lw = 1
    j    cnr_check

cnr_not_lw:
    # Kiem tra sw (opcode == 43)
    li   $a2, 43
    bne  $t3, $a2, cnr_other_i
    # sw rt, imm(rs): doc rs ($t4) va rt ($t5), dest = 0
    j    cnr_check

cnr_other_i:
    # Cac lenh I-type khac (addi = 8, ...): doc rs ($t4), ghi rt ($t6), src2 = 0
    move $t6, $t5           # dest = rt
    li   $t5, 0             # src2 = 0

    # --- Kiem tra xung dot du lieu ---
    # Luc nay: $t4 = src1, $t5 = src2, $t6 = dest, $t7 = is_lw
cnr_check:
    # 1) Truong hop KHONG FORWARDING:
    #    - Trung prev1_dest (!= 0) -> chen 2 nop
    #    - Trung prev2_dest (!= 0) -> chen 1 nop
    beq  $t8, $zero, cnr_chk_p2
    beq  $t8, $t4, cnr_add_2nop
    beq  $t8, $t5, cnr_add_2nop

cnr_chk_p2:
    beq  $t9, $zero, cnr_no_nop
    beq  $t9, $t4, cnr_add_1nop
    beq  $t9, $t5, cnr_add_1nop

cnr_no_nop:
    move $t9, $t8           # prev2_dest = prev1_dest
    move $t8, $t6           # prev1_dest = dest
    j    cnr_chk_fwd

cnr_add_2nop:
    addi $s3, $s3, 2        # +2 nop
    li   $t9, 0             # 2 nop da day lenh cu ra xa -> prev2_dest = 0
    move $t8, $t6           # prev1_dest = dest
    j    cnr_chk_fwd

cnr_add_1nop:
    addi $s3, $s3, 1        # +1 nop
    li   $t9, 0             # 1 nop nam ngay truoc lenh hien tai -> prev2_dest = 0
    move $t8, $t6           # prev1_dest = dest

    # 2) Truong hop CO FORWARDING:
    #    - Chi chen 1 nop khi gap load-use hazard voi lenh lw ngay truoc ($s5)
cnr_chk_fwd:
    beq  $s5, $zero, cnr_upd_lw
    beq  $s5, $t4, cnr_add_fwd
    beq  $s5, $t5, cnr_add_fwd
    j    cnr_upd_lw

cnr_add_fwd:
    addi $s4, $s4, 1        # +1 nop (load-use)

cnr_upd_lw:
    beq  $t7, $zero, cnr_clr_lw
    move $s5, $t6           # lenh hien tai la lw -> luu rt lam prev_lw_dest
    j    cnr_next

cnr_clr_lw:
    li   $s5, 0

cnr_next:
    addi $t0, $t0, 4
    j    cnr_loop

    # --- In ket qua ---
cnr_done:
    li   $v0, 4
    la   $a0, msg_cnt
    syscall
    li   $v0, 1
    move $a0, $s6
    syscall
    li   $v0, 4
    la   $a0, msg_nl
    syscall

    li   $v0, 4
    la   $a0, msg_nofwd
    syscall
    li   $v0, 1
    move $a0, $s3
    syscall
    li   $v0, 4
    la   $a0, msg_nl
    syscall

    li   $v0, 4
    la   $a0, msg_fwd
    syscall
    li   $v0, 1
    move $a0, $s4
    syscall
    li   $v0, 4
    la   $a0, msg_nl
    syscall

    # Tra ket qua qua $v0, $v1 va khoi phuc ngan xep
    move $v0, $s3
    move $v1, $s4

    lw   $ra, 0($sp)
    lw   $s3, 4($sp)
    lw   $s4, 8($sp)
    lw   $s5, 12($sp)
    lw   $s6, 16($sp)
    addi $sp, $sp, 20
    jr   $ra