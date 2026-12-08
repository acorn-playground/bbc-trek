\ ---------------------------------------------------------------------------
\ Main game screen, drawn from the game state
\ ---------------------------------------------------------------------------

.draw_main_screen
    RECT 0, 0, 319, 255
    LDA #BLACK : JSR set_colour : JSR fill_rect
    JSR draw_background_stars
    JSR draw_scanner
    JSR draw_status_row
    JSR draw_scanner_buttons
    JSR draw_side_panel
    JMP draw_weapon_buttons

\ Sparse stars in the margins (panels are drawn over them)
.draw_background_stars
    LDA #60 : STA li
.dbs_loop
    JSR rand : STA gx : LDA #0 : STA gx+1
    JSR rand : AND #1 : BEQ dbs_x
    LDA gx : CMP #64 : BCS dbs_x        \ x 256-319
    INC gx+1
.dbs_x
    JSR rand : STA gy
    JSR rand : AND #3 : BEQ dbs_white
    LDA #RED : BNE dbs_col
.dbs_white
    LDA #WHITE
.dbs_col
    JSR set_colour
    JSR plot
    DEC li : BNE dbs_loop
    RTS

\ ---- Short range scanner ----
.draw_scanner
    WRECT SRS_X0, SRS_Y0, SRS_X1, SRS_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    \ every impaired object is about to be drawn as such
    LDX #63
.ds_seen
    LDA sensor_hit,X : BEQ ds_seen_next
    LDA #SENSOR_SEEN : STA sensor_hit,X
.ds_seen_next
    DEX : BPL ds_seen
    \ critically damaged sensors: nothing but static
    LDA #1 : STA scanner_static
    LDX #SYS_SENSORS : JSR system_ok : BCS ds_sensors_ok
    \ the static covers every byte inside, so just the border
    JSR draw_scanner_frame
    JMP scanner_static_draw
.ds_sensors_ok
    JSR draw_panel
    LDA #0 : STA scanner_static
    JSR draw_grid_lines
    LDA #63 : STA li
.ds_cell
    LDA li : JSR draw_cell_contents
    DEC li : BPL ds_cell
    RTS

\ The scanner's border alone
.draw_scanner_frame
    WRECT SRS_X0, SRS_Y0, SRS_X1, SRS_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    JSR wrect_to_g : JSR set_widget_colour : JMP frame_rect

\ Faint grid: every third pixel along each internal cell boundary
.draw_grid_lines
    LDA #0 : STA clip_x0 : STA clip_y0
    LDA #255 : STA clip_x1 : STA clip_y1
    \ fall through

\ ...only the dots inside clip_x0..clip_x1, clip_y0..clip_y1
.draw_grid_lines_clipped
    LDA #WHITE : JSR set_colour
    LDA #1 : STA lj
.ds_grid
    LDX lj
    LDA grid_x_lo,X : STA gx : LDA grid_x_hi,X : STA gx+1
    LDA #GRID_Y0 : STA gy
.ds_v
    JSR grid_plot
    CLC : LDA gy : ADC #3 : STA gy : CMP #SRS_Y1 : BCC ds_v
    LDX lj
    LDA grid_y,X : STA gy
    LDA #GRID_X0 : STA gx : LDA #0 : STA gx+1
.ds_h
    JSR grid_plot
    CLC : LDA gx : ADC #3 : STA gx : CMP #SRS_X1 : BCC ds_h
    INC lj : LDA lj : CMP #8 : BNE ds_grid
    RTS

\ Plot gx (low byte), gy if it's inside the clip rectangle
.grid_plot
    LDA gx : CMP clip_x0 : BCC gp_out
    CMP clip_x1 : BEQ gp_x_ok : BCS gp_out
.gp_x_ok
    LDA gy : CMP clip_y0 : BCC gp_out
    CMP clip_y1 : BEQ gp_in : BCS gp_out
.gp_in
    JMP plot
.gp_out
    RTS

\ Repaint just the part of the scanner inside clip_x0..x1, clip_y0..y1
\ (all within the grid): clear it, put back the grid dots, then redraw
\ the objects in every cell it touches.
.redraw_scanner_area
    LDA clip_x0 : STA gx : LDA clip_x1 : STA gx2 : LDA #0 : STA gx+1 : STA gx2+1
    LDA clip_y0 : STA gy : LDA clip_y1 : STA gy2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    JSR draw_grid_lines_clipped
    \ the range of cells covered
    LDA clip_x0 : JSR cell_of_x : STA rsa_c0
    LDA clip_x1 : JSR cell_of_x : STA rsa_c1
    LDA clip_y0 : SEC : SBC #GRID_Y0 : JSR cell_of_offset : STA rsa_r
    LDA clip_y1 : SEC : SBC #GRID_Y0 : JSR cell_of_offset : STA rsa_r1
