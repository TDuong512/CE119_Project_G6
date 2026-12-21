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
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
#FILE MOI NHAT 21/12/2026
.eqv OP_CHAR 124                # hang so OP_CHAR = 124 (ma ASCII cua '|', toan tu nhom m = 1)

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0   # gia tri bien a..h (chua dung o ban gia)
src:     .space 84                         # bo dem cau nguon (du cho toi da 80 ky tu + '\n' + '\0')
s_prompt:.asciiz "> "                      # chuoi nhac nhap
s_loi:   .asciiz "Loi E"                   # tien to thong bao loi
s_cot:   .asciiz " tai cot "               # chuoi noi truoc so cot loi
s_d:     .asciiz "  [d = "                 # chuoi mo dau in gia tri d
s_dong:  .asciiz "]\n"                     # chuoi dong ngoac va xuong dong

.text
.globl main
#####################################################################
# main (chi de thu bo phan tich): doc tung dong, goi compile, in ket qua
#   vao : khong co (doc chuoi tu ban phim)
#   ra  : khong co (thoat chuong trinh bang syscall 10 khi nhap dong trong)
#   doi : $v0, $a0, $a1, $t0, $t1, $s0, $s2 (va $v1, $ra qua jal compile)
#####################################################################
main:
m_loop:
    li   $v0, 4                 # syscall 4: in chuoi
    la   $a0, s_prompt          # nap dia chi chuoi "> " vao $a0
    syscall                     # in "> "
    li   $v0, 8                 # syscall 8: doc chuoi tu ban phim vao src
    la   $a0, src               # nap dia chi dau cua src vao $a0
    li   $a1, 82                # gioi han toi da 82 byte (81 ky tu ke ca '\n' + 1 byte '\0')
    syscall                     # thuc hien doc mot dong
    lb   $t0, src               # doc ky tu dau tien cua src vao $t0
    beq  $t0, 10, m_exit        # neu la '\n' (dong trong) -> thoat
    beq  $t0, $zero, m_exit     # neu la '\0' (het chuoi/EOF) -> thoat
    la   $a0, src               # truyen dia chi dau chuoi src qua $a0
    jal  compile                # goi compile phan tich dong vua nhap
    bne  $v0, $zero, m_error    # khac 0 la loi: 1 la E1, 2 la E2, 3 la E3
    li   $v0, 4                 # syscall 4: in "  [d = " de kiem tra d co ve 1 khong
    la   $a0, s_d               # nap dia chi chuoi "  [d = "
    syscall                     # in "  [d = "
    li   $v0, 1                 # syscall 1: in so nguyen
    move $a0, $s2               # chep d ($s2) sang $a0
    syscall                     # in gia tri d
    li   $v0, 4                 # syscall 4: in "]\n"
    la   $a0, s_dong            # nap dia chi chuoi "]\n"
    syscall                     # in "]\n"
    j    m_loop                 # quay lai doc dong tiep theo
m_error:
    move $t1, $v0               # cat ma loi (1/2/3) vao $t1 vi syscall 11/4 dung $v0
    li   $v0, 11                # syscall 11: in 1 ky tu
    li   $a0, 10                # ma ASCII 10 la '\n' (xuong dong sau phan da in do)
    syscall                     # xuong dong moi
    li   $v0, 4                 # syscall 4: in chuoi
    la   $a0, s_loi             # nap dia chi "Loi E"
    syscall                     # in "Loi E"
    li   $v0, 1                 # syscall 1: in so nguyen
    move $a0, $t1               # chep ma loi tu $t1 sang $a0
    syscall                     # in so loi (1, 2 hoac 3)
    li   $v0, 4                 # syscall 4: in chuoi
    la   $a0, s_cot             # nap dia chi " tai cot "
    syscall                     # in " tai cot "
    la   $t0, src               # nap dia chi dau bo dem src de tinh cot
    sub  $a0, $s0, $t0          # khoang cach byte = $s0 - src (tinh tu 0)
    addi $a0, $a0, 1            # cong 1 de ra so cot tinh tu 1
    li   $v0, 1                 # syscall 1: in so nguyen
    syscall                     # in so cot loi
    li   $v0, 11                # syscall 11: in 1 ky tu
    li   $a0, 10                # ma ASCII 10 la '\n'
    syscall                     # xuong dong
    j    m_loop                 # quay lai doc dong tiep theo
