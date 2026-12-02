
org 0x7c00

video_int = 0x10
set_cursor_pos = 0x02
write_at_cursor = 0x0a
read_at_pos = 0x08

system_int = 0x15
wait_call = 0x86

timer_int = 0x1a
read_timer = 0x00

keyboard_int = 0x16
keyboard_check = 0x01
keyboard_read = 0x00

left_arrow = 0x4b
right_arrow = 0x4d
up_arrow = 0x48
down_arrow = 0x50

start_row = 10
start_col = 3
width = 18
height = 9

snake_start_x = 14
snake_start_y = 10

; 0x8000 -> 0x80c8 ; 100 elements
snake_buff = 0x8000
snake_buff_end = 0x80c8
; each pos is a 2 byte number
; the first byte ie 0x8000 is the col
; the second byte is the row 0x8001
; therefore if the col is 0x800a, the row is 0x800a + 1 => 0x800b
; when loaded into 16 bit register col goes into al and row goes into ah
; this is because of little endianness -> means the byte at the lowest memory address is loaded into the least significant byte of the register.

snake_char = '@'
apple_char = '$'

xor bl, bl

draw_horizontal:

    ; set current width
    mov dl, start_col
    add dl, bl

    ; set const registers
    xor bh, bh  ; page to write on
    mov cx, 1  ; count of chars to write
    mov al, '#'  ; char to write

    ; top border
    mov dh, start_row
    call set_cursor_position

    call write_at_cursor_position

    ; bottom border
    add dh, byte height
    call set_cursor_position

    call write_at_cursor_position

    inc bl
    mov al, width
    cmp bl, al
    jl draw_horizontal 

xor bl, bl

draw_vertical:

    ; set current heigh;
    mov dh, start_row
    add dh, bl

    ; set const registers
    xor bh, bh
    mov cx, 1
    mov al, '#'

    ; left border
    mov dl, start_col
    call set_cursor_position

    call write_at_cursor_position

    ; right border
    
    add dl, byte width
    call set_cursor_position

    call write_at_cursor_position

    inc bl
    mov al, height
    cmp bl, al
    jle draw_vertical



call respawn

main:
    mov ah, wait_call
    mov cx, 3
    xor dx, dx
    int system_int

    call handle_keyboard

    snake_flow:
        ; write snake

        mov si, [snake_head]  ; move ptr to snake head into si
        mov ax, [si]  ; dereference ptr and mov into ax
        add si, 2  ; increment the address si points to by 2 (2 bytes, 1 byte for col, 1 for row)

        ; if reached end of pos circular buff wrap around
        cmp si, snake_buff_end
        jb check_tail
        mov si, snake_buff  ; snake head is greater than snake buff end, snake head wraps around
        
        ; if new head is the same as tail, snake is max length and player should win
        check_tail:
            cmp si, [snake_tail]
            jne update_pos

            ; player wins so call respawn
            call respawn
            jmp main

        update_pos:

            ; ax holds prev frame head pos
            ; keystroke val determins whether row or col should be inc or dec
            ; al holds col, ah holds row

            compare_left_arrow:
                cmp byte [keystroke], left_arrow
                jne compare_right_arrow
                dec al
                jmp snake_mov

            compare_right_arrow:
                cmp byte [keystroke], right_arrow
                jne compare_up_arrow
                inc al
                jmp snake_mov

            compare_up_arrow:
                cmp byte [keystroke], up_arrow
                jne compare_down_arrow
                dec ah
                jmp snake_mov    

            compare_down_arrow:
                cmp byte [keystroke], down_arrow
                jne failure
                inc ah
            
        snake_mov:

            mov [snake_head], si  ; mov updated head ptr to snake_head
            mov [si], ax  ; mov new head pos into address pointed to by updated snake_head
            call bounds_check
            cmp ax, 1
            je died

            mov dx, [si]
            call check_pos_for_snake
            cmp ax, 1
            je died
     
            ; mov dh, byte [si]  ; save an instruction by mov 16 bits from [si] into 16 bit dx
            ; mov dl, byte [si + 1]
            mov dx, [si]
            call set_cursor_position

            mov al, snake_char
            call write_at_cursor_position


    mov ax, [apple_pos_col]
    cmp byte [si + 1], ah
    jne rem_tail  ; remove tail if apple wasnt eaten
    cmp byte [si], al
    jne rem_tail  ; remove tail if apple wasnt eaten

    ; apple same pos as snake
    call handle_food
    jmp main

    rem_tail:
        call remove_tail
    
    jmp main

