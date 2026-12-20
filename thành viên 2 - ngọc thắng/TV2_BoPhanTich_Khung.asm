#####################################################################
# CE119 LAB05 - TV2: BO PHAN TICH (peek, factor, sum, expr)
# Ban KHUNG de tu viet (lam theo TODO), chay doc lap voi gen_* GIA (Buoc 2.2 cua de)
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
    la   $a0, src               # nap dia chi dau cua src vao $a0
    li   $a1, 82                # gioi han so byte toi da ghi vao src: 80 ky tu + '\n' + '\0'
    syscall
    lb   $t0, src
    beq  $t0, 10, m_exit        # dong trong ('\n') -> thoat
    beq  $t0, $zero, m_exit     # ky tu ket thuc chuoi '\0'
    la   $a0, src
    jal  compile
    bne  $v0, $zero, m_error    # khac 0 la loi: 1 la E1, 2 la E2, 3 la E3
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
    li   $v0, 11                # xuong dong sau phan da in do (syscall 11 in 1 ky tu)
    li   $a0, 10                # ma ASCII 10 la '\n' (xuong dong)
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
    addi $sp, $sp, -8           # cap khung 8 byte tren ngan xep
    sw   $ra, 0($sp)            # giu $ra tai 0($sp)
    move $s0, $a0               # vi tri doc = dau chuoi src
    move $s2, $zero             # d = 0
    jal  peek                   # ten bien ben trai dau '='
    blt  $v0, 'a', c_e1         # chi dung a..h (8 bien)
    bgt  $v0, 'h', c_e1
    addi $v0, $v0, -97          # k = ky tu - 'a'
    sw   $v0, 4($sp)            # cat k vao 4($sp) de khong bi cac thu tuc duoc goi ghi de $v0
    addi $s0, $s0, 1            # nhich $s0 sang ky tu ke
    jal  peek                   # dau '='
    bne  $v0, '=', c_e1         # khong phai dau '=' thi bao loi E1
    addi $s0, $s0, 1
    jal  expr                   # phan ben phai
    bne  $v0, $zero, c_ret      # neu loi thi nhay toi c_ret
    jal  peek                   # phai het dong
    beq  $v0, 10, c_ok          # neu toi cuoi dong ('\n') thi nhay toi c_ok
    beq  $v0, $zero, c_ok
c_e1:
    li   $v0, 1                 # bao loi E1
    j    c_ret
c_ok:
    lw   $a0, 4($sp)            # lay lai k tu 4($sp)
    jal  gen_end                # ban gia khong sinh ma (chi tra $v0 = 0); khi ghep TV1 se sinh lenh ket thuc vao code
    lw   $v1, 4($sp)
    move $v0, $zero             # dat $v0 = 0 roi di xuong c_ret
c_ret:
    lw   $ra, 0($sp)            # nap lai $ra
    addi $sp, $sp, 8            # tra lai 8 byte ngan xep
    jr   $ra                    # tra ve noi goi (main), giu $v0 (0/1/2/3) va $s0 (dung cot neu loi)

#####################################################################
# peek: bo qua dau cach, tra ve ky tu hien tai (CHUA doc qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro vao ky tu do
#####################################################################
peek:
    # TODO 1: doc 1 byte tai $s0 vao $v0 (lb)
    #         neu la ' ' thi tang $s0 va lap lai; khong phai thi jr $ra
    lb   $v0, 0($s0)
    beq  $v0, ' ', p_skip
    jr   $ra
p_skip:
    addi $s0, $s0, 1
    j    peek

#####################################################################
# expr -> sum { OP sum }
#   ra  : $v0 = ma loi (0 = on)
#   khung: 4 byte = [$ra]   <- dien vao Bang 11
#####################################################################
expr:
    # TODO 2: cap khung, luu $ra
    # TODO 3: jal sum ; neu $v0 != 0 thi nhay toi phan tra ve
    # TODO 4: vong lap:
    #           jal peek ; neu $v0 != OP_CHAR thi thoat vong ($v0 = 0)
    #           doc qua OP (addi $s0, $s0, 1)
    #           jal sum ; kiem tra loi
    #           li $a0, OP_CHAR ; jal gen_op ; kiem tra loi
    # TODO 5: lay lai $ra, tra khung, jr $ra
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    jal  sum
    bne  $v0, $zero, e_ret
