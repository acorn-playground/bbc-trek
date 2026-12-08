\ ---------------------------------------------------------------------------
\ Bank B: screens shown over the short range scanner now and then. Code here
\ may only use the core, the common block and bank B; it reports what the
\ player chose in ov_action for bank A to carry out.
\ ---------------------------------------------------------------------------
OV_NONE = 0 : OV_CLOSE = 1 : OV_REPAIR = 2 : OV_NEW_GAME = 3 : OV_WARP = 4
OV_CONTINUE = 5 : OV_TITLE = 6 : OV_GAMEOVER = 7

OV_X0 = SRS_X0 : OV_X1 = SRS_X1 : OV_Y0 = SRS_Y0 : OV_Y1 = SRS_Y1
OV_IN_X0 = OV_X0 + 5 : OV_IN_X1 = OV_X1 - 5

.ov_panel
    WRECT OV_X0, OV_Y0, OV_X1, OV_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    JMP draw_panel

\ ov_action = OV_CLOSE if hx,hy is outside the panel (C set), else C clear
.ov_outside
    LDA #OV_NONE : STA ov_action
    LDA hx+1 : BNE ovo_out
    LDA hx : CMP #OV_X0 : BCC ovo_out
    CMP #OV_X1 + 1 : BCS ovo_out
    LDA hy : CMP #OV_Y0 : BCC ovo_out
    CMP #OV_Y1 + 1 : BCS ovo_out
    CLC
    RTS
.ovo_out
    LDA #OV_CLOSE : STA ov_action
    SEC
    RTS

\ Text at strp, line gy, right aligned to OV_IN_X1 in colour A
.ov_text_right
    PHA
    LDA #LO(OV_IN_X1) : STA wx1 : LDA #HI(OV_IN_X1) : STA wx1+1
    PLA : JMP draw_text_right

\ numbuf = "n.n days" for wval tenths
.format_days
    LDA wval : STA num : LDA wval+1 : STA num+1 : LDA #0 : STA num+2
    LDA #10 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA rem : PHA
    LDA num : STA wval : LDA num+1 : STA wval+1
    JSR format_u16
    LDX #&FF
.fd_end
    INX : LDA numbuf,X : BNE fd_end
    LDA #'.' : STA numbuf,X : INX
    PLA : ORA #'0' : STA numbuf,X : INX
    LDY #0
.fd_days
    LDA str_days,Y : STA numbuf,X : BEQ fd_done
    INX : INY : BNE fd_days
.fd_done
    LDA #LO(numbuf) : STA strp : LDA #HI(numbuf) : STA strp+1
    RTS

\ =========================== STATUS ===========================
\ Twelve system gauges in two columns; click one to prioritise its repair.
ST_ROW_H = 15
ST_Y0 = OV_Y0 + 4
ST_COL_W = 88
ST_TEXT_Y = ST_Y0 + 6 * ST_ROW_H + 2
ST_BTN_Y0 = OV_Y1 - 32
ST_BTN_Y1 = ST_BTN_Y0 + 14
ST_HINT_Y = OV_Y1 - 13

.draw_status
    JSR ov_panel
    LDX #0
.ds_gauge
    STX st_i
    JSR draw_status_gauge
    LDX st_i : INX : CPX #NUM_SYSTEMS : BNE ds_gauge
    JMP draw_status_repairs

\ Gauge for system st_i
.draw_status_gauge
    LDX st_i
    TXA : AND #1 : TAY
    LDA st_col_x,Y : STA gl_x0 : CLC : ADC #ST_COL_W - 1 : STA gl_x1
    LDA #0 : STA gl_x0+1 : STA gl_x1+1
    TXA : LSR A : TAY : LDA st_row_y,Y : STA wy0
    \ clear it first
    LDA gl_x0 : STA gx : LDA gl_x1 : STA gx2 : LDA #0 : STA gx+1 : STA gx2+1
    LDA wy0 : STA gy : CLC : ADC #12 : STA gy2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDX st_i
    LDA #WHITE : LDY sys_priority,X : BEQ dsg_col
    LDA #YELLOW
