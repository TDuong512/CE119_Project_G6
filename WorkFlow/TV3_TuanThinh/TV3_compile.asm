#####################################################################
# CE119 LAB05 - TV3: compile THAT (Bang 7)
# Khi ghep file: xoa compile gia trong TV3_KhungChuongTrinh.asm, dan
# thu tuc nay vao. Can peek, expr (TV2) va gen_end (TV1).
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
    