.rsa_row
    LDA rsa_c0 : STA rsa_c
.rsa_col
    LDA rsa_r : ASL A : ASL A : ASL A : ORA rsa_c
    JSR draw_cell_contents
    LDA rsa_c : CMP rsa_c1 : INC rsa_c : BCC rsa_col
    LDA rsa_r : CMP rsa_r1 : INC rsa_r : BCC rsa_row
    RTS

\ A = column (0-7) of screen x A
.cell_of_x
    SEC : SBC #GRID_X0
    \ fall through
\ A = offset A / CELL, at most 7
.cell_of_offset
    LDX #0
.coo_loop
    CMP #CELL : BCC coo_done
    SBC #CELL : INX : CPX #7 : BNE coo_loop
.coo_done
    TXA
    RTS

.clip_x0 EQUB 0
.clip_x1 EQUB 255
.clip_y0 EQUB 0
.clip_y1 EQUB 255
.rsa_c   EQUB 0
.rsa_c0  EQUB 0
.rsa_c1  EQUB 0
.rsa_r   EQUB 0
.rsa_r1  EQUB 0

\ Clear the inside of sector A's cell and draw what's there
.draw_cell
    PHA
    JSR cell_interior_rect
    LDA #BLACK : JSR set_colour : JSR fill_rect
    PLA
    \ fall through

\ Draw the object in sector A (onto an empty cell)
.draw_cell_contents
    TAY
    LDA secmap,Y : BEQ dcc_empty
    JSR cell_sprite
    TYA : AND #7 : TAX : LDA cell_col,X : STA fcol
    TYA : LSR A : LSR A : LSR A : TAX : LDA grid_y,X : STA gy
    LDA #6 : STA wx0 : LDA #CELL : STA wy0
    TYA : PHA
    JSR blit_or
    PLA : TAY
    LDA sensor_hit,Y : BEQ dcc_empty
    TYA : JMP cell_static
.dcc_empty
    RTS

\ Sensor-impaired object in sector A: drop out random lines, add noise
.cell_static
    JSR cell_interior_rect
    LDA gy : STA cst_y : LDA gy2 : STA cst_y1
    LDA gx : STA cst_x : LDA gx+1 : STA cst_x+1
.cst_row
    LDA cst_y : STA gy : STA gy2
    JSR rand : CMP #80 : BCS cst_noise
    LDA #BLACK : JSR set_colour
    LDA cst_x : STA gx : LDA cst_x+1 : STA gx+1
    CLC : LDA gx : ADC #CELL - 2 : STA gx2 : LDA gx+1 : ADC #0 : STA gx2+1
    JSR hline
    JMP cst_next
.cst_noise
    CMP #200 : BCC cst_next
    LDA #WHITE : JSR set_colour
    JSR rand : AND #15 : CLC : ADC cst_x : STA gx : LDA cst_x+1 : ADC #0 : STA gx+1
    JSR plot
.cst_next
    INC cst_y : LDA cst_y : CMP cst_y1 : BCC cst_row : BEQ cst_row
    RTS

\ Bring the scanner up to date with the sensors: switch to or from full
\ static if they've crossed 20%, otherwise add static to newly impaired objects
.sync_scanner
    LDX #SYS_SENSORS : JSR system_ok
    LDA #0 : ROL A : EOR #1             \ 1 if the sensors are critical
    CMP scanner_static : BEQ sync_cells
    JMP draw_scanner
.sync_cells
    LDA scanner_static : BNE sync_done
    LDA #63 : STA sync_sector
.sync_cell
    LDX sync_sector
    LDA sensor_hit,X : CMP #SENSOR_NEW : BNE sync_next
    LDA #SENSOR_SEEN : STA sensor_hit,X
    TXA : JSR draw_cell
.sync_next
    DEC sync_sector : BPL sync_cell
.sync_done
    RTS
.sync_sector      EQUB 0
.scanner_static EQUB 0                  \ the scanner is showing full static

