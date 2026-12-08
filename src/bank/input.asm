\ ---------------------------------------------------------------------------
\ Game loop and mouse input: click regions per UI mode, dragging the ship
\ for impulse moves, and the timed warning tip over the button row.
\ ---------------------------------------------------------------------------
UI_MAIN = 0 : UI_LRS = 1 : UI_POPOVER = 2 : UI_GAMEOVER = 3
UI_STATUS = 4 : UI_LOGS = 5 : UI_MENU = 6 : UI_SELFDESTRUCT = 7 : UI_TITLE = 8

\ Start up on the title screen
.game_main
    LDA #0 : STA game_started : STA game_state
.go_title
    LDX #&FF : TXS
    LDA #0 : STA drag_on : STA tip_timer
    LDA #UI_TITLE : STA ui_mode
    CALL_B draw_title
    JMP gm_start

.start_game
    LDX #&FF : TXS
    JSR new_game
    JSR build_secmap
    LDA #UI_MAIN : STA ui_mode
    LDA #0 : STA drag_on : STA tip_timer : STA old_buttons
    STA game_state : STA log_head : STA log_count
    LDA #TAB_PHASERS : STA weapons_tab
    JSR clear_sensor_hits
    JSR begin_player_turn
    LDA #1 : STA game_started
.continue_game
    LDX #&FF : TXS
    LDA #UI_MAIN : STA ui_mode
    JSR draw_main_screen
.gm_start
    JSR pointer_show
.gm_loop
    JSR wait_frame
    LDA tip_timer : CMP #1 : BNE gm_tip
    JSR pointer_hide : JSR tip_tick : JSR pointer_show
    JMP gm_tipped
.gm_tip
    JSR tip_tick
.gm_tipped
    JSR pointer_moved : BEQ gm_still
    JSR pointer_hide
    LDA drag_on : BEQ gm_show
    JSR drag_track
.gm_show
    JSR pointer_show
.gm_still
    JSR read_buttons
    LDA old_buttons : EOR #&FF : AND buttons : AND #1 : BEQ gm_no_press
    JSR snapshot_mouse
    JSR pointer_hide
    JSR dispatch_click
    JSR pointer_show
.gm_no_press
    LDA buttons : EOR #&FF : AND old_buttons : AND #1 : BEQ gm_no_release
    LDA drag_on : BEQ gm_no_release
    JSR snapshot_mouse
    JSR pointer_hide
    JSR drag_end
    JSR pointer_show
.gm_no_release
    LDA buttons : STA old_buttons
    JMP gm_loop

.snapshot_mouse
    SEI
    LDA mouse_x : STA hx : LDA mouse_x+1 : STA hx+1
    LDA mouse_y : STA hy
    CLI
    RTS

\ Find the region under hx,hy in the table for ui_mode and call its handler.
\ Region entries: x0 (2), y0, x1 (2), y1, handler (2); &FF ends the table,
\ followed by the handler for clicks outside every region.
.dispatch_click
    LDX ui_mode
    LDA region_tables_lo,X : STA src : LDA region_tables_hi,X : STA src+1
.dc_entry
    LDY #0 : LDA (src),Y : CMP #&FF : BEQ dc_outside
    \ hx >= x0
    LDA hx : CMP (src),Y : INY : LDA hx+1 : SBC (src),Y : BCC dc_next
    \ hy >= y0
    INY : LDA hy : CMP (src),Y : BCC dc_next
    \ x1 >= hx
    INY : LDA (src),Y : CMP hx : INY : LDA (src),Y : SBC hx+1 : BCC dc_next
    \ y1 >= hy
    INY : LDA (src),Y : CMP hy : BCC dc_next
    INY : LDA (src),Y : STA dc_jump+1
    INY : LDA (src),Y : STA dc_jump+2
.dc_jump
    JMP &FFFF
.dc_next
    CLC : LDA src : ADC #8 : STA src : BCC dc_entry
    INC src+1 : JMP dc_entry
.dc_outside
    INY : LDA (src),Y : STA dc_jump+1
    INY : LDA (src),Y : STA dc_jump+2
    JMP dc_jump

.region_tables_lo EQUB LO(main_regions), LO(overlay_regions), LO(popover_regions), LO(overlay_regions)
                  EQUB LO(overlay_regions), LO(overlay_regions), LO(overlay_regions)
                  EQUB LO(overlay_regions), LO(overlay_regions)
.region_tables_hi EQUB HI(main_regions), HI(overlay_regions), HI(popover_regions), HI(overlay_regions)
                  EQUB HI(overlay_regions), HI(overlay_regions), HI(overlay_regions)
                  EQUB HI(overlay_regions), HI(overlay_regions)

