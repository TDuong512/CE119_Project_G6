# ==============================================================================
# CE119 - LAB 05 - TV4 - Chuong trinh do so lenh bien dich (Buoc 3.1 - Bang 14)
# Nhom: G6 | Tham so m = 1 | OP(1) = '|' (or) | TR(d) = 15 - d
# Thanh ghi toan cuc danh rieng:
#   $s0 = con tro doc chuoi nguon (src)
#   $s1 = con tro ghi vung ma may (code)
#   $s2 = so thanh ghi tam dang dung (d)
# Nguyen tac do: chi goi jal compile 1 lan roi thoat bang syscall 10,
#   khong in ra man hinh va khong goi jalr chay ma sinh ra.
# ==============================================================================
.eqv TR_BASE  15                # TR(d) = TR_BASE - d
.eqv MAX_TR   8                 # toi da 8 thanh ghi tam
.eqv OP_CHAR  124               # '|'
.eqv OP_FUNCT 0x25              # or

.data
vars:   .word 11, 25, 3, 99, 0, 0, 0, 0   # a..h (m = 1)
code:   .space 512                        # vung ma may (toi da 128 lenh)
o1_on:  .word 0                           # co O1: 0 tat, 1 bat
str_x1: .asciiz "e = a + (b - 3)\n"
str_x2: .asciiz "h = (a | b) + (c | d) - 1\n"

.text
.globl main

# ==============================================================================
# main: nap co o1_on va chuoi can do, goi compile 1 lan roi thoat
#   vao : khong
#   ra  : khong (thoat bang syscall 10)
#   doi : $v0, $v1, $a0-$a3, $t0-$t3, $s0-$s2
# ==============================================================================
main:
    li   $t0, 0                 # 0 = O1 tat | 1 = O1 bat
    sw   $t0, o1_on

    la   $a0, str_x1            # X1: e = a + (b - 3)
    # la   $a0, str_x2          # X2: h = (a | b) + (c | d) - 1

    jal  compile

    li   $v0, 10
    syscall

# ==============================================================================
# TV3: compile
# compile: stmt -> var '=' expr
#   vao : $a0 = dia chi chuoi nguon (ket thuc bang 0 hoac '\n')
#   ra  : $v0 = 0, $v1 = chi so bien duoc gan
#         loi: $v0 = 1/2/3, $s0 tro dung ky tu can bao cot (khong in)
#   doi : $v0, $v1, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, k]
# ==============================================================================
compile:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)

    move $s0, $a0
    la   $s1, code
    move $s2, $zero

    jal  peek                   # ten bien: 'a'..'h'
    blt  $v0, 'a', cp_e1
    bgt  $v0, 'h', cp_e1
    addi $t0, $v0, -97          # k = ky tu - 97
    sw   $t0, 4($sp)
    addi $s0, $s0, 1

    jal  peek                   # dau '='
    bne  $v0, '=', cp_e1
    addi $s0, $s0, 1

    jal  expr
    bne  $v0, $zero, cp_ret

    jal  peek                   # phai het dong, khong thi E1
    beq  $v0, 10, cp_end
    beq  $v0, $zero, cp_end     # ket thuc bang '\0' neu chuoi >= 81 ky tu

cp_e1:
    li   $v0, 1                 # $s0 dang tro ky tu sai
    j    cp_ret
cp_end:
    lw   $a0, 4($sp)
    jal  gen_end
    lw   $v1, 4($sp)
    move $v0, $zero
cp_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

# ==============================================================================
# TV2: bo phan tich (peek, expr, sum, factor)
# ==============================================================================
# peek: bo qua dau cach, tra ve ky tu hien tai (chua doc qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro dung ky tu do
#   doi : $v0, $s0
#   khung: 0 byte
# ==============================================================================
peek:
    lb   $v0, 0($s0)
    bne  $v0, ' ', p_ret
    addi $s0, $s0, 1
    j    peek
p_ret:
    jr   $ra

# ==============================================================================
# expr: expr -> sum { OP sum }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = 0 (on), hoac 1/2/3 (E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 4 byte = [$ra]
# ==============================================================================
expr:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    jal  sum
    bne  $v0, $zero, e_ret
e_loop:
    jal  peek
    bne  $v0, OP_CHAR, e_ok
    addi $s0, $s0, 1
    jal  sum
    bne  $v0, $zero, e_ret
    li   $a0, OP_CHAR
    jal  gen_op                 # gop 2 gia tri thanh 1 va giam d
    bne  $v0, $zero, e_ret
    j    e_loop
e_ok:
    move $v0, $zero