\ The whole grid as random white static (about one pixel in eight). A table
\ of 256 noise bytes is made first, then copied a character row at a time:
\ the grid's bytes in a character row are contiguous, 48 columns of 8 lines.
NOISE = SCRATCH + 256                   \ only used during galaxy generation
SS_LAST = GRID_Y0 + 8 * CELL - 1        \ the grid's last line
SS_ROW0 = GRID_Y0 DIV 8 : SS_ROW1 = SS_LAST DIV 8
.scanner_static_draw
    LDX #0
.ssd_table
    STX ss_count
    JSR rand : STA tmp+2 : JSR rand : AND tmp+2 : STA tmp+2
    JSR rand : AND tmp+2 : AND #&0F : STA tmp+2
    ASL A : ASL A : ASL A : ASL A : ORA tmp+2
    LDX ss_count : STA NOISE,X
    INX : BNE ssd_table
    LDA #SS_ROW0 : STA ss_count
.ss_crow
    LDX ss_count
    CLC : LDA charrow_lo,X : ADC #8 * (GRID_X0 DIV 4) : STA ptr
    LDA charrow_hi,X : ADC #0 : STA ptr+1
    \ the first and last character rows are only partly grid
    LDA #0 : STA ss_lo : LDA #7 : STA ss_hi
    CPX #SS_ROW0 : BNE ss_not_top
    LDA #GRID_Y0 AND 7 : STA ss_lo
.ss_not_top
    CPX #SS_ROW1 : BNE ss_not_bottom
    LDA #SS_LAST AND 7 : STA ss_hi
.ss_not_bottom
    LDA #0 : STA ss_end                 \ 256 bytes, then 128
.ss_half
    JSR rand : TAX                      \ where to start in the table
    LDY #0
    LDA ss_lo : BNE ss_part
    LDA ss_hi : CMP #7 : BNE ss_part
.ss_full
    LDA NOISE,X : STA (ptr),Y : INX
    INY : CPY ss_end : BNE ss_full
    BEQ ss_half_done
.ss_part
    TYA : AND #7 : CMP ss_lo : BCC ss_skip
    CMP ss_hi : BEQ ss_put : BCS ss_skip
.ss_put
    LDA NOISE,X : STA (ptr),Y
.ss_skip
    INX
    INY : CPY ss_end : BNE ss_part
.ss_half_done
    LDA ss_end : BNE ss_row_done
    INC ptr+1 : LDA #128 : STA ss_end : BNE ss_half
.ss_row_done
    INC ss_count : LDA ss_count : CMP #SS_ROW1 + 1 : BEQ ss_all_done : JMP ss_crow
.ss_all_done
    RTS

.ss_lo  EQUB 0
.ss_hi  EQUB 0
.ss_end EQUB 0
.ss_count EQUB 0
.cst_x  EQUW 0
.cst_y  EQUB 0
.cst_y1 EQUB 0

\ src = sprite for cell value A (Y preserved)
.cell_sprite
    CMP #CELL_ENEMY : BCS cs_enemy
    TAX
    LDA sprite_lo - 1,X : STA src       \ CELL_PLAYER/STAR/BASE = 1/2/3
    LDA sprite_hi - 1,X : STA src+1
    RTS
.cs_enemy
    AND #&7F : TAX
    \ fall through

\ src = sprite for enemy X (type and facing); Y preserved
.enemy_sprite
    LDA en_type,X : CMP #EN_CUBE : BEQ es_cube
    ASL A : ASL A : ASL A                \ type * 8 + facing
    ORA en_dir,X : TAX
    LDA ship_sprite_lo,X : STA src : LDA ship_sprite_hi,X : STA src+1
    RTS
.es_cube
    LDA #LO(spr_cube) : STA src : LDA #HI(spr_cube) : STA src+1
    RTS

\ gx..gx2, gy..gy2 = inside of sector A's cell (excluding grid lines)
.cell_interior_rect
    PHA : AND #7 : TAX
    CLC : LDA grid_x_lo,X : ADC #1 : STA gx : LDA grid_x_hi,X : ADC #0 : STA gx+1
    CLC : LDA gx : ADC #CELL - 2 : STA gx2 : LDA gx+1 : ADC #0 : STA gx2+1
    PLA : LSR A : LSR A : LSR A : TAX
    LDA grid_y,X : CLC : ADC #1 : STA gy : ADC #CELL - 2 : STA gy2
    RTS

