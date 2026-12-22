#####################################################################
# CE119 LAB05 - Nhom 7: TRINH BIEN DICH BIEU THUC + TC1 (DEM NOP)
#   TV1: bo sinh ma (enc_r, enc_i, emit, gen_const, gen_var, gen_op, gen_end)
#   TV2: bo phan tich (peek, expr, sum, factor)
#   TV3: khung chuong trinh (main, process, compile, bao loi, !, #)
#   TV4: tinh nang tu chon TC1 - dem so lenh nop (tc1, count_nop_range)
#
# Tham so m = 1: OP = '|' (lenh or), TR(d) = 15 - d
# Thanh ghi danh rieng:
#   $s0 = con tro doc chuoi nguon
#   $s1 = con tro ghi ma may trong vung code
#   $s2 = d (so thanh ghi tam dang su dung)
#   $s3 = bien dem cau demo trong main (tc1 luu/khoi phuc $s3-$s6 qua stack)
#
# Cau hinh MARS:
#   - BAT  Self-modifying code
#   - TAT  Delayed branching
#   - BAT  Initialize Program Counter to global 'main' if defined
#####################################################################

.eqv TR_BASE  15                # TR(d) = TR_BASE - d
.eqv MAX_TR   8                 # toi da 8 thanh ghi tam ($t7..$t0)
.eqv OP_CHAR  124               # ma ASCII cua '|'
.eqv OP_FUNCT 0x25              # ma funct cua lenh or

.data
vars:      .word 11, 25, 3, 99, 0, 0, 0, 0  # gia tri dau a..h (m = 1)
code:      .space 512                       # vung chua ma may sinh ra (toi da 128 lenh)
src:       .space 84                        # bo dem dong nhap
o1_on:     .word 0                          # co toi uu O1: 0 = tat, 1 = bat
s_prompt:  .asciiz "> "
s_loi:     .asciiz "Loi E"
s_cot:     .asciiz " tai cot "
s_bang:    .asciiz " = "
s_o1:      .asciiz "O1 = "
demo1:     .asciiz "e = a + 5\n"
demo2:     .asciiz "e = a + (b - 3)\n"
demo3:     .asciiz "f = d - b - c\n"
demo4:     .asciiz "g = a + b | d - 70\n"
demo5:     .asciiz "h = (a | b) + (c | d) - 1\n"
demo6:     .asciiz "e = e + 1\n"
msg_cnt:   .asciiz "So lenh               : "
msg_nofwd: .asciiz "NOP (khong forwarding): "
msg_fwd:   .asciiz "NOP (co forwarding)   : "
msg_nl:    .asciiz "\n"
.align 2
demos:     .word demo1, demo2, demo3, demo4, demo5, demo6

.text
.globl main

# ================= TV3: khung chuong trinh (main, process, compile) ==
#####################################################################
# main: vong lap tuong tac chinh (Bang 8)
#   Doc 1 dong: "!" dao O1, "#" chay 6 cau demo, dong trong thoat,
#   con lai goi process de bien dich, chay ma va dem nop (TC1).
#   vao : khong
#   ra  : thoat chuong trinh bang syscall 10
#   doi : $v0, $v1, $a0-$a3, $t0-$t9, $s0-$s3
#####################################################################
main:
m_loop:
    li   $v0, 4                 # in dau nhac "> "
    la   $a0, s_prompt
    syscall
    li   $v0, 8                 # doc 1 dong vao src
    la   $a0, src
    li   $a1, 82
    syscall

    la   $t2, src
    lb   $t0, 0($t2)
    beq  $t0, 10, m_exit        # dong trong ('\n') -> thoat
    beq  $t0, $zero, m_exit     # het chuoi ('\0') -> thoat
    lb   $t1, 1($t2)            # kiem tra ky tu thu 2 de nhan dien lenh 1 ky tu

    # --- Lenh "!": dao co toi uu O1 ---
    bne  $t0, '!', m_not_bang
    bne  $t1, 10, m_not_bang
    lw   $t3, o1_on
    xori $t3, $t3, 1            # dao 0 <-> 1
    sw   $t3, o1_on
    li   $v0, 4                 # in "O1 = x\n"
    la   $a0, s_o1
    syscall
    li   $v0, 1
    add  $a0, $zero, $t3
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    j    m_loop

