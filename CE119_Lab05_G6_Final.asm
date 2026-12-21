#####################################################################
# CE119 LAB05 - Nhom G6: TRINH BIEN DICH BIEU THUC (FILE GHEP)
#   TV1 bo sinh ma (enc_r, enc_i, emit, gen_*)
#   TV2 bo phan tich (peek, expr, sum, factor)
#   TV3 khung chuong trinh (main, process, compile, bao loi, !, #)
#
# Nhom m = 1: OP = '|' (lenh or), TR(d) = 15 - d
# Thanh ghi danh rieng: $s0 = vi tri doc, $s1 = vi tri ghi code, $s2 = d
# main dung them $s3 (dem cau demo), khong thu tuc nao khac dung $s3
#
# MARS: bat Self-modifying code, tat Delayed branching,
#       bat Initialize Program Counter to global 'main'
#####################################################################

.eqv TR_BASE  15                # TR(d) = TR_BASE - d
.eqv MAX_TR   8                 # toi da 8 thanh ghi tam
.eqv OP_CHAR  124               # '|'
.eqv OP_FUNCT 0x25              # or

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0   # a..h (m = 1)
code:    .space 512                        # vung ma may sinh ra
src:     .space 84                         # dong nhap
o1_on:   .word 0                           # co O1: 0 tat, 1 bat
s_prompt:.asciiz "> "
s_loi:   .asciiz "Loi E"
s_cot:   .asciiz " tai cot "
s_bang:  .asciiz " = "
s_o1:    .asciiz "O1 = "
demo1:   .asciiz "e = a + 5\n"
demo2:   .asciiz "e = a + (b - 3)\n"
demo3:   .asciiz "f = d - b - c\n"
demo4:   .asciiz "g = a + b | d - 70\n"
demo5:   .asciiz "h = (a | b) + (c | d) - 1\n"
demo6:   .asciiz "e = e + 1\n"
msg_cnt: .asciiz "So lenh               : "
msg_nofwd: .asciiz "NOP (khong forwarding): "
msg_fwd: .asciiz "NOP (co forwarding)   : "
msg_nl:  .asciiz "\n"
.align 2
demos:   .word demo1, demo2, demo3, demo4, demo5, demo6
.text
.globl main
#####################################################################
# main: vong lap chinh (Bang 8)
#   doc 1 dong: "!" dao O1, "#" chay 6 demo, dong trong thoat,
#   con lai la cau gan -> process
#####################################################################
main:
m_loop:
    li   $v0, 4                 # in "> "
    la   $a0, s_prompt
    syscall
    li   $v0, 8                 # doc dong vao src
    la   $a0, src
    li   $a1, 82
    syscall
    la   $t2, src
    lb   $t0, 0($t2)
    beq  $t0, 10, m_exit        # dong trong -> thoat
    beq  $t0, $zero, m_exit	
    lb   $t1, 1($t2)            # ky tu thu 2: '\n' thi la lenh 1 ky tu

    # --- "!" : dao co O1 ---
    bne  $t0, '!', m_not_bang
    bne  $t1, 10, m_not_bang
    lw   $t3, o1_on
    xori $t3, $t3, 1
    sw   $t3, o1_on
    li   $v0, 4                 # in "O1 = x\n"
    la   $a0, s_o1
    syscall
    li $v0, 1
    add $a0, $zero, $t3
    syscall #khi in mot so khong tu xuong dong duoc nen phai tu in ra them \n
    li $v0, 11
    li $a0, 10
    syscall
    j m_loop

m_not_bang: 
    #xet truong hop '#': chay 6 cau demo
    bne $t0, '#', m_stmt
    bne $t1, 10, m_stmt
    li   $s3, 0 # i = 0
m_demo: 
    sll $t0, $s3, 2
    la $t1, demos
    add $t0, $t1, $t0
    lw $a0, 0($t0)
    move $t2, $a0
    li $v0, 4
    la $a0, s_prompt #in '>'
    syscall
    move $a0, $t2 #in cau demo
    syscall
    jal process
    addi $s3, $s3, 1 #i++
    blt  $s3, 6, m_demo #be hon thi tiep tuc in het mang demo
    j    m_loop
m_stmt: 
    #nhanh xu ly cau gan binh thuong nhu e = a + 5 
    la $a0, src 
    jal process 
    j m_loop
m_exit:
    li   $v0, 10 # dong trong -> ket thuc chuong trinh
    syscall