\ Player, star, starbase (indexed by CELL_* - 1)
.sprite_lo  EQUB LO(spr_starship), LO(spr_star), LO(spr_starbase)
.sprite_hi  EQUB HI(spr_starship), HI(spr_star), HI(spr_starbase)
\ Scouts then warbirds, 8 facings each
.ship_sprite_lo
    FOR d, 0, 7 : EQUB LO(spr_scout_0 + d * SPRITE_BYTES) : NEXT
    FOR d, 0, 7 : EQUB LO(spr_warbird_0 + d * SPRITE_BYTES) : NEXT
.ship_sprite_hi
    FOR d, 0, 7 : EQUB HI(spr_scout_0 + d * SPRITE_BYTES) : NEXT
    FOR d, 0, 7 : EQUB HI(spr_warbird_0 + d * SPRITE_BYTES) : NEXT

\ ---- Status row: menu button, stardate, quadrant ----
MENU_X1 = SRS_X0 + 14
STATUS_TEXT_X = MENU_X1 + 6
.draw_status_row
    WRECT SRS_X0, STATUS_Y0, MENU_X1, STATUS_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    LDA #WHITE : JSR set_colour
    FOR k, 0, 2
        RECT SRS_X0 + 4, STATUS_Y0 + 4 + k * 3, SRS_X0 + 10, STATUS_Y0 + 4 + k * 3
        JSR hline
    NEXT
    \ fall through

\ Stardate and quadrant (redrawn when time passes or we move)
.draw_stardate
    RECT STATUS_TEXT_X, STATUS_Y0, SRS_X1, STATUS_Y1
    LDA #BLACK : JSR set_colour : JSR fill_rect
    XY STATUS_TEXT_X, STATUS_Y0 + 4
    STR str_stardate : LDA #WHITE : JSR draw_text
    JSR format_stardate : LDA #WHITE : JSR draw_text
    \ "Quadrant x,y", right aligned
    LDA pl_quad : AND #7 : ORA #'0' : STA str_quadrant + 9
    LDA pl_quad : LSR A : LSR A : LSR A : ORA #'0' : STA str_quadrant + 11
    LDA #LO(SRS_X1) : STA wx1 : LDA #HI(SRS_X1) : STA wx1+1
    LDA #STATUS_Y0 + 4 : STA gy
    STR str_quadrant : LDA #WHITE : JMP draw_text_right

\ ---- Scanner buttons ----
SCAN_BTN_W = (SRS_X1 - SRS_X0 + 1 - 6) DIV 3
LRS_BTN_X1 = SRS_X0 + SCAN_BTN_W - 1
.draw_scanner_buttons
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    WRECT SRS_X0, BTN_Y0, LRS_BTN_X1, BTN_Y1
    STR str_long_range : JSR draw_button
    WRECT SRS_X0 + SCAN_BTN_W + 3, BTN_Y0, SRS_X0 + 2 * SCAN_BTN_W + 2, BTN_Y1
    STR str_status : JSR draw_button
    WRECT SRS_X0 + 2 * (SCAN_BTN_W + 3), BTN_Y0, SRS_X1, BTN_Y1
    STR str_logs : JMP draw_button

\ ---- Side panel ----
.draw_side_panel
    WRECT SIDE_X0, SIDE_Y0, SIDE_X1, SIDE_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    JSR draw_ship_gauges
    JSR draw_shields
    WRECT SIDE_IN_X0, SHIELD_BTN_Y0, SIDE_IN_X0 + 51, SHIELD_BTN_Y1
    LDA #WHITE : STA wcol : STR str_transfer : JSR draw_button
    WRECT SIDE_IN_X1 - 51, SHIELD_BTN_Y0, SIDE_IN_X1, SHIELD_BTN_Y1
    STR str_equalize : JSR draw_button
    RECT SIDE_X0, SIDE_RULE_Y, SIDE_X1, SIDE_RULE_Y
    LDA #WHITE : JSR set_colour : JSR hline
    JSR draw_targets
    JSR draw_weapons_panel
    JMP draw_tabs

MACRO SIDE_GAUGES
    LDA #LO(SIDE_IN_X0) : STA gl_x0 : LDA #HI(SIDE_IN_X0) : STA gl_x0+1
    LDA #LO(SIDE_IN_X1) : STA gl_x1 : LDA #HI(SIDE_IN_X1) : STA gl_x1+1
ENDMACRO

\ Clear 13 lines from line A across the inside of the side panel
.clear_side_rows
    STA gy : CLC : ADC #12 : STA gy2
    LDA #LO(SIDE_IN_X0) : STA gx : LDA #HI(SIDE_IN_X0) : STA gx+1
    LDA #LO(SIDE_IN_X1) : STA gx2 : LDA #HI(SIDE_IN_X1) : STA gx2+1
    LDA #BLACK : JSR set_colour : JMP fill_rect

