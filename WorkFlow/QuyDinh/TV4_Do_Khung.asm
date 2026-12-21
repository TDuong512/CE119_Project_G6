#####################################################################
# CE119 LAB05 - TV4: CHUONG TRINH DO (doi ten thanh CE119_Lab05_<Nhom>_Do.asm)
# Chi goi compile MOT lan voi cau cho san roi thoat (Buoc 3.1, Bang 14).
#
# Cach do: Tools -> Instruction Counter -> Connect to MIPS -> Assemble -> Run.
# Do 4 lan: X1 va X2, moi cau voi o1_on = 0 va o1_on = 1.
#####################################################################

.eqv OP_CHAR  124
.eqv OP_FUNCT 0x25

.data
vars:    .word 11, 25, 3, 99, 0, 0, 0, 0
code:    .space 512
o1_on:   .word 0                            # TODO: doi 0 / 1 giua cac lan do
cau_do:  .asciiz "e = a + (b - 3)"          # X1 ; doi thanh "h = (a | b) + (c | d) - 1" de do X2

.text
.globl main
main:
    la   $a0, cau_do
    jal  compile
    li   $v0, 10
    syscall

# TODO: dan vao day toan bo thu tuc cua file chinh, TRU main va process:
#       compile, peek, expr, sum, factor, enc_r, enc_i, emit, gen_const,
#       gen_var, gen_op, gen_end. Lay dung phien ban da nop.
compile:
    li   $v0, 0
    jr   $ra