e_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ==============================================================================
# sum: sum -> factor { '+' factor | '-' factor }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = 0 (on), hoac 1/2/3 (E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, dau '+' hoac '-']
# ==============================================================================
sum:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  factor
    bne  $v0, $zero, s_ret
s_loop:
    jal  peek
    beq  $v0, '+', s_opr
    beq  $v0, '-', s_opr
    move $v0, $zero
    j    s_ret
s_opr:
    sw   $v0, 4($sp)
    addi $s0, $s0, 1
    jal  factor
    bne  $v0, $zero, s_ret
    lw   $a0, 4($sp)
    jal  gen_op                 # gop 2 gia tri thanh 1 va giam d
    bne  $v0, $zero, s_ret
    j    s_loop
s_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

# ==============================================================================
# factor: factor -> number | var | '(' expr ')'
#   vao : $s0 = vi tri doc
#   ra  : $v0 = 0 (on), hoac 1/2/3 (E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, vi tri dau toan hang]
# ==============================================================================
factor:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  peek
    sw   $s0, 4($sp)            # luu dau toan hang de bao cot E2/E3
    beq  $v0, '(', f_paren
    blt  $v0, '0', f_notdigit
    ble  $v0, '9', f_num
f_notdigit:
    blt  $v0, 'a', f_e1
    ble  $v0, 'h', f_var
f_e1:
    li   $v0, 1
    j    f_ret

f_paren:
    addi $s0, $s0, 1
    jal  expr
    bne  $v0, $zero, f_ret
    jal  peek
    bne  $v0, ')', f_e1
    addi $s0, $s0, 1
    move $v0, $zero
    j    f_ret

f_num:
    move $t1, $zero
fn_loop:
    lb   $t0, 0($s0)
    blt  $t0, '0', fn_done
    bgt  $t0, '9', fn_done
    addi $t0, $t0, -48          # ASCII '0'..'9' -> 0..9
    sll  $v0, $t1, 3            # n * 8
    sll  $t1, $t1, 1            # n * 2
    add  $t1, $t1, $v0          # n * 10
    add  $t1, $t1, $t0          # n * 10 + chu_so
    bgt  $t1, 32767, f_e2       # kiem tra sau moi chu so tranh tran 32-bit
    addi $s0, $s0, 1
    j    fn_loop
fn_done:
    move $a0, $t1
    jal  gen_const
    bne  $v0, $zero, f_back
    j    f_ret
f_e2:
    li   $v0, 2
f_back:
    lw   $s0, 4($sp)            # lui $s0 ve dau toan hang
    j    f_ret

f_var:
    addi $a0, $v0, -97          # 'a'..'h' -> 0..7
    addi $s0, $s0, 1
    jal  gen_var
    bne  $v0, $zero, f_back
f_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

# ==============================================================================
# TV1: bo sinh ma (enc_r, enc_i, emit, gen_*, O1)
# ==============================================================================
# enc_r: ghep lenh dinh dang R (op = 0, shamt = 0)
#   vao : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#   ra  : $v0 = ma may
#   doi : $v0, $t0
# ==============================================================================
enc_r:
    sll  $v0, $a0, 21           # rs: bit 25-21
    sll  $t0, $a1, 16           # rt: bit 20-16
    or   $v0, $v0, $t0
    sll  $t0, $a2, 11           # rd: bit 15-11
    or   $v0, $v0, $t0
    or   $v0, $v0, $a3          # funct: bit 5-0
    jr   $ra

# ==============================================================================
# enc_i: ghep lenh dinh dang I
#   vao : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate (co the am)
#   ra  : $v0 = ma may
#   doi : $v0, $t0
# ==============================================================================
enc_i:
    sll  $v0, $a0, 26           # op: bit 31-26
    sll  $t0, $a1, 21           # rs: bit 25-21
    or   $v0, $v0, $t0
    sll  $t0, $a2, 16           # rt: bit 20-16
    or   $v0, $v0, $t0
    andi $t0, $a3, 0xFFFF       # giu 16 bit thap cho imm am
    or   $v0, $v0, $t0
    jr   $ra

# ==============================================================================
# emit: ghi 1 lenh 32 bit vao vi tri ke tiep cua vung code
#   vao : $a0 = lenh 32 bit
#   ra  : khong
#   doi : $s1
# ==============================================================================
emit:
    sw   $a0, 0($s1)
    addi $s1, $s1, 4
    jr   $ra