\ Hull, main energy, shield generators
.draw_ship_gauges
    SIDE_GAUGES
    LDA #GAUGE_HULL_Y : JSR clear_side_rows
    LDA #GAUGE_HULL_Y : STA wy0 : STR str_hull
    LDX #SYS_HULL : JSR load_system : JSR draw_gauge
    JSR draw_energy_gauge
    LDA #GAUGE_SHGEN_Y : JSR clear_side_rows
    LDA #GAUGE_SHGEN_Y : STA wy0 : STR str_shgen
    LDX #SYS_SHIELDGEN : JSR load_system : JMP draw_gauge

.draw_energy_gauge
    SIDE_GAUGES
    LDA #GAUGE_ENERGY_Y : JSR clear_side_rows
    LDA #GAUGE_ENERGY_Y : STA wy0 : STR str_energy
    LDA pl_energy : STA wval : LDA pl_energy+1 : STA wval+1
    LDA #LO(PLAYER_MAX_ENERGY) : STA wmax : LDA #HI(PLAYER_MAX_ENERGY) : STA wmax+1
    JMP draw_gauge

\ Shield percentages and the dial
.draw_shields
    RECT SIDE_IN_X0, SHIELDS_Y, SIDE_IN_X1, SHIELD_BTN_Y0 - 2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDX #3
.dsh_pct
    \ percentage = shield / 5
    STX li
    LDA pl_shield_lo,X : STA num : LDA pl_shield_hi,X : STA num+1 : LDA #0 : STA num+2
    LDA #5 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDX li : LDA num : STA shield_pct,X
    DEX : BPL dsh_pct

    LDX #0
.dsr_loop
    STX li
    LDA #LO(SIDE_IN_X0) : STA gx : LDA #HI(SIDE_IN_X0) : STA gx+1
    LDA shield_row_y,X : STA gy
    LDA shield_name_lo,X : STA strp : LDA shield_name_hi,X : STA strp+1
    LDA #WHITE : JSR draw_text
    LDX li
    LDA shield_pct,X : STA wval : LDA #0 : STA wval+1
    JSR format_u16
    LDX #&FF
.dsr_end
    INX : LDA numbuf,X : BNE dsr_end
    LDA #'%' : STA numbuf,X : LDA #0 : STA numbuf+1,X
    LDA #LO(SIDE_IN_X0 + 52) : STA wx1 : LDA #HI(SIDE_IN_X0 + 52) : STA wx1+1
    LDX li : LDA shield_row_y,X : STA gy
    LDA #WHITE : JSR draw_text_right
    LDX li : INX : CPX #4 : BNE dsr_loop
    JMP draw_dial

.shield_row_y   FOR i, 0, 3 : EQUB SHIELDS_Y + i * 11 : NEXT
.shield_name_lo EQUB LO(str_fore), LO(str_stbd), LO(str_aft), LO(str_port)
.shield_name_hi EQUB HI(str_fore), HI(str_stbd), HI(str_aft), HI(str_port)
.shield_pct     SKIP 4

\ Shield dial: four segments (fore, starboard, aft, port) of four rings.
\ Lowered shields are drawn dimmed.
.draw_dial
    LDA #0 : STA dial_q
.dd_quadrant
    LDA #0 : STA dial_ring
.dd_ring
    LDX dial_q : LDA shield_pct,X : STA tmp+2
    LDX dial_ring
    LDA tmp+2 : CMP ring_threshold,X
    BCC dd_unlit
    CPX #3 : BNE dd_lit
    LDA tmp+2 : BEQ dd_unlit             \ inner ring needs > 0
.dd_lit
    \ colour: inner rings warn when the shield is low
    LDA #WHITE
    CPX #2 : BCC dd_set                  \ outer two rings always white
    LDY tmp+2 : CPY #50 : BCS dd_set
    LDA #YELLOW
    CPX #3 : BNE dd_set
    CPY #25 : BCS dd_set
    LDA #RED
.dd_set
    LDY pl_raised : BNE dd_solid
    JSR set_dither50 : JMP dd_draw
.dd_solid
    JSR set_colour : JMP dd_draw
.dd_unlit
    LDA #WHITE : JSR set_dither25