died:
    call respawn
    jmp main

failure:
    jmp $


handle_keyboard:

    mov ah, keyboard_check
    int keyboard_int
    jz end_of_keyboard_check 

    mov ah, keyboard_read
    int keyboard_int


    check_left_pressed:
        cmp ah, left_arrow
        jne check_right_pressed
        jmp assign_keystroke
        
    check_right_pressed:
        cmp ah, right_arrow
        jne check_up_pressed
        jmp assign_keystroke

    check_up_pressed:
        cmp ah, up_arrow
        jne check_down_pressed
        jmp assign_keystroke

    check_down_pressed:
        cmp ah, down_arrow
        jne end_of_keyboard_check
        jmp assign_keystroke


    assign_keystroke:
        mov [keystroke], ah

    end_of_keyboard_check:
        ret



bounds_check:
    mov ah, start_row

    ; mov si, [snake_head]  ; snake head pos already pointed to by si

    cmp [si + 1], ah
    jle out_bounds

    add ah, height
    cmp [si + 1], ah
    jge out_bounds

    mov ah, start_col

    cmp [si], ah
    jle out_bounds

    add ah, width
    cmp [si], ah
    jge out_bounds

    jmp end_bounds_check

    out_bounds:
        mov ax, 1 

    end_bounds_check:
        ret

respawn:

    call clear_screen

    mov word [snake_head], snake_buff
    mov si, [snake_head]
    mov byte [si + 1], snake_start_x 
    mov byte [si], snake_start_y 

    mov word [snake_tail], snake_buff

    call handle_food

    ret

handle_food:

    mov ah, read_timer
    int timer_int

    imul ax, dx, 25173
    add ax, 13849  ; const numbers chat gpt recommended for randomisation distribution

    xor dx, dx
    mov bl, width -1
    div bx
    add dl, start_col + 1
    mov byte [apple_pos_col], dl

    xor dx, dx
    mov bl, height - 1
    div bx
    add dl, start_row + 1
    mov byte [apple_pos_row], dl

    mov dx, [apple_pos_col]
    call check_pos_for_snake
    cmp ax, 1
    je handle_food

    ; write apple_char

    mov dx, [apple_pos_col]
    call set_cursor_position

    mov al, apple_char
    call write_at_cursor_position


    ret 

; pos passed in through dx register
; dh for row, dl for col
; 1 returned if true, 0 for false
check_pos_for_snake:
    
    ; col will be in dl and row will be in dh
    call set_cursor_position

    mov ah, read_at_pos
    int video_int

    cmp al, snake_char
    jne check_pos_for_snake_end
    mov ax, 1

    check_pos_for_snake_end:
        ret


remove_tail:
    mov si, [snake_tail] 
    ; write out prev snake
    ;mov dh, [si]
    ;mov dl, [si + 1]
    mov dx, [si]

    call set_cursor_position

    mov al, ' '
    call write_at_cursor_position

    ; increment tail
    add si, 2

    ; check tail wrap around
    cmp si, snake_buff_end
    jb move_tail_ptr

    mov si, snake_buff

    move_tail_ptr:
        mov [snake_tail], si
    ret

clear_screen:
    ; start at tail
    ; loop through until we get to snake_head
    ; clear each pos
    ; check for circular overflow

    mov si, [snake_tail]

    clear_screen_loop:
        cmp si, [snake_head]
        je exit

        call remove_tail
        jmp clear_screen_loop

    exit:

        ; mov dh, [apple_pos_row]
        ; mov dl, [apple_pos_col]

        mov dx, [apple_pos_col]
        call set_cursor_position

        mov al, ' '
        call write_at_cursor_position
        ret

; mov row into dh and col into dl before calling
set_cursor_position:
    mov ah, set_cursor_pos
    int video_int
    ret

; mov'char' into al prior
write_at_cursor_position:
    mov ah, write_at_cursor
    mov cx, 1
    int video_int
    ret

keystroke:
    db right_arrow
apple_pos_col:
    db 0
apple_pos_row:
    db 0
snake_head:
    dw 0
snake_tail:
    dw 0


times 510 - ($ - $$) db 0
dw 0xAA55