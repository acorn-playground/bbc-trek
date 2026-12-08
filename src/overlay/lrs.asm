\ ---------------------------------------------------------------------------
\ Long range scanner (overlays/LongRangeScanner.tsx), drawn over the short
\ range scanner. Each quadrant shows enemies / starbases / stars; click one
\ to target it, pick a warp speed, then ENGAGE. Bank B: ENGAGE reports
\ OV_WARP for bank A to carry out.
\ ---------------------------------------------------------------------------
LRS_ROW_H     = 13
LRS_GY0       = GRID_Y0
LRS_GY1       = LRS_GY0 + 8 * LRS_ROW_H
LRS_SPEED_Y   = LRS_GY1 + 4
LRS_BLOCK_Y   = LRS_SPEED_Y + 9
LRS_BLOCK_X0  = 10
LRS_BLOCK_W   = 17
LRS_BLOCK_STEP = 18
LRS_GAUGE_Y   = LRS_SPEED_Y + 15
LRS_IN_X0     = SRS_X0 + 5
LRS_IN_X1     = SRS_X1 - 5
LRS_ENGAGE_Y0 = LRS_GAUGE_Y + 47
LRS_ENGAGE_Y1 = LRS_ENGAGE_Y0 + 14

.draw_lrs
    JSR count_quadrants
    JSR warp_compute
    WRECT SRS_X0, SRS_Y0, SRS_X1, SRS_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    JSR draw_lrs_grid_lines
    LDA #63 : STA li
.ol_cell
    LDA li : JSR draw_lrs_cell
    DEC li : BPL ol_cell
    JSR draw_lrs_speed
    JSR draw_lrs_gauges
    JMP draw_engage

\ Clicks: the grid, the speed blocks, ENGAGE; outside closes
.lrs_click
    JSR ov_outside : BCC lc_inside
    RTS
.lc_inside
    LDA hy : CMP #LRS_GY1 : BCS lc_not_grid
    CMP #LRS_GY0 : BCC lc_none
    LDA hx : CMP #GRID_X0 : BCC lc_none
    CMP #GRID_X0 + 8 * CELL : BCS lc_none
    JMP lrs_grid_click
.lc_not_grid
    CMP #LRS_BLOCK_Y + 4 : BCS lc_not_speed
    LDA hx : CMP #LRS_BLOCK_X0 : BCC lc_none
    CMP #LRS_BLOCK_X0 + 10 * LRS_BLOCK_STEP : BCS lc_none
    JMP lrs_speed_click
.lc_not_speed
    CMP #LRS_ENGAGE_Y0 : BCC lc_none
    CMP #LRS_ENGAGE_Y1 + 1 : BCS lc_none
    LDA warp_ok : BEQ lc_none
    LDA #OV_WARP : STA ov_action
.lc_none
    RTS

.draw_lrs_grid_lines
    LDA #WHITE : JSR set_colour
    LDA #1 : STA lj
.dlg_line
    LDX lj
    LDA grid_x_lo,X : STA gx : LDA grid_x_hi,X : STA gx+1
    LDA #LRS_GY0 : STA gy
.dlg_v
    JSR plot
    CLC : LDA gy : ADC #3 : STA gy : CMP #LRS_GY1 : BCC dlg_v
    LDX lj
    LDA lrs_row_y,X : STA gy
    LDA #GRID_X0 : STA gx : LDA #0 : STA gx+1
.dlg_h
    JSR plot
    CLC : LDA gx : ADC #3 : STA gx : CMP #SRS_X1 : BCC dlg_h
    INC lj : LDA lj : CMP #8 : BNE dlg_line
    \ line under the grid
    RECT SRS_X0, LRS_GY1, SRS_X1, LRS_GY1
    JMP hline

.lrs_row_y FOR i, 0, 7 : EQUB LRS_GY0 + i * LRS_ROW_H : NEXT

