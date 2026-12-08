\ ---------------------------------------------------------------------------
\ Turns, time, warp and impulse (actions/playerTurn/*.ts)
\ ---------------------------------------------------------------------------

\ elapsed += wval (hundredths of a stardate)
.pass_time
    CLC
    LDA elapsed : ADC wval : STA elapsed
    LDA elapsed+1 : ADC wval+1 : STA elapsed+1
    BCC pt_ok
    LDA #&FF : STA elapsed : STA elapsed+1
.pt_ok
    JMP apply_repair                    \ the crew repair as time passes

\ C set if system X is at 20% or more (not critically damaged)
.system_ok
    LDA sys_lo,X : STA tmp : LDA sys_hi,X : STA tmp+1
    ASL tmp : ROL tmp+1 : ASL tmp : ROL tmp+1     \ *4
    CLC : LDA tmp : ADC sys_lo,X : STA tmp
    LDA tmp+1 : ADC sys_hi,X : STA tmp+1          \ *5
    LDA tmp : CMP sys_max_lo,X
    LDA tmp+1 : SBC sys_max_hi,X
    RTS

.long_range_scan
    LDX #SYS_SENSORS : JSR system_ok : BCC lrs_scan_off
    JMP map_around_player
.lrs_scan_off
    RTS

.end_turn
    \ phasers cool by 200
    SEC
    LDA pl_laser_temp : SBC #LO(200) : TAX
    LDA pl_laser_temp+1 : SBC #HI(200) : BCS et_temp
    LDA #0 : TAX
.et_temp
    STX pl_laser_temp : STA pl_laser_temp+1
    JSR long_range_scan
    JSR enemies_here : BEQ et_no_enemies
    JSR enemy_turn
    JMP begin_player_turn
.et_no_enemies
    LDA enemies_left : BNE begin_player_turn
    LDA #GAME_VICTORY : STA game_state
    RTS

.begin_player_turn
    JSR update_docking_state
    JMP update_weapon_state

\ ---- Warp ----

\ Work out the cost of warping to target_quad at pl_warp.
\ Sets warp_ok (non-zero if possible), warp_delta (signed energy change)
\ and warp_days (hundredths).
.warp_compute
    LDA #0 : STA warp_ok
    \ index = |dx| + 8*|dy|
    LDA target_quad : AND #7 : STA tmp
    LDA pl_quad : AND #7 : SEC : SBC tmp : BCS wc_dx
    EOR #&FF : ADC #1
.wc_dx
    STA warp_idx
    LDA target_quad : AND #&38 : STA tmp
    LDA pl_quad : AND #&38 : SEC : SBC tmp : BCS wc_dy
    EOR #&FF : ADC #1
.wc_dy
    ORA warp_idx : STA warp_idx         \ dy*8 has no bits in common with dx
    BNE wc_moving
    RTS
.wc_moving
    \ engine health in 32nds -> damage multiplier * 256 (0 = can't warp)
    LDX #SYS_WARP
    LDA sys_lo,X : STA wval : LDA sys_hi,X : STA wval+1
    LDA sys_max_lo,X : STA wmax : LDA sys_max_hi,X : STA wmax+1
    LDA #32 : JSR scale_value : TAX
    LDA warp_mult_lo,X : STA mulb : LDA warp_mult_hi,X : STA mulb+1
    ORA mulb : BNE wc_engines_ok
    RTS
.wc_engines_ok
    \ cost per quadrant = base cost * multiplier / 256
    LDX pl_warp : DEX
    LDA warp_cost_lo,X : STA wval : LDA warp_cost_hi,X : STA wval+1
    JSR mul16x16
    LDA num+1 : STA wval : LDA num+2 : STA wval+1
    \ total cost = per quadrant * distance
    LDX warp_idx
    LDA dist_q8_lo,X : STA mulb : LDA dist_q8_hi,X : STA mulb+1
    JSR mul16x16
    LDA num+1 : STA warp_cost : LDA num+2 : STA warp_cost+1
    \ energy generated = 300 per quadrant, 360 with shields lowered
    LDA #LO(360) : STA wval : LDA #HI(360) : STA wval+1
    LDA pl_raised : BEQ wc_gen
    LDA #LO(300) : STA wval : LDA #HI(300) : STA wval+1
.wc_gen
    JSR mul16x16
    SEC
    LDA num+1 : SBC warp_cost : STA warp_delta
    LDA num+2 : SBC warp_cost+1 : STA warp_delta+1
    \ time = days per quadrant * distance
    LDX pl_warp : DEX
    LDA warp_time_lo,X : STA wval : LDA warp_time_hi,X : STA wval+1
    JSR mul16x16
    LDA num+1 : STA warp_days : LDA num+2 : STA warp_days+1
    \ possible if energy + delta >= 0
    CLC
    LDA pl_energy : ADC warp_delta
    LDA pl_energy+1 : ADC warp_delta+1
    BMI wc_done
    LDA #1 : STA warp_ok
.wc_done
    RTS

\ Warp to target_quad (warp_compute must have said it's possible)
.warp_execute
    LDA warp_days : STA wval : LDA warp_days+1 : STA wval+1
    JSR pass_time
    \ energy = clamp(energy + delta, 0, max)
    CLC
    LDA pl_energy : ADC warp_delta : STA pl_energy
    LDA pl_energy+1 : ADC warp_delta+1 : STA pl_energy+1
    BPL we_not_negative
    LDA #0 : STA pl_energy : STA pl_energy+1
.we_not_negative
    LDA pl_energy : CMP #LO(PLAYER_MAX_ENERGY + 1)
    LDA pl_energy+1 : SBC #HI(PLAYER_MAX_ENERGY + 1) : BCC we_energy_ok
    LDA #LO(PLAYER_MAX_ENERGY) : STA pl_energy : LDA #HI(PLAYER_MAX_ENERGY) : STA pl_energy+1
.we_energy_ok
    LDA #&FF : STA pl_targets : STA pl_targets+1 : STA pl_targets+2
    LDA #0 : STA pl_docked : STA pl_laser_temp : STA pl_laser_temp+1
    \ arrive in the same sector, or a random free one if that's taken
    LDA pl_sect : STA gen_s
    LDA target_quad : STA pl_quad
    LDA #&FF : STA pl_sect               \ keep the player out of the map for now
    JSR build_secmap
.we_place
    LDY gen_s : LDA secmap,Y : BEQ we_placed
    JSR rand : AND #63 : STA gen_s
    JMP we_place
.we_placed
    STY pl_sect
    LDA #CELL_PLAYER : STA secmap,Y
    JSR clear_sensor_hits
    JSR apply_sensor_damage
    JSR long_range_scan
    \ 25%: the enemy gets the first turn (the caller draws the new quadrant
    \ first, then calls warp_first_turn)
    JSR rand : AND #3 : STA warp_enemy_first
    RTS

.warp_first_turn
    LDA warp_enemy_first : BNE wft_player
    JMP end_turn
.wft_player
    JMP begin_player_turn

\ ---- Impulse ----

\ Move to sector A in this quadrant. Returns C set if the move happened.
.impulse_to
    STA imp_to
    TAY : LDA secmap,Y : BEQ imp_free    \ occupied (including by us)?
    CLC
    RTS
.imp_free
    \ index = |dx| + 8*|dy|
    LDA imp_to : AND #7 : STA tmp
    LDA pl_sect : AND #7 : SEC : SBC tmp : BCS imp_dx
    EOR #&FF : ADC #1
.imp_dx
    STA tmp+2
    LDA imp_to : AND #&38 : STA tmp
    LDA pl_sect : AND #&38 : SEC : SBC tmp : BCS imp_dy
    EOR #&FF : ADC #1
.imp_dy
    ORA tmp+2 : TAX
    \ cost = base cost * max / current impulse drive health
    LDA impulse_cost,X : STA wval : LDA #0 : STA wval+1
    LDX #SYS_IMPULSE
    LDA sys_lo,X : STA den : LDA sys_hi,X : STA den+1
    ORA den : BEQ imp_no_energy
    LDA sys_max_lo,X : STA mulb : LDA sys_max_hi,X : STA mulb+1
    JSR mul16x16
    JSR div24x16
    LDA num+2 : BNE imp_no_energy
    LDA num : STA imp_cost : LDA num+1 : STA imp_cost+1
    LDA pl_energy : CMP imp_cost
    LDA pl_energy+1 : SBC imp_cost+1 : BCC imp_no_energy
    \ go
    LDA #10 : STA wval : LDA #0 : STA wval+1
    JSR pass_time
    LDY pl_sect : LDA #CELL_EMPTY : STA secmap,Y
    STY imp_from
    LDY imp_to : STY pl_sect : LDA #CELL_PLAYER : STA secmap,Y
    SEC
    LDA pl_energy : SBC imp_cost : STA pl_energy
    LDA pl_energy+1 : SBC imp_cost+1 : STA pl_energy+1
    LDA #0 : STA pl_docked
    SEC
    RTS
.imp_no_energy
    STR str_no_impulse_energy
    JSR log_red
.imp_fail
    CLC
    RTS

.warp_ok        EQUB 0
.warp_enemy_first EQUB 0                \ 0: the enemy moves first
.warp_idx       EQUB 0
.warp_cost      EQUW 0
.warp_delta     EQUW 0
.warp_days      EQUW 0
.imp_to         EQUB 0
.imp_from       EQUB 0
.imp_cost       EQUW 0

.str_no_impulse_energy EQUS "Insufficient energy for impulse", 0