m_not_bang:
    # --- Lenh "#": chay lan luot 6 cau demo ---
    bne  $t0, '#', m_stmt
    bne  $t1, 10, m_stmt
    li   $s3, 0                 # i = 0
m_demo:
    sll  $t0, $s3, 2            # offset = i * 4
    la   $t1, demos
    add  $t0, $t1, $t0
    lw   $a0, 0($t0)            # $a0 = dia chi cau demo thu i
    move $t2, $a0
    li   $v0, 4
    la   $a0, s_prompt          # in "> "
    syscall
    move $a0, $t2               # in noi dung cau demo
    syscall
    jal  process                # bien dich, chay va dem nop
    addi $s3, $s3, 1            # i++
    blt  $s3, 6, m_demo
    j    m_loop

m_stmt:
    # --- Xu ly cau gan thuong ---
    la   $a0, src
    jal  process
    j    m_loop

m_exit:
    li   $v0, 10                # ket thuc chuong trinh
    syscall

#####################################################################
# process: bien dich 1 cau, in ma may hex, chay ma, in ket qua va goi tc1
#   vao : $a0 = dia chi cau nguon
#   ra  : khong; neu loi thi in "Loi Ek tai cot n" va khong chay ma
#   doi : $v0, $v1, $a0-$a3, $t0-$t9, $s0-$s2
#   khung: 12 byte = [$ra, dia chi dau chuoi, chi so bien dich]
#####################################################################
process:
    addi $sp, $sp, -12
    sw   $ra, 0($sp)
    sw   $a0, 4($sp)            # luu dia chi dau chuoi de tinh cot bao loi
    jal  compile                # sinh ma may vao vung code
    bne  $v0, $zero, pr_error   # co loi -> nhay xu ly bao loi
    sw   $v1, 8($sp)            # luu chi so bien dich k (0..7)

    # In tung lenh ma may 32-bit tu code toi $s1 duoi dang hex
    la   $t0, code
pr_print:
    beq  $t0, $s1, pr_run
    lw   $a0, 0($t0)
    li   $v0, 34                # syscall 34: in hex 32-bit
    syscall
    li   $v0, 11                # xuong dong
    li   $a0, 10
    syscall
    addi $t0, $t0, 4
    j    pr_print

pr_run:
    # Thuc thi doan ma may vua sinh trong vung code
    la   $a0, vars              # $a0 = dia chi mang bien a..h
    la   $t9, code
    jalr $t9                    # nhay vao chay ma sinh ra, ket qua tra ve $v0
    move $t0, $v0               # luu ket qua

    # In "x = gia tri"
    lw   $a0, 8($sp)
    addi $a0, $a0, 97           # doi k (0..7) -> 'a'..'h'
    li   $v0, 11
    syscall
    li   $v0, 4
    la   $a0, s_bang
    syscall
    li   $v0, 1
    move $a0, $t0
    syscall

    # Xuong dong va goi TC1 dem nop tren doan ma vua sinh [code, $s1)
    li   $v0, 11
    li   $a0, 10
    syscall
    jal  tc1
    j    pr_nl

pr_error:
    # In "Loi Ek tai cot n"
    move $t0, $v0               # $t0 = ma loi (1/2/3)
    li   $v0, 4
    la   $a0, s_loi
    syscall
    li   $v0, 1
    move $a0, $t0
    syscall
    li   $v0, 4
    la   $a0, s_cot
    syscall
    lw   $t1, 4($sp)            # cot = $s0 - dau_chuoi + 1
    sub  $a0, $s0, $t1
    addi $a0, $a0, 1
    li   $v0, 1
    syscall

pr_nl:
    li   $v0, 11                # in '\n' ket thuc cau
    li   $a0, 10
    syscall
    lw   $ra, 0($sp)
    addi $sp, $sp, 12
    jr   $ra

