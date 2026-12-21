# ==============================================================================
# CE119 - LAB 05 - TV4 - Chuong trinh do so lenh bien dich (Buoc 3.1 - Bang 14)
# Nhom: G6 | Tham so m = 1 | OP(1) = | (or) | TR(d) = 15 - d
# Quy uoc nhom:
#   - Ba thanh ghi toan cuc danh rieng:
#       $s0 = con tro doc chuoi nguon (src)
#       $s1 = con tro ghi vung ma may (code)
#       $s2 = bien dem so thanh ghi tam dang dung (d)
#   - Bien co toi uu O1: o1_on (0 = tat, 1 = bat; doi ten neu TV1/TV3 dat khac)
#   - Nguyen tac do: chi goi jal compile dung 1 lan roi thoat bang syscall 10,
#     KHONG in ra man hinh va KHONG goi jalr chay ma sinh ra de tranh lam nhieu
#     so lieu cua cong cu Instruction Counter tren MARS.
# ==============================================================================

.data
# Bang 8 bien a..h theo tham so nhom G6 (m = 1):
#   a = 10 + 1 = 11, b = 25, c = 3, d = 100 - 1 = 99; e, f, g, h = 0
vars:   .word 11, 25, 3, 99, 0, 0, 0, 0

# Vung bo nho chua ma may sinh ra (toi da 128 lenh = 512 byte)
code:   .space 512

# Co bat/tat toi uu hoa O1 (0 = tat O1, 1 = bat O1)
# Luu y: giu dung ten bien co ma TV1 (trong gen_op) dang doc.
o1_on:  .word 0

# Hai bieu thuc chuan dung de do Bang 14 (voi OP(1) = | cua nhom G6)
# Ket thuc bang ky tu xuong dong '\n' va byte 0 (.asciiz) dung dac ta compile
str_x1: .asciiz "e = a + (b - 3)\n"
str_x2: .asciiz "h = (a | b) + (c | d) - 1\n"

.text
.globl main

# ==============================================================================
# main: diem khoi dau chuong trinh do, nap cau hinh O1 va chuoi bieu thuc can do,
#       goi compile dung 1 lan roi ket thuc ngay de lay so lenh tu Instruction Counter
#   vao : khong
#   ra  : $v0 = ma loi tra ve tu compile (truoc khi gan 10 de thoat)
#   doi : $t0, $a0, $v0, $v1, $s0-$s2 (va cac thanh ghi tam ben trong compile)
# ==============================================================================
main:
    # --- Buoc 1: Chon che do toi uu O1 ---
    # Doi gia tri 0 (O1 tat) hoac 1 (O1 bat) cho tung luot do Bang 14
    li   $t0, 0             # 0 = O1 tat | 1 = O1 bat
    sw   $t0, o1_on         # ghi trang thai O1 vao bien co trong .data

    # --- Buoc 2: Chon bieu thuc can do ---
    # Bo dau '#' o 1 trong 2 dong duoi day de chon do X1 hoac X2
    la   $a0, str_x1        # Luot do X1: e = a + (b - 3)
    # la   $a0, str_x2      # Luot do X2: h = (a | b) + (c | d) - 1

    # --- Buoc 3: Goi thu tuc bien dich dung 1 lan ---
    jal  compile            # bien dich chuoi tai $a0, ghi ma may vao vung code

    # --- Buoc 4: Ket thuc chuong trinh ngay lap tuc ---
    li   $v0, 10            # ma syscall 10 = thoat chuong trinh
    syscall

# ==============================================================================
# KHU VUC GHEP MA BIEN DICH CUA NHOM (TV1 + TV2 + TV3)
# Huong dan ghep truoc khi do that tren MARS:
#   1. Xoa toan bo thu tuc compile gia (stub) o ben duoi.
#   2. Copy tu file CE119_Lab05_G6.asm toan bo cac thu tuc bien dich dan vao day:
#        - TV3: compile
#        - TV2: peek, expr, sum, factor
#        - TV1: gen_const, gen_var, gen_op, gen_end, enc_r, enc_i, emit
#      (KHONG copy ham main giao dien, KHONG copy phan in ma may / jalr / tc1).
#   3. Neu trong code TV1/TV2/TV3 co khai bao them bien .data phu (nhu bien tam
#      hoac ten co O1 khac voi 'o1_on'), bo sung len vung .data phia tren cho khop.
#   4. Tren MARS: Tools -> Instruction Counter -> Connect to MIPS -> Assemble (F3)
#      -> Run (F5). Ghi lai so "Instructions so far".
#      Truoc moi luot do moi, nho bam Reset tren cua so Instruction Counter!
# ==============================================================================

# ==============================================================================
# compile (BAN GIA - STUB): chi dung de file assemble duoc ngay truoc khi ghep
#   vao : $a0 = dia chi chuoi nguon
#   ra  : $v0 = 0 (gia lap thanh cong), $v1 = 4 (chi so bien e)
#   doi : $v0, $v1, $s0, $s1, $s2
# ==============================================================================
compile:
    # Khoi tao dung 3 thanh ghi toan cuc theo hop dong nhom G6
    move $s0, $a0           # $s0 tro dau chuoi nguon
    la   $s1, code          # $s1 tro dau vung ghi ma may
    li   $s2, 0             # $s2 = d = 0 (chua dung thanh ghi tam nao)

    # [XOA STUB NAY VA THAY BANG HAM compile THAT CUA NHOM KHI DO BANG 14]
    li   $v0, 0             # gia lap khong co loi
    li   $v1, 4             # gia lap bien dich 'e'
    jr   $ra                # quay ve main de ket thuc bang syscall 10