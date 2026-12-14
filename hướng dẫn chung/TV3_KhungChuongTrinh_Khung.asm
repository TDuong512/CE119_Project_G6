#####################################################################
# CE119 LAB05 - TV3: KHUNG CHUONG TRINH (main, process, compile, bao loi)
# Ban KHUNG: lam theo cac cho TODO. Chay doc lap nho "compile gia".
#
# Nhom m = 1: OP = '|', TR(d) = 15 - d
# THANH GHI DANH RIENG: $s0 = vi tri doc, $s1 = vi tri ghi code, $s2 = d
#
# Thu: go "e = a + (b - 3)" -> 8 dong ma may roi "e = 33"
#      go "d = 4 $ 2"       -> "Loi E1 tai cot 7"
#      go "!"               -> "O1 = 1" ; go "#" -> 6 cau demo ; dong trong -> thoat
#####################################################################

.eqv OP_CHAR  124

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0
code:    .space 512
src:     .space 84
o1_on:   .word 0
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
demos:   .word demo1, demo2, demo3, demo4, demo5, demo6
# ma may cua X1 de compile gia chep vao vung code (lay tu Bang 6, m = 1)
x1_code: .word 0x8c8f0000, 0x8c8e0004, 0x200d0003, 0x01cd7022, 0x01ee7820, 0xac8f0010, 0x01e01020, 0x03e00008

.text
.globl main
#####################################################################
# main: vong lap chinh (Bang 8)
#####################################################################
main:
m_loop:
    li   $v0, 4                 # in "> "
    la   $a0, s_prompt
    syscall
    li   $v0, 8                 # doc 1 dong vao src (toi da 80 ky tu)
    la   $a0, src
    li   $a1, 82
    syscall
    lb   $t0, src
    beq  $t0, 10, m_exit        # dong trong -> thoat
    beq  $t0, $zero, m_exit
    # TODO 1: neu dong la "!" (src[0] = '!' va src[1] = '\n'):
    #         dao o1_on (xori 1), in "O1 = " va gia tri, xuong dong, quay lai m_loop
    # TODO 2: neu dong la "#": voi i = 0..5: lay dia chi demos[i],
    #         in "> " + cau do, roi goi process voi $a0 = dia chi cau
    la   $a0, src               # cau gan binh thuong
    jal  process
    j    m_loop
m_exit:
    li   $v0, 10
    syscall

#####################################################################
# process: bien dich 1 cau, in ma may, chay ma, in "x = gia tri"
#   vao : $a0 = dia chi cau nguon
#   khung goi y: 12 byte = [$ra, dia chi dau chuoi, chi so bien]
#####################################################################
process:
    addi $sp, $sp, -12
    sw   $ra, 0($sp)
    sw   $a0, 4($sp)
    jal  compile
    bne  $v0, $zero, pr_err
    sw   $v1, 8($sp)
    # TODO 3: in tung word tu nhan code toi $s1 (syscall 34), moi lenh 1 dong
    # TODO 4: la $a0, vars ; la $t9, code ; jalr $t9   (ket qua o $v0)
    # TODO 5: in ten bien (chi so + 97, syscall 11), " = ", gia tri (syscall 1)
    j    pr_nl
pr_err:
    # TODO 6: in "Loi E" + ma loi + " tai cot " + ($s0 - dau chuoi + 1)
    #         (dau chuoi da cat o 4($sp))
pr_nl:
    li   $v0, 11
    li   $a0, 10
    syscall
    lw   $ra, 0($sp)
    addi $sp, $sp, 12
    jr   $ra

#####################################################################
# compile GIA: de TV3 thu truoc khi co TV1, TV2.
#   Gap ky tu '$' -> loi E1, $s0 tro vao '$'. Con lai: chep ma X1 vao code, $v1 = 4 (e).
#   Khi ghep file: XOA thu tuc nay va doi ten compile_that thanh compile.
#####################################################################
compile:
    move $s0, $a0
c_scan:
    lb   $t0, 0($s0)
    beq  $t0, '$', cg_err
    beq  $t0, 10, cg_ok
    beq  $t0, $zero, cg_ok
    addi $s0, $s0, 1
    j    c_scan
cg_err:
    li   $v0, 1
    jr   $ra
cg_ok:
    la   $s1, code
    la   $t1, x1_code
    li   $t2, 8
cg_copy:
    lw   $t0, 0($t1)
    sw   $t0, 0($s1)
    addi $t1, $t1, 4
    addi $s1, $s1, 4
    addi $t2, $t2, -1
    bne  $t2, $zero, cg_copy
    li   $v1, 4
    move $v0, $zero
    jr   $ra

#####################################################################
# compile_that (Bang 7) - ban that, doi ten thanh compile khi ghep
#   vao : $a0 = dia chi chuoi nguon (ket thuc bang 0 hoac '\n')
#   ra  : $v0 = 0, $v1 = chi so bien duoc gan; hoac $v0 = 1/2/3 (E1/E2/E3)
#         KHONG in gi. Khi loi, $s0 tro dung ky tu can bao cot.
#####################################################################
compile_that:
    # TODO 7: cat $ra va cho chua chi so bien (khung 8 byte)
    #         $s0 = $a0 ; $s1 = dia chi code ; $s2 = 0
    #         jal peek: phai la 'a'..'h' (khong thi E1), k = ky tu - 97, doc qua
    #         jal peek: phai la '=' (khong thi E1), doc qua
    #         jal expr: $v0 != 0 thi tra ve luon
    #         jal peek: phai la '\n' hoac 0 (khong thi E1 - ky tu thua)
    #         $a0 = k ; jal gen_end ; $v1 = k ; $v0 = 0
    li   $v0, 1
    jr   $ra