m_exit:
    li   $v0, 10                # syscall 10: ket thuc chuong trinh
    syscall                     # thoat

#####################################################################
# compile (BAN RUT GON de TV2 thu; ban that do TV3 viet)
#   vao : $a0 = dia chi chuoi nguon (ket thuc bang '\0' hoac '\n')
#   ra  : $v0 = 0 neu on, 1/2/3 neu loi; $v1 = chi so bien duoc gan (0..7)
#   khung: 8 byte = [$ra, k]
#   doi : $v0, $v1, $a0, $t0, $t1, $s0, $s2 ($t1 doi gian tiep qua factor)
#####################################################################
compile:
    addi $sp, $sp, -8           # cap khung 8 byte tren ngan xep (giam $sp 8 byte)
    sw   $ra, 0($sp)            # giu $ra tai 0($sp)
    move $s0, $a0               # con tro doc $s0 = dau chuoi src
    move $s2, $zero             # dat lai d = 0 cho cau moi
    jal  peek                   # bo dau cach, tra ten bien ve trai dau '=' vao $v0
    blt  $v0, 'a', c_e1         # nho hon 'a' -> loi E1 (chi cho phep a..h)
    bgt  $v0, 'h', c_e1         # lon hon 'h' -> loi E1 (8 bien a..h)
    addi $v0, $v0, -97          # doi 'a'..'h' sang chi so bien k = 0..7 ('a' = 97)
    sw   $v0, 4($sp)            # cat k vao 4($sp) vi cac thu tuc goi sau ghi de $v0 (jal chi doi $ra)
    addi $s0, $s0, 1            # nhich $s0 sang ky tu ke sau ten bien
    jal  peek                   # bo dau cach, tra ky tu ke vao $v0 (phai la '=')
    bne  $v0, '=', c_e1         # khong phai dau '=' -> bao loi E1 tai $s0 dang dung
    addi $s0, $s0, 1            # nhich $s0 qua dau '='
    jal  expr                   # phan tich bieu thuc ben phai dau '='
    bne  $v0, $zero, c_ret      # neu expr bao loi ($v0 != 0) -> nhay c_ret, giu nguyen $v0 va $s0
    jal  peek                   # bo dau cach cuoi dong, tra ky tu tiep theo vao $v0
    beq  $v0, 10, c_ok          # neu toi cuoi dong ('\n') -> hop le
    beq  $v0, $zero, c_ok       # neu toi '\0' -> hop le
c_e1:
    li   $v0, 1                 # con ky tu thua hoac sai cu phap -> dat ma loi E1 = 1
    j    c_ret                  # nhay c_ret (giu nguyen $s0 tai ky tu loi)
c_ok:
    lw   $a0, 4($sp)            # lay lai chi so bien k tu 4($sp) truyen vao $a0
    jal  gen_end                # ban gia khong sinh ma (chi tra $v0 = 0); khi ghep TV1 moi sinh lenh ket thuc
    lw   $v1, 4($sp)            # tra chi so bien k vao $v1 theo quy uoc dau ra
    move $v0, $zero             # dat $v0 = 0 (khong loi) roi di xuong c_ret
c_ret:
    lw   $ra, 0($sp)            # nap lai $ra tu 0($sp)
    addi $sp, $sp, 8            # tra lai 8 byte ngan xep
    jr   $ra                    # ve sau jal compile o main (chung cho ca dung $v0=0 lan loi $v0=1/2/3)

#####################################################################
# peek: bo qua dau cach, tra ve ky tu hien tai (CHUA doc qua)
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ky tu khac dau cach; $s0 tro dung vao ky tu do
#   khung: 0 byte (ham la, khong goi ham con)
#   doi : $v0, $s0
#####################################################################
peek:
    lb   $v0, 0($s0)            # doc 1 byte tai $s0 vao $v0
    bne  $v0, ' ', p_ret        # khong phai dau cach (' ', ASCII 32) -> dung lai va tra ve
    addi $s0, $s0, 1            # neu la dau cach thi nhich $s0 sang byte ke
    j    peek                   # lap lai de bo tiep dau cach lien sau
p_ret:
    jr   $ra                    # quay ve noi goi (giu $s0 tai ky tu vua tra trong $v0)

