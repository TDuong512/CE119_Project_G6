#####################################################################
# CE119 LAB05 - TV2: BO PHAN TICH (peek, factor, sum, expr)
# Ban dap an, chay doc lap voi gen_* GIA (Buoc 2.2 cua de)
#
# Nhom m = 1: OP = '|' (phep or), TR(d) = 15 - d
#
# THANH GHI DANH RIENG (ca nhom dung chung, khong dung vao viec khac):
#   $s0 = vi tri doc chuoi nguon (con tro doc)
#   $s1 = vi tri ghi ma trong vung code (TV1 dung, file nay khong dung)
#   $s2 = d, so thanh ghi tam dang chua gia tri
#
# QUY UOC LOI: moi thu tuc tra $v0 = 0 neu on, 1/2/3 = E1/E2/E3.
#   Khi bao loi, $s0 tro dung ky tu can bao cot.
#
# MARS: Settings -> bat Self-modifying code, tat Delayed branching,
#       bat Initialize Program Counter to global 'main'.
#
# Cach thu: Run, go tung cau, vi du:
#   > e = a + (b - 3)      in ra:  a b 3 - +   [d = 1]
#   > e = 9 - (4 - 2)      in ra:  9 4 2 - -   [d = 1]
#   > e = 32768            in ra:  Loi E2 tai cot 5
#   Dong trong de thoat.
#####################################################################

.eqv OP_CHAR 124                # ma ASCII cua '|' (toan tu cua nhom, m = 1)

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0   # a..h (chua dung o ban gia)
src:     .space 84                         # bo dem cau nguon (toi da 80 ky tu)
s_prompt:.asciiz "> "
s_loi:   .asciiz "Loi E"
s_cot:   .asciiz " tai cot "
s_d:     .asciiz "  [d = "
s_dong:  .asciiz "]\n"

.text
.globl main
#####################################################################
# main (chi de thu bo phan tich): doc tung dong, goi compile, in ket qua
#####################################################################
main:
m_loop:
    li   $v0, 4
    la   $a0, s_prompt
    syscall
    li   $v0, 8                 # doc mot dong vao src
    la   $a0, src
    li   $a1, 82
    syscall
    lb   $t0, src
    beq  $t0, 10, m_exit        # dong trong ('\n') -> thoat
    beq  $t0, $zero, m_exit
    la   $a0, src
    jal  compile
    bne  $v0, $zero, m_error
    li   $v0, 4                 # in "  [d = x]" de kiem tra d tro ve 1
    la   $a0, s_d
    syscall
    li   $v0, 1
    move $a0, $s2
    syscall
    li   $v0, 4
    la   $a0, s_dong
    syscall
    j    m_loop
m_error:
    move $t1, $v0               # $t1 = ma loi
    li   $v0, 11                # xuong dong sau phan da in do
    li   $a0, 10
    syscall
    li   $v0, 4
    la   $a0, s_loi
    syscall
    li   $v0, 1
    move $a0, $t1
    syscall
    li   $v0, 4
    la   $a0, s_cot
    syscall
    la   $t0, src               # cot = $s0 - src + 1
    sub  $a0, $s0, $t0
    addi $a0, $a0, 1
    li   $v0, 1
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    j    m_loop
m_exit:
    li   $v0, 10
    syscall

#####################################################################
# compile (BAN RUT GON de TV2 thu; ban that do TV3 viet)
#   vao : $a0 = dia chi chuoi nguon (ket thuc bang 0 hoac '\n')
#   ra  : $v0 = 0 neu on, 1/2/3 neu loi; $v1 = chi so bien duoc gan
#   doi : $v0, $v1, $a0, $t0, $s0, $s2
#####################################################################
compile:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    move $s0, $a0               # vi tri doc = dau chuoi
    move $s2, $zero             # d = 0
    jal  peek                   # ten bien ben trai dau '='
    blt  $v0, 'a', c_e1
    bgt  $v0, 'h', c_e1
    addi $v0, $v0, -97          # k = ky tu - 'a'
    sw   $v0, 4($sp)
    addi $s0, $s0, 1
    jal  peek                   # dau '='
    bne  $v0, '=', c_e1
    addi $s0, $s0, 1
    jal  expr                   # phan ben phai
    bne  $v0, $zero, c_ret
    jal  peek                   # phai het dong
    beq  $v0, 10, c_ok
    beq  $v0, $zero, c_ok
c_e1:
    li   $v0, 1
    j    c_ret
c_ok:
    lw   $a0, 4($sp)
    jal  gen_end
    lw   $v1, 4($sp)
    move $v0, $zero
c_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

#####################################################################
# peek: bo qua dau cach, tra ve ky tu hien tai (CHUA doc qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro vao ky tu do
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
# expr -> sum { OP sum }
#   vao : $s0
#   ra  : $v0 = ma loi; neu on, de lai dung 1 gia tri moi o TR(d-1)
#   khung: 4 byte = [$ra]
#   doi : $v0, $a0, $t0, $s0, $s2 (qua gen_*)
#####################################################################
expr:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    jal  sum                    # sum dau tien
    bne  $v0, $zero, e_ret