#####################################################################
# compile: phan tich va bien dich cau lenh stmt -> var '=' expr
#   vao : $a0 = dia chi cau nguon (ket thuc bang '\n' hoac '\0')
#   ra  : $v0 = 0, $v1 = chi so bien duoc gan (0..7)
#         neu loi: $v0 = 1/2/3, $s0 tro dung ky tu can bao cot
#   doi : $v0, $v1, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, k]
#####################################################################
compile:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    move $s0, $a0               # $s0 = con tro doc chuoi nguon
    la   $s1, code              # $s1 = con tro ghi vung code
    move $s2, $zero             # $s2 = d = 0

    # Doc ten bien dich ('a'..'h')
    jal  peek
    blt  $v0, 'a', cp_e1
    bgt  $v0, 'h', cp_e1
    addi $t0, $v0, -97          # k = ky tu - 'a'
    sw   $t0, 4($sp)
    addi $s0, $s0, 1

    # Doc dau '='
    jal  peek
    bne  $v0, '=', cp_e1
    addi $s0, $s0, 1

    # Phan tich va sinh ma cho ve phai (expr)
    jal  expr
    bne  $v0, $zero, cp_ret

    # Kiem tra het dong (khong duoc con ky tu thua)
    jal  peek
    beq  $v0, 10, cp_end
    beq  $v0, $zero, cp_end

cp_e1:
    li   $v0, 1                 # loi E1 tai vi tri $s0
    j    cp_ret

cp_end:
    lw   $a0, 4($sp)            # sinh 3 lenh ket thuc (sw, add $v0, jr $ra)
    jal  gen_end
    lw   $v1, 4($sp)            # tra chi so bien dich qua $v1
    move $v0, $zero             # $v0 = 0 (thanh cong)

cp_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

# ================= TV2: bo phan tich (peek, expr, sum, factor) ======
#####################################################################
# peek: bo qua khoang trang, tra ve ky tu hien tai (chua dich $s0 qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro dung ky tu do
#   doi : $v0, $s0
#####################################################################
peek:
    lb   $v0, 0($s0)
    bne  $v0, ' ', p_ret
    addi $s0, $s0, 1
    j    peek
p_ret:
    jr   $ra

#####################################################################
# expr: phan tich expr -> sum { '|' sum }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 4 byte = [$ra]
#####################################################################
expr:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    jal  sum                    # doc cum sum dau tien
    bne  $v0, $zero, e_ret
e_loop:
    jal  peek
    bne  $v0, OP_CHAR, e_ok     # khong con '|' -> ket thuc expr
    addi $s0, $s0, 1            # bo qua '|'
    jal  sum                    # doc cum sum ben phai
    bne  $v0, $zero, e_ret
    li   $a0, OP_CHAR
    jal  gen_op                 # sinh lenh or gop 2 gia tri, giam d
    bne  $v0, $zero, e_ret
    j    e_loop
e_ok:
    move $v0, $zero
e_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# sum: phan tich sum -> factor { '+' factor | '-' factor }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, ky tu '+' hoac '-']
#####################################################################
sum:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  factor                 # doc factor dau tien
    bne  $v0, $zero, s_ret
s_loop:
    jal  peek
    beq  $v0, '+', s_opr
    beq  $v0, '-', s_opr
    move $v0, $zero             # het '+'/'-' -> ket thuc sum
    j    s_ret
s_opr:
    sw   $v0, 4($sp)            # luu dau '+'/'-' truoc khi goi de quy factor
    addi $s0, $s0, 1
    jal  factor                 # doc factor ben phai
    bne  $v0, $zero, s_ret
    lw   $a0, 4($sp)            # lay lai dau
    jal  gen_op                 # sinh lenh add/sub (hoac addi neu O1 bat)
    bne  $v0, $zero, s_ret
    j    s_loop
s_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

#####################################################################
# factor: phan tich factor -> number | var | '(' expr ')'
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3)
#   doi : $v0, $a0-$a3, $t0-$t3, $s0-$s2
#   khung: 8 byte = [$ra, vi tri dau toan hang de bao cot E2/E3]
#####################################################################
factor:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  peek
    sw   $s0, 4($sp)            # luu vi tri dau toan hang
    beq  $v0, '(', f_paren
    blt  $v0, '0', f_notdigit
    ble  $v0, '9', f_num
