; was unable to fit score display into the 510 bytes
handle_score_display:

    score_logic:
        ; divide score by 10
        ; quotient is tens value
        ; remainder is ones value

        xor ax, ax
        mov al, [score]
        mov bl, 10
        div bl
        add ah, '0'
        add al, '0'

        push ax

        mov bl, start_row
        add bl, height
        inc bl

        mov ah, set_cursor_pos
        mov dh, bl
        mov dl, start_col
        int video_int

        mov ah, write_at_cursor
        xor bx, bx
        mov cx, 1
        int video_int


        pop ax
        mov al, ah
        mov bl, start_row
        add bl, height
        inc bl
        inc dl
        mov ah, set_cursor_pos
        mov dh, bl

        int video_int

        mov ah, write_at_cursor
        xor bx, bx
        mov cx, 1
        int video_int

        ret