\ Draw quadrant A: cleared, counts (or ???), current/target frames
.draw_lrs_cell
    STA lrs_q
    AND #7 : TAX
    CLC : LDA grid_x_lo,X : ADC #1 : STA lrs_x : STA gx
    LDA grid_x_hi,X : ADC #0 : STA lrs_x+1 : STA gx+1
    CLC : LDA gx : ADC #CELL - 2 : STA gx2 : LDA gx+1 : ADC #0 : STA gx2+1
    LDA lrs_q : LSR A : LSR A : LSR A : TAX
    LDA lrs_row_y,X : CLC : ADC #1 : STA lrs_y : STA gy : ADC #LRS_ROW_H - 2 : STA gy2
    LDA #BLACK : JSR set_colour : JSR fill_rect

    \ frame: yellow for where we are, white (dim if unreachable) for the target
    LDA lrs_q : CMP pl_quad : BNE dlc_not_here
    LDA #YELLOW : JSR set_colour : JMP dlc_frame
.dlc_not_here
    CMP target_quad : BNE dlc_counts
    LDA warp_ok : BEQ dlc_dim
    LDA #WHITE : JSR set_colour : JMP dlc_frame
.dlc_dim
    LDA #WHITE : JSR set_dither50
.dlc_frame
    JSR lrs_cell_rect : JSR frame_rect
.dlc_counts
    LDX lrs_q : LDA mapped,X : BNE dlc_known
    \ not mapped: faint fog
    JSR lrs_cell_rect
    INC gx : BNE dlc_f : INC gx+1
.dlc_f
    INC gy : DEC gy2
    LDA gx2 : BNE dlc_f2 : DEC gx2+1
.dlc_f2
    DEC gx2
    LDA #WHITE : JSR set_dither25 : JMP fill_rect
.dlc_known
    CLC : LDA lrs_y : ADC #2 : STA gy
    LDA #0 : STA lj                      \ digit 0-2
.dlc_digit
    LDY lj
    LDA cnt_tables_lo,Y : STA src : LDA cnt_tables_hi,Y : STA src+1
    LDY lrs_q : LDA (src),Y
    CMP #10 : BCC dlc_one_digit
    LDA #9
.dlc_one_digit
    PHA : ORA #'0' : STA lrs_ch
    PLA : BNE dlc_nonzero
    \ zero: a dot in the middle of the slot
    LDX lj : LDA digit_offsets,X : CLC : ADC #2
    CLC : ADC lrs_x : STA gx : LDA lrs_x+1 : ADC #0 : STA gx+1
    LDA gy : PHA : CLC : ADC #4 : STA gy
    LDA #WHITE : JSR set_colour : JSR plot
    PLA : STA gy
    JMP dlc_next
.dlc_nonzero
    LDX lj : LDA count_colours,X : JSR set_colour
    \ centre the glyph in a 5 pixel slot
    LDA lrs_ch : JSR glyph_lookup
    LDA #5 : SEC : SBC cwidth : LSR A
    LDX lj : CLC : ADC digit_offsets,X
    CLC : ADC lrs_x : STA gx : LDA lrs_x+1 : ADC #0 : STA gx+1
    LDA lrs_ch : JSR draw_char
.dlc_next
    INC lj : LDA lj : CMP #3 : BNE dlc_digit
    RTS

\ gx..gy2 = the frame inside the current lrs cell
.lrs_cell_rect
    LDA lrs_x : STA gx : LDA lrs_x+1 : STA gx+1
    CLC : LDA gx : ADC #CELL - 2 : STA gx2 : LDA gx+1 : ADC #0 : STA gx2+1
    LDA lrs_y : STA gy : CLC : ADC #LRS_ROW_H - 2 : STA gy2
    RTS

.cnt_tables_lo EQUB LO(CNT_ENEMY), LO(CNT_BASE), LO(CNT_STAR)
.cnt_tables_hi EQUB HI(CNT_ENEMY), HI(CNT_BASE), HI(CNT_STAR)
.count_colours EQUB RED, WHITE, YELLOW
.digit_offsets EQUB 2, 9, 16

\ "Warp speed  n" and the 10 blocks
.draw_lrs_speed
    RECT LRS_IN_X0, LRS_SPEED_Y, LRS_IN_X1, LRS_BLOCK_Y + 3
    LDA #BLACK : JSR set_colour : JSR fill_rect
    XY LRS_IN_X0, LRS_SPEED_Y
    STR str_warp_speed : LDA #WHITE : JSR draw_text
    LDA pl_warp : STA wval : LDA #0 : STA wval+1 : JSR format_u16
    LDA #LO(LRS_IN_X1) : STA wx1 : LDA #HI(LRS_IN_X1) : STA wx1+1
    LDA #LRS_SPEED_Y : STA gy
    LDA #WHITE : JSR draw_text_right
    LDX #0
