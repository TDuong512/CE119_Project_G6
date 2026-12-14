#####################################################################
# CE119 LAB05 - TV4: TINH NANG TU CHON TC1 (DEM NOP TU DONG)
# Ban KHUNG: lam theo TODO. Ban dau dung MA CUNG cua X1 (moc 1) de thu.
# Khi co trinh bien dich: chep cac thu tuc (compile, peek, expr, sum,
# factor, enc_*, emit, gen_*) vao file nay, goi compile roi goi tc1.
#
# Ket qua dung voi X1 (Bang 15):
#   O1 tat : 8 lenh, khong fw: 6 nop / 18 chu ky ; co fw: 0 nop / 12 chu ky
#   O1 bat : 7 lenh, khong fw: 6 nop / 17 chu ky ; co fw: 1 nop / 12 chu ky
#####################################################################

.data
# Ma X1 khi O1 TAT (8 lenh). Doi sang ban O1 bat de thu: bo 0x200d0003, 0x01cd7022
# va thay bang 0x21cefffd (addi $t6, $t6, -3).
code:    .word 0x8c8f0000, 0x8c8e0004, 0x200d0003, 0x01cd7022, 0x01ee7820, 0xac8f0010, 0x01e01020, 0x03e00008
code_end:
s_tc_n:  .asciiz "So lenh: "
s_tc_nf: .asciiz "\nKhong forwarding: nop = "
s_tc_f:  .asciiz "\nCo forwarding:    nop = "
s_tc_ck: .asciiz ", chu ky = "

.text
.globl main
main:
    la   $s1, code_end          # $s1 = vi tri ghi cuoi (nhu sau khi compile)
    jal  tc1
    li   $v0, 10
    syscall

#####################################################################
# tc1: in so lenh, so nop, so chu ky (= 5 + so lenh + nop - 1)
#   vao : ma nam tu nhan code toi $s1
#####################################################################
tc1:
    # TODO 1: goi count_nop voi $a0 = 0 (khong forwarding), cat ket qua
    #         goi count_nop voi $a0 = 1 (co forwarding)
    #         so lenh = ($s1 - code) / 4
    #         in theo mau:  So lenh: 8
    #                       Khong forwarding: nop = 6, chu ky = 18
    #                       Co forwarding:    nop = 0, chu ky = 12
    jr   $ra

#####################################################################
# count_nop: dem nop theo quy tac cua de (chi xung dot du lieu)
#   vao : $a0 = 0 khong forwarding, 1 co forwarding
#   ra  : $v0 = tong so nop
#####################################################################
count_nop:
    # TODO 2: voi moi word tu code toi $s1, tach op (31..26), rs (25..21),
    #         rt (20..16), rd (15..11), funct (5..0)
    #   lenh R (op 0): dich = rd, nguon = rs, rt ; rieng jr (funct 8): khong dich, nguon = rs
    #   lw (35), addi (8): dich = rt, nguon = rs
    #   sw (43): khong dich, nguon = rs, rt
    # TODO 3: nho 2 "o" dung truoc (ke ca nop da chen): dich cua o ngay truoc,
    #         o do co phai lw; dich cua o cach 2
    #   khong fw: o ngay truoc ghi vao nguon -> 2 nop ; chi o cach 2 -> 1 nop
    #   co fw   : chi khi o ngay truoc la lw ghi vao nguon -> 1 nop
    # TODO 4: cong so nop; neu da chen nop thi o cach 2 thanh "nop" (khong dich)
    move $v0, $zero
    jr   $ra
