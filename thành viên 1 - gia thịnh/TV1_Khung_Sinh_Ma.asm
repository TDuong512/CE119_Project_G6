#####################################################################
# CE119 LAB05 - TV1: BO SINH MA (enc_r, enc_i, emit, gen_*, O1)
# Ban KHUNG: lam theo cac cho TODO. File chay doc lap de lay MOC 1.
#
# Nhom m = 1: OP = '|' (lenh or, funct 0x25), TR(d) = 15 - d
# THANH GHI DANH RIENG: $s0 = vi tri doc, $s1 = vi tri ghi code, $s2 = d
#
# MARS: bat Self-modifying code, tat Delayed branching,
#       bat Initialize Program Counter to global 'main'.
# Moc 1: chay file nay phai in 8 dong ma may roi 33 (= a + 22).
#####################################################################
.eqv TR_BASE 15# TR(d) = TR_BASE - d
.eqv MAX_TR  8
.eqv OP_CHAR  124               # '|'
.eqv OP_FUNCT 0x25              # or

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0   # a = 10 + m, b, c, d = 100 - m, e..h
code:    .space 512                        # vung ma may, toi da 128 lenh
o1_on:   .word 1                           # co O1 (TV3 dao bang lenh '!')

.text
.globl main
#####################################################################
# main cua MOC 1 (Buoc 1.3): goi gen_* theo dung thu tu cot dau Bang 6
#   e = a + (b - 3)  ->  a, b, 3, -, +, roi gen_end(e)
#####################################################################
main:
    la   $s1, code              # vi tri ghi = dau vung code
    move $s2, $zero             # d = 0
    li   $a0, 3                 # a
    jal  gen_const
    li   $a0, 4                 # b
    jal  gen_const
    li   $a0, '-'
    jal  gen_op
    li   $a0, 4                 # gan vao e (bien thu 4)
    jal  gen_end
    la   $t0, code              # in tung lenh dang hexa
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
    la   $t0, code# chua sinh lenh nao (emit chua viet) -> khong chay
    beq  $s1, $t0, m_end
    la   $a0, vars# ma sinh ra nhan $a0 = vars
    la   $t9, code
    jalr $t9# chay ma vua sinh
    move $a0, $v0
    li   $v0, 1# in ket qua: phai la 33
    syscall
m_end:
    li   $v0, 10
    syscall

#####################################################################
# enc_r: ghep lenh dinh dang R (op = 0, shamt = 0)
#   vao : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#   ra  : $v0 = ma may
#   doi : $v0, $t0
#####################################################################
enc_r:
    # TODO 1: $v0 = (rs << 21) | (rt << 16) | (rd << 11) | funct
    #   goi y: sll $v0, $a0, 21 ; sll $t0, $a1, 16 ; or $v0, $v0, $t0 ; ...
    sll $v0, $a0, 21 #rs -> bit 25-21
    sll $t0,$a1,16 #rt->bit 20-16
    or $v0,$v0,$t0 
    sll $t0, $a2 , 11 #rd-> bit 15-11
    or $v0, $v0, $t0
    or $v0 , $v0 , $a3 #funct_ bit 5-0
    jr   $ra

#####################################################################
# enc_i: ghep lenh dinh dang I
#   vao : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate (CO THE AM)
#   ra  : $v0 = ma may
#   doi : $v0, $t0
#####################################################################
enc_i:
    # TODO 2: $v0 = (op << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)
    #   BAT BUOC andi $t0, $a3, 0xFFFF truoc khi or (Cau 1)
    sll $v0 , $a0 , 26  #op -> bit 31- 26
    sll $t0 , $a1, 21 #rs -> bit 25-21
    or $v0 , $v0 , $t0 
    sll $t0 , $a2 , 16#rt->bit 20-16
    or $v0 , $v0 , $t0 
    andi $t0 , $a3 , 0xFFFF #dung de xu ly so imm am
    or $v0 , $v0 , $t0 
    jr   $ra
    

#####################################################################
# emit: ghi 1 lenh vao vi tri ke tiep cua vung code
#   vao : $a0 = lenh 32 bit
#   doi : $s1
#####################################################################
emit:
    # TODO 3: sw $a0, 0($s1) ; tang $s1 them 4
    sw $a0 , 0($s1)
    addi $s1,$s1,4
    jr   $ra

