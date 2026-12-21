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
    .word 0x8C8F0000    # lw   $t7, 0($a0)      (doc bien a)
    .word 0x8C8E0004    # lw   $t6, 4($a0)      (doc bien b)
    .word 0x200D0003    # addi $t5, $zero, 3    (nap hang so 3)
    .word 0x01CD7022    # sub  $t6, $t6, $t5    (tinh b - 3)
    .word 0x01EE7820    # add  $t7, $t7, $t6    (tinh a + (b - 3))
    .word 0xAC8F0010    # sw   $t7, 16($a0)     (ghi ket qua vao bien e)
    .word 0x01E01020    # add  $v0, $t7, $zero  (tra ket qua qua $v0)
    .word 0x03E00008    # jr   $ra              (quay ve noi goi)
code_end_m1:

# Test 2: X1 = e = a + (b - 3) khi O1 bat (7 lenh - dung cho Bang 15)
test_x1_o1:
    .word 0x8C8F0000    # lw   $t7, 0($a0)      (doc bien a)
    .word 0x8C8E0004    # lw   $t6, 4($a0)      (doc bien b)
    .word 0x21CEFFFD    # addi $t6, $t6, -3     (b - 3; tao load-use hazard tren $t6)
    .word 0x01EE7820    # add  $t7, $t7, $t6    (tinh a + (b - 3))
    .word 0xAC8F0010    # sw   $t7, 16($a0)     (ghi ket qua vao bien e)
    .word 0x01E01020    # add  $v0, $t7, $zero  (tra ket qua qua $v0)
    .word 0x03E00008    # jr   $ra              (quay ve noi goi)
test_x1_o1_end:

# Test 3: e = b - (c - 1) khi O1 tat (8 lenh - muc tieu ngay thu 3)
test_ngay3:
    .word 0x8C8F0004    # lw   $t7, 4($a0)      (doc bien b)
    .word 0x8C8E0008    # lw   $t6, 8($a0)      (doc bien c)
    .word 0x200D0001    # addi $t5, $zero, 1    (nap hang so 1)
    .word 0x01CD7022    # sub  $t6, $t6, $t5    (tinh c - 1)
    .word 0x01EE7822    # sub  $t7, $t7, $t6    (tinh b - (c - 1))
    .word 0xAC8F0010    # sw   $t7, 16($a0)     (ghi ket qua vao bien e)
    .word 0x01E01020    # add  $v0, $t7, $zero  (tra ket qua qua $v0)
    .word 0x03E00008    # jr   $ra              (quay ve noi goi)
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
    li   $v0, 4             # syscall 4: in chuoi
    la   $a0, msg_t1        # nap tieu de Test 1
    syscall                 # in tieu de Test 1

    la   $s1, code_end_m1   # dat dia chi ket thuc vung 'code' vao $s1
    jal  tc1                # goi tc1; luu dia chi lenh dau Test 2 vao $ra

    # --- Test 2: X1 voi O1 bat ---
    li   $v0, 4             # syscall 4: in chuoi
    la   $a0, msg_t2        # nap tieu de Test 2
    syscall                 # in tieu de Test 2

    la   $a0, test_x1_o1    # dia chi dau vung Test 2
    la   $a1, test_x1_o1_end# dia chi dung (khong bao gom)
    jal  count_nop_range    # dem va in so lenh/nop cho Test 2

    # --- Test 3: e = b - (c - 1) voi O1 tat ---
    li   $v0, 4             # syscall 4: in chuoi
    la   $a0, msg_t3        # nap tieu de Test 3
    syscall                 # in tieu de Test 3

    la   $a0, test_ngay3    # dia chi dau vung Test 3
    la   $a1, test_ngay3_end# dia chi dung (khong bao gom)
    jal  count_nop_range    # dem va in so lenh/nop cho Test 3

    # Thoat chuong trinh
    li   $v0, 10            # syscall 10: ket thuc chuong trinh
    syscall

# ==============================================================================
# tc1: thu tuc giao dien chuan cua nhom, doc ma may tu nhan 'code' toi $s1
#      va in so lenh, so nop (khong forwarding va co forwarding)
#   vao : $s1 = dia chi ngay sau lenh cuoi cung trong vung 'code'
#   ra  : $v0 = so nop khong forwarding, $v1 = so nop co forwarding (va in ra man hinh)
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (giu nguyen $s0-$s2)
# ==============================================================================
tc1:
    addi $sp, $sp, -4       # ha stack pointer xuong 4 byte (1 word)
    sw   $ra, 0($sp)        # cat $ra (dia chi quay ve main) vao stack

    # Nap tham so vung ma may theo quy uoc nhom
    la   $a0, code          # $a0 = dia chi bat dau vung 'code'
    move $a1, $s1           # $a1 = dia chi ket thuc vung 'code'
    jal  count_nop_range    # dem nop va in ket qua

    lw   $ra, 0($sp)        # khoi phuc $ra tu stack
    addi $sp, $sp, 4        # tra lai stack pointer
    jr   $ra                # quay ve main

