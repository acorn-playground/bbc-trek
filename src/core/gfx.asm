\ ---------------------------------------------------------------------------
\ Mode 1 graphics primitives. Coordinates: x 0-319 (16 bit), y 0-255, 0 = top.
\ Pixel p (0-3, left to right) in a byte uses bits 7-p (high) and 3-p (low).
\ Fills use gc0 on even rows and gc1 on odd rows, which gives dithered greys.
\ ---------------------------------------------------------------------------

\ Set solid colour A (0-3)
.set_colour
    TAX : LDA colour_bytes,X : STA gc0 : STA gc1
    RTS

\ Set a 50% dither of colour A (checkerboard with black)
.set_dither50
    TAX : LDA colour_bytes,X : PHA
    AND #&AA : STA gc0
    PLA : AND #&55 : STA gc1
    RTS

\ Set a sparse 25% dither of colour A (dots on even rows and columns)
.set_dither25
    TAX : LDA colour_bytes,X
    AND #&AA : STA gc0
    LDA #0 : STA gc1
    RTS

\ ptr = start of the character row holding line gy, plus byte column fcol; Y = gy AND 7
.calc_col_ptr
    LDA gy : LSR A : LSR A : LSR A : TAX
    LDA fcol : ASL A : ASL A : ASL A : STA tmp
    LDA fcol : LSR A : LSR A : LSR A : LSR A : LSR A : STA tmp+1
    CLC
    LDA charrow_lo,X : ADC tmp : STA ptr
    LDA charrow_hi,X : ADC tmp+1 : STA ptr+1
    LDA gy : AND #7 : TAY
    RTS

\ A = (x >> 2) for x in A (lo) / X (hi)
MACRO BYTE_COLUMN lo, hi
    LDA hi : LSR A
    LDA lo : ROR A : LSR A
ENDMACRO

\ Fill rectangle gx,gy - gx2,gy2 inclusive
.fill_rect
    BYTE_COLUMN gx, gx+1 : STA fcol0 : STA fcol
    BYTE_COLUMN gx2, gx2+1 : STA fcolend
    LDA gx : AND #3 : TAX : LDA left_masks,X : STA fmaskL
    LDA gx2 : AND #3 : TAX : LDA right_masks,X : STA fmaskR
    SEC : LDA gy2 : SBC gy : STA fcount : INC fcount   \ 0 means 256
.fr_column
    LDA #&FF
    LDX fcol : CPX fcol0 : BNE fr_notleft
    AND fmaskL
.fr_notleft
    CPX fcolend : BNE fr_notright
    AND fmaskR
.fr_notright
    STA fmask : EOR #&FF : STA fnmask
    JSR calc_col_ptr
    LDX fcount
.fr_row
    TYA : AND #1 : BNE fr_odd
    LDA gc0 : JMP fr_have
.fr_odd
    LDA gc1
.fr_have
    AND fmask : STA tmp
    BIT fill_xor : BMI fr_xor
    LDA (ptr),Y : AND fnmask : ORA tmp : STA (ptr),Y
    JMP fr_wrote
.fr_xor
    LDA (ptr),Y : EOR tmp : STA (ptr),Y
.fr_wrote
    INY : CPY #8 : BNE fr_next
    LDY #0
    CLC : LDA ptr : ADC #LO(ROW_BYTES) : STA ptr
    LDA ptr+1 : ADC #HI(ROW_BYTES) : STA ptr+1
.fr_next
    DEX : BNE fr_row
    LDA fcol : CMP fcolend : BEQ fr_done
    INC fcol : JMP fr_column
.fr_done
    RTS

\ Horizontal line gx-gx2 at gy; vertical line gx at gy-gy2
.hline
    LDA gy : STA gy2 : JMP fill_rect
.vline
    LDA gx : STA gx2 : LDA gx+1 : STA gx2+1 : JMP fill_rect

\ Rectangle outline gx,gy - gx2,gy2
.frame_rect
    LDA gy2 : PHA
    JSR hline                       \ top
    PLA : STA gy2 : PHA
    LDA gy : PHA : LDA gy2 : STA gy
    JSR hline                       \ bottom
    PLA : STA gy : PLA : STA gy2
    LDA gx2 : PHA : LDA gx2+1 : PHA
    JSR vline                       \ left
    PLA : STA gx2+1 : STA gx+1 : PLA : STA gx2 : STA gx
    JMP vline                       \ right (leaves gx = old gx2)

\ Plot a pixel at gx,gy in the current colour
.plot
    JSR plot_addr
    TYA : AND #1 : BNE pl_odd
    LDA gc0 : JMP pl_have
.pl_odd
    LDA gc1
.pl_have
    AND fmask : STA tmp
    LDA (ptr),Y : AND fnmask : ORA tmp : STA (ptr),Y
    RTS

\ XOR a white pixel at gx,gy
.plot_xor
    JSR plot_addr
    LDA (ptr),Y : EOR fmask : STA (ptr),Y
    RTS

\ EOR a pixel in the current colour (gc0) at gx,gy
.plot_eor
    JSR plot_addr
    LDA gc0 : AND fmask : EOR (ptr),Y : STA (ptr),Y
    RTS

.plot_addr
    BYTE_COLUMN gx, gx+1 : STA fcol
    LDA gx : AND #3 : TAX
    LDA pixel_masks,X : STA fmask : EOR #&FF : STA fnmask
    JMP calc_col_ptr

\ EOR a sprite onto the screen (same parameters as blit_or)
.blit_xor
    LDA #&51 : STA bo_op                \ EOR (ptr),Y
    JSR blit_or
    LDA #&11 : STA bo_op                \ ORA (ptr),Y
    RTS

\ OR a sprite onto the screen. src = data, fcol = byte column, gy = top line,
\ wx0 = width in bytes, wy0 = height in lines. Data is row-major.
.blit_or
    JSR calc_col_ptr
    LDA wy0 : STA fcount
.bo_row
    STY tmp+2                       \ line within the character row
    LDX #0
.bo_byte
    STY tmp+3
    LDY #0 : LDA (src),Y : LDY tmp+3
.bo_op
    ORA (ptr),Y : STA (ptr),Y
    INC src : BNE bo_s1 : INC src+1
.bo_s1
    TYA : CLC : ADC #8 : TAY
    INX : CPX wx0 : BNE bo_byte
    LDY tmp+2 : INY : CPY #8 : BNE bo_next
    LDY #0
    CLC : LDA ptr : ADC #LO(ROW_BYTES) : STA ptr
    LDA ptr+1 : ADC #HI(ROW_BYTES) : STA ptr+1
.bo_next
    DEC fcount : BNE bo_row
    RTS

.colour_bytes   EQUB &00, &0F, &F0, &FF
.pixel_masks    EQUB &88, &44, &22, &11
.left_masks     EQUB &FF, &77, &33, &11
.right_masks    EQUB &88, &CC, &EE, &FF

.charrow_lo
FOR r, 0, 31
    EQUB LO(SCREEN + r * ROW_BYTES)
NEXT
.charrow_hi
FOR r, 0, 31
    EQUB HI(SCREEN + r * ROW_BYTES)
NEXT