#####################################################################
# process: bien dich 1 cau, in ma may, chay ma, in "x = gia tri"
#   vao : $a0 = dia chi cau nguon
#   ra  : khong; loi thi in "Loi Ek tai cot n" va khong chay ma
#   doi : $v0, $a0, $t0-$t9 (ma sinh ra dung $t0-$t7)
#   khung 12 byte = [$ra, dia chi dau chuoi, chi so bien]
#####################################################################
process: 
    addi $sp, $sp, -12 
    sw $ra, 0($sp)
    sw $a0, 4($sp)
    jal compile #tu day sinh ra ma may
    bne $v0, $zero, pr_error
    sw $v1, 8($sp)
    
    la   $t0, code # in tung lenh tu code toi $s1
pr_print: 
    beq  $t0, $s1, pr_run #con tro ghi cua emit. sau khi compile xong, thi no tro o ngay sau lenh cuoi cung da sinh ra 
    lw   $a0, 0($t0)
    li   $v0, 34 #in ma may 32 bit duoi dang hex
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    addi $t0, $t0, 4 #nhay den lenh tiep theo
    j pr_print
pr_run:
    # cho CPU chay that cac lenh may vua sinh ra
    la   $a0, vars # chay ma: $a0 = vars, ket qua o $v0 
    la   $t9, code
    jalr $t9  #goi thu tuc 
    move $t0, $v0 #nhan ket qua tra ve cua thu tuc 
   
    lw   $a0, 8($sp)# in ten bien
    addi $a0, $a0, 97
    li   $v0, 11
    syscall
    li   $v0, 4 # " = "
    la   $a0, s_bang
    syscall
    li   $v0, 1 # gia tri
    move $a0, $t0
    syscall
    
    li   $v0, 11
    li   $a0, 10
    syscall
    jal  tc1
    
    j    pr_nl
pr_error: 
    move $t0, $v0               # $t0 = ma loi
    li   $v0, 4                 # "Loi E"
    la   $a0, s_loi
    syscall
    li   $v0, 1                 # k
    move $a0, $t0
    syscall
    li   $v0, 4                 # " tai cot "
    la   $a0, s_cot
    syscall
    lw   $t1, 4($sp)            # cot = $s0 - dau chuoi + 1
    sub  $a0, $s0, $t1
    addi $a0, $a0, 1
    li   $v0, 1
    syscall
pr_nl: 
# pr_nl: doan ket thuc chung cua process (in '\n', tra khung, ve main)
    li $v0, 11
    li $a0, 10 
    syscall
    lw   $ra, 0($sp)
    addi $sp, $sp, 12
    jr $ra

#####################################################################
# ============================ TV3: compile =========================
#####################################################################
# CE119 LAB05 - TV3: compile THAT (Bang 7)
#
# compile: stmt -> var '=' expr
#   vao : $a0 = dia chi cau nguon (ket thuc bang 0 hoac '\n')
#   ra  : $v0 = 0, $v1 = chi so bien duoc gan
#         loi: $v0 = 1/2/3, $s0 tro dung ky tu can bao cot. Khong in gi
#   doi : $v0, $v1, $a0, $t0, $s0, $s1, $s2 (+ thanh ghi cua expr, gen_end)
#   khung 8 byte = [$ra, k]
#####################################################################
compile: 
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    move $s0, $a0 #con tro doc chuoi nguon
    la   $s1, code 
    move $s2, $zero
    
    jal  peek # ten bien: 'a'..'h'
    blt  $v0, 'a', cp_e1 #dong nay va duoi bao loi E1
    bgt  $v0, 'h', cp_e1
    addi $t0, $v0, -97 # k = ky tu - 97
    sw   $t0, 4($sp)
    addi $s0, $s0, 1 #doc qua ten bien
    
    jal  peek                   # dau '='
    bne  $v0, '=', cp_e1
    addi $s0, $s0, 1
    
    jal  expr # loi trong bieu thuc -> tra ve luon
    bne  $v0, $zero, cp_ret #kiem tra xem co loi gi khong
    
    jal  peek                   # phai het dong, khong thi E1 (ky tu thua)
    beq  $v0, 10, cp_end 
    beq  $v0, $zero, cp_end #check = 0 neu chuoi >= 81 ki tu
    
cp_e1:
#bao loi
    li   $v0, 1                 # $s0 dang tro ky tu sai
    j    cp_ret
cp_end:
#cau dung sinh phan tu ket thuc
    lw   $a0, 4($sp)            # sinh 3 lenh ket thuc
    jal  gen_end
    lw   $v1, 4($sp)
    move $v0, $zero
cp_ret:
#ket thuc chung
    lw $ra, 0($sp) 
    addi $sp, $sp, 8
    jr $ra

# ================= TV2: bo phan tich (peek, expr, sum, factor) =====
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


# ================= TV1: bo sinh ma (enc_r, enc_i, emit, gen_*) =====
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