f_notdigit:
    blt  $v0, 'a', f_e1
    ble  $v0, 'h', f_var
f_e1:
    li   $v0, 1                 # loi E1: ky tu khong hop le hoac thieu ')'
    j    f_ret

f_paren:
    addi $s0, $s0, 1            # bo qua '('
    jal  expr                   # goi de quy expr trong ngoac
    bne  $v0, $zero, f_ret
    jal  peek
    bne  $v0, ')', f_e1         # thieu ')' -> bao E1
    addi $s0, $s0, 1            # bo qua ')'
    move $v0, $zero
    j    f_ret

f_num:                          # doc so nguyen khong am 0..32767
    move $t1, $zero
fn_loop:
    lb   $t0, 0($s0)
    blt  $t0, '0', fn_done
    bgt  $t0, '9', fn_done
    addi $t0, $t0, -48          # doi ky tu sang chu so 0..9
    sll  $v0, $t1, 3            # n * 8
    sll  $t1, $t1, 1            # n * 2
    add  $t1, $t1, $v0          # n * 10
    add  $t1, $t1, $t0          # n * 10 + chu_so
    bgt  $t1, 32767, f_e2       # vuot 32767 -> loi E2
    addi $s0, $s0, 1
    j    fn_loop
fn_done:
    move $a0, $t1
    jal  gen_const              # sinh addi nap hang so (hoac tra E3)
    bne  $v0, $zero, f_back
    j    f_ret

f_e2:
    li   $v0, 2                 # loi E2: hang so vuot 32767
f_back:
    lw   $s0, 4($sp)            # keo $s0 ve dau so/bien de bao dung cot
    j    f_ret

f_var:
    addi $a0, $v0, -97          # doi 'a'..'h' -> k = 0..7
    addi $s0, $s0, 1
    jal  gen_var                # sinh lw doc bien (hoac tra E3)
    bne  $v0, $zero, f_back

f_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

# ================= TV1: bo sinh ma (enc_r, enc_i, emit, gen_*) ======
#####################################################################
# enc_r: ghep lenh dinh dang R (op = 0, shamt = 0)
#   vao : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#   ra  : $v0 = ma may 32-bit
#   doi : $v0, $t0
#####################################################################
enc_r:
    sll  $v0, $a0, 21           # rs -> bit 25..21
    sll  $t0, $a1, 16           # rt -> bit 20..16
    or   $v0, $v0, $t0
    sll  $t0, $a2, 11           # rd -> bit 15..11
    or   $v0, $v0, $t0
    or   $v0, $v0, $a3          # funct -> bit 5..0
    jr   $ra

#####################################################################
# enc_i: ghep lenh dinh dang I (co xu ly immediate am)
#   vao : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
#   ra  : $v0 = ma may 32-bit
#   doi : $v0, $t0
#####################################################################
enc_i:
    sll  $v0, $a0, 26           # op -> bit 31..26
    sll  $t0, $a1, 21           # rs -> bit 25..21
    or   $v0, $v0, $t0
    sll  $t0, $a2, 16           # rt -> bit 20..16
    or   $v0, $v0, $t0
    andi $t0, $a3, 0xFFFF       # cat 16 bit thap de xu ly so am
    or   $v0, $v0, $t0
    jr   $ra

#####################################################################
# emit: ghi 1 lenh 32-bit vao vung code va tang $s1 them 4
#   vao : $a0 = ma may 32-bit
#   ra  : khong
#   doi : $s1
#####################################################################
emit:
    sw   $a0, 0($s1)
    addi $s1, $s1, 4
    jr   $ra

#####################################################################
# gen_const: sinh  addi TR(d), $zero, n ; d = d + 1
#   vao : $a0 = hang so n (0..32767)
#   ra  : $v0 = 0 (thanh cong), hoac 3 neu d == 8 (loi E3)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
#####################################################################
gen_const:
    li   $t0, 8
    beq  $s2, $t0, gc_err       # kiem tra tran thanh ghi truoc khi dung stack
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    move $a3, $a0               # imm = n
    li   $a0, 8                 # op = addi
    li   $a1, 0                 # rs = $zero
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d) = 15 - d
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1            # d = d + 1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gc_err:
    li   $v0, 3                 # loi E3: het 8 thanh ghi tam
    jr   $ra

