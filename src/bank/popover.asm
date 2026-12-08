\ ---------------------------------------------------------------------------
\ Enemy details popover (overlays/GameObjectPopover.tsx, EnemyDetails.tsx):
\ shown beside the enemy, with its gauges and targeting buttons.
\ ---------------------------------------------------------------------------
POP_W = 101
POP_H = 76
POP_H_BASE = 112
POP_ENEMY = 0 : POP_BASE = 1

.open_enemy_popover
    STX pop_enemy
    LDA en_sect,X : STA pop_sect
    LDA #POP_ENEMY : STA pop_kind
    LDA #POP_H : STA pop_h
    JSR place_popover
    JMP draw_enemy_popover

\ Starbase in sector A
.open_base_popover
    STA pop_sect
    LDA #POP_BASE : STA pop_kind
    LDA #POP_H_BASE : STA pop_h
    JSR place_popover
    JMP draw_base_popover

\ pop_x, pop_y: beside sector pop_sect, kept inside the scanner
.place_popover
    LDA #UI_POPOVER : STA ui_mode
    \ to the right of the cell if there's room, otherwise to the left
    LDA pop_sect : AND #7 : TAX
    CPX #4 : BCS oep_left
    LDA grid_x_lo,X : CLC : ADC #CELL + 3
    CMP #SRS_X1 - POP_W - 2 : BCC oep_x
    LDA #SRS_X1 - POP_W - 2 : JMP oep_x
.oep_left
    LDA grid_x_lo,X : SEC : SBC #POP_W + 3
    BCC oep_min
    CMP #SRS_X0 + 3 : BCS oep_x
.oep_min
    LDA #SRS_X0 + 3
.oep_x
    STA pop_x
    \ vertically centred on the cell
    LDA pop_h : LSR A : STA tmp
    LDA pop_sect : LSR A : LSR A : LSR A : TAX
    LDA grid_y,X : CLC : ADC #CELL / 2 : SEC : SBC tmp
    BCC oep_top
    CMP #GRID_Y0 + 2 : BCS oep_y_low
.oep_top
    LDA #GRID_Y0 + 2
.oep_y_low
    STA pop_y
    \ y + h must stay above the bottom of the scanner
    CLC : ADC pop_h : CMP #SRS_Y1 - 2 : BCC oep_y
    LDA #SRS_Y1 - 2 : SEC : SBC pop_h : STA pop_y
.oep_y
    RTS