.dsg_col
    STA gauge_label_col
    LDA st_name_lo,X : STA strp : LDA st_name_hi,X : STA strp+1
    JSR load_system
    JSR draw_gauge
    LDA #WHITE : STA gauge_label_col
    RTS

.st_col_x  EQUB OV_IN_X0, OV_IN_X1 - ST_COL_W + 1
.st_row_y  FOR i, 0, 5 : EQUB ST_Y0 + i * ST_ROW_H : NEXT

\ Repair times and buttons
.draw_status_repairs
    RECT OV_IN_X0, ST_TEXT_Y, OV_IN_X1, OV_Y1 - 2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA #1 : JSR repair_tenths
    LDA wval : STA st_pri : LDA wval+1 : STA st_pri+1
    LDA #0 : JSR repair_tenths
    CLC
    LDA wval : ADC st_pri : STA st_all : LDA wval+1 : ADC st_pri+1 : STA st_all+1
    LDA st_all : ORA st_all+1 : BNE dsr_some
    XY OV_IN_X0, ST_TEXT_Y + 4
    STR str_all_ok : LDA #WHITE : JSR draw_text
    JMP dsr_hint
.dsr_some
    LDA #ST_TEXT_Y : STA st_y
    \ the hull needs a starbase
    LDA pl_docked : BNE dsr_times
    LDX #SYS_HULL
    LDA sys_lo,X : CMP sys_max_lo,X : BNE dsr_hull
    LDA sys_hi,X : CMP sys_max_hi,X : BEQ dsr_times
.dsr_hull
    XY OV_IN_X0, ST_TEXT_Y
    STR str_hull_dock1 : LDA #RED : JSR draw_text
    XY OV_IN_X0, ST_TEXT_Y + 9
    STR str_hull_dock2 : LDA #RED : JSR draw_text
    LDA #ST_TEXT_Y + 20 : STA st_y
.dsr_times
    XY OV_IN_X0, 0 : LDA st_y : STA gy
    STR str_pri_time : LDA #YELLOW : JSR draw_text
    LDA st_pri : STA wval : LDA st_pri+1 : STA wval+1 : JSR format_days
    LDA st_y : STA gy : LDA #YELLOW : JSR ov_text_right
    CLC : LDA st_y : ADC #10 : STA st_y
    XY OV_IN_X0, 0 : LDA st_y : STA gy
    STR str_other_time : LDA #WHITE : JSR draw_text
    SEC : LDA st_all : SBC st_pri : STA wval : LDA st_all+1 : SBC st_pri+1 : STA wval+1
    JSR format_days
    LDA st_y : STA gy : LDA #WHITE : JSR ov_text_right
    \ buttons: only when no enemies are in the quadrant (canRepair)
    JSR enemies_here : STA st_enemies
    WRECT OV_IN_X0, ST_BTN_Y0, OV_IN_X0 + 89, ST_BTN_Y1
    LDA #YELLOW : STA wcol
    LDA #0 : STA wdis
    LDA st_pri : ORA st_pri+1 : BEQ dsr_pri_off
    LDA st_enemies : BEQ dsr_pri_on
.dsr_pri_off
    INC wdis
.dsr_pri_on
    STR str_repair_pri : JSR draw_button
    WRECT OV_IN_X1 - 89, ST_BTN_Y0, OV_IN_X1, ST_BTN_Y1
    LDA #WHITE : STA wcol
    LDA #0 : STA wdis
    LDA st_enemies : BEQ dsr_all_on
    INC wdis
.dsr_all_on
    STR str_repair_all : JSR draw_button
.dsr_hint
    XY OV_IN_X0, ST_HINT_Y
    STR str_priority_hint : LDA #WHITE : JMP draw_text

.status_click
    JSR ov_outside : BCC stc_inside
    RTS