#####################################################################
# expr -> sum { OP sum }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3); neu on, de lai dung 1 gia tri moi o TR(d-1)
#   khung: 4 byte = [$ra]
#   doi : $v0, $a0, $t0, $t1, $s0, $s2 (qua sum, factor, gen_*)
#####################################################################
expr:
    addi $sp, $sp, -4           # cap khung 4 byte tren ngan xep (giam $sp 4 byte)
    sw   $ra, 0($sp)            # cat $ra tai 0($sp) truoc khi goi con
    jal  sum                    # doc cum sum dau tien
    bne  $v0, $zero, e_ret      # neu loi ($v0 != 0) -> nhay e_ret tra ve tang cha
e_loop:
    jal  peek                   # bo dau cach, tra ky tu ke vao $v0 (chua dich $s0)
    bne  $v0, OP_CHAR, e_ok     # khac '|' (vd ')', '\n', '\0' hoac ky tu la) -> het OP, nhay e_ok
    addi $s0, $s0, 1            # dung '|' thi nhich $s0 qua '|'
    jal  sum                    # doc cum sum ben phai dau '|'
    bne  $v0, $zero, e_ret      # neu loi -> nhay e_ret, giu nguyen $v0 va $s0
    li   $a0, OP_CHAR           # nap ma ASCII 124 ('|') vao $a0 lam tham so cho gen_op
    jal  gen_op                 # gop 2 gia tri thanh 1 (ban gia in '|', ban that sinh ma) va giam d
    bne  $v0, $zero, e_ret      # kiem tra loi tu gen_op (neu co thi nhay e_ret)
    j    e_loop                 # quay lai xem con dau '|' nua khong
e_ok:
    move $v0, $zero             # xoa ma ASCII (')', '\n', '\0' hoac ky tu la) ve 0 de bao expr xong
e_ret:
    lw   $ra, 0($sp)            # nap lai $ra tu 0($sp)
    addi $sp, $sp, 4            # tra lai 4 byte ngan xep
    jr   $ra                    # quay ve compile hoac factor (nhanh f_paren)

#####################################################################
# sum -> factor { '+' factor | '-' factor }
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3)
#   khung: 8 byte = [$ra, dau '+' hoac '-']
#     dau phai cat vao khung vi factor co the ghi de moi thanh ghi $t, $a, $v
#   doi : $v0, $a0, $t0, $t1, $s0, $s2 (qua factor, gen_*)
#####################################################################
sum:
    addi $sp, $sp, -8           # cap khung 8 byte tren ngan xep (giam $sp 8 byte)
    sw   $ra, 0($sp)            # cat $ra tai 0($sp)
    jal  factor                 # doc factor dau tien
    bne  $v0, $zero, s_ret      # neu loi -> nhay s_ret tra ve tang cha
s_loop:
    jal  peek                   # bo dau cach, tra ky tu ke vao $v0 (chua dich $s0)
    beq  $v0, '+', s_opr        # neu la '+' -> xu ly tai s_opr
    beq  $v0, '-', s_opr        # neu la '-' -> xu ly tai s_opr
    move $v0, $zero             # khac '+'/'-' (vd '|', ')', '\n'...) -> xoa ma ASCII ve 0, giu $s0
    j    s_ret                  # thoat vong lap ve expr
s_opr:
    sw   $v0, 4($sp)            # cat dau ('+' hoac '-') tu $v0 vao 4($sp) truoc khi goi factor
    addi $s0, $s0, 1            # nhich $s0 qua dau '+' hoac '-'
    jal  factor                 # doc factor ben phai (co the de quy va ghi de $t, $a, $v)
    bne  $v0, $zero, s_ret      # neu loi -> nhay s_ret, giu nguyen $v0 va $s0
    lw   $a0, 4($sp)            # lay lai dau tu 4($sp) dua vao $a0 lam tham so cho gen_op
    jal  gen_op                 # gop 2 gia tri thanh 1 (ban gia in dau, ban that sinh ma) va giam d
    bne  $v0, $zero, s_ret      # kiem tra loi tu gen_op (neu co thi nhay s_ret)
    j    s_loop                 # quay lai xem con dau '+' hoac '-' nua khong
s_ret:
    lw   $ra, 0($sp)            # nap lai $ra tu 0($sp)
    addi $sp, $sp, 8            # tra lai 8 byte ngan xep
    jr   $ra                    # quay ve expr

