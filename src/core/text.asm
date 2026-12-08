\ ---------------------------------------------------------------------------
\ Proportional text using the generated font (font_width / font_data, 8 rows
\ per glyph, MSB = leftmost pixel, 1 pixel gap between glyphs).
\ ---------------------------------------------------------------------------

\ Draw zero-terminated string at strp, at gx,gy in colour A.
\ On return gx is just past the last glyph.
.draw_text
    JSR set_colour
.draw_text_keep                         \ draw in the colour/dither already set
.dt_loop
    LDY #0 : LDA (strp),Y : BEQ dt_done
    JSR draw_char
    INC strp : BNE dt_loop : INC strp+1
    JMP dt_loop
.dt_done
    RTS

\ Draw character A at gx,gy in the current colour; advance gx
.draw_char
    JSR glyph_lookup
    LDA gx : STA tx0 : LDA gx+1 : STA tx0+1
    LDA gy : STA ty0
    LDA #0 : STA trow
.dc_row
    LDY trow : LDA (src),Y : BEQ dc_next_row
    STA tbits
    LDA tx0 : STA gx : LDA tx0+1 : STA gx+1
.dc_bit
    ASL tbits : BCC dc_skip
    JSR plot
.dc_skip
    INC gx : BNE dc_b1 : INC gx+1
.dc_b1
    LDA tbits : BNE dc_bit
.dc_next_row
    INC gy
    INC trow : LDA trow : CMP #8 : BNE dc_row
    LDA ty0 : STA gy
    SEC                                 \ +1 for the gap
    LDA tx0 : ADC cwidth : STA gx
    LDA tx0+1 : ADC #0 : STA gx+1
    RTS

\ src = glyph rows for character A, cwidth = its width
.glyph_lookup
    SEC : SBC #32 : BCS gl_ok
    LDA #'?'-32
.gl_ok
    AND #&7F : TAX
    LDA font_width,X : STA cwidth
    LDA #0 : STA src+1
    TXA : ASL A : ROL src+1 : ASL A : ROL src+1 : ASL A : ROL src+1
    CLC : ADC #LO(font_data) : STA src
    LDA src+1 : ADC #HI(font_data) : STA src+1
    RTS

\ A = width in pixels of the string at strp (strings are short: < 256 pixels)
.text_width
    LDA #0 : STA tmp+2
    LDY #0
.tw_loop
    LDA (strp),Y : BEQ tw_done
    STY tmp+3
    JSR glyph_lookup
    SEC : LDA tmp+2 : ADC cwidth : STA tmp+2
    LDY tmp+3 : INY : BNE tw_loop
.tw_done
    LDA tmp+2 : BEQ tw_zero
    SEC : SBC #1                        \ no gap after the last glyph
.tw_zero
    RTS

\ Convert wval (16 bit) to decimal text in numbuf; strp points at it
.format_u16
    LDA wval : STA num : LDA wval+1 : STA num+1
    LDY #0 : STY tmp+2                  \ tmp+2: seen a non-zero digit
    LDX #0
.fu_digit
    LDA #0 : STA tmp+3                  \ digit value
.fu_sub
    SEC
    LDA num : SBC pow10_lo,X : STA tmp
    LDA num+1 : SBC pow10_hi,X : BCC fu_emit
    STA num+1 : LDA tmp : STA num
    INC tmp+3 : JMP fu_sub
.fu_emit
    LDA tmp+3 : ORA tmp+2 : BNE fu_put
    CPX #4 : BNE fu_nextdigit           \ always show the units digit
.fu_put
    STA tmp+2
    LDA tmp+3 : ORA #'0' : STA numbuf,Y : INY
.fu_nextdigit
    INX : CPX #5 : BNE fu_digit
    LDA #0 : STA numbuf,Y
    LDA #LO(numbuf) : STA strp : LDA #HI(numbuf) : STA strp+1
    RTS

.pow10_lo   EQUB LO(10000), LO(1000), LO(100), LO(10), LO(1)
.pow10_hi   EQUB HI(10000), HI(1000), HI(100), HI(10), HI(1)

\ Draw the string at strp at gx,gy in colour A, each pixel a big_scale square
.draw_text_big
    JSR set_colour
.dtb_loop
    LDY #0 : LDA (strp),Y : BEQ dtb_done
    JSR draw_char_big
    INC strp : BNE dtb_loop : INC strp+1
    JMP dtb_loop
.dtb_done
    RTS

.draw_char_big
    JSR glyph_lookup
    LDA gx : STA tx0 : LDA gx+1 : STA tx0+1
    LDA gy : STA ty0
    LDA #0 : STA trow
.dcb_row
    LDY trow : LDA (src),Y : STA tbits
    LDA tx0 : STA big_x : LDA tx0+1 : STA big_x+1
.dcb_bit
    LDA tbits : BEQ dcb_next_row
    ASL tbits : BCC dcb_skip
    \ square at big_x, gy
    LDA big_x : STA gx : CLC : ADC big_scale : STA gx2
    LDA big_x+1 : STA gx+1 : ADC #0 : STA gx2+1
    LDA gx2 : BNE dcb_x2 : DEC gx2+1
.dcb_x2
    DEC gx2
    LDA gy : CLC : ADC big_scale : STA gy2 : DEC gy2
    LDA src : PHA : LDA src+1 : PHA
    JSR fill_rect
    PLA : STA src+1 : PLA : STA src
.dcb_skip
    CLC : LDA big_x : ADC big_scale : STA big_x
    BCC dcb_bit : INC big_x+1 : JMP dcb_bit
.dcb_next_row
    CLC : LDA gy : ADC big_scale : STA gy
    INC trow : LDA trow : CMP #8 : BNE dcb_row
    LDA ty0 : STA gy
    \ advance (width + 1) * scale
    LDX cwidth : INX
    LDA tx0 : STA gx : LDA tx0+1 : STA gx+1
.dcb_adv
    CLC : LDA gx : ADC big_scale : STA gx
    LDA gx+1 : ADC #0 : STA gx+1
    DEX : BNE dcb_adv
    RTS

\ A = width of the string at strp at big_scale
.text_width_big
    JSR text_width : CLC : ADC #1 : STA tmp+2   \ include the last gap
    LDA #0 : STA tmp+3
    LDX big_scale : LDA #0
.twb_mul
    CLC : ADC tmp+2 : DEX : BNE twb_mul
    RTS

.big_x      EQUW 0
.big_scale  EQUB 2