.draw_enemy_popover
    LDA pop_x : STA wx0 : CLC : ADC #POP_W - 1 : STA wx1
    LDA #0 : STA wx0+1 : STA wx1+1
    LDA pop_y : STA wy0 : CLC : ADC #POP_H - 1 : STA wy1
    LDA #RED : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    \ title
    LDA pop_x : CLC : ADC #4 : STA gx : LDA #0 : STA gx+1
    LDA pop_y : CLC : ADC #4 : STA gy
    LDX pop_enemy : LDY en_type,X
    LDA enemy_name_lo,Y : STA strp : LDA enemy_name_hi,Y : STA strp+1
    LDA #RED : JSR draw_text
    \ position, right aligned
    LDX pop_enemy : LDA en_sect,X : JSR format_xy
    LDA pop_x : CLC : ADC #POP_W - 5 : STA wx1 : LDA #0 : STA wx1+1
    LDA pop_y : CLC : ADC #4 : STA gy
    LDA #WHITE : JSR draw_text_right
    \ gauges (unreadable if the sensors can't see it properly)
    LDX pop_enemy : LDY en_sect,X : LDA sensor_hit,Y : STA gauge_broken
    LDA pop_x : CLC : ADC #4 : STA gl_x0 : LDA #0 : STA gl_x0+1
    LDA pop_x : CLC : ADC #POP_W - 5 : STA gl_x1 : LDA #0 : STA gl_x1+1
    LDX pop_enemy : LDY en_type,X
    LDA en_hull_lo,X : STA wval : LDA en_hull_hi,X : STA wval+1
    LDA enemy_hull_lo,Y : STA wmax : LDA enemy_hull_hi,Y : STA wmax+1
    LDA pop_y : CLC : ADC #15 : STA wy0 : STR str_hull : JSR draw_gauge
    LDX pop_enemy : LDY en_type,X
    LDA en_shield_lo,X : STA wval : LDA en_shield_hi,X : STA wval+1
    LDA enemy_shield_lo,Y : STA wmax : LDA enemy_shield_hi,Y : STA wmax+1
    LDA pop_y : CLC : ADC #30 : STA wy0 : STR str_shields : JSR draw_gauge
    LDX pop_enemy : LDY en_type,X
    LDA enemy_energy_lo,Y : STA wval : STA wmax
    LDA enemy_energy_hi,Y : STA wval+1 : STA wmax+1
    LDA pop_y : CLC : ADC #45 : STA wy0 : STR str_phaser_energy : JSR draw_gauge
    LDA #0 : STA gauge_broken
    JMP draw_popover_buttons

\ Buttons: [Add target][x2][x3], or [Add target][Remove] if already targeted
POP_BTN_Y = POP_H - 17
.draw_popover_buttons
    JSR pop_button_state
    LDA #WHITE : STA wcol
    LDA pop_y : CLC : ADC #POP_BTN_Y : STA wy0 : ADC #13 : STA wy1
    LDA pop_x : CLC : ADC #4 : STA wx0 : LDA #0 : STA wx0+1 : STA wx1+1
    LDA pop_targeted : BNE dpb_targeted
    LDA wx0 : CLC : ADC #50 : STA wx1
    LDA pop_can_add : EOR #1 : STA wdis
    STR str_add_target : JSR draw_button
    LDA wx1 : CLC : ADC #4 : STA wx0 : ADC #17 : STA wx1
    LDA pop_can_x2 : EOR #1 : STA wdis
    STR str_x2 : JSR draw_button
    LDA wx1 : CLC : ADC #4 : STA wx0 : ADC #17 : STA wx1
    LDA pop_can_x3 : EOR #1 : STA wdis
    STR str_x3 : JMP draw_button
.dpb_targeted
    LDA wx0 : CLC : ADC #50 : STA wx1
    LDA pop_can_add : EOR #1 : STA wdis
    STR str_add_target : JSR draw_button
    LDA wx1 : CLC : ADC #3 : STA wx0 : LDA pop_x : CLC : ADC #POP_W - 5 : STA wx1
    LDA #0 : STA wdis
    STR str_remove : JMP draw_button

\ Work out which buttons apply
.pop_button_state
    LDA #0 : STA pop_targeted : STA pop_can_add : STA pop_can_x2 : STA pop_can_x3
    LDX #2
.pbs_t
    LDA pl_targets,X : CMP pop_enemy : BNE pbs_tn
    INC pop_targeted
.pbs_tn
    DEX : BPL pbs_t
    JSR can_add_target : BCC pbs_done
    INC pop_can_add
    JSR target_count : CMP #2 : BCS pbs_done
    INC pop_can_x2
    CMP #0 : BNE pbs_done
    INC pop_can_x3
.pbs_done
    RTS

\ Clicks while the popover is open
.popover_click
    LDA pop_kind : BEQ pc_enemy
    JMP base_popover_click
.pc_enemy
    \ outside: close
    LDA hx+1 : BNE pc_close
    LDA hx : CMP pop_x : BCC pc_close
    SEC : SBC pop_x : CMP #POP_W : BCS pc_close
    STA pop_rel_x                       \ x within the popover
    LDA hy : CMP pop_y : BCC pc_close
    SEC : SBC pop_y : CMP #POP_H : BCS pc_close
    CMP #POP_BTN_Y - 3 : BCC pc_nothing \ above the buttons (with some slack)
    JSR pop_button_state
    LDA pop_rel_x
    LDX pop_targeted : BNE pc_targeted_row
    CMP #4 + 52 : BCC pc_add
    CMP #4 + 73 : BCC pc_x2
    LDA pop_can_x3 : BEQ pc_nothing
    LDA #3 : BNE pc_target
.pc_x2
    LDA pop_can_x2 : BEQ pc_nothing
    LDA #2 : BNE pc_target
.pc_targeted_row
    CMP #4 + 52 : BCS pc_remove
.pc_add
    LDA pop_can_add : BEQ pc_nothing
    LDA #1
.pc_target
    LDX pop_enemy : JSR add_target
    JMP pc_done_targets
.pc_remove
    LDX pop_enemy : JSR remove_enemy_targets
.pc_done_targets
    JSR draw_targets
    JSR draw_weapon_buttons
.pc_close
    JMP close_popover
.pc_nothing
    RTS

\ Put back just the part of the scanner the popover covered
.close_popover
    LDA #UI_MAIN : STA ui_mode
    LDX #SYS_SENSORS : JSR system_ok : BCS cp_partial
    JMP draw_scanner                    \ static everywhere: redraw it all
.cp_partial
    LDA pop_x : STA clip_x0 : CLC : ADC #POP_W - 1 : STA clip_x1
    LDA pop_y : STA clip_y0 : CLC : ADC pop_h : SEC : SBC #1 : STA clip_y1
    JMP redraw_scanner_area

.pop_enemy      EQUB 0
.pop_sect       EQUB 0
.pop_kind       EQUB 0
.pop_h          EQUB 0
.pop_x          EQUB 0
.pop_y          EQUB 0
.pop_targeted   EQUB 0
.pop_can_add    EQUB 0
.pop_can_x2     EQUB 0
.pop_can_x3     EQUB 0
.pop_rel_x      EQUB 0

.enemy_name_lo   EQUB LO(str_scout), LO(str_warbird), LO(str_cubus)
.enemy_name_hi   EQUB HI(str_scout), HI(str_warbird), HI(str_cubus)
.enemy_energy_lo EQUB LO(750), LO(1500), LO(4500)
.enemy_energy_hi EQUB HI(750), HI(1500), HI(4500)
.str_scout      EQUS "Scout", 0
.str_warbird    EQUS "Warbird", 0
.str_cubus      EQUS "Cubus", 0
.str_shields    EQUS "Shields", 0
.str_add_target EQUS "Add target", 0
.str_x2         EQUS "x2", 0
.str_x3         EQUS "x3", 0
.str_remove     EQUS "Remove", 0

\ ---- Starbase details (StarbaseDetails.tsx) ----
BASE_BTN_Y = POP_H_BASE - 17

.draw_base_popover
    JSR update_docking_state
    LDA pop_x : STA wx0 : CLC : ADC #POP_W - 1 : STA wx1
    LDA #0 : STA wx0+1 : STA wx1+1
    LDA pop_y : STA wy0 : CLC : ADC #POP_H_BASE - 1 : STA wy1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    \ "Starbase <greek letter>"
    LDA pop_x : CLC : ADC #4 : STA gx : LDA #0 : STA gx+1
    LDA pop_y : CLC : ADC #4 : STA gy
    STR str_starbase : LDA #RED : JSR draw_text
    LDX quad_base
    LDA greek_lo,X : STA strp : LDA greek_hi,X : STA strp+1
    LDA #RED : JSR draw_text
    \ gauges
    LDA pop_x : CLC : ADC #4 : STA gl_x0 : LDA #0 : STA gl_x0+1
    LDA pop_x : CLC : ADC #POP_W - 5 : STA gl_x1 : LDA #0 : STA gl_x1+1
    LDA pop_y : CLC : ADC #15 : STA wy0 : STR str_hull : VAL 3000, 3000 : JSR draw_gauge
    LDA pop_y : CLC : ADC #30 : STA wy0 : STR str_shields : VAL 6000, 6000 : JSR draw_gauge
    LDX quad_base
    LDA base_energy_lo,X : STA wval : LDA base_energy_hi,X : STA wval+1
    LDA #LO(10000) : STA wmax : LDA #HI(10000) : STA wmax+1
    LDA pop_y : CLC : ADC #45 : STA wy0 : STR str_phaser_energy : JSR draw_gauge
    LDX quad_base
    LDA base_torps,X : STA wval : LDA #0 : STA wval+1
    LDA #100 : STA wmax : LDA #0 : STA wmax+1
    LDA pop_y : CLC : ADC #60 : STA wy0 : STR str_torpedoes_tab : JSR draw_gauge
    \ why we can't dock
    LDA pop_x : CLC : ADC #4 : STA gx : LDA #0 : STA gx+1
    LDA pop_y : CLC : ADC #76 : STA gy
    LDX #SYS_COMMS : JSR system_ok : BCS dbp_comms_ok
    STR str_comms_dock1 : LDA #RED : JSR draw_text
    LDA pop_x : CLC : ADC #4 : STA gx : LDA #0 : STA gx+1
    LDA pop_y : CLC : ADC #85 : STA gy
    STR str_comms_dock2 : LDA #RED : JSR draw_text
    JMP dbp_button
.dbp_comms_ok
    LDA can_dock : ORA pl_docked : BNE dbp_button
    STR str_dock_hint1 : LDA #YELLOW : JSR draw_text
    LDA pop_x : CLC : ADC #4 : STA gx : LDA #0 : STA gx+1
    LDA pop_y : CLC : ADC #85 : STA gy
    STR str_dock_hint2 : LDA #YELLOW : JSR draw_text
.dbp_button
    LDA pop_x : CLC : ADC #4 : STA wx0 : ADC #POP_W - 9 : STA wx1
    LDA #0 : STA wx0+1 : STA wx1+1
    LDA pop_y : CLC : ADC #BASE_BTN_Y : STA wy0 : ADC #13 : STA wy1
    LDA #WHITE : STA wcol
    LDA pl_docked : BEQ dbp_dock
    LDA #0 : STA wdis
    STR str_undock : JMP draw_button
.dbp_dock
    LDA can_dock : EOR #1 : STA wdis
    STR str_dock : JMP draw_button

.base_popover_click
    \ outside: close
    LDA hx+1 : BNE bpc_close
    LDA hx : CMP pop_x : BCC bpc_close
    SEC : SBC pop_x : CMP #POP_W : BCS bpc_close
    LDA hy : CMP pop_y : BCC bpc_close
    SEC : SBC pop_y : CMP #POP_H_BASE : BCS bpc_close
    CMP #BASE_BTN_Y - 3 : BCC bpc_nothing
    JSR close_popover
    LDA pl_docked : BEQ bpc_dock
    JSR undock
    JMP draw_weapon_buttons
.bpc_dock
    LDA can_dock : BEQ bpc_nothing
    JSR dock
    JSR draw_side_panel
    JMP after_turn
.bpc_close
    JMP close_popover
.bpc_nothing
    RTS

.greek_lo
    EQUB LO(str_alpha), LO(str_beta), LO(str_gamma), LO(str_delta), LO(str_epsilon)
    EQUB LO(str_zeta), LO(str_eta), LO(str_theta), LO(str_iota)
.greek_hi
    EQUB HI(str_alpha), HI(str_beta), HI(str_gamma), HI(str_delta), HI(str_epsilon)
    EQUB HI(str_zeta), HI(str_eta), HI(str_theta), HI(str_iota)
.str_starbase   EQUS "Starbase ", 0
.str_alpha      EQUS "Alpha", 0
.str_beta       EQUS "Beta", 0
.str_gamma      EQUS "Gamma", 0
.str_delta      EQUS "Delta", 0
.str_epsilon    EQUS "Epsilon", 0
.str_zeta       EQUS "Zeta", 0
.str_eta        EQUS "Eta", 0
.str_theta      EQUS "Theta", 0
.str_iota       EQUS "Iota", 0
.str_dock_hint1 EQUS "To dock, be adjacent", 0
.str_dock_hint2 EQUS "with shields lowered", 0
.str_comms_dock1 EQUS "Can't dock: comms", 0
.str_comms_dock2 EQUS "critically damaged", 0
.str_dock       EQUS "DOCK", 0
.str_undock     EQUS "UNDOCK", 0