.stc_inside
    LDA hy : CMP #ST_Y0 + 6 * ST_ROW_H : BCS sc_buttons
    \ which gauge: column by x, row by y
    LDA #0 : STA st_i
    LDA hx : CMP #OV_IN_X1 - ST_COL_W + 1 : BCC sc_col
    INC st_i
.sc_col
    LDA hy : SEC : SBC #ST_Y0 : BCC sc_done
    LDX #0
.sc_row
    CMP #ST_ROW_H : BCC sc_row_done
    SBC #ST_ROW_H : INX : BNE sc_row
.sc_row_done
    TXA : ASL A : ORA st_i : STA st_i
    TAX : LDA sys_priority,X : EOR #1 : STA sys_priority,X
    JSR draw_status_gauge
    JMP draw_status_repairs
.sc_buttons
    LDA hy : CMP #ST_BTN_Y0 : BCC sc_done
    CMP #ST_BTN_Y1 + 1 : BCS sc_done
    JSR enemies_here : BNE sc_done
    LDA hx : CMP #OV_IN_X0 + 90 : BCS sc_all
    LDA st_pri : ORA st_pri+1 : BEQ sc_done
    LDA st_pri : STA ov_time : LDA st_pri+1 : STA ov_time+1
    JMP sc_repair
.sc_all
    LDA st_all : ORA st_all+1 : BEQ sc_done
    LDA st_all : STA ov_time : LDA st_all+1 : STA ov_time+1
.sc_repair
    LDA #OV_REPAIR : STA ov_action
.sc_done
    RTS

.st_i       EQUB 0
.st_y       EQUB 0
.st_pri     EQUW 0
.st_all     EQUW 0
.st_enemies EQUB 0

\ Short names for the status screen, in SYS_* order
.st_name_lo
    EQUB LO(str_hull), LO(str_sys_sensors), LO(str_sys_computer), LO(str_sys_deflectors)
    EQUB LO(str_st_warp), LO(str_st_impulse), LO(str_st_shieldgen), LO(str_st_comms)
    EQUB LO(str_st_life), LO(str_st_converter), LO(str_st_tubes), LO(str_sys_lasers)
.st_name_hi
    EQUB HI(str_hull), HI(str_sys_sensors), HI(str_sys_computer), HI(str_sys_deflectors)
    EQUB HI(str_st_warp), HI(str_st_impulse), HI(str_st_shieldgen), HI(str_st_comms)
    EQUB HI(str_st_life), HI(str_st_converter), HI(str_st_tubes), HI(str_sys_lasers)
.str_st_warp        EQUS "Warp eng", 0
.str_st_impulse     EQUS "Impulse", 0
.str_st_shieldgen   EQUS "Shield gen", 0
.str_st_comms       EQUS "Comms", 0
.str_st_life        EQUS "Life supp", 0
.str_st_converter   EQUS "Converter", 0
.str_st_tubes       EQUS "Torp tubes", 0
.str_all_ok         EQUS "All systems fully operational", 0
.str_hull_dock1     EQUS "The hull can only be repaired", 0
.str_hull_dock2     EQUS "when docked with a starbase", 0
.str_pri_time       EQUS "Prioritised systems", 0
.str_other_time     EQUS "Other systems", 0
.str_repair_pri     EQUS "REPAIR PRIORITY", 0
.str_repair_all     EQUS "REPAIR ALL", 0
.str_priority_hint  EQUS "Click a system to prioritise it", 0
.str_days           EQUS " days", 0

\ =========================== LOGS ===========================
\ Newest first, wrapped to the panel
LG_LINE_H = 10

.draw_logs
    JSR ov_panel
    LDA #OV_Y0 + 4 : STA gy
    LDA log_count : BNE dl_some
    XY OV_IN_X0, OV_Y0 + 4
    STR str_no_logs : LDA #WHITE : JMP draw_text
.dl_some
    STA lg_left
    LDA log_head : STA lg_i