# ==============================================================================
# count_nop_range: giai ma tung lenh MIPS 32-bit tu [$a0, $a1) va dem nop
#   vao : $a0 = dia chi dau vung code, $a1 = dia chi cuoi (khong bao gom)
#   ra  : $v0 = so nop khong forwarding, $v1 = so nop co forwarding
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (luu/khoi phuc $s3-$s6, khong dung $s0-$s2)
# ==============================================================================
count_nop_range:
    # Prolog: luu $ra va cac thanh ghi cuc bo $s3-$s6 vao stack (20 byte)
    addi $sp, $sp, -20
    sw   $ra, 0($sp)        # luu dia chi quay ve
    sw   $s3, 4($sp)        # luu $s3 (tong nop khong forwarding)
    sw   $s4, 8($sp)        # luu $s4 (tong nop co forwarding)
    sw   $s5, 12($sp)       # luu $s5 (dich cua lenh lw ngay truoc)
    sw   $s6, 16($sp)       # luu $s6 (tong so lenh da doc)

    move $t0, $a0           # $t0 = con tro doc hien tai
    move $t1, $a1           # $t1 = dia chi dung (khong bao gom)
    li   $s3, 0             # $s3 = tong nop (khong forwarding)
    li   $s4, 0             # $s4 = tong nop (co forwarding)
    li   $s5, 0             # $s5 = thanh ghi dich cua lw ngay truoc (0 neu khong phai lw)
    li   $s6, 0             # $s6 = tong so lenh da doc
    li   $t8, 0             # $t8 = prev1_dest (dich cua lenh cach 1 slot)
    li   $t9, 0             # $t9 = prev2_dest (dich cua lenh cach 2 slot)

cnr_loop:
    bge  $t0, $t1, cnr_done # dung vong lap khi con tro doc vuot hoac cham $t1

    lw   $t2, 0($t0)        # doc ma may 32-bit cua lenh hien tai
    addi $s6, $s6, 1        # tang bo dem so lenh da doc

    # Tach opcode, rs, rt
    srl  $t3, $t2, 26       # $t3 = opcode (6 bit cao: bits 31..26)

    srl  $t4, $t2, 21       # dich phai de dua truong rs (bits 25..21) ve bit thap
    andi $t4, $t4, 31       # mat na 5 bit -> $t4 = rs (src1 mac dinh)

    srl  $t5, $t2, 16       # dich phai de dua truong rt (bits 20..16) ve bit thap
    andi $t5, $t5, 31       # mat na 5 bit -> $t5 = rt (src2 mac dinh)

    li   $t6, 0             # $t6 = dest (mac dinh 0 = khong ghi thanh ghi)
    li   $t7, 0             # $t7 = is_lw (mac dinh 0 = khong phai lw)

    # --- Phan loai lenh ---
    bne  $t3, $zero, cnr_not_r   # opcode != 0 -> khong phai R-type, chuyen xu ly I-type

    # Lenh dinh dang R (opcode == 0): add, sub, or, jr ...
    andi $a2, $t2, 63            # mat na 6 bit thap -> $a2 = funct (bits 5..0)
    li   $a3, 8                  # ma funct cua lenh jr
    beq  $a2, $a3, cnr_is_jr     # funct == 8 -> xu ly rieng cho jr

    # R-type tinh toan (add, sub, or...): doc rs ($t4), rt ($t5), ghi rd ($t6)
    srl  $t6, $t2, 11       # dich phai de dua truong rd (bits 15..11) ve bit thap
    andi $t6, $t6, 31       # mat na 5 bit -> $t6 = rd
    j    cnr_check

cnr_is_jr:
    # jr rs: chi doc rs ($t4), khong doc rt (src2 = 0), khong ghi dich (dest = 0)
    li   $t5, 0
    j    cnr_check

cnr_not_r:
    # Kiem tra lw (opcode == 35)
    li   $a2, 35
    bne  $t3, $a2, cnr_not_lw
    move $t6, $t5           # lw ghi vao rt -> dest = rt
    li   $t5, 0             # khong co thanh ghi nguon thu hai
    li   $t7, 1             # bat co is_lw = 1
    j    cnr_check

cnr_not_lw:
    # Kiem tra sw (opcode == 43)
    li   $a2, 43
    bne  $t3, $a2, cnr_other_i
    # sw rt, imm(rs): doc rs ($t4) va rt ($t5), khong ghi thanh ghi (dest = 0)
    j    cnr_check

