# ==============================================================================
# CE119 - LAB 05 - TV4 - Chương trình đo số lệnh biên dịch (Bước 3.1 - Bảng 14)
# Nhóm: G6 | Tham số m = 1 | OP(1) = | (or) | TR(d) = 15 - d
# Quy ước nhóm:
#   - Ba thanh ghi toàn cục dành riêng:
#       $s0 = con trỏ đọc chuỗi nguồn (src)
#       $s1 = con trỏ ghi vùng mã máy (code)
#       $s2 = biến đếm số thanh ghi tạm đang dùng (d)
#   - Biến cờ tối ưu O1: o1_on (0 = tắt, 1 = bật; đổi tên nếu TV1/TV3 đặt khác)
#   - Nguyên tắc đo: chỉ gọi jal compile đúng 1 lần rồi thoát bằng syscall 10,
#     KHÔNG in ra màn hình và KHÔNG gọi jalr chạy mã sinh ra để tránh làm nhiễu
#     số liệu của công cụ Instruction Counter trên MARS.
# ==============================================================================

.data
# Bảng 8 biến a..h theo tham số nhóm G6 (m = 1):
#   a = 10 + 1 = 11, b = 25, c = 3, d = 100 - 1 = 99; e, f, g, h = 0
vars:   .word 11, 25, 3, 99, 0, 0, 0, 0

# Vùng bộ nhớ chứa mã máy sinh ra (tối đa 128 lệnh = 512 byte)
code:   .space 512

# Cờ bật/tắt tối ưu hóa O1 (0 = tắt O1, 1 = bật O1)
# Lưu ý: giữ đúng tên biến cờ mà TV1 (trong gen_op) đang đọc.
o1_on:  .word 0

# Hai biểu thức chuẩn dùng để đo Bảng 14 (với OP(1) = | của nhóm G6)
# Kết thúc bằng ký tự xuống dòng '\n' và byte 0 (.asciiz) đúng đặc tả compile
str_x1: .asciiz "e = a + (b - 3)\n"
str_x2: .asciiz "h = (a | b) + (c | d) - 1\n"

.text
.globl main

# ==============================================================================
# main: điểm khởi đầu chương trình đo, nạp cấu hình O1 và chuỗi biểu thức cần đo,
#       gọi compile đúng 1 lần rồi kết thúc ngay để lấy số lệnh từ Instruction Counter
#   vào : không
#   ra  : $v0 = mã lỗi trả về từ compile (trước khi gán 10 để thoát)
#   đổi : $t0, $a0, $v0, $v1, $s0-$s2 (và các thanh ghi tạm bên trong compile)
# ==============================================================================
main:
    # --- Bước 1: Chọn chế độ tối ưu O1 ---
    # Đổi giá trị 0 (O1 tắt) hoặc 1 (O1 bật) cho từng lượt đo Bảng 14
    li   $t0, 0             # 0 = O1 tắt | 1 = O1 bật
    sw   $t0, o1_on         # ghi trạng thái O1 vào biến cờ trong .data

    # --- Bước 2: Chọn biểu thức cần đo ---
    # Bỏ dấu '#' ở 1 trong 2 dòng dưới đây để chọn đo X1 hoặc X2
    la   $a0, str_x1        # Lượt đo X1: e = a + (b - 3)
    # la   $a0, str_x2      # Lượt đo X2: h = (a | b) + (c | d) - 1

    # --- Bước 3: Gọi thủ tục biên dịch đúng 1 lần ---
    jal  compile            # biên dịch chuỗi tại $a0, ghi mã máy vào vùng code

    # --- Bước 4: Kết thúc chương trình ngay lập tức ---
    li   $v0, 10            # mã syscall 10 = thoát chương trình
    syscall

# ==============================================================================
# KHU VỰC GHÉP MÃ BIÊN DỊCH CỦA NHÓM (TV1 + TV2 + TV3)
# Hướng dẫn ghép trước khi đo thật trên MARS:
#   1. Xóa toàn bộ thủ tục compile giả (stub) ở bên dưới.
#   2. Copy từ file CE119_Lab05_G6.asm toàn bộ các thủ tục biên dịch dán vào đây:
#        - TV3: compile
#        - TV2: peek, expr, sum, factor
#        - TV1: gen_const, gen_var, gen_op, gen_end, enc_r, enc_i, emit
#      (KHÔNG copy hàm main giao diện, KHÔNG copy phần in mã máy / jalr / tc1).
#   3. Nếu trong code TV1/TV2/TV3 có khai báo thêm biến .data phụ (như biến tạm
#      hoặc tên cờ O1 khác với 'o1_on'), bổ sung lên vùng .data phía trên cho khớp.
#   4. Trên MARS: Tools -> Instruction Counter -> Connect to MIPS -> Assemble (F3)
#      -> Run (F5). Ghi lại số "Instructions so far".
#      Trước mỗi lượt đo mới, nhớ bấm Reset trên cửa sổ Instruction Counter!
# ==============================================================================

# ==============================================================================
# compile (BẢN GIẢ - STUB): chỉ dùng để file assemble được ngay trước khi ghép
#   vào : $a0 = địa chỉ chuỗi nguồn
#   ra  : $v0 = 0 (giả lập thành công), $v1 = 4 (chỉ số biến e)
#   đổi : $v0, $v1, $s0, $s1, $s2
# ==============================================================================
compile:
    # Khởi tạo đúng 3 thanh ghi toàn cục theo hợp đồng nhóm G6
    move $s0, $a0           # $s0 trỏ đầu chuỗi nguồn
    la   $s1, code          # $s1 trỏ đầu vùng ghi mã máy
    li   $s2, 0             # $s2 = d = 0 (chưa dùng thanh ghi tạm nào)

    # [XÓA STUB NÀY VÀ THAY BẰNG HÀM compile THẬT CỦA NHÓM KHI ĐO BẢNG 14]
    li   $v0, 0             # giả lập không có lỗi
    li   $v1, 4             # giả lập biến đích 'e'
    jr   $ra                # quay về main để kết thúc bằng syscall 10