# ==============================================================================
# gen_const: sinh addi TR(d), $zero, n ; d = d + 1
#   vao : $a0 = n (0..32767)
#   ra  : $v0 = 0, hoac 3 neu d == 8 (E3, khong sinh lenh)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
# ==============================================================================
gen_const:
    li   $t0, 8
    beq  $s2, $t0, gc_err
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    move $a3, $a0               # imm = n
    li   $a0, 8                 # op addi
    li   $a1, 0                 # rs = $zero
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d)
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gc_err:
    li   $v0, 3
    jr   $ra

# ==============================================================================
# gen_var: sinh lw TR(d), 4k($a0) ; d = d + 1
#   vao : $a0 = k (a = 0 .. h = 7)
#   ra  : $v0 = 0, hoac 3 neu d == 8 (E3, khong sinh lenh)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
# ==============================================================================
gen_var:
    li   $t0, 8
    beq  $s2, $t0, gv_err
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    sll  $a3, $a0, 2            # imm = 4k
    li   $a0, 35                # op lw
    li   $a1, 4                 # rs = $a0
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d)
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gv_err:
    li   $v0, 3
    jr   $ra

# ==============================================================================
# gen_op: sinh TR(d-2) = TR(d-2) op TR(d-1) ; d = d - 1 (co toi uu O1 cho +/-)
#   vao : $a0 = '+' (0x20), '-' (0x22), OP_CHAR (OP_FUNCT)
#   ra  : $v0 = 0, hoac 1 neu ky tu phep toan khong hop le
#   doi : $v0, $a0-$a3, $t0-$t3, $s1, $s2
#   ghi chu: TR(d-2) = 17 - d, TR(d-1) = 16 - d
# ==============================================================================
gen_op:
    li   $t0, '+'
    li   $a3, 0x20
    beq  $a0, $t0, go_pm
    li   $t0, '-'
    li   $a3, 0x22
    beq  $a0, $t0, go_pm
    li   $t0, OP_CHAR
    li   $a3, OP_FUNCT
    beq  $a0, $t0, go_enc
    li   $v0, 1
    jr   $ra

go_pm:
    lw   $t0, o1_on
    beq  $t0, $zero, go_enc     # O1 tat -> sinh binh thuong
    lw   $t1, -4($s1)           # doc lenh vua sinh

    srl  $t2, $t1, 26           # op
    li   $t3, 8
    bne  $t2, $t3, go_enc       # khong phai addi

    srl  $t2, $t1, 21           # rs
    andi $t2, $t2, 0x1F
    bne  $t2, $zero, go_enc     # rs khac $zero

    srl  $t2, $t1, 16           # rt
    andi $t2, $t2, 0x1F
    li   $t3, 16
    sub  $t3, $t3, $s2          # TR(d-1)
    bne  $t2, $t3, go_enc

    sll  $t2, $t1, 16           # mo rong dau 16 bit imm
    sra  $t2, $t2, 16
    li   $t3, 0x22
    bne  $a3, $t3, o1_go        # '+' thi giu n
    sub  $t2, $zero, $t2        # '-' thi doi thanh -n

o1_go:
    addi $s1, $s1, -4           # xoa lenh addi cu
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 8                 # op addi
    li   $a1, 17
    sub  $a1, $a1, $s2          # rs = TR(d-2)
    li   $a2, 17
    sub  $a2, $a2, $s2          # rt = TR(d-2)
    add  $a3, $zero, $t2        # imm = +/-n
    jal  enc_i
    move $a0, $v0
    jal  emit
    j    go_Done

go_enc:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 17
    sub  $a0, $a0, $s2          # rs = TR(d-2)
    li   $t0, 16
    sub  $a1, $t0, $s2          # rt = TR(d-1)
    move $a2, $a0               # rd = rs
    jal  enc_r
    move $a0, $v0
    jal  emit

go_Done:
    addi $s2, $s2, -1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ==============================================================================
# gen_end: sinh 3 lenh cuoi (sw TR(0), 4k($a0); add $v0, TR(0), $zero; jr $ra)
#   vao : $a0 = k
#   ra  : $v0 = 0
#   doi : $v0, $a0-$a3, $t0, $s1
# ==============================================================================
gen_end:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    sll  $a3, $a0, 2            # imm = 4k
    li   $a0, 43                # op sw
    li   $a1, 4                 # rs = $a0
    li   $a2, TR_BASE           # rt = TR(0)
    jal  enc_i
    move $a0, $v0
    jal  emit

    li   $a0, 15                # rs = TR(0) = $t7
    li   $a1, 0                 # rt = $zero
    li   $a2, 2                 # rd = $v0
    li   $a3, 32                # funct add
    jal  enc_r
    move $a0, $v0
    jal  emit

    li   $a0, 0x03E00008        # jr $ra
    jal  emit

    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra