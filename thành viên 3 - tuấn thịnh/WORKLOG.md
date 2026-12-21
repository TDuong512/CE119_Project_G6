Các phần AI đã trợ giúp

1. Đọc repo nhóm (đề, file thông tin chung, code của các thành viên) và tóm tắt phần việc còn lại của TV3: ghép file, kiểm thử, báo cáo Bảng 11 và Câu 3

2. Giải thích các điểm còn thắc mắc trong mã nguồn của bản thân (main, process, compile): cách jalr chạy mã máy vừa sinh, khung ngăn xếp, cách tính cột lỗi và cách trả mã lỗi qua $v0

3. Rà soát code bản thân tự sửa và chỉ ra lỗi để tự sửa lại: thiếu nhãn m_exit, compile lấy lại $ra sai ô ngăn xếp (8($sp) thay vì 0($sp)), cùng một số lỗi nhỏ khi gõ lệnh và viết chú thích

4. Ghép file CE119_Lab05_G6.asm (nay là CE119_Lab05_Nhom7.asm) từ code của TV1, TV2, TV3 (chép nguyên, không viết code mới cho TV1, TV2), ghép thêm O1 khi TV1 đẩy lên, và kiểm thử bằng trình mô phỏng MIPS (Bảng 12, lệnh #, O1, các câu lỗi). Bản thân chạy lại trên MARS rồi tự commit và push

5. Giải thích mã nguồn của các thành viên còn lại (bộ phân tích TV2, bộ sinh mã và O1 của TV1, cách đếm nop TC1 của TV4), viết bản C++ tương đương để đọc hiểu, và ra bài tập sửa mã theo thẻ để ôn vấn đáp