.dd_draw
    JSR draw_dial_ring
    INC dial_ring : LDA dial_ring : CMP #4 : BNE dd_ring
    INC dial_q : LDA dial_q : CMP #4 : BNE dd_quadrant
    \ ship in the middle
    LDA #LO(spr_ship_small) : STA src : LDA #HI(spr_ship_small) : STA src+1
    LDA #(DIAL_CX - 7) DIV 4 : STA fcol
    LDA #DIAL_CY - 6 : STA gy
    LDA #4 : STA wx0 : LDA #13 : STA wy0
    JMP blit_or

.ring_threshold EQUB 75, 50, 25, 0

\ Plot ring dial_ring of segment dial_q in the current colour
.draw_dial_ring
    LDX dial_ring
    LDA dial_ring_lo,X : STA src : LDA dial_ring_hi,X : STA src+1
    LDA dial_ring_len,X : STA li
.ddr_loop
    LDY #0 : LDA (src),Y : STA tmp     \ dx
    INY : LDA (src),Y : STA tmp+1      \ dy
    \ rotate by quadrant: 0 (dx,dy) 1 (-dy,dx) 2 (-dx,-dy) 3 (dy,-dx)
    LDA dial_q : BEQ ddr_rot_done
    CMP #2 : BEQ ddr_rot2
    BCS ddr_rot3
    LDA tmp+1 : EOR #&FF : CLC : ADC #1 : LDX tmp : STA tmp : STX tmp+1
    JMP ddr_rot_done
.ddr_rot2
    LDA tmp : EOR #&FF : CLC : ADC #1 : STA tmp
    LDA tmp+1 : EOR #&FF : CLC : ADC #1 : STA tmp+1
    JMP ddr_rot_done
.ddr_rot3
    LDA tmp : EOR #&FF : CLC : ADC #1 : LDX tmp+1 : STX tmp : STA tmp+1
.ddr_rot_done
    \ gx = DIAL_CX + dx (signed), gy = DIAL_CY + dy
    LDA tmp : CLC : ADC #LO(DIAL_CX) : STA gx
    LDA #HI(DIAL_CX) : LDX tmp : BPL ddr_xpos
    SBC #0 : JMP ddr_xhi                 \ negative dx: high byte - 1 + carry
.ddr_xpos
    ADC #0
.ddr_xhi
    STA gx+1
    CLC : LDA tmp+1 : ADC #DIAL_CY : STA gy
    JSR plot
    CLC : LDA src : ADC #2 : STA src : BCC ddr_s
    INC src+1
.ddr_s
    DEC li : BNE ddr_loop
    RTS

.dial_q     EQUB 0
.dial_ring  EQUB 0

\ ---- Weapon targets ----
TARGET_BOX0 = 212                     \ sprite box x for each slot (byte aligned)
.draw_targets
    RECT SIDE_IN_X0, TARGETS_Y, SIDE_IN_X1, TARGETS_Y + TARGET_SIZE - 1
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA pl_targets : AND pl_targets+1 : AND pl_targets+2
    CMP #&FF : BNE dt_some
    \ "No targets selected", centred
    STR str_no_targets : JSR text_width : STA tmp+2
    SEC : LDA #LO(SIDE_IN_X0 + SIDE_IN_X1 + 1) : SBC tmp+2 : STA gx
    LDA #HI(SIDE_IN_X0 + SIDE_IN_X1 + 1) : SBC #0 : LSR A : STA gx+1
    ROR gx
    LDA #TARGETS_Y + 12 : STA gy
    STR str_no_targets
    LDA #WHITE : JMP draw_text
.dt_some
    LDX #0
.dt_slot
    STX li
    LDA pl_targets,X : CMP #&FF : BEQ dt_next
    JSR draw_target_brackets
    LDX li : LDA pl_targets,X : TAX
    JSR enemy_sprite
    LDX li
    LDA target_col,X : STA fcol
    LDA #TARGETS_Y + 4 : STA gy
    LDA #6 : STA wx0 : LDA #CELL : STA wy0
    JSR blit_or
    LDX li : LDA pl_targets,X : TAX : LDA en_sect,X : JSR format_xy
    LDX li
    CLC : LDA tb_x0_lo,X : ADC #2 : STA gx : LDA tb_x0_hi,X : ADC #0 : STA gx+1
    LDA #TARGETS_Y + 2 : STA gy
    LDA #YELLOW : JSR draw_text
.dt_next
    LDX li : INX : CPX #3 : BNE dt_slot
    RTS

\ Corner brackets on the TARGET_SIZE square of slot li
MACRO TB_H xa_lo, xa_hi, xb_lo, xb_hi, y
    LDX li
    LDA xa_lo,X : STA gx : LDA xa_hi,X : STA gx+1
    LDA xb_lo,X : STA gx2 : LDA xb_hi,X : STA gx2+1
    LDA #y : STA gy : JSR hline