.main_regions
    REGION GRID_X0, GRID_Y0, GRID_X0 + 8 * CELL - 1, GRID_Y0 + 8 * CELL - 1, scanner_click
    REGION SRS_X0, BTN_Y0, LRS_BTN_X1, BTN_Y1, open_lrs
    REGION SRS_X0 + SCAN_BTN_W + 3, BTN_Y0, SRS_X0 + 2 * SCAN_BTN_W + 2, BTN_Y1, open_status
    REGION SRS_X0 + 2 * (SCAN_BTN_W + 3), BTN_Y0, SRS_X1, BTN_Y1, open_logs
    REGION SRS_X0, STATUS_Y0, MENU_X1, STATUS_Y1, open_menu
    REGION DIAL_CX - DIAL_R_OUTER, DIAL_CY - DIAL_R_OUTER, DIAL_CX + DIAL_R_OUTER, DIAL_CY + DIAL_R_OUTER, dial_click
    REGION SIDE_IN_X0, SHIELD_BTN_Y0, SIDE_IN_X0 + 51, SHIELD_BTN_Y1, transfer_click
    REGION SIDE_IN_X1 - 51, SHIELD_BTN_Y0, SIDE_IN_X1, SHIELD_BTN_Y1, equalize_click
    REGION TARGET_BOX0 - 4, TARGETS_Y, TARGET_BOX0 - 4 + 2 * 36 + TARGET_SIZE - 1, TARGETS_Y + TARGET_SIZE - 1, target_slot_click
    REGION SIDE_IN_X0, PHASER_Y + 7, SIDE_IN_X1, PHASER_Y + 13, power_click
    REGION SIDE_X0, TABS_Y0, SIDE_X1, SIDE_Y1, tabs_click
    REGION SIDE_X0, BTN_Y0, SIDE_X0 + WEAPON_BTN_W - 1, BTN_Y1, phasers_click
    REGION SIDE_X0 + WEAPON_BTN_W + 3, BTN_Y0, SIDE_X0 + 2 * WEAPON_BTN_W + 2, BTN_Y1, torpedo_click
    REGION SIDE_X1 - 15, BTN_Y0, SIDE_X1, BTN_Y1, open_self_destruct
    EQUB &FF : EQUW do_nothing
.popover_regions
    EQUB &FF : EQUW popover_click
.overlay_regions
    EQUB &FF : EQUW overlay_click

\ ---- Screens in bank B: status, logs, menu ----
.open_lrs
    LDA #UI_LRS : STA ui_mode
    CALL_B draw_lrs
    RTS
.open_status
    LDA #UI_STATUS : STA ui_mode
    CALL_B draw_status
    RTS
.open_logs
    LDA #UI_LOGS : STA ui_mode
    CALL_B draw_logs
    RTS
.open_menu
    LDA #UI_MENU : STA ui_mode
    CALL_B draw_menu
    RTS
.open_self_destruct
    LDA #UI_SELFDESTRUCT : STA ui_mode
    CALL_B draw_self_destruct
    RTS

\ Pass the click to the screen's handler in bank B, then do what it says
.overlay_click
    LDY ui_mode
    LDX ov_click_lo,Y : LDA ov_click_hi,Y : TAY
    JSR call_bank_b
    LDA ov_action : BEQ oc_done
    CMP #OV_NEW_GAME : BNE oc_not_new
    JMP start_game
.oc_not_new
    CMP #OV_CONTINUE : BNE oc_not_continue
    JMP continue_game
.oc_not_continue
    CMP #OV_TITLE : BNE oc_not_title
    JMP go_title
.oc_not_title
    CMP #OV_GAMEOVER : BNE oc_not_over
    JMP after_turn                      \ game_state says it's over
.oc_not_over
    LDX #UI_MAIN : STX ui_mode
    CMP #OV_WARP : BEQ oc_warp
    PHA
    JSR draw_scanner
    PLA : CMP #OV_REPAIR : BNE oc_done
    LDA ov_time : STA wval : LDA ov_time+1 : STA wval+1
    JSR repair_action
    JSR draw_side_panel
    JMP after_turn
.oc_warp
    \ the warp clears the grid itself, so just the scanner's border
    JSR draw_scanner_frame
    CALL_B warp_animation
    JSR warp_execute
    JSR draw_scanner
    JSR draw_targets
    JSR draw_stardate
    JSR warp_first_turn
    JMP after_turn
.oc_done
    RTS

\ Bank B click handlers by ui_mode (0 and 2-3 are handled in bank A)
.ov_click_lo EQUB 0, LO(lrs_click), 0, LO(gameover_click), LO(status_click), LO(logs_click)
            EQUB LO(menu_click), LO(self_destruct_click), LO(title_click)
.ov_click_hi EQUB 0, HI(lrs_click), 0, HI(gameover_click), HI(status_click), HI(logs_click)
            EQUB HI(menu_click), HI(self_destruct_click), HI(title_click)

.do_nothing
    RTS

\ A = sector under hx,hy (clamped to the grid)
.sector_at_mouse
    LDA hx+1 : BNE sam_right
    LDA hx : SEC : SBC #GRID_X0 : BCS sam_x
    LDA #0
.sam_x
    LDX #0
.sam_div_x
    CMP #CELL : BCC sam_x_done
    SBC #CELL : INX : CPX #7 : BNE sam_div_x