#####################################################################
# gen_const: sinh  addi TR(d), $zero, n ; d = d + 1
#   vao : $a0 = n (0..32767)
#   ra  : $v0 = 0, hoac 3 neu d da bang 8 (E3: KHONG sinh lenh)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
#####################################################################
gen_const:
    # TODO 4: neu $s2 == 8 thi $v0 = 3, jr $ra
    #         cat $ra vao ngan xep (vi se goi enc_i, emit)
    #         enc_i(op = 8, rs = 0, rt = 15 - d, imm = n) ; emit($v0)
    #         d = d + 1 ; lay lai $ra ; $v0 = 0

# gen_const: $a0 = n -> sinh addi TR(d), $zero, n ; d = d + 1
# Tra ve: $v0 = 0 neu thanh cong, $v0 = 3 neu d == 8 (loi E3)
# Thanh ghi thay doi: $a0-$a3, $t0, $v0, $s1, $s2
        li   $t0, 8
        beq  $s2, $t0, gc_err# kiem tra TRUOC khi dung ngan xep
        addi $sp, $sp, -4
        sw   $ra, 0($sp)
        move $a3, $a0# imm = n
        li   $a0, 8# op addi
        li   $a1, 0# rs = $zero
        li   $a2, 15
        sub  $a2, $a2, $s2# rt = TR(d)
        jal  enc_i
        move $a0, $v0
        jal  emit#ghi lai lenh vao trong vung code
        addi $s2, $s2, 1# d = d + 1
        li   $v0, 0# thanh cong
        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra
gc_err: li   $v0, 3             # E3, ngan xep chua bi dong toi
        jr   $ra
    
#####################################################################
# gen_var: sinh  lw TR(d), 4k($a0) ; d = d + 1
#   vao : $a0 = k (a = 0 ... h = 7)
#   ra  : $v0 = 0, hoac 3 (E3)
#####################################################################
gen_var:
# su dung lenh lw TR(d), 4k($a0)
# TODO 5: giong gen_const, nhung enc_i(op = 35, rs = 4 ($a0), rt = 15 - d, imm = 4k)
        li   $t0, 8
        beq  $s2, $t0, gv_err# kiem tra TRUOC khi dung ngan xep
        addi $sp, $sp, -4
        sw   $ra, 0($sp)
        sll $a3,$a0,2
        li   $a0, 35# op lw
        li   $a1, 4# rs = $a0
        li   $a2, 15
        sub  $a2, $a2, $s2# rt = TR(d)
        jal  enc_i
        move $a0, $v0
        jal  emit#ghi lai lenh vao trong vung code
        addi $s2, $s2, 1# d = d + 1
        li   $v0, 0# thanh cong
        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra
gv_err: li   $v0, 3             # E3, ngan xep chua bi dong toi
        jr   $ra

#####################################################################
# gen_op: sinh  TR(d-2) = TR(d-2) phep TR(d-1) ; d = d - 1
#   vao : $a0 = ky tu phep toan: '+' (funct 0x20), '-' (0x22), OP_CHAR (OP_FUNCT)
#   ra  : $v0 = 0
#   TR(d-2) = 17 - d, TR(d-1) = 16 - d
#####################################################################
gen_op:
#thuc thi cac lenh nhu TR(d-2) = TR(d-2) op TR(d-1) ; d = d - 1
    # TODO 6: chon funct theo ky tu ; enc_r(rs = TR(d-2), rt = TR(d-1), rd = TR(d-2), funct)
    #         emit ; d = d - 1
    # TODO 7 (Giai doan 3, O1): chi voi '+' va '-', khi o1_on = 1:
    #         doc lenh vua sinh: lw $t0, -4($s1)
    #         neu op = 8, rs = 0, rt = TR(d-1):
    #             n = 16 bit thap (mo rong dau: sll 16 roi sra 16), phep tru thi n = -n
    #             $s1 = $s1 - 4 (xoa lenh do) ; emit enc_i(8, TR(d-2), TR(d-2), n) ; d = d - 1

	#truong hop +
        li   $t0, '+'
        li   $a3, 0x20
        beq  $a0, $t0, go_pm
        #truong hop -
        li $t0 , '-'
        li $a3,0x22
        beq $a0 , $t0 , go_pm
        #truong hop |
        li   $t0, OP_CHAR# thay cho '|'
        li   $a3, OP_FUNCT# thay cho 0x25
        beq $a0, $t0 , go_enc
        li   $v0, 1             # ky tu sai: bao loi, KHONG sinh lenh
        jr   $ra  
