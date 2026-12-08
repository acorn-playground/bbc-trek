\ ---------------------------------------------------------------------------
\ Side panel interaction: shield dial, TRANSFER / EQUALIZE, target slots,
\ phaser power, the Phasers / Torpedoes tabs and the weapon buttons.
\ ---------------------------------------------------------------------------
TAB_PHASERS = 0 : TAB_TORPEDOES = 1
DIAL_R_INNER = 8
DIAL_R_OUTER = 24

\ ---- Shield dial ----
\ Centre: raise / lower shields. Rings: fill that shield from main energy.
.dial_click
    SEC : LDA hx : SBC #LO(DIAL_CX) : STA dl_dx      \ dx (small, signed)
    SEC : LDA hy : SBC #DIAL_CY : STA dl_dy          \ dy
    LDA dl_dx : JSR abs8 : STA wval : LDA #0 : STA wval+1
    LDA wval : JSR mul16x8 : LDA num : STA dl_r2 : LDA num+1 : STA dl_r2+1
    LDA dl_dy : JSR abs8 : STA wval
    LDA wval : JSR mul16x8
    CLC : LDA dl_r2 : ADC num : STA dl_r2 : LDA dl_r2+1 : ADC num+1 : STA dl_r2+1
    \ r^2 < 8^2: the centre
    LDA dl_r2+1 : BNE dc_ring
    LDA dl_r2 : CMP #DIAL_R_INNER * DIAL_R_INNER : BCS dc_ring
    JSR toggle_shields : BCC dc_done
    LDA #SND_SHIELDS_UP : LDX pl_raised : BNE dc_sound
    LDA #SND_SHIELDS_DOWN
.dc_sound
    JSR play_sound
    JSR draw_shields
    JMP update_docking_and_weapons
.dc_ring
    \ outside the dial?
    LDA dl_r2 : CMP #LO(DIAL_R_OUTER * DIAL_R_OUTER + 1)
    LDA dl_r2+1 : SBC #HI(DIAL_R_OUTER * DIAL_R_OUTER + 1) : BCS dc_done
    \ which segment: mostly horizontal is starboard / port
    LDA dl_dx : JSR abs8 : STA tmp
    LDA dl_dy : JSR abs8
    CMP tmp : BCS dc_vertical
    LDX #SH_STBD : LDA dl_dx : BPL dc_transfer
    LDX #SH_PORT : BNE dc_transfer
.dc_vertical
    LDX #SH_AFT : LDA dl_dy : BPL dc_transfer
    LDX #SH_FORE
.dc_transfer
    JSR transfer_to_shield
    JSR draw_shields
    JMP draw_energy_gauge
.dc_done
    RTS

.transfer_click
    JSR transfer_to_main
    JSR draw_shields
    JMP draw_energy_gauge

.equalize_click
    JSR equalize_shields
    JMP draw_shields

\ ---- Targets ----
.target_slot_click
    LDA hx : SEC : SBC #LO(TARGET_BOX0 - 4)    \ x within the slots (low byte is enough)
    LDX #0
.tsc_div
    CMP #36 : BCC tsc_slot
    SBC #36 : INX : CPX #2 : BNE tsc_div
.tsc_slot
    LDA pl_targets,X : BMI tsc_done
    TXA : JSR remove_target_slot
    JSR draw_targets
    JMP draw_weapon_buttons
.tsc_done
    RTS

\ ---- Weapons panel and tabs ----
.draw_weapons_panel
    LDA weapons_tab : BEQ dwp_phasers
    JMP draw_torpedo_panel
.dwp_phasers
    JMP draw_phasers_panel

\ Phaser power: block i sets (i+1) * 75
.power_click
    LDA weapons_tab : BNE pc_done
    LDA hx : SEC : SBC #LO(SIDE_IN_X0)
    LDX #0
.pc_div
    CMP #POWER_BLOCK_W + 2 : BCC pc_set
    SBC #POWER_BLOCK_W + 2 : INX : CPX #9 : BNE pc_div
.pc_set
    INX : TXA : STA wval : LDA #0 : STA wval+1
    LDA #75 : JSR mul16x8
    LDA num : STA pl_laser_power : LDA num+1 : STA pl_laser_power+1
    JSR draw_phasers_panel
    JSR update_weapon_state
    JMP draw_weapon_buttons
.pc_done
    RTS

.tabs_click
    LDA hx : CMP #LO(TAB_MID + 4) : LDA hx+1 : SBC #HI(TAB_MID + 4)
    LDA #TAB_PHASERS : BCC tc_set
    LDA #TAB_TORPEDOES
.tc_set
    CMP weapons_tab : BEQ tc_done
    STA weapons_tab
    JSR draw_tabs
    JMP draw_weapons_panel
.tc_done
    RTS

\ Torpedoes: nine dots (loaded / empty) and the launchers gauge
TORP_DOT_X0 = SIDE_IN_X1 - 9 * 6 + 2
.draw_torpedo_panel
    RECT SIDE_IN_X0, PHASER_Y, SIDE_IN_X1, LASER_Y + 12
    LDA #BLACK : JSR set_colour : JSR fill_rect
    XY SIDE_IN_X0, PHASER_Y + 3
    STR str_torpedoes_tab : LDA #WHITE : JSR draw_text
    LDX #0
.dtp_dot
    STX li
    LDA torp_dot_x,X : STA gx : CLC : ADC #3 : STA gx2
    LDA #1 : STA gx+1 : STA gx2+1
    LDA #PHASER_Y + 4 : STA gy : LDA #PHASER_Y + 7 : STA gy2
    \ dots fill from the right: dot i is loaded if torpedoes >= 9 - i
    LDA #MAX_TORPEDOES : SEC : SBC li
    CMP pl_torps : BEQ dtp_loaded : BCC dtp_loaded
    LDA #WHITE : JSR set_dither25 : JMP dtp_fill
.dtp_loaded
    LDA #WHITE : JSR set_colour
.dtp_fill
    JSR fill_rect
    LDX li : INX : CPX #MAX_TORPEDOES : BNE dtp_dot
    SIDE_GAUGES
    LDA #TEMP_Y + 4 : STA wy0 : STR str_launchers
    LDX #SYS_TUBES : JSR load_system : JMP draw_gauge

.torp_dot_x FOR i, 0, 8 : EQUB LO(TORP_DOT_X0 + i * 6) : NEXT

\ ---- Weapon buttons ----
.phasers_click
    LDA can_phasers : BEQ fire_none
    LDA #0 : JMP fire_and_refresh
.torpedo_click
    LDA can_torpedoes : BEQ fire_none
    LDA #1
.fire_and_refresh
    JSR fire_weapons
    JMP after_turn
.fire_none
    RTS

.update_docking_and_weapons
    JSR update_weapon_state             \ docking state: phase 4
    JMP draw_weapon_buttons

.weapons_tab EQUB TAB_PHASERS
.dl_r2       EQUW 0
.dl_dx       EQUB 0
.dl_dy       EQUB 0
.str_launchers EQUS "Launchers", 0