#####################################################################
# gen_var: sinh  lw TR(d), 4k($a0) ; d = d + 1
#   vao : $a0 = chi so bien k (0..7)
#   ra  : $v0 = 0 (thanh cong), hoac 3 neu d == 8 (loi E3)
#   doi : $v0, $a0-$a3, $t0, $s1, $s2
#####################################################################
gen_var:
    li   $t0, 8
    beq  $s2, $t0, gv_err       # kiem tra tran thanh ghi truoc khi dung stack
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    sll  $a3, $a0, 2            # imm = 4 * k
    li   $a0, 35                # op = lw
    li   $a1, 4                 # rs = $a0 (nen mang vars)
    li   $a2, 15
    sub  $a2, $a2, $s2          # rt = TR(d) = 15 - d
    jal  enc_i
    move $a0, $v0
    jal  emit
    addi $s2, $s2, 1            # d = d + 1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra
gv_err:
    li   $v0, 3                 # loi E3: het 8 thanh ghi tam
    jr   $ra

#####################################################################
# gen_op: sinh lenh gop TR(d-2) = TR(d-2) op TR(d-1) ; d = d - 1
#         Ho tro toi uu O1 cho '+' va '-' khi o1_on == 1.
#   vao : $a0 = ky tu phep toan ('+', '-', hoac OP_CHAR '|')
#   ra  : $v0 = 0 (thanh cong), hoac 1 neu ky tu sai
#   doi : $v0, $a0-$a3, $t0-$t3, $s1, $s2
#####################################################################
gen_op:
    # Chon ma funct theo toan tu
    li   $t0, '+'
    li   $a3, 0x20              # funct add
    beq  $a0, $t0, go_pm
    li   $t0, '-'
    li   $a3, 0x22              # funct sub
    beq  $a0, $t0, go_pm
    li   $t0, OP_CHAR
    li   $a3, OP_FUNCT          # funct or (0x25)
    beq  $a0, $t0, go_enc
    li   $v0, 1                 # ky tu phep toan khong hop le
    jr   $ra

    # Kiem tra dieu kien toi uu O1 (chi ap dung cho '+' va '-')
go_pm:
    lw   $t0, o1_on
    beq  $t0, $zero, go_enc     # O1 tat -> sinh lenh R-type binh thuong
    lw   $t1, -4($s1)           # doc lai lenh vua sinh ngay truoc

    srl  $t2, $t1, 26           # kiem tra op == 8 (addi)
    li   $t3, 8
    bne  $t2, $t3, go_enc

    srl  $t2, $t1, 21           # kiem tra rs == $zero
    andi $t2, $t2, 0x1F
    bne  $t2, $zero, go_enc

    srl  $t2, $t1, 16           # kiem tra rt == TR(d-1) = 16 - d
    andi $t2, $t2, 0x1F
    li   $t3, 16
    sub  $t3, $t3, $s2
    bne  $t2, $t3, go_enc

    # Lay immediate n (mo rong dau 16-bit), dao dau neu la phep tru
    sll  $t2, $t1, 16
    sra  $t2, $t2, 16
    li   $t3, 0x22
    bne  $a3, $t3, o1_go
    sub  $t2, $zero, $t2        # n = -n cho phep tru

o1_go:
    addi $s1, $s1, -4           # xoa lenh addi TR(d-1), $zero, n cu
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 8                 # op = addi
    li   $a1, 17
    sub  $a1, $a1, $s2          # rs = TR(d-2)
    li   $a2, 17
    sub  $a2, $a2, $s2          # rt = TR(d-2)
    add  $a3, $zero, $t2        # imm = n (hoac -n)
    jal  enc_i
    move $a0, $v0
    jal  emit
    j    go_Done