e_loop:
    jal  peek                   # bo dau cach, tra ky tu ke vao $v0 (chua dich $s0)
    bne  $v0, OP_CHAR, e_ok     # khac '|' (vd ')', '\n', '\0' hoac ky tu la) thi nhay e_ok
    addi $s0, $s0, 1            # dung '|' thi nhich $s0 qua '|'
    jal  sum                    # doc cum sum ben phai dau '|'
    bne  $v0, $zero, e_ret      # neu loi thi nhay toi e_ret
    li   $a0, OP_CHAR           # nap ma ASCII cua '|' (124) vao $a0 cho gen_op
    jal  gen_op                 # gop 2 gia tri thanh 1 (d giam 1)
    bne  $v0, $zero, e_ret      # neu loi thi nhay toi e_ret
    j    e_loop
e_ok:
    move $v0, $zero #tra $v0 ve 0 vi neu dang o ki tu la
e_ret:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

#####################################################################
# sum -> factor { '+' factor | '-' factor }
#   ra  : $v0 = ma loi
#   khung: ? byte = [ ... ]   <- goi y: phai nho DAU qua loi goi factor
#####################################################################
sum:
    # TODO 6: giong expr, nhung:
    #           - vong lap kiem tra '+' hoac '-'
    #           - LUU dau vao khung truoc khi goi factor
    #           - sau factor, lay dau tu khung ra $a0 roi jal gen_op
    addi $sp, $sp, -8
    sw $ra, 0($sp)
    jal factor #factor dau tien
    bne  $v0, $zero, s_ret
    
    s_loop:
         jal peek #bo dau cach
         beq $v0, '+', s_opr #neu la dau + hoac - thi nhay toi s_opr
         beq $v0, '-', s_opr
         move $v0, $zero #het dau thi xong
         j s_ret
    s_opr:
         sw $v0, 4($sp) #ghi nho dau vi a0 bi thay doi
         addi $s0, $s0, 1 #qua ben ki tu tiep theo
         jal factor #factor ben phai
         bne  $v0, $zero, s_ret
         lw $a0, 4($sp) #lay lai dau
         jal gen_op #tinh toan
         bne  $v0, $zero, s_ret
         j s_loop
    s_ret:
         lw   $ra, 0($sp)
         addi $sp, $sp, 8
         jr   $ra


#####################################################################
# factor -> number | var | '(' expr ')'
#   ra  : $v0 = ma loi
#   khung: ? byte = [ $ra, vi tri dau toan hang ]
#####################################################################
factor:
    # TODO 7: cap khung, luu $ra ; jal peek ; luu $s0 (vi tri dau toan hang)
    # TODO 8: neu '(' : doc qua, jal expr (DE QUY), jal peek,
    #                   phai la ')' (khong thi E1), doc qua ')'
    # TODO 9: neu '0'..'9': n = 0 ; lap: n = n*10 + (ASCII - 48)
    #                   n > 32767 SAU MOI chu so -> E2, $s0 ve vi tri dau
    #                   het chu so: $a0 = n ; jal gen_const
    #                   gen_const tra 3 (E3) -> $s0 ve vi tri dau
    # TODO 10: neu 'a'..'h': $a0 = ky tu - 97 ; doc qua ; jal gen_var
    #                   tra 3 (E3) -> $s0 ve vi tri dau
    # TODO 11: con lai: $v0 = 1 (E1), $s0 giu nguyen (dang tro ky tu sai)
    # TODO 12: lay lai $ra, tra khung, jr $ra
    move $v0, $zero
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