#####################################################################
# factor -> number | var | '(' expr ')'
#   vao : $s0 = vi tri doc
#   ra  : $v0 = ma loi (0 = on, 1/2/3 = E1/E2/E3)
#   khung: 8 byte = [$ra, vi tri dau toan hang]
#     vi tri dau toan hang dung de keo $s0 lui ve bao cot E2 (chu so dau) va E3
#   doi : $v0, $a0, $t0, $t1, $s0, $s2
#####################################################################
factor:
    addi $sp, $sp, -8           # cap khung 8 byte tren ngan xep (giam $sp 8 byte)
    sw   $ra, 0($sp)            # cat $ra tai 0($sp)
    jal  peek                   # bo dau cach, tra ky tu dau toan hang vao $v0 (chua dich $s0)
    sw   $s0, 4($sp)            # luu dia chi dau toan hang vao 4($sp) de phong E2/E3
    beq  $v0, '(', f_paren      # gap '(' -> re nhanh xu ly ngoac '(' expr ')'
    blt  $v0, '0', f_notdigit   # nho hon '0' -> khong phai so, kiem tra tiep bien
    ble  $v0, '9', f_num        # nam trong '0'..'9' -> re nhanh doc so nhieu chu so
f_notdigit:
    blt  $v0, 'a', f_e1         # khac so, nho hon 'a' -> ky tu khong hop le (E1)
    ble  $v0, 'h', f_var        # nam trong 'a'..'h' -> re nhanh doc bien
f_e1:                           # ky tu khong hop le hoac thieu ')': giu $s0 dung cho dang dung
    li   $v0, 1                 # ghi de ma ASCII cu bang ma loi E1 = 1
    j    f_ret                  # nhay thang f_ret (khong qua f_back)

f_paren:                        # '(' expr ')'
    addi $s0, $s0, 1            # nhich $s0 qua dau '('
    jal  expr                   # goi DE QUY expr (mo them 1 tang 20 byte: expr 4 + sum 8 + factor 8)
    bne  $v0, $zero, f_ret      # neu trong ngoac loi -> nhay f_ret, giu nguyen $v0 va $s0
    jal  peek                   # bo dau cach sau ruot ngoac, tra ky tu ke vao $v0
    bne  $v0, ')', f_e1         # thieu ')' hoac du ky tu la -> bao E1 ngay tai $s0 dang dung
    addi $s0, $s0, 1            # dung ')' thi nhich $s0 qua ')'
    move $v0, $zero             # dat $v0 = 0 (khong loi)
    j    f_ret                  # thoat factor ve sum cha

f_num:                          # doc so nguyen khong am 0..32767: n = n*10 + (ASCII - 48)
    move $t1, $zero             # khoi tao gia tri so n = $t1 = 0
fn_loop:
    lb   $t0, 0($s0)            # doc 1 ky tu tai $s0 vao $t0
    blt  $t0, '0', fn_done      # nho hon '0' -> het chu so, nhay fn_done (khong tang $s0)
    bgt  $t0, '9', fn_done      # lon hon '9' -> het chu so, nhay fn_done (khong tang $s0)
    addi $t0, $t0, -48          # doi ky tu ASCII '0'..'9' sang gia tri so 0..9 ('0' = 48)
    sll  $v0, $t1, 3            # tam tinh n*8 vao $v0 (phai tinh TRUOC vi lenh sau ghi de $t1)
    sll  $t1, $t1, 1            # cap nhat $t1 = n*2
    add  $t1, $t1, $v0          # cong lai thanh $t1 = n*2 + n*8 = n*10
    add  $t1, $t1, $t0          # cong chu so moi: $t1 = n*10 + chu_so
    bgt  $t1, 32767, f_e2       # kiem tra SAU MOI chu so de tranh tran 32-bit; vuot 32767 -> E2
    addi $s0, $s0, 1            # nhich $s0 sang ky tu ke tiep
    j    fn_loop                # lap lai doc chu so tiep theo
fn_done:
    move $a0, $t1               # chep so vua doc ($t1) sang $a0 lam tham so cho gen_const
    jal  gen_const              # goi gen_const (tang d, hoac tra $v0 = 3 neu d da bang 8)
    bne  $v0, $zero, f_back     # neu E3 -> qua f_back keo $s0 ve chu so dau cua so
    j    f_ret                  # neu on -> nhay f_ret (tranh troi xuong f_e2 ben duoi)
f_e2:
    li   $v0, 2                 # dat ma loi E2 = 2 (hang so vuot 32767)
