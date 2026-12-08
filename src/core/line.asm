\ ---------------------------------------------------------------------------
\ Bresenham line iterators for beams and torpedoes (two at once, X = slot),
\ and a dashed circle for explosions. Coordinates are 8 bit: these effects
\ stay inside the short range scanner.
\ ---------------------------------------------------------------------------

\ Start a line in slot X from lx0,ly0 to lx1,ly1
.line_init
    LDA lx0 : STA ln_x,X : LDA ly0 : STA ln_y,X
    LDA lx1 : STA ln_ex,X : LDA ly1 : STA ln_ey,X
    LDA lx1 : SEC : SBC lx0 : BCS li_xpos
    EOR #&FF : ADC #1 : LDY #&FF : JMP li_xs
.li_xpos
    LDY #1
.li_xs
    STA ln_dx,X : TYA : STA ln_sx,X
    LDA ly1 : SEC : SBC ly0 : BCS li_ypos
    EOR #&FF : ADC #1 : LDY #&FF : JMP li_ys
.li_ypos
    LDY #1
.li_ys
    STA ln_ady,X : TYA : STA ln_sy,X
    \ err = dx - |dy|
    LDA ln_dx,X : SEC : SBC ln_ady,X : STA ln_err_lo,X
    LDA #0 : SBC #0 : STA ln_err_hi,X
    RTS

\ Move slot X one pixel along its line. C set if it was already at the end.
.line_step
    LDA ln_x,X : CMP ln_ex,X : BNE ls_go
    LDA ln_y,X : CMP ln_ey,X : BNE ls_go
    SEC
    RTS
.ls_go
    LDA ln_err_lo,X : ASL A : STA ln_e2 : LDA ln_err_hi,X : ROL A : STA ln_e2+1
    \ if e2 >= -|dy|: err -= |dy|, x += sx
    CLC : LDA ln_e2 : ADC ln_ady,X : LDA ln_e2+1 : ADC #0 : BMI ls_no_x
    SEC : LDA ln_err_lo,X : SBC ln_ady,X : STA ln_err_lo,X
    LDA ln_err_hi,X : SBC #0 : STA ln_err_hi,X
    CLC : LDA ln_x,X : ADC ln_sx,X : STA ln_x,X
.ls_no_x
    \ if e2 <= dx: err += dx, y += sy
    SEC : LDA ln_dx,X : SBC ln_e2 : LDA #0 : SBC ln_e2+1 : BMI ls_no_y
    CLC : LDA ln_err_lo,X : ADC ln_dx,X : STA ln_err_lo,X
    LDA ln_err_hi,X : ADC #0 : STA ln_err_hi,X
    CLC : LDA ln_y,X : ADC ln_sy,X : STA ln_y,X
.ls_no_y
    CLC
    RTS

\ EOR the current point of slot X in the current colour
.line_plot
    LDA ln_x,X : STA gx : LDA #0 : STA gx+1
    LDA ln_y,X : STA gy
    STX ln_save
    JSR plot_eor
    LDX ln_save
    RTS

\ EOR a dashed circle of radius A around lx0,ly0, clipped to the scanner grid
.circle_eor
    STA cc_x : LDA #0 : STA cc_y
    LDA #1 : SEC : SBC cc_x : STA cc_d
.cc_loop
    LDA cc_y : AND #1 : BNE cc_skip        \ dashes
    LDX cc_x : LDY cc_y : JSR cc_octants
    LDX cc_y : LDY cc_x : JSR cc_octants
.cc_skip
    INC cc_y
    LDA cc_d : BPL cc_d_pos
    \ d += 2y + 1
    LDA cc_y : ASL A : SEC : ADC cc_d : STA cc_d
    JMP cc_next
.cc_d_pos
    \ x--, d += 2(y - x) + 1
    DEC cc_x
    LDA cc_y : SEC : SBC cc_x : ASL A : SEC : ADC cc_d : STA cc_d
.cc_next
    LDA cc_x : CMP cc_y : BCS cc_loop
    RTS

\ Plot (cx +- X, cy +- Y)
.cc_octants
    STX cc_a : STY cc_b
    CLC : LDA lx0 : ADC cc_a : STA cc_px
    CLC : LDA ly0 : ADC cc_b : JSR cc_plot
    SEC : LDA ly0 : SBC cc_b : JSR cc_plot
    SEC : LDA lx0 : SBC cc_a : STA cc_px
    CLC : LDA ly0 : ADC cc_b : JSR cc_plot
    SEC : LDA ly0 : SBC cc_b
    \ fall through

\ Plot cc_px, A if inside the grid (wrapped values fall outside)
.cc_plot
    CMP #GRID_Y0 : BCC cc_out
    CMP #GRID_Y0 + 8 * CELL : BCS cc_out
    STA gy
    LDA cc_px : CMP #GRID_X0 : BCC cc_out
    CMP #GRID_X0 + 8 * CELL : BCS cc_out
    STA gx : LDA #0 : STA gx+1
    JMP plot_eor
.cc_out
    RTS

.ln_x       SKIP 2
.ln_y       SKIP 2
.ln_ex      SKIP 2
.ln_ey      SKIP 2
.ln_dx      SKIP 2
.ln_ady     SKIP 2
.ln_sx      SKIP 2
.ln_sy      SKIP 2
.ln_err_lo  SKIP 2
.ln_err_hi  SKIP 2
.ln_e2      SKIP 2
.ln_save    SKIP 1
.cc_x       SKIP 1
.cc_y       SKIP 1
.cc_d       SKIP 1
.cc_a       SKIP 1
.cc_b       SKIP 1
.cc_px      SKIP 1
