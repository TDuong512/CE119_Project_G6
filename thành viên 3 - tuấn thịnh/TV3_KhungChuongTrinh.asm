#####################################################################
# CE119 LAB05 - TV3: KHUNG CHUONG TRINH (main, process, bao loi, !, #)
# Chay doc lap nho "compile gia" (cuoi file). Ban that: TV3_compile.asm
#
# Nhom m = 1: OP = '|', TR(d) = 15 - d
# Thanh ghi danh rieng: $s0 = vi tri doc, $s1 = vi tri ghi code, $s2 = d
# main dung them $s3 (dem cau demo), khong thu tuc nao khac dung $s3
#
# Thu: "e = a + (b - 3)" -> 8 dong ma may roi "e = 33"
#      "d = 4 $ 2"       -> "Loi E1 tai cot 7"
#      "!" -> "O1 = 1" ; "#" -> 6 cau demo ; dong trong -> thoat
# MARS: bat Self-modifying code, tat Delayed branching
#####################################################################

.eqv OP_CHAR  124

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
demos:   .word demo1, demo2, demo3, demo4, demo5, demo6
# ma X1 (Bang 6, m = 1) cho compile gia
x1_code: .word 0x8c8f0000, 0x8c8e0004, 0x200d0003, 0x01cd7022, 0x01ee7820, 0xac8f0010, 0x01e01020, 0x03e00008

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
    li   $v0, 1
    move $a0, $t3
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    j    m_loop

m_not_bang:
    # --- "#" : chay 6 cau demo ---
    bne  $t0, '#', m_stmt
    bne  $t1, 10, m_stmt
    li   $s3, 0                 # i = 0
m_demo:
    sll  $t0, $s3, 2            # $a0 = demos[i]
    lw   $a0, demos($t0)
    move $t4, $a0
    li   $v0, 4                 # in "> " + cau
    la   $a0, s_prompt
    syscall
    move $a0, $t4
    syscall
    jal  process                # $a0 = dia chi cau
    addi $s3, $s3, 1
    blt  $s3, 6, m_demo
    j    m_loop

m_stmt:
    la   $a0, src               # cau gan binh thuong
    jal  process
    j    m_loop
m_exit:
    li   $v0, 10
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
    sw   $ra, 0($sp)
    sw   $a0, 4($sp)
    jal  compile
    bne  $v0, $zero, pr_err
    sw   $v1, 8($sp)

    la   $t0, code              # in tung lenh tu code toi $s1
pr_print:
    beq  $t0, $s1, pr_run
    lw   $a0, 0($t0)
    li   $v0, 34                # in hex
    syscall
    li   $v0, 11
    li   $a0, 10
    syscall
    addi $t0, $t0, 4
    j    pr_print

pr_run:
    la   $a0, vars              # chay ma: $a0 = vars, ket qua o $v0
    la   $t9, code
    jalr $t9
    move $t0, $v0

    lw   $a0, 8($sp)            # in ten bien
    addi $a0, $a0, 97
    li   $v0, 11
    syscall
    li   $v0, 4                 # " = "
    la   $a0, s_bang
    syscall
    li   $v0, 1                 # gia tri
    move $a0, $t0
    syscall
    j    pr_nl

pr_err:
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
    li   $v0, 11
    li   $a0, 10
    syscall
    lw   $ra, 0($sp)
    addi $sp, $sp, 12
    jr   $ra

#####################################################################
# compile GIA (chi de thu, XOA khi ghep file):
#   gap '$' -> E1, $s0 tro vao '$'; con lai chep ma X1, $v1 = 4 (e)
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