.dl_entry
    DEC lg_i : LDA lg_i : AND #LOG_ENTRIES - 1 : STA lg_i
    TAX
    LDA lg_addr_lo,X : STA src : LDA lg_addr_hi,X : STA src+1
    LDY #0 : LDA (src),Y : JSR set_colour
    LDA #LO(OV_IN_X0) : STA gx : LDA #0 : STA gx+1
    LDA #'>' : JSR lg_char
    LDA #' ' : JSR lg_char
    LDA #1 : STA lg_pos
.dl_char
    LDY lg_pos : LDA (src),Y : BEQ dl_entry_done
    CMP #' ' : BNE dl_draw
    \ at a space: start a new line if the next word won't fit
    JSR lg_word_width
    CLC : ADC gx : ADC #3 : CMP #OV_IN_X1 : BCC dl_draw_space
    LDA #OV_IN_X0 + 10 : STA gx
    CLC : LDA gy : ADC #LG_LINE_H : STA gy
    CMP #OV_Y1 - LG_LINE_H : BCS dl_full
    INC lg_pos : JMP dl_char
.dl_draw_space
    LDA #' '
.dl_draw
    JSR lg_char : BCS dl_full
    INC lg_pos : JMP dl_char
.dl_entry_done
    CLC : LDA gy : ADC #LG_LINE_H + 2 : STA gy
    CMP #OV_Y1 - LG_LINE_H : BCS dl_full
    DEC lg_left : BNE dl_entry
.dl_full
    RTS

\ Draw character A, wrapping to an indented new line at the panel edge.
\ C set if we've run out of room.
.lg_char
    STA lg_ch
    LDA src : PHA : LDA src+1 : PHA
    LDA lg_ch : JSR glyph_lookup
    CLC : LDA gx : ADC cwidth : CMP #OV_IN_X1 : BCC lgc_fits
    LDA #OV_IN_X0 + 10 : STA gx
    CLC : LDA gy : ADC #LG_LINE_H : STA gy
    CMP #OV_Y1 - LG_LINE_H : BCS lgc_full
.lgc_fits
    LDA lg_ch : JSR draw_char
    PLA : STA src+1 : PLA : STA src
    CLC
    RTS
.lgc_full
    PLA : STA src+1 : PLA : STA src
    SEC
    RTS

\ A = width of the word after the space at lg_pos
.lg_word_width
    LDA #0 : STA lg_ww
    LDA src : PHA : LDA src+1 : PHA
    LDY lg_pos
.lww_loop
    INY : STY lg_ww_pos
    LDA (src),Y : BEQ lww_done
    CMP #' ' : BEQ lww_done
    JSR glyph_lookup
    PLA : STA src+1 : PLA : STA src : PHA : LDA src+1 : PHA
    SEC : LDA lg_ww : ADC cwidth : STA lg_ww
    LDY lg_ww_pos : JMP lww_loop
.lww_done
    PLA : STA src+1 : PLA : STA src
    LDA lg_ww
    RTS

.logs_click
    LDA #OV_CLOSE : STA ov_action
    RTS

.lg_addr_lo FOR i, 0, LOG_ENTRIES - 1 : EQUB LO(LOG_BUF + i * LOG_LEN) : NEXT
.lg_addr_hi FOR i, 0, LOG_ENTRIES - 1 : EQUB HI(LOG_BUF + i * LOG_LEN) : NEXT
.lg_i       EQUB 0
.lg_left    EQUB 0
.lg_pos     EQUB 0
.lg_ch      EQUB 0
.lg_ww      EQUB 0
.lg_ww_pos  EQUB 0
.str_no_logs EQUS "Nothing logged yet", 0

\ =========================== MENU ===========================
\ The score so far (GameMenu.tsx) and a way back to the start
MN_ROW_H = 12
MN_Y0 = OV_Y0 + 8
MN_BTN_Y0 = OV_Y1 - 22
MN_BTN_Y1 = MN_BTN_Y0 + 14

.draw_menu
    JSR ov_panel
    LDA #MN_Y0 : STA st_y
    \ scouts, warbirds, cubus: points for each
    LDX #0