ENDMACRO
MACRO TB_V xa_lo, xa_hi, y0, y1
    LDX li
    LDA xa_lo,X : STA gx : LDA xa_hi,X : STA gx+1
    LDA #y0 : STA gy : LDA #y1 : STA gy2 : JSR vline
ENDMACRO
TB_Y0 = TARGETS_Y
TB_Y1 = TARGETS_Y + TARGET_SIZE - 1
.draw_target_brackets
    LDA #WHITE : JSR set_colour
    TB_H tb_x0_lo, tb_x0_hi, tb_x0p5_lo, tb_x0p5_hi, TB_Y0
    TB_H tb_x0_lo, tb_x0_hi, tb_x0p5_lo, tb_x0p5_hi, TB_Y1
    TB_H tb_x1m5_lo, tb_x1m5_hi, tb_x1_lo, tb_x1_hi, TB_Y0
    TB_H tb_x1m5_lo, tb_x1m5_hi, tb_x1_lo, tb_x1_hi, TB_Y1
    TB_V tb_x0_lo, tb_x0_hi, TB_Y0, TB_Y0 + 5
    TB_V tb_x0_lo, tb_x0_hi, TB_Y1 - 5, TB_Y1
    TB_V tb_x1_lo, tb_x1_hi, TB_Y0, TB_Y0 + 5
    TB_V tb_x1_lo, tb_x1_hi, TB_Y1 - 5, TB_Y1
    RTS

MACRO SLOT_X offset, hi
    FOR i, 0, 2
        IF hi
            EQUB HI(TARGET_BOX0 - 4 + i * 36 + offset)
        ELSE
            EQUB LO(TARGET_BOX0 - 4 + i * 36 + offset)
        ENDIF
    NEXT
ENDMACRO
.tb_x0_lo   SLOT_X 0, FALSE
.tb_x0_hi   SLOT_X 0, TRUE
.tb_x0p5_lo SLOT_X 5, FALSE
.tb_x0p5_hi SLOT_X 5, TRUE
.tb_x1m5_lo SLOT_X TARGET_SIZE - 6, FALSE
.tb_x1m5_hi SLOT_X TARGET_SIZE - 6, TRUE
.tb_x1_lo   SLOT_X TARGET_SIZE - 1, FALSE
.tb_x1_hi   SLOT_X TARGET_SIZE - 1, TRUE
.target_col FOR i, 0, 2 : EQUB (TARGET_BOX0 + i * 36) DIV 4 : NEXT

\ ---- Phasers panel ----
POWER_BLOCK_W = 9
.draw_phasers_panel
    RECT SIDE_IN_X0, PHASER_Y, SIDE_IN_X1, LASER_Y + 12
    LDA #BLACK : JSR set_colour : JSR fill_rect
    XY SIDE_IN_X0, PHASER_Y
    STR str_phaser_energy : LDA #WHITE : JSR draw_text
    LDA pl_laser_power : STA wval : LDA pl_laser_power+1 : STA wval+1
    JSR format_u16
    LDA #LO(SIDE_IN_X1) : STA wx1 : LDA #HI(SIDE_IN_X1) : STA wx1+1
    LDA #PHASER_Y : STA gy
    LDA #WHITE : JSR draw_text_right
    \ 10 power blocks of 75
    LDA pl_laser_power : STA num : LDA pl_laser_power+1 : STA num+1 : LDA #0 : STA num+2
    LDA #75 : STA den : LDA #0 : STA den+1
    JSR div24x16 : LDA num : STA lj
    LDX #0
.dpp_block
    STX li
    LDA power_block_x_lo,X : STA gx : LDA power_block_x_hi,X : STA gx+1
    CLC : LDA gx : ADC #POWER_BLOCK_W - 1 : STA gx2
    LDA gx+1 : ADC #0 : STA gx2+1
    LDA #PHASER_Y + 9 : STA gy : LDA #PHASER_Y + 11 : STA gy2
    CPX lj : BCS dpp_off
    LDA #WHITE : JSR set_colour : JMP dpp_fill
.dpp_off
    LDA #WHITE : JSR set_dither25