f_back:
    lw   $s0, 4($sp)            # khoi phuc $s0 ve dau so/bien de bao dung cot loi E2/E3
    j    f_ret                  # di toi f_ret tra khung va thoat

f_var:                          # bien a..h -> chi so k = 0..7
    addi $a0, $v0, -97          # doi 'a'..'h' sang k = 0..7 dat vao $a0
    addi $s0, $s0, 1            # nhich $s0 qua ten bien
    jal  gen_var                # goi gen_var (tang d, hoac tra $v0 = 3 neu d da bang 8)
    bne  $v0, $zero, f_back     # neu E3 -> qua f_back keo $s0 lui 1 cot ve dung ten bien
f_ret:
    lw   $ra, 0($sp)            # nap lai $ra tu 0($sp)
    addi $sp, $sp, 8            # tra lai 8 byte ngan xep
    jr   $ra                    # quay ve sum (lan dau hoac trong s_opr)

#####################################################################
# CAC THU TUC gen_* GIA (Buoc 2.2): chi in ra thu nhan duoc va cap nhat d
# Khi ghep file, XOA phan nay, dung gen_* that cua TV1 (cung ten, cung
# thanh ghi vao/ra) nen bo phan tich khong phai sua dong nao.
#####################################################################

# gen_const: in hang so va tang d
#   vao : $a0 = n (0..32767)
#   ra  : $v0 = 0 neu on, 3 neu d da bang 8 (E3)
#   doi : $v0, $a0, $s2
gen_const:
    li   $v0, 8                 # nap gioi han 8 thanh ghi tam vao $v0
    beq  $s2, $v0, g_e3         # neu d == 8 -> day thanh ghi, nhay g_e3 bao loi E3
    li   $v0, 1                 # syscall 1: in so nguyen n dang o $a0
    syscall                     # in gia tri hang so
    j    g_push                 # nhay g_push in dau cach va tang d (tranh troi vao gen_var)

# gen_var: in ten bien a..h va tang d
#   vao : $a0 = k (a = 0 ... h = 7)
#   ra  : $v0 = 0 neu on, 3 neu d da bang 8 (E3)
#   doi : $v0, $a0, $s2
gen_var:
    li   $v0, 8                 # nap gioi han 8 thanh ghi tam vao $v0
    beq  $s2, $v0, g_e3         # neu d == 8 -> day thanh ghi, nhay g_e3 bao loi E3
    addi $a0, $a0, 97           # doi k (0..7) nguoc ve ma ASCII 'a'..'h'
    li   $v0, 11                # syscall 11: in 1 ky tu
    syscall                     # in ten bien
g_push:
    li   $v0, 11                # syscall 11: in 1 ky tu
    li   $a0, ' '               # ky tu dau cach ngan giua cac token hau to
    syscall                     # in ' '
    addi $s2, $s2, 1            # tang d len 1 (them 1 gia tri tren ngan xep thanh ghi tam)
    move $v0, $zero             # tra $v0 = 0 (khong loi)
    jr   $ra                    # quay ve factor
g_e3:
    li   $v0, 3                 # dat ma loi E3 = 3 (khong tang $s2)
    jr   $ra                    # quay ve factor (roi qua f_back keo $s0 lui ve dau toan hang)

# gen_op: in ky tu phep toan va giam d (bo phan tich dam bao luon co du 2 gia tri, d >= 2)
#   vao : $a0 = ky tu phep toan ('+', '-', hoac OP_CHAR '|')
#   ra  : $v0 = 0
#   doi : $v0, $a0, $s2
gen_op:
    li   $v0, 11                # syscall 11: in 1 ky tu
    syscall                     # in ky tu phep toan trong $a0
    li   $v0, 11                # syscall 11: in 1 ky tu
    li   $a0, ' '               # ky tu dau cach ngan token
    syscall                     # in ' '
    addi $s2, $s2, -1           # gop 2 gia tri thanh 1 nen giam d di 1
    move $v0, $zero             # tra $v0 = 0 (khong loi)
    jr   $ra                    # quay ve sum hoac expr

# gen_end: ket thuc cau lenh (ban gia khong in va khong sinh ma)
#   vao : $a0 = k (chi so bien ben trai dau '=', 0..7)
#   ra  : $v0 = 0
#   doi : $v0
gen_end:
    move $v0, $zero             # ban gia khong lam gi, chi tra $v0 = 0
    jr   $ra                    # quay ve compile