.dm_kills
    STX st_i
    LDA killed,X : STA wval : LDA #0 : STA wval+1
    LDA kill_points,X : JSR mul16x8
    LDA num : STA wval : LDA num+1 : STA wval+1
    LDX st_i
    LDA kill_label_lo,X : STA strp : LDA kill_label_hi,X : STA strp+1
    LDA #WHITE : JSR mn_row_value
    LDX st_i : INX : CPX #3 : BNE dm_kills
    \ time penalty
    JSR compute_score
    CLC : LDA elapsed : ADC #50 : STA num : LDA elapsed+1 : ADC #0 : STA num+1
    LDA #0 : STA num+2
    LDA #100 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : STA wval : LDA num+1 : STA wval+1
    STR str_time_penalty : JSR mn_label_yellow
    JSR format_u16 : JSR prefix_minus
    LDA st_y : STA gy : LDA #YELLOW : JSR ov_text_right
    JSR mn_next_row
    \ defeat penalty
    STR str_defeat_penalty : JSR mn_label_yellow
    STR str_na
    LDA game_state : CMP #GAME_DEFEAT : BNE dm_na
    STR str_minus_250
.dm_na
    LDA st_y : STA gy : LDA #YELLOW : JSR ov_text_right
    JSR mn_next_row
    \ total
    JSR mn_next_row
    LDA #WHITE : LDX score+1 : BPL dm_total_col
    LDA #RED
.dm_total_col
    STA st_enemies
    XY OV_IN_X0, 0 : LDA st_y : STA gy
    STR str_total_score : LDA st_enemies : JSR draw_text
    JSR format_score
    LDA st_y : STA gy : LDA st_enemies : JSR ov_text_right
    WRECT OV_IN_X0, MN_BTN_Y0, OV_IN_X1, MN_BTN_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    STR str_back_to_title : JMP draw_button

\ Label strp in colour A and value wval right aligned, then the next row
.mn_row_value
    PHA
    XY OV_IN_X0, 0 : LDA st_y : STA gy
    PLA : PHA : JSR draw_text
    JSR format_u16
    LDA st_y : STA gy : PLA : JSR ov_text_right
    \ fall through
.mn_next_row
    CLC : LDA st_y : ADC #MN_ROW_H : STA st_y
    RTS

.mn_label_yellow
    XY OV_IN_X0, 0 : LDA st_y : STA gy
    LDA #YELLOW : JMP draw_text

\ Put a '-' in front of numbuf unless it's 0
.prefix_minus
    LDA numbuf : CMP #'0' : BEQ pfx_done
    LDX #&FF
.pfx_end
    INX : LDA numbuf,X : BNE pfx_end
.pfx_shift
    LDA numbuf,X : STA numbuf+1,X : DEX : BPL pfx_shift
    LDA #'-' : STA numbuf
.pfx_done
    LDA #LO(numbuf) : STA strp : LDA #HI(numbuf) : STA strp+1
    RTS

.menu_click
    JSR ov_outside : BCS mc_done
    LDA hy : CMP #MN_BTN_Y0 : BCC mc_done
    CMP #MN_BTN_Y1 + 1 : BCS mc_done
    LDA #OV_TITLE : STA ov_action
.mc_done
    RTS

.kill_points    EQUB 5, 10, 50
.kill_label_lo  EQUB LO(str_scouts_destroyed), LO(str_warbirds_destroyed), LO(str_cubus_destroyed)
.kill_label_hi  EQUB HI(str_scouts_destroyed), HI(str_warbirds_destroyed), HI(str_cubus_destroyed)
.str_scouts_destroyed   EQUS "Scouts destroyed", 0
.str_warbirds_destroyed EQUS "Warbirds destroyed", 0
.str_cubus_destroyed    EQUS "Cubus destroyed", 0
.str_time_penalty       EQUS "Time penalty", 0
.str_defeat_penalty     EQUS "Defeat penalty", 0
.str_total_score        EQUS "Total score", 0
.str_na                 EQUS "n/a", 0
.str_minus_250          EQUS "-250", 0
.str_back_to_title      EQUS "BACK TO TITLE SCREEN", 0