.sam_x_done
    STX tmp+2
    LDA hy : SEC : SBC #GRID_Y0 : BCS sam_y
    LDA #0
.sam_y
    LDX #0
.sam_div_y
    CMP #CELL : BCC sam_y_done
    SBC #CELL : INX : CPX #7 : BNE sam_div_y
.sam_y_done
    TXA : ASL A : ASL A : ASL A : ORA tmp+2
    RTS
.sam_right
    LDX #7 : JMP sam_x_done

\ ---- Short range scanner: pick up the ship to move it ----
.scanner_click
    LDX #SYS_SENSORS : JSR system_ok : BCS sc_can_see
    RTS                                 \ the scanner is showing static
.sc_can_see
    JSR sector_at_mouse : TAY
    LDA secmap,Y : CMP #CELL_PLAYER : BNE sc_other
    LDA #1 : STA drag_on
    LDA #&FF : STA drag_cell
    JMP drag_track
.sc_other
    LDA secmap,Y : BPL sc_not_enemy
    AND #&7F : TAX
    JMP open_enemy_popover
.sc_not_enemy
    CMP #CELL_BASE : BNE sc_nothing
    TYA : JMP open_base_popover
.sc_nothing
    RTS

\ Highlight the cell under the pointer while dragging (XOR, so it's undone
\ by drawing it again)
.drag_track
    JSR snapshot_mouse
    JSR sector_at_mouse
    CMP drag_cell : BEQ dt_same
    PHA
    LDA drag_cell : JSR drag_highlight
    PLA : STA drag_cell
    JMP drag_highlight
.dt_same
    RTS

.drag_highlight
    CMP #&FF : BEQ dh_none
    CMP pl_sect : BEQ dh_none
    PHA
    JSR cell_interior_rect
    LDA #WHITE : JSR set_dither50
    LDA #&80 : STA fill_xor : JSR frame_rect : LDA #0 : STA fill_xor
    \ ghost of the ship
    LDA #LO(spr_starship) : STA src : LDA #HI(spr_starship) : STA src+1
    PLA : PHA : AND #7 : TAX : LDA cell_col,X : STA fcol
    PLA : LSR A : LSR A : LSR A : TAX : LDA grid_y,X : STA gy
    LDA #6 : STA wx0 : LDA #CELL : STA wy0
    JMP blit_xor
.dh_none
    RTS

.drag_end
    LDA drag_cell : JSR drag_highlight
    LDA #0 : STA drag_on
    LDA drag_cell : CMP pl_sect : BEQ de_done
    JSR impulse_to : BCC de_done
    LDA imp_from : JSR draw_cell
    LDA pl_sect : JSR draw_cell
    JSR end_turn
    JMP after_turn
.de_done
    RTS

\ Refresh the parts of the screen that change every turn, and see if the
\ game is over
.after_turn
    LDA game_state : BEQ at_playing
    LDA #UI_GAMEOVER : STA ui_mode
    CALL_B show_game_over
    RTS
.at_playing
    JSR sync_scanner                    \ sensors may have failed or been repaired
    JSR draw_stardate
    JSR draw_energy_gauge
    JSR draw_weapons_panel
    JSR draw_targets
    JMP draw_weapon_buttons

\ After each of our shots: energy, weapons and targets
.redraw_after_shot
    JSR draw_energy_gauge
    JSR draw_weapons_panel
    JMP draw_targets

\ After each enemy shot: everything it can have damaged
.redraw_after_hit
    JSR draw_ship_gauges
    JSR draw_shields
    JMP draw_weapons_panel

\ ---- Tip: a message over the button row for two seconds ----
TIP_FRAMES = 100

\ Show the message at strp in colour A
.show_tip
    STA wcol
    LDA #0 : STA wdis
    WRECT SRS_X0, BTN_Y0, SIDE_X1, BTN_Y1
    JSR draw_panel
    \ centred: wider than 256 pixels, so not draw_button
    JSR text_width : LSR A : STA tmp+2
    SEC : LDA #LO((SRS_X0 + SIDE_X1 + 1) DIV 2) : SBC tmp+2 : STA gx
    LDA #HI((SRS_X0 + SIDE_X1 + 1) DIV 2) : SBC #0 : STA gx+1
    LDA #BTN_Y0 + 4 : STA gy
    LDA wcol : JSR draw_text
    LDA #TIP_FRAMES : STA tip_timer
    RTS

\ Count down the tip; put the buttons back when it ends (the caller makes
\ sure the pointer is hidden when tip_timer is 1)
.tip_tick
    LDA tip_timer : BEQ tt_done
    DEC tip_timer : BNE tt_done
    RECT SRS_X0, BTN_Y0, SIDE_X1, BTN_Y1
    LDA #BLACK : JSR set_colour : JSR fill_rect
    JSR draw_scanner_buttons
    JMP draw_weapon_buttons
.tt_done
    RTS

.ui_mode     EQUB 0
.drag_on     EQUB 0
.drag_cell   EQUB 0
.tip_timer   EQUB 0
.old_buttons EQUB 0
