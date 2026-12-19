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
    la   $a0, src #n?p ð?a ch? ð?u c?a scr vào $a0
    li   $a1, 82 #gi?i h?n t?ng s? byte t?i ða ðý?c ghi vào scr: 80 + 1 byte '\n' + 1 byte '\0'
    syscall
    lb   $t0, src
    beq  $t0, 10, m_exit        # dong trong ('\n') -> thoat
    beq  $t0, $zero, m_exit  #kí t? k?t th?c chu?i '\0'
    la   $a0, src
    jal  compile
    bne  $v0, $zero, m_error #khác 0 là l?i: 1 là l?i E1, 2 là l?i E2, 3 là l?i E3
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
    li   $v0, 11                # xuong dong sau phan da in do (11 in ra 1 kí t?)
    li   $a0, 10 #10 xuong dong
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
    addi $sp, $sp, -8 #c?p khung 8 byte vào $sp
    sw   $ra, 0($sp) #gi? $ra ? 0($sp)
    move $s0, $a0               # vi tri doc = dau chuoi src
    move $s2, $zero             # d = 0
    jal  peek                   # ten bien ben trai dau '='
    blt  $v0, 'a', c_e1 # ch? dùng a-h (8 kí t?)
    bgt  $v0, 'h', c_e1
    addi $v0, $v0, -97          # k = ky tu - 'a'
    sw   $v0, 4($sp) #c?t k vào 4($sp) ð? ko b? các l?nh jal ghi ðè
    addi $s0, $s0, 1 #nhích $s0 sang kí t? k?
    jal  peek                   # dau '='
    bne  $v0, '=', c_e1 #không ph?i d?u '=' th? l?i E1
    addi $s0, $s0, 1
    jal  expr                   # phan ben phai
    bne  $v0, $zero, c_ret #l?i th? chuy?n qua c_ret
    jal  peek                   # phai het dong
    beq  $v0, 10, c_ok #n?u t?i cu?i d?ng r?i th? nh?y qua c_ok
    beq  $v0, $zero, c_ok
c_e1:
    li   $v0, 1 #báo l?i E1
    j    c_ret
c_ok:
    lw   $a0, 4($sp) #l?y l?i k t? 4($sp) 
    jal  gen_end #sinh 3 l?nh k?t thúc vào vùng code
    lw   $v1, 4($sp)
    move $v0, $zero #ð?t $v0 = 0 r?i qua c_ret
c_ret:
    lw   $ra, 0($sp) #n?p l?i $ra
    addi $sp, $sp, 8 #tr? l?i 8 byte
    jr   $ra #chuy?n m? l?i lên main, gi? nguyên $s0 ðang tr? ðúng c?t l?i

#####################################################################
# peek: bo qua dau cach, tra ve ky tu hien tai (CHUA doc qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro vao ky tu do
#####################################################################
peek:
    # TODO 1: doc 1 byte tai $s0 vao $v0 (lb)
    #         neu la ' ' thi tang $s0 va lap lai; khong phai thi jr $ra
    lb $v0, 0($s0)
    beq $v0, ' ', p_skip
    jr   $ra
    p_skip:
        addi $s0, $s0, 1
        j peek

#####################################################################
# expr -> sum { OP sum }
#   ra  : $v0 = ma loi (0 = on)
#   khung: ? byte = [ ... ]   <- dien vao Bang 11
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
    sw $ra, 0($sp)
    jal sum
    bne $v0, zero, e_ret
    e_loop:
          jal peek #b? d?u cách 
          bne $v0, OP_CHAR, e_ok #n?u g?p ')' , '\n' , '\0' th? nh?y t?i e_ok ð? k?t thúc
          addi $s0, $s0, 1 #ðúng '|' th? nhích sang kí t? k?
          jal sum #g?i sum
          bne $v0, zero, e_ret #n?u l?i th? quay v? e_ret
          li $a0, OP_CHAR #ð?c '|'
          jal gen_op #g?p 2 giá tr? thành 1 (d gi?m 1)
          bne $v0, zero, e_ret
          j e_loop
          
    move $v0, $zero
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
    
    move $v0, $zero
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