go_enc:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    li   $a0, 17
    sub  $a0, $a0, $s2          # rs = TR(d-2) = 17 - d
    li   $t0, 16
    sub  $a1, $t0, $s2          # rt = TR(d-1) = 16 - d
    move $a2, $a0               # rd = TR(d-2)
    jal  enc_r
    move $a0, $v0
    jal  emit

go_Done:
    addi $s2, $s2, -1           # d = d - 1
    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# gen_end: sinh 3 lenh ket thuc:
#   sw TR(0), 4k($a0) ; add $v0, TR(0), $zero ; jr $ra
#   vao : $a0 = chi so bien dich k (0..7)
#   ra  : $v0 = 0
#   doi : $v0, $a0-$a3, $t0, $s1
#####################################################################
gen_end:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    # Lenh 1: sw $t7, 4k($a0)
    sll  $a3, $a0, 2            # imm = 4 * k
    li   $a0, 43                # op = sw
    li   $a1, 4                 # rs = $a0
    li   $a2, TR_BASE           # rt = TR(0) = $t7
    jal  enc_i
    move $a0, $v0
    jal  emit

    # Lenh 2: add $v0, $t7, $zero
    li   $a0, 15                # rs = $t7
    li   $a1, 0                 # rt = $zero
    li   $a2, 2                 # rd = $v0
    li   $a3, 32                # funct = add (0x20)
    jal  enc_r
    move $a0, $v0
    jal  emit

    # Lenh 3: jr $ra
    li   $a0, 0x03E00008
    jal  emit

    li   $v0, 0
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ================= TV4: tinh nang tu chon TC1 (tc1, count_nop_range) =
#####################################################################
# tc1: thu tuc giao dien TC1, doc ma may tu nhan 'code' toi $s1
#      va in so lenh, so nop (khong forwarding va co forwarding)
#   vao : $s1 = dia chi ngay sau lenh cuoi cung trong vung 'code'
#   ra  : $v0 = nop khong forwarding, $v1 = nop co forwarding
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (giu nguyen $s0-$s6)
#####################################################################
tc1:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    la   $a0, code              # dia chi dau vung ma may
    move $a1, $s1               # dia chi ket thuc (khong bao gom)
    jal  count_nop_range

    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# count_nop_range: giai ma tung lenh 32-bit trong [$a0, $a1) va dem nop
#   vao : $a0 = dia chi dau vung code, $a1 = dia chi dung (khong bao gom)
#   ra  : $v0 = nop khong forwarding, $v1 = nop co forwarding
#   doi : $v0, $v1, $a0-$a3, $t0-$t9 (luu/khoi phuc $s3-$s6, khong dung $s0-$s2)
#####################################################################
count_nop_range:
    # Cat $ra va cac thanh ghi cuc bo $s3-$s6 vao stack
    addi $sp, $sp, -20
    sw   $ra, 0($sp)
    sw   $s3, 4($sp)
    sw   $s4, 8($sp)
    sw   $s5, 12($sp)
    sw   $s6, 16($sp)

    move $t0, $a0               # $t0 = con tro doc hien tai
    move $t1, $a1               # $t1 = dia chi dung
    li   $s3, 0                 # $s3 = tong nop (khong forwarding)
    li   $s4, 0                 # $s4 = tong nop (co forwarding)
    li   $s5, 0                 # $s5 = thanh ghi dich cua lw ngay truoc (0 neu khong phai lw)
    li   $s6, 0                 # $s6 = tong so lenh da doc
    li   $t8, 0                 # $t8 = prev1_dest (dich cua lenh cach 1 slot)
    li   $t9, 0                 # $t9 = prev2_dest (dich cua lenh cach 2 slot)