e_loop:
    jal  peek
    bne  $v0, OP_CHAR, e_ok     # khong con OP -> xong
    addi $s0, $s0, 1            # doc qua OP
    jal  sum                    # sum ben phai
    bne  $v0, $zero, e_ret
    li   $a0, OP_CHAR
    jal  gen_op                 # du 2 gia tri -> gop thanh 1
    bne  $v0, $zero, e_ret
    j    e_loop
e_ok:
    move $v0, $zero
e_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# sum -> factor { '+' factor | '-' factor }
#   vao : $s0
#   ra  : $v0 = ma loi
#   khung: 8 byte = [$ra, dau + hoac -]
#     dau phai cat vao khung vi factor co the lam hong moi thanh ghi $t, $a, $v
#   doi : $v0, $a0, $t0, $s0, $s2
#####################################################################
sum:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  factor                 # factor dau tien
    bne  $v0, $zero, s_ret
s_loop:
    jal  peek
    beq  $v0, '+', s_opr
    beq  $v0, '-', s_opr
    move $v0, $zero             # khong con + / - -> xong
    j    s_ret
s_opr:
    sw   $v0, 4($sp)            # NHO DAU truoc khi goi factor
    addi $s0, $s0, 1            # doc qua dau
    jal  factor                 # factor ben phai
    bne  $v0, $zero, s_ret
    lw   $a0, 4($sp)            # lay lai dau
    jal  gen_op
    bne  $v0, $zero, s_ret
    j    s_loop
s_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

#####################################################################
# factor -> number | var | '(' expr ')'
#   vao : $s0
#   ra  : $v0 = ma loi
#   khung: 8 byte = [$ra, vi tri dau toan hang]
#     vi tri dau toan hang dung de bao cot E2 (chu so dau) va E3
#   doi : $v0, $a0, $t0, $t1, $s0, $s2
#####################################################################
factor:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    jal  peek
    sw   $s0, 4($sp)            # nho vi tri dau toan hang
    beq  $v0, '(', f_paren
    blt  $v0, '0', f_notdigit
    ble  $v0, '9', f_num
f_notdigit:
    blt  $v0, 'a', f_e1
    ble  $v0, 'h', f_var
f_e1:                           # ky tu khong hop le: $s0 dang tro dung no
    li   $v0, 1
    j    f_ret

f_paren:                        # '(' expr ')'
    addi $s0, $s0, 1            # doc qua '('
    jal  expr                   # DE QUY
    bne  $v0, $zero, f_ret
    jal  peek
    bne  $v0, ')', f_e1         # thieu ')': bao tai ky tu dang dung
    addi $s0, $s0, 1            # doc qua ')'
    move $v0, $zero
    j    f_ret

f_num:                          # doc so: n = n*10 + (ASCII - 48)
    move $t1, $zero
fn_loop:
    lb   $t0, 0($s0)
    blt  $t0, '0', fn_done
    bgt  $t0, '9', fn_done
    addi $t0, $t0, -48
    sll  $v0, $t1, 3            # n*8
    sll  $t1, $t1, 1            # n*2
    add  $t1, $t1, $v0          # n*10
    add  $t1, $t1, $t0
    bgt  $t1, 32767, f_e2       # kiem tra SAU MOI chu so
    addi $s0, $s0, 1
    j    fn_loop
fn_done:
    move $a0, $t1
    jal  gen_const
    bne  $v0, $zero, f_back     # E3 -> bao o dau toan hang
    j    f_ret
f_e2:
    li   $v0, 2
f_back:
    lw   $s0, 4($sp)            # $s0 ve chu so/ky tu dau cua toan hang
    j    f_ret

f_var:                          # bien a..h -> k = 0..7
    addi $a0, $v0, -97
    addi $s0, $s0, 1            # doc qua ten bien
    jal  gen_var
    bne  $v0, $zero, f_back
f_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 8
    jr   $ra

#####################################################################
# CAC THU TUC gen_* GIA (Buoc 2.2): chi in ra thu nhan duoc va cap nhat d
# Khi ghep file, XOA phan nay, dung gen_* that cua TV1 (cung ten, cung
# thanh ghi vao/ra) nen bo phan tich khong phai sua dong nao.
#####################################################################
# gen_const: vao $a0 = n; ra $v0 = 0, hoac 3 neu d da bang 8 (E3)
gen_const:
    li   $v0, 8
    beq  $s2, $v0, g_e3
    li   $v0, 1                 # in so
    syscall
    j    g_push
# gen_var: vao $a0 = k (a = 0 ... h = 7); ra nhu gen_const
gen_var:
    li   $v0, 8
    beq  $s2, $v0, g_e3
    addi $a0, $a0, 97           # in ten bien
    li   $v0, 11
    syscall
g_push:
    li   $v0, 11
    li   $a0, ' '
    syscall
    addi $s2, $s2, 1            # d tang
    move $v0, $zero
    jr   $ra
g_e3:
    li   $v0, 3
    jr   $ra
# gen_op: vao $a0 = ky tu phep toan; ra $v0 = 0
gen_op:
    li   $v0, 11                # in ky tu phep toan
    syscall
    li   $v0, 11
    li   $a0, ' '
    syscall
    addi $s2, $s2, -1           # d giam
    move $v0, $zero
    jr   $ra
# gen_end: vao $a0 = k; ban gia khong in gi
gen_end:
    move $v0, $zero
    jr   $ra
