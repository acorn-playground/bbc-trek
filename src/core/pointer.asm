\ ---------------------------------------------------------------------------
\ Mouse pointer: a white arrow with a black outline, drawn through a mask.
\ The bytes underneath are saved when it is shown and put back when it is
\ hidden. Hide it before drawing anything underneath, then show it again.
\ ---------------------------------------------------------------------------
POINTER_H = 14
POINTER_BYTES = 3                       \ 9 pixels wide, shifted up to 3 more

.pointer_show
    LDA ptr_on : BNE ps_done
    SEI
    LDA mouse_x : STA ptr_x : LDA mouse_x+1 : STA ptr_x+1
    LDA mouse_y : STA ptr_y
    CLI
    SEC : JSR pointer_paint
    LDA #1 : STA ptr_on
.ps_done
    RTS

.pointer_hide
    LDA ptr_on : BEQ ph_done
    CLC : JSR pointer_paint
    LDA #0 : STA ptr_on
.ph_done
    RTS

\ Has the mouse moved away from where the pointer is drawn? (Z clear = yes)
.pointer_moved
    SEI
    LDA mouse_x : CMP ptr_x : BNE pm_done
    LDA mouse_x+1 : CMP ptr_x+1 : BNE pm_done
    LDA mouse_y : CMP ptr_y
.pm_done
    CLI
    RTS

\ C set: save the bytes under the pointer and draw it. C clear: put them back.
.pointer_paint
    ROR pp_draw
    LDA ptr_x+1 : LSR A : LDA ptr_x : ROR A : LSR A : STA fcol : STA pp_col0
    LDA ptr_x : AND #3 : STA pp_shift
    LDA ptr_y : STA gy
    JSR calc_col_ptr
    LDA #0 : STA pp_row : STA pp_buf
.pp_row_loop
    STY pp_line
    LDX pp_row
    LDA ptr_mask_l,X : STA pp_m : LDA ptr_mask_r,X : STA pp_m+1
    LDA ptr_white,X : STA pp_w : LDA #0 : STA pp_w+1
    LDX pp_shift : BEQ pp_shifted
.pp_shift_loop
    LSR pp_m : ROR pp_m+1
    LSR pp_w : ROR pp_w+1
    DEX : BNE pp_shift_loop
.pp_shifted
    LDA pp_col0 : STA pp_col
.pp_byte
    LDA pp_col : CMP #80 : BCS pp_next   \ off the right edge
    BIT pp_draw : BPL pp_restore
    LDA (ptr),Y : LDX pp_buf : STA ptr_save,X
    LDA pp_m : LSR A : LSR A : LSR A : LSR A : TAX
    LDA expand4,X : EOR #&FF : AND (ptr),Y : STA pp_t
    LDA pp_w : LSR A : LSR A : LSR A : LSR A : TAX
    LDA expand4,X : ORA pp_t : STA (ptr),Y
    JMP pp_next
.pp_restore
    LDX pp_buf : LDA ptr_save,X : STA (ptr),Y
.pp_next
    INC pp_buf
    LDX #4
.pp_nibble
    ASL pp_m+1 : ROL pp_m
    ASL pp_w+1 : ROL pp_w
    DEX : BNE pp_nibble
    TYA : CLC : ADC #8 : TAY
    INC pp_col : LDA pp_col : SEC : SBC pp_col0 : CMP #POINTER_BYTES : BNE pp_byte
    \ down a line
    INC gy : BEQ pp_done                 \ off the bottom
    LDY pp_line : INY : CPY #8 : BNE pp_same
    LDY #0
    CLC : LDA ptr : ADC #LO(ROW_BYTES) : STA ptr
    LDA ptr+1 : ADC #HI(ROW_BYTES) : STA ptr+1
.pp_same
    INC pp_row : LDA pp_row : CMP #POINTER_H : BEQ pp_done : JMP pp_row_loop
.pp_done
    RTS

\ 4 pixels (bit 3 = leftmost) -> Mode 1 byte with those pixels white
.expand4
    FOR n, 0, 15
        EQUB ((n AND 8) DIV 8) * &88 + ((n AND 4) DIV 4) * &44 + ((n AND 2) DIV 2) * &22 + (n AND 1) * &11
    NEXT

\ The arrow (X outline, W white), hot spot at the top left:
\   X........
\   XX.......
\   XWX......
\   XWWX.....
\   XWWWX....
\   XWWWWX...
\   XWWWWWX..
\   XWWWWWWX.
\   XWWWWXXXX
\   XWXWWX...
\   XX.XWWX..
\   X...XWWX.
\   ....XWWX.
\   .....XX..
.ptr_mask_l
    EQUB %10000000, %11000000, %11100000, %11110000, %11111000, %11111100, %11111110
    EQUB %11111111, %11111111, %11111100, %11011110, %10001111, %00001111, %00000110
.ptr_mask_r                             \ the ninth column
    EQUB 0, 0, 0, 0, 0, 0, 0, 0, %10000000, 0, 0, 0, 0, 0
.ptr_white
    EQUB %00000000, %00000000, %01000000, %01100000, %01110000, %01111000, %01111100
    EQUB %01111110, %01111000, %01011000, %00001100, %00000110, %00000110, %00000000

.pp_draw    EQUB 0
.pp_col0    EQUB 0
.pp_col     EQUB 0
.pp_shift   EQUB 0
.pp_row     EQUB 0
.pp_line    EQUB 0
.pp_buf     EQUB 0
.pp_m       EQUW 0
.pp_w       EQUW 0
.pp_t       EQUB 0
.ptr_save   SKIP POINTER_H * POINTER_BYTES