cnr_loop:
    bge  $t0, $t1, cnr_done   	# Ch?y xong ?? h?t câu l?nh trong code thì qua hàm cnr_done

    lw   $t2, 0($t0)            # doc ma may 32-bit
    addi $s6, $s6, 1            # tang so lenh

    # Tach opcode, rs (src1 mac dinh), rt (src2 mac dinh)
    srl  $t3, $t2, 26           # $t3 = opcode
    srl  $t4, $t2, 21
    andi $t4, $t4, 31           # $t4 = rs
    srl  $t5, $t2, 16
    andi $t5, $t5, 31           # $t5 = rt
    li   $t6, 0                 # $t6 = dest (mac dinh khong ghi)
    li   $t7, 0                 # $t7 = is_lw (mac dinh 0)

    # --- Phan loai lenh ---
    bne  $t3, $zero, cnr_not_r

    # R-type (opcode == 0): add, sub, or, jr
    andi $a2, $t2, 63           # $a2 = funct
    li   $a3, 8                 # funct cua jr
    beq  $a2, $a3, cnr_is_jr
    srl  $t6, $t2, 11
    andi $t6, $t6, 31           # $t6 = rd (dich cua add/sub/or)
    j    cnr_check

cnr_is_jr:
    li   $t5, 0                 # jr chi doc rs ($t4), khong doc rt, khong ghi dich
    j    cnr_check

cnr_not_r:
    # Kiem tra lw (opcode == 35)
    li   $a2, 35
    bne  $t3, $a2, cnr_not_lw
    move $t6, $t5               # lw ghi vao rt
    li   $t5, 0                 # khong co src2
    li   $t7, 1                 # bat co is_lw
    j    cnr_check

cnr_not_lw:
    # Kiem tra sw (opcode == 43)
    li   $a2, 43
    bne  $t3, $a2, cnr_other_i
    j    cnr_check              # sw doc rs va rt, khong ghi thanh ghi

cnr_other_i:
    # I-type khac (addi): doc rs ($t4), ghi rt ($t6), src2 = 0
    move $t6, $t5
    li   $t5, 0

    # --- Kiem tra xung dot du lieu ---
cnr_check:
    # 1) Khong forwarding: trung prev1_dest -> +2 nop; trung prev2_dest -> +1 nop
    beq  $t8, $zero, cnr_chk_p2
    beq  $t8, $t4, cnr_add_2nop
    beq  $t8, $t5, cnr_add_2nop

cnr_chk_p2:
    beq  $t9, $zero, cnr_no_nop
    beq  $t9, $t4, cnr_add_1nop
    beq  $t9, $t5, cnr_add_1nop

cnr_no_nop:
    move $t9, $t8  
    move $t8, $t6    # $t6 la thanh ghi dich
    j    cnr_chk_fwd

cnr_add_2nop:
    addi $s3, $s3, 2
    li   $t9, 0     # Do da chen 2 nop nen thanh ghi dich moi la thanh ghi dich cua nop, ma nop khong co gi ca
    move $t8, $t6
    j    cnr_chk_fwd

cnr_add_1nop:
    addi $s3, $s3, 1
    li   $t9, 0
    move $t8, $t6

    # 2) Co forwarding: chi +1 nop khi load-use hazard voi lw ngay truoc ($s5)
cnr_chk_fwd:
    beq  $s5, $zero, cnr_upd_lw  # Cau lenh truoc do khong phai lw
    beq  $s5, $t4, cnr_add_fwd   # Thanh ghi dich cua lw bang 1 trong 2 thanh ghi nguon cua cau lenh hien tai
    beq  $s5, $t5, cnr_add_fwd
    j    cnr_upd_lw

cnr_add_fwd:
    addi $s4, $s4, 1

cnr_upd_lw:
    beq  $t7, $zero, cnr_clr_lw   # Cau lenh hien tai khong phai la lw
    move $s5, $t6		  # Cau lenh hien tai la lw thi chuyen thanh ghi dich hien tai sang 
    j    cnr_next

cnr_clr_lw:
    li   $s5, 0

cnr_next:
    addi $t0, $t0, 4
    j    cnr_loop

    # --- In ket qua va khoi phuc stack ---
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

    move $v0, $s3               # tra nop khong forwarding
    move $v1, $s4               # tra nop co forwarding

    lw   $ra, 0($sp)
    lw   $s3, 4($sp)
    lw   $s4, 8($sp)
    lw   $s5, 12($sp)
    lw   $s6, 16($sp)
    addi $sp, $sp, 20
    jr   $ra