#Kiem tra truong hop O1
go_pm:  lw   $t0, o1_on
        beq  $t0, $zero, go_enc     # O1 tat -> sinh binh thuong
        lw   $t1, -4($s1)           # $t1 = lenh vua sinh

        srl  $t2, $t1, 26           # op
        li   $t3, 8
        bne  $t2, $t3, go_enc       # khong phai addi

        srl $t2,$t1,21                       # (A) tach rs vao $t2 (2 lenh)
        andi $t2,$t2,0x1F
        bne  $t2, $zero, go_enc     # rs khac $zero

        srl $t2,$t1,16
        andi $t2,$t2,0x1F                        # (B) tach rt vao $t2 (2 lenh)
        li   $t3, 16
        sub  $t3, $t3, $s2          # $t3 = TR(d-1)
        bne  $t2, $t3, go_enc

        sll  $t2, $t1, 16
        sra  $t2, $t2, 16           # $t2 = n (co dau)
        li   $t3, 0x22
        bne  $a3, $t3, o1_go        # la '+' thi giu n
        sub $t2 ,$zero ,$t2                         # (C) phep tru: $t2 = -n (1 lenh)

o1_go:  addi $s1, $s1, -4           # xoa lenh addi cu
        addi $sp, $sp, -4
        sw   $ra, 0($sp)
        li $a0 , 8 #nap op code
        li $a1 , 17# nap thanh ghi rs
        sub $a1 , $a1 , $s2 
        li $a2 , 17#nap thanh ghi rt
        sub $a2 , $a2 , $s2 
        add $a3,$zero,$t2 #nap immediate
        # (D) dat $a0..$a3 cho enc_i(8, TR(d-2), TR(d-2), n)
        jal  enc_i
        move $a0, $v0
        jal  emit
	j go_Done
go_enc: 

        addi $sp, $sp, -4
        sw   $ra, 0($sp) # luu bien $ra lai 
        li   $a0, 17
        sub  $a0, $a0, $s2      # rs = TR(d-2) = 15-(d-2) = 17-d
       	li $t0 , 16
       	sub $a1 , $t0 , $s2 #rt = TR(d-1)
        move $a2, $a0 # rd = rs
        jal  enc_r
        move $a0, $v0
        jal  emit
go_Done : 
        addi $s2, $s2, -1 # d = d - 1
        li   $v0, 0
        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra

	
#####################################################################
# gen_end: sinh 3 lenh cuoi (Bang 6)
#   sw TR(0), 4k($a0) ; add $v0, TR(0), $zero ; jr $ra
#   vao : $a0 = k
#####################################################################
gen_end:

    # TODO 8: enc_i(43, 4, 15, 4k) ; enc_r(15, 0, 2, 0x20) ; enc_r(31, 0, 0, 0x08)
    #         moi lenh goi emit ngay sau khi ghep
    #xu ly sw $t7, 4k($a0)
    addi $sp, $sp, -4
    sw   $ra, 0($sp) # luu bien $ra lai 
        sll $a3, $a0 , 2 #imm = 4k
    li $a0,43 
    li $a1 ,4 #rs
    li $a2, TR_BASE #rt

    jal enc_i 
    move $a0 , $v0
    jal emit
    #xu ly add $v0, $t7, $zero 
    
    li $a0, 15 #rs = $t7
    li $a1 ,0 #rt = $zero
    li $a2, 2 #rd = $v0
    li $a3, 32
    jal enc_r
    move $a0 , $v0
    jal emit
    #xy ly lenh nhay ve 
    li $a0, 0x03E00008
    jal emit
    li $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
#file m?i nh?t