cnr_other_i:
    # Cac lenh I-type khac (addi = 8, ...): doc rs ($t4), ghi rt ($t6), src2 = 0
    move $t6, $t5           # dest = rt
    li   $t5, 0             # src2 = 0

    # --- Kiem tra xung dot du lieu ---
    # Luc nay: $t4 = src1, $t5 = src2, $t6 = dest, $t7 = is_lw
cnr_check:
    # 1) Truong hop KHONG FORWARDING:
    #    - Trung prev1_dest ($t8 != 0) -> chen 2 nop
    #    - Trung prev2_dest ($t9 != 0) -> chen 1 nop
    beq  $t8, $zero, cnr_chk_p2    # bo qua neu prev1_dest == $zero
    beq  $t8, $t4, cnr_add_2nop    # src1 trung prev1_dest -> +2 nop
    beq  $t8, $t5, cnr_add_2nop    # src2 trung prev1_dest -> +2 nop

cnr_chk_p2:
    beq  $t9, $zero, cnr_no_nop    # bo qua neu prev2_dest == $zero
    beq  $t9, $t4, cnr_add_1nop    # src1 trung prev2_dest -> +1 nop
    beq  $t9, $t5, cnr_add_1nop    # src2 trung prev2_dest -> +1 nop

cnr_no_nop:
    move $t9, $t8           # dich lich su: prev2_dest = prev1_dest
    move $t8, $t6           # cap nhat prev1_dest = dest hien tai
    j    cnr_chk_fwd

cnr_add_2nop:
    addi $s3, $s3, 2        # cong 2 nop (khong forwarding)
    li   $t9, 0             # 2 nop day lenh cach 2 slot ra xa -> xoa prev2_dest
    move $t8, $t6           # cap nhat prev1_dest = dest hien tai
    j    cnr_chk_fwd

cnr_add_1nop:
    addi $s3, $s3, 1        # cong 1 nop (khong forwarding)
    li   $t9, 0             # 1 nop lam mat lien ket cach 2 slot -> xoa prev2_dest
    move $t8, $t6           # cap nhat prev1_dest = dest hien tai

    # 2) Truong hop CO FORWARDING:
    #    - Chi chen 1 nop khi gap load-use hazard voi lenh lw ngay truoc ($s5)
cnr_chk_fwd:
    beq  $s5, $zero, cnr_upd_lw    # khong co lw ngay truoc -> bo qua
    beq  $s5, $t4, cnr_add_fwd     # src1 trung dich lw truoc -> load-use hazard
    beq  $s5, $t5, cnr_add_fwd     # src2 trung dich lw truoc -> load-use hazard
    j    cnr_upd_lw

cnr_add_fwd:
    addi $s4, $s4, 1        # cong 1 nop (co forwarding - load-use)

cnr_upd_lw:
    beq  $t7, $zero, cnr_clr_lw    # lenh hien tai khong phai lw -> xoa $s5
    move $s5, $t6           # luu dich lw hien tai cho lenh ke tiep
    j    cnr_next

cnr_clr_lw:
    li   $s5, 0             # xoa trang thai lw truoc

cnr_next:
    addi $t0, $t0, 4        # chuyen con tro sang lenh 32-bit tiep theo
    j    cnr_loop

    # --- In ket qua ---
cnr_done:
    li   $v0, 4             # in nhan tong so lenh
    la   $a0, msg_cnt
    syscall
    li   $v0, 1             # in gia tri $s6
    move $a0, $s6
    syscall
    li   $v0, 4             # in xuong dong
    la   $a0, msg_nl
    syscall

    li   $v0, 4             # in nhan NOP khong forwarding
    la   $a0, msg_nofwd
    syscall
    li   $v0, 1             # in gia tri $s3
    move $a0, $s3
    syscall
    li   $v0, 4             # in xuong dong
    la   $a0, msg_nl
    syscall

    li   $v0, 4             # in nhan NOP co forwarding
    la   $a0, msg_fwd
    syscall
    li   $v0, 1             # in gia tri $s4
    move $a0, $s4
    syscall
    li   $v0, 4             # in xuong dong
    la   $a0, msg_nl
    syscall

    # Tra ket qua qua $v0, $v1 va khoi phuc stack (Epilog)
    move $v0, $s3           # $v0 = nop khong forwarding
    move $v1, $s4           # $v1 = nop co forwarding

    lw   $ra, 0($sp)        # khoi phuc $ra
    lw   $s3, 4($sp)        # khoi phuc $s3
    lw   $s4, 8($sp)        # khoi phuc $s4
    lw   $s5, 12($sp)       # khoi phuc $s5
    lw   $s6, 16($sp)       # khoi phuc $s6
    addi $sp, $sp, 20       # giai phong khung stack
    jr   $ra                # quay ve noi goi