.dls_block
    STX li
    LDA lrs_block_x,X : STA gx : CLC : ADC #LRS_BLOCK_W - 1 : STA gx2
    LDA #0 : STA gx+1 : STA gx2+1
    LDA #LRS_BLOCK_Y : STA gy : LDA #LRS_BLOCK_Y + 3 : STA gy2
    CPX pl_warp : BCS dls_off
    LDA #WHITE : JSR set_colour : JMP dls_fill
.dls_off
    LDA #WHITE : JSR set_dither25
.dls_fill
    JSR fill_rect
    LDX li : INX : CPX #10 : BNE dls_block
    RTS

.lrs_block_x FOR i, 0, 9 : EQUB LRS_BLOCK_X0 + i * LRS_BLOCK_STEP : NEXT

.draw_lrs_gauges
    LDA #LO(LRS_IN_X0) : STA gl_x0 : LDA #HI(LRS_IN_X0) : STA gl_x0+1
    LDA #LO(LRS_IN_X1) : STA gl_x1 : LDA #HI(LRS_IN_X1) : STA gl_x1+1
    LDA #LRS_GAUGE_Y : STA wy0 : STR str_engines
    LDX #SYS_WARP : JSR load_system : JSR draw_gauge
    LDA #LRS_GAUGE_Y + 15 : STA wy0 : STR str_deflectors
    LDX #SYS_DEFLECTORS : JSR load_system : JSR draw_gauge
    LDA #LRS_GAUGE_Y + 30 : STA wy0 : STR str_converter
    LDX #SYS_CONVERTER : JSR load_system : JMP draw_gauge

\ ENGAGE: yellow (the original's orange) when the warp is possible
.draw_engage
    WRECT LRS_IN_X0, LRS_ENGAGE_Y0, LRS_IN_X1, LRS_ENGAGE_Y1
    LDA #YELLOW : STA wcol
    LDA warp_ok : EOR #1 : STA wdis
    STR str_engage : JMP draw_button

.lrs_grid_click
    JSR lrs_quadrant_at_mouse
    CMP target_quad : BEQ lgc_done
    LDX target_quad : STA target_quad
    TXA : PHA
    JSR warp_compute
    PLA : JSR draw_lrs_cell              \ old target
    LDA target_quad : JSR draw_lrs_cell
    JMP draw_engage
.lgc_done
    RTS

\ A = quadrant under hx,hy (inside the grid)
.lrs_quadrant_at_mouse
    LDA hx : SEC : SBC #GRID_X0         \ columns match the SRS
    LDX #0
.lqm_col
    CMP #CELL : BCC lqm_col_done
    SBC #CELL : INX : CPX #7 : BNE lqm_col
.lqm_col_done
    STX tmp+3
    LDA hy : SEC : SBC #LRS_GY0
    LDX #0
.lqm_div
    CMP #LRS_ROW_H : BCC lqm_done
    SBC #LRS_ROW_H : INX : CPX #7 : BNE lqm_div
.lqm_done
    TXA : ASL A : ASL A : ASL A : ORA tmp+3
    RTS

.lrs_speed_click
    LDA hx : SEC : SBC #LRS_BLOCK_X0
    LDX #1
.lsc_div
    CMP #LRS_BLOCK_STEP : BCC lsc_done
    SBC #LRS_BLOCK_STEP : INX : CPX #10 : BNE lsc_div
.lsc_done
    STX pl_warp
    JSR warp_compute
    JSR draw_lrs_speed
    LDA target_quad : JSR draw_lrs_cell
    JMP draw_engage

\ Wait X frames
.ov_wait
    STX lrs_wait
.ow_loop
    JSR wait_frame
    DEC lrs_wait : BNE ow_loop
    RTS

.lrs_wait EQUB 0
.lrs_q  EQUB 0
.lrs_x  EQUW 0
.lrs_y  EQUB 0
.lrs_ch EQUB 0

.str_warp_speed  EQUS "Warp speed", 0
.str_engines     EQUS "Engines", 0
.str_deflectors  EQUS "Deflectors", 0
.str_converter   EQUS "Converter", 0
.str_engage      EQUS "ENGAGE", 0