.dpp_fill
    JSR fill_rect
    LDX li : INX : CPX #10 : BNE dpp_block

    SIDE_GAUGES
    LDA #TEMP_Y : STA wy0 : STR str_temperature
    LDA pl_laser_temp : STA wval : LDA pl_laser_temp+1 : STA wval+1
    LDA #LO(LASER_TEMP_MAX) : STA wmax : LDA #HI(LASER_TEMP_MAX) : STA wmax+1
    JSR draw_gauge
    LDA #LASER_Y : STA wy0 : STR str_status_g
    LDX #SYS_LASERS : JSR load_system : JMP draw_gauge

.power_block_x_lo FOR i, 0, 9 : EQUB LO(SIDE_IN_X0 + i * (POWER_BLOCK_W + 2)) : NEXT
.power_block_x_hi FOR i, 0, 9 : EQUB HI(SIDE_IN_X0 + i * (POWER_BLOCK_W + 2)) : NEXT

\ ---- Phasers / Torpedoes tabs ----
TAB_MID = (SIDE_X0 + SIDE_X1) DIV 2
.draw_tabs
    RECT SIDE_X0 + 1, TABS_Y0, SIDE_X1 - 1, TABS_Y0
    LDA #WHITE : JSR set_colour : JSR hline
    \ the active tab is white; the edge between them slants
    LDA #TABS_Y0 + 1 : STA gy
.dtb_row
    SEC : LDA gy : SBC #TABS_Y0 : LSR A : STA tmp+2
    SEC : LDA #LO(TAB_MID + 6) : SBC tmp+2 : STA dtb_split
    LDA #HI(TAB_MID + 6) : SBC #0 : STA dtb_split+1
    \ left part
    LDA #LO(SIDE_X0 + 1) : STA gx : LDA #HI(SIDE_X0 + 1) : STA gx+1
    LDA dtb_split : STA gx2 : LDA dtb_split+1 : STA gx2+1
    LDA weapons_tab : JSR tab_colour : JSR set_colour
    LDA gy : PHA : JSR hline : PLA : STA gy
    \ right part, with a one pixel gap
    CLC : LDA dtb_split : ADC #2 : STA gx : LDA dtb_split+1 : ADC #0 : STA gx+1
    LDA #LO(SIDE_X1 - 1) : STA gx2 : LDA #HI(SIDE_X1 - 1) : STA gx2+1
    LDA weapons_tab : EOR #1 : JSR tab_colour : JSR set_colour
    LDA gy : PHA : JSR hline : PLA : STA gy
    INC gy : LDA gy : CMP #SIDE_Y1 : BNE dtb_row
    XY SIDE_X0 + 14, TABS_Y0 + 4
    STR str_phasers_tab : LDA weapons_tab : EOR #1 : JSR tab_colour : JSR draw_text
    XY TAB_MID + 12, TABS_Y0 + 4
    STR str_torpedoes_tab : LDA weapons_tab : JMP tab_colour_text

\ A = WHITE if A is 0 (active), BLACK otherwise
.tab_colour
    BEQ tcol_white
    LDA #BLACK : RTS
.tcol_white
    LDA #WHITE : RTS
.tab_colour_text
    JSR tab_colour : JMP draw_text
.dtb_split EQUW 0

\ ---- Weapon buttons ----
WEAPON_BTN_W = 47
.draw_weapon_buttons
    LDA #RED : STA wcol
    LDA can_phasers : EOR #1 : STA wdis
    WRECT SIDE_X0, BTN_Y0, SIDE_X0 + WEAPON_BTN_W - 1, BTN_Y1
    STR str_phasers_btn : JSR draw_button
    LDA can_torpedoes : EOR #1 : STA wdis
    WRECT SIDE_X0 + WEAPON_BTN_W + 3, BTN_Y0, SIDE_X0 + 2 * WEAPON_BTN_W + 2, BTN_Y1
    STR str_torpedo_btn : JSR draw_button
    LDA #0 : STA wdis
    WRECT SIDE_X1 - 15, BTN_Y0, SIDE_X1, BTN_Y1
    STR str_empty : JSR draw_button
    \ bomb icon
    LDA #RED : JSR set_colour
    RECT SIDE_X1 - 10, BTN_Y0 + 6, SIDE_X1 - 5, BTN_Y0 + 11 : JSR fill_rect
    RECT SIDE_X1 - 9, BTN_Y0 + 5, SIDE_X1 - 6, BTN_Y0 + 12 : JSR fill_rect
    LDA #YELLOW : JSR set_colour
    RECT SIDE_X1 - 6, BTN_Y0 + 3, SIDE_X1 - 4, BTN_Y0 + 3 : JMP hline

