\ ---------------------------------------------------------------------------
\ Combat rules: targeting, player weapons, enemy phasers, shields
\ (actions/playerTurn/targetting.ts, firingSequence.ts, energy.ts,
\  toggleShieldStatus.ts; actions/enemyTurn/phasers.ts)
\ ---------------------------------------------------------------------------
GAME_PLAYING = 0 : GAME_VICTORY = 1 : GAME_DEFEAT = 2
MISS_CHANCE = 26                        \ 10% of 256
MISS_CHANCE_IMPAIRED = 154              \ 60% when sensors can't see the target

\ C clear if a shot at enemy X misses
.miss_roll
    LDY en_sect,X
    LDA sensor_hit,Y : BEQ mr_normal
    LDA #MISS_CHANCE_IMPAIRED : BNE mr_chance
.mr_normal
    LDA #MISS_CHANCE
.mr_chance
    STA tmp+3
    JSR rand : CMP tmp+3
    RTS

\ ---- Targets ----

\ A = number of target entries (X preserved)
.target_count
    LDY #0
    LDA pl_targets : BMI tc1 : INY
.tc1
    LDA pl_targets+1 : BMI tc2 : INY
.tc2
    LDA pl_targets+2 : BMI tc3 : INY
.tc3
    TYA
    RTS

\ C set if a target can be added: entries < round(sensor health * 3)
.can_add_target
    LDX #SYS_SENSORS : JSR load_system
    LDA #6 : JSR scale_value            \ floor(health * 6)
    CLC : ADC #1 : LSR A : STA tmp+4    \ round(health * 3)
    JSR target_count
    CMP tmp+4                           \ C set if count >= max...
    ROL A : EOR #1 : LSR A              \ ...so flip it
    RTS

\ Target enemy X, A times (stops at three entries)
.add_target
    STA tmp+4
.at_loop
    JSR target_count : CMP #3 : BCS at_done
    TAY : TXA : STA pl_targets,Y
    DEC tmp+4 : BNE at_loop
.at_done
    JMP update_weapon_state

\ Remove target entry A, closing the gap
.remove_target_slot
    TAX
.rts_shift
    CPX #2 : BEQ rts_last
    LDA pl_targets+1,X : STA pl_targets,X
    INX : BNE rts_shift
.rts_last
    LDA #&FF : STA pl_targets+2
    JMP update_weapon_state

\ Remove every target entry for enemy X
.remove_enemy_targets
    STX tmp+4
    LDY #2
.ret_loop
    LDA pl_targets,Y : CMP tmp+4 : BNE ret_next
    TYA : PHA : JSR remove_target_slot : PLA : TAY
.ret_next
    DEY : BPL ret_loop
    LDX tmp+4
    RTS

\ can_phasers / can_torpedoes (firingSequence.ts updateWeaponState)
.update_weapon_state
    LDA #0 : STA can_phasers : STA can_torpedoes
    LDA pl_docked : BNE uws_done
    JSR target_count : BEQ uws_done
    LDX #SYS_SENSORS : JSR system_ok : BCC uws_done
    \ phasers
    LDA pl_laser_power : ORA pl_laser_power+1 : BEQ uws_torps
    LDA pl_energy : ORA pl_energy+1 : BEQ uws_torps
    LDX #SYS_LASERS : JSR system_ok : BCC uws_torps
    INC can_phasers
.uws_torps
    LDA pl_torps : BEQ uws_done
    LDX #SYS_TUBES : JSR system_ok : BCC uws_done
    INC can_torpedoes
.uws_done
    RTS

\ ---- Player weapons ----

\ Fire phasers (A = 0) or torpedoes (A = 1) at every target entry in turn
.fire_weapons
    STA fire_kind
    LDX #2
.fw_copy
    LDA pl_targets,X : STA fire_seq,X
    DEX : BPL fw_copy
    LDA #0 : STA fire_i
.fw_next
    LDX fire_i
    LDA fire_seq,X : BMI fw_skip
    TAX : LDA en_type,X : CMP #EN_DEAD : BEQ fw_skip   \ already destroyed
    STX fire_target
    LDA fire_kind : BNE fw_torpedo
    JSR fx_player_phaser
    LDX fire_target : JSR phaser_hit
    JMP fw_resolved
.fw_torpedo
    JSR fx_torpedo
    LDX fire_target : JSR torpedo_hit
.fw_resolved
    BCC fw_after
    JSR fx_explosion
    LDX fire_target : JSR destroy_enemy
.fw_after
    JSR redraw_after_shot
.fw_skip
    INC fire_i : LDA fire_i : CMP #3 : BNE fw_next
    LDA #10 : STA wval : LDA #0 : STA wval+1
    JSR pass_time
    JMP end_turn

\ Phaser hit on enemy X. C set if destroyed.
.phaser_hit
    STX tmp+4
    \ P = min(phaser power, energy)
    LDA pl_laser_power : STA hit_p : LDA pl_laser_power+1 : STA hit_p+1
    LDA pl_energy : CMP hit_p : LDA pl_energy+1 : SBC hit_p+1 : BCS phh_power
    LDA pl_energy : STA hit_p : LDA pl_energy+1 : STA hit_p+1
.phh_power
    LDX tmp+4 : JSR miss_roll : BCS phh_hits
    STR str_phaser_miss : JSR log_red
    JMP phh_cost
.phh_hits
    \ shields absorb first; 40% of the rest hits the hull
    LDX tmp+4
    JSR shields_absorb_p                 \ hit_p -= absorbed
    LDA hit_p : STA wval : LDA hit_p+1 : STA wval+1
    LDA #2 : JSR mul16x8
    LDA #5 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDX tmp+4 : JSR damage_hull          \ by num
    \ restore P for the energy cost
    LDA pl_laser_power : STA hit_p : LDA pl_laser_power+1 : STA hit_p+1
    LDA pl_energy : CMP hit_p : LDA pl_energy+1 : SBC hit_p+1 : BCS phh_cost
    LDA pl_energy : STA hit_p : LDA pl_energy+1 : STA hit_p+1
.phh_cost
    SEC
    LDA pl_energy : SBC hit_p : STA pl_energy
    LDA pl_energy+1 : SBC hit_p+1 : STA pl_energy+1
    \ temperature += 0.7P, capped
    LDA hit_p : STA wval : LDA hit_p+1 : STA wval+1
    LDA #7 : JSR mul16x8
    LDA #10 : STA den : LDA #0 : STA den+1
    JSR div24x16
    CLC
    LDA pl_laser_temp : ADC num : STA pl_laser_temp
    LDA pl_laser_temp+1 : ADC num+1 : STA pl_laser_temp+1
    LDA pl_laser_temp : CMP #LO(LASER_TEMP_MAX)
    LDA pl_laser_temp+1 : SBC #HI(LASER_TEMP_MAX) : BCC phh_done
    LDA #LO(LASER_TEMP_MAX) : STA pl_laser_temp : LDA #HI(LASER_TEMP_MAX) : STA pl_laser_temp+1
.phh_done
    LDX tmp+4
    JMP enemy_destroyed_c

\ Enemy X shields absorb hit_p: shield -= min(shield, P); hit_p -= absorbed
.shields_absorb_p
    LDA en_shield_lo,X : CMP hit_p : LDA en_shield_hi,X : SBC hit_p+1 : BCS sap_partial
    \ shields gone: the remainder passes through
    SEC
    LDA hit_p : SBC en_shield_lo,X : STA hit_p
    LDA hit_p+1 : SBC en_shield_hi,X : STA hit_p+1
    LDA #0 : STA en_shield_lo,X : STA en_shield_hi,X
    RTS
.sap_partial
    SEC
    LDA en_shield_lo,X : SBC hit_p : STA en_shield_lo,X
    LDA en_shield_hi,X : SBC hit_p+1 : STA en_shield_hi,X
    LDA #0 : STA hit_p : STA hit_p+1
    RTS

\ Enemy X hull -= min(hull, num)
.damage_hull
    LDA en_hull_lo,X : CMP num : LDA en_hull_hi,X : SBC num+1 : BCS dh_some
    LDA #0 : STA en_hull_lo,X : STA en_hull_hi,X
    RTS
.dh_some
    SEC
    LDA en_hull_lo,X : SBC num : STA en_hull_lo,X
    LDA en_hull_hi,X : SBC num+1 : STA en_hull_hi,X
    RTS

\ C set if enemy X's hull is gone
.enemy_destroyed_c
    LDA en_hull_lo,X : ORA en_hull_hi,X
    CMP #1                              \ C clear if zero
    ROL A : EOR #1 : LSR A              \ invert
    RTS

\ Torpedo hit on enemy X. C set if destroyed.
.torpedo_hit
    STX tmp+4
    DEC pl_torps
    JSR miss_roll : BCS th_hits
    STR str_torpedo_miss : JSR log_red
    CLC
    RTS
.th_hits
    \ shields take 160 (800 * 0.2); hull takes 800 - 5 * absorbed
    LDA #LO(160) : STA hit_p : LDA #HI(160) : STA hit_p+1
    LDX tmp+4
    LDA en_shield_lo,X : STA hit_abs : LDA en_shield_hi,X : STA hit_abs+1
    JSR shields_absorb_p
    LDX tmp+4
    \ absorbed = old shield - new shield
    SEC
    LDA hit_abs : SBC en_shield_lo,X : STA wval
    LDA hit_abs+1 : SBC en_shield_hi,X : STA wval+1
    LDA #5 : JSR mul16x8
    SEC
    LDA #LO(800) : SBC num : STA num
    LDA #HI(800) : SBC num+1 : STA num+1
    BCC th_no_hull
    LDX tmp+4 : JSR damage_hull
.th_no_hull
    LDX tmp+4
    JMP enemy_destroyed_c

\ Remove enemy X from the game
.destroy_enemy
    LDY en_type,X
    LDA killed,Y : CLC : ADC #1 : STA killed,Y
    LDA #EN_DEAD : STA en_type,X
    DEC enemies_left
    LDY en_sect,X : LDA #CELL_EMPTY : STA secmap,Y
    JSR remove_enemy_targets
    LDX tmp+4 : LDA en_sect,X
    JMP draw_cell

\ ---- Enemy turn ----

.enemy_turn
    LDX #0
.et_actor
    STX actor
    LDA en_type,X : CMP #EN_DEAD : BEQ et_next
    LDA en_quad,X : CMP pl_quad : BNE et_next
    JSR fx_enemy_face
    JSR fx_enemy_beam_on
    LDX actor : JSR enemy_phasers_hit
    JSR redraw_after_hit
    JSR fx_enemy_beam_off
    LDX #SYS_HULL : LDA sys_lo,X : ORA sys_hi,X : BNE et_survived
    LDA #GAME_DEFEAT : STA game_state
    RTS
.et_survived
    JSR apply_sensor_damage
    JSR sync_scanner
.et_next
    LDX actor : INX : CPX #NUM_ENEMIES : BNE et_actor
    RTS

\ Enemy X fires at the player (enemyTurn/phasers.ts applyPhasersToPlayer)
.enemy_phasers_hit
    \ P = half + random * half / 256
    LDY en_type,X
    LDA enemy_half_lo,Y : STA hit_p : STA wval
    LDA enemy_half_hi,Y : STA hit_p+1 : STA wval+1
    JSR rand : JSR mul16x8
    CLC : LDA hit_p : ADC num+1 : STA hit_p
    LDA hit_p+1 : ADC num+2 : STA hit_p+1
    LDA pl_raised : BNE eph_shields
    JMP eph_systems
.eph_shields
    \ the shield facing the enemy absorbs up to its value / 1.2
    LDX actor : JSR impacted_shield : STA hit_q
    LDA hit_p : STA wval : LDA hit_p+1 : STA wval+1
    LDA #6 : JSR mul16x8
    LDA #5 : STA den : LDA #0 : STA den+1
    JSR div24x16                         \ shield damage = 1.2P
    LDX hit_q
    LDA num : CMP pl_shield_lo,X : LDA num+1 : SBC pl_shield_hi,X : BCC eph_holding
    \ shield down: absorbed = shield; remaining = P - shield / 1.2
    LDA pl_shield_lo,X : STA wval : LDA pl_shield_hi,X : STA wval+1
    LDA #0 : STA pl_shield_lo,X : STA pl_shield_hi,X
    LDA #5 : JSR mul16x8
    LDA #6 : STA den : LDA #0 : STA den+1
    JSR div24x16
    SEC
    LDA hit_p : SBC num : STA hit_p
    LDA hit_p+1 : SBC num+1 : STA hit_p+1
    JSR log_start : JSR log_shield_name
    STR str_shields_down : JSR log_append : JSR log_end_red
    JMP eph_systems
.eph_holding
    SEC
    LDA pl_shield_lo,X : SBC num : STA pl_shield_lo,X
    LDA pl_shield_hi,X : SBC num+1 : STA pl_shield_hi,X
    LDA #0 : STA hit_p : STA hit_p+1
    JSR log_start : JSR log_shield_name
    STR str_shields_holding : JSR log_append : JSR log_end_yellow
.eph_systems
    \ the rest damages random systems: 0.7 per point
.eph_loop
    LDA hit_p : ORA hit_p+1 : BNE eph_go
.eph_exit
    RTS
.eph_go
    LDX #SYS_HULL : LDA sys_lo,X : ORA sys_hi,X : BEQ eph_exit
    \ direct = remaining * 0.7
    LDA hit_p : STA wval : LDA hit_p+1 : STA wval+1
    LDA #7 : JSR mul16x8
    LDA #10 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : ORA num+1 : BEQ eph_exit
    \ a random working system
.eph_pick
    JSR rand : AND #15 : CMP #NUM_SYSTEMS : BCS eph_pick
    TAX : LDA sys_lo,X : ORA sys_hi,X : BEQ eph_pick
    STX hit_q
    \ applied = min(system, direct)
    LDA sys_lo,X : CMP num : LDA sys_hi,X : SBC num+1 : BCS eph_full
    \ the system soaks up less than the hit: remaining -= system / 0.7
    LDA sys_lo,X : STA hit_abs : LDA sys_hi,X : STA hit_abs+1
    LDA #0 : STA sys_lo,X : STA sys_hi,X
    LDA hit_abs : STA wval : LDA hit_abs+1 : STA wval+1
    LDA #10 : JSR mul16x8
    LDA #7 : STA den : LDA #0 : STA den+1
    JSR div24x16
    INC num : BNE eph_sub : INC num+1    \ round up so the loop always ends
.eph_sub
    SEC
    LDA hit_p : SBC num : STA hit_p
    LDA hit_p+1 : SBC num+1 : STA hit_p+1
    BCS eph_effects
    LDA #0 : STA hit_p : STA hit_p+1
    JMP eph_effects
.eph_full
    LDA num : STA hit_abs : LDA num+1 : STA hit_abs+1
    SEC
    LDA sys_lo,X : SBC num : STA sys_lo,X
    LDA sys_hi,X : SBC num+1 : STA sys_hi,X
    LDA #0 : STA hit_p : STA hit_p+1
.eph_effects
    JSR system_damage_effects
    JMP eph_loop
.eph_done
    RTS

\ Messages and side effects for damage hit_abs to system hit_q
.system_damage_effects
    LDX hit_q
    CPX #SYS_SHIELDGEN : BNE sde_sensors
    JSR system_ok : BCS sde_log
    LDA pl_raised : BEQ sde_log
    LDA #0 : STA pl_raised
    STR str_shieldgen_offline : JMP log_red
.sde_sensors
    CPX #SYS_SENSORS : BNE sde_computer
    JSR system_ok : BCS sde_log
    STR str_sensors_offline : JMP log_red
.sde_computer
    CPX #SYS_COMPUTER : BNE sde_log
    JSR system_ok : BCS sde_log
    LDX #63 : LDA #0
.sde_unmap
    STA mapped,X : DEX : BPL sde_unmap
    LDX pl_quad : LDA #1 : STA mapped,X
    STR str_computer_offline : JSR log_red
.sde_log
    JSR log_start
    LDX hit_q
    LDA system_name_lo,X : STA strp : LDA system_name_hi,X : STA strp+1
    JSR log_append
    LDX hit_q
    LDA sys_lo,X : ORA sys_hi,X : BNE sde_damaged
    STR str_destroyed_by : JSR log_append : JMP log_end_red
.sde_damaged
    JSR system_ok : BCS sde_sustained
    STR str_critical_by : JSR log_append : JMP log_end_red
.sde_sustained
    STR str_sustained : JSR log_append
    LDA hit_abs : STA wval : LDA hit_abs+1 : STA wval+1
    JSR format_u16 : JSR log_append
    STR str_damage : JSR log_append
    JMP log_end_yellow

\ A = shield facing enemy X (getImpactedShield: by the angle to the enemy)
.impacted_shield
    LDA en_sect,X : AND #7 : STA tmp
    LDA pl_sect : AND #7 : STA tmp+1
    SEC : LDA tmp : SBC tmp+1 : STA hit_rx    \ rx = enemy x - player x
    LDA en_sect,X : LSR A : LSR A : LSR A : STA tmp
    LDA pl_sect : LSR A : LSR A : LSR A : STA tmp+1
    SEC : LDA tmp : SBC tmp+1 : STA hit_ry    \ ry = enemy y - player y
    LDA hit_rx : JSR abs8 : STA tmp
    LDA hit_ry : JSR abs8 : STA tmp+1
    CMP tmp : BEQ is_diagonal : BCC is_horizontal
    \ mostly vertical
    LDA hit_ry : BMI is_fore
    LDA #SH_AFT : RTS
.is_fore
    LDA #SH_FORE : RTS
.is_horizontal
    LDA hit_rx : BMI is_port
    LDA #SH_STBD : RTS
.is_port
    LDA #SH_PORT : RTS
.is_diagonal
    \ up-left fore, up-right starboard, down-right aft, down-left port
    LDA hit_ry : BMI is_up
    LDA hit_rx : BMI is_port
    LDA #SH_AFT : RTS
.is_up
    LDA hit_rx : BMI is_fore
    LDA #SH_STBD : RTS

.abs8
    BPL abs_done
    EOR #&FF : CLC : ADC #1
.abs_done
    RTS

\ Facing (0 = up, clockwise) for enemy X to point at the player
.facing_to_player
    LDA pl_sect : AND #7 : STA tmp
    LDA en_sect,X : AND #7 : STA tmp+1
    SEC : LDA tmp : SBC tmp+1 : STA hit_rx      \ dx = player - enemy
    LDA pl_sect : LSR A : LSR A : LSR A : STA tmp
    LDA en_sect,X : LSR A : LSR A : LSR A : STA tmp+1
    SEC : LDA tmp : SBC tmp+1 : STA hit_ry
    \ octant: compare 5*|dy| with 12*|dx| (tan 67.5 ~ 2.4) and the reverse
    LDA hit_rx : JSR abs8 : STA tmp          \ |dx|
    LDA hit_ry : JSR abs8 : STA tmp+1        \ |dy|
    LDA tmp : ASL A : ASL A : ADC tmp : STA tmp+2     \ 5|dx|
    LDA tmp+1 : ASL A : ASL A : ADC tmp+1 : STA tmp+3 \ 5|dy|
    LDA tmp : ASL A : ASL A : ASL A : ADC tmp : ADC tmp : ADC tmp : ADC tmp \ 12|dx|
    CMP tmp+3 : BCC ftp_vertical
    LDA tmp+1 : ASL A : ASL A : ASL A : ADC tmp+1 : ADC tmp+1 : ADC tmp+1 : ADC tmp+1
    CMP tmp+2 : BCC ftp_horizontal
    \ diagonal
    LDA hit_ry : BMI ftp_up_diag
    LDA hit_rx : BMI ftp_dl
    LDA #3 : RTS                       \ down-right
.ftp_dl
    LDA #5 : RTS
.ftp_up_diag
    LDA hit_rx : BMI ftp_ul
    LDA #1 : RTS
.ftp_ul
    LDA #7 : RTS
.ftp_vertical
    LDA hit_ry : BMI ftp_up
    LDA #4 : RTS
.ftp_up
    LDA #0 : RTS
.ftp_horizontal
    LDA hit_rx : BMI ftp_left
    LDA #2 : RTS
.ftp_left
    LDA #6 : RTS

\ ---- Shields ----

\ Raise or lower the shields (no turn passes). C set if they changed.
.toggle_shields
    LDA pl_raised : BNE tsh_lower
    LDA pl_docked : BNE tsh_no
    LDX #SYS_SHIELDGEN : JSR system_ok : BCC tsh_no
    LDA #1 : STA pl_raised
    SEC
    RTS
.tsh_lower
    LDA #0 : STA pl_raised
    SEC
    RTS
.tsh_no
    CLC
    RTS

\ Fill shield X from main energy
.transfer_to_shield
    SEC
    LDA #LO(SHIELD_MAX) : SBC pl_shield_lo,X : STA tmp
    LDA #HI(SHIELD_MAX) : SBC pl_shield_hi,X : STA tmp+1
    LDA pl_energy : CMP tmp : LDA pl_energy+1 : SBC tmp+1 : BCS tts_amount
    LDA pl_energy : STA tmp : LDA pl_energy+1 : STA tmp+1
.tts_amount
    CLC
    LDA pl_shield_lo,X : ADC tmp : STA pl_shield_lo,X
    LDA pl_shield_hi,X : ADC tmp+1 : STA pl_shield_hi,X
    SEC
    LDA pl_energy : SBC tmp : STA pl_energy
    LDA pl_energy+1 : SBC tmp+1 : STA pl_energy+1
    RTS

\ num = total shield energy
.shield_total
    LDA #0 : STA num : STA num+1 : STA num+2
    LDX #3
.st_loop
    CLC
    LDA num : ADC pl_shield_lo,X : STA num
    LDA num+1 : ADC pl_shield_hi,X : STA num+1
    DEX : BPL st_loop
    RTS

\ Spread the shield energy evenly
.equalize_shields
    JSR shield_total
    LDA num : AND #3 : STA tmp+2         \ remainder goes to the first shields
    LSR num+1 : ROR num : LSR num+1 : ROR num
    LDX #3
.eq_loop
    LDA num : STA pl_shield_lo,X : LDA num+1 : STA pl_shield_hi,X
    CPX tmp+2 : BCS eq_next
    INC pl_shield_lo,X : BNE eq_next : INC pl_shield_hi,X
.eq_next
    DEX : BPL eq_loop
    RTS

\ Move shield energy into main energy, taking equally from each shield
.transfer_to_main
    SEC
    LDA #LO(PLAYER_MAX_ENERGY) : SBC pl_energy : STA hit_p
    LDA #HI(PLAYER_MAX_ENERGY) : SBC pl_energy+1 : STA hit_p+1    \ still needed
.ttm_pass
    LDA hit_p : ORA hit_p+1 : BNE ttm_go
.ttm_exit
    RTS
.ttm_go
    \ count shields with energy, and the smallest of them
    LDA #0 : STA tmp+2
    LDA #&FF : STA tmp : STA tmp+1
    LDX #3
.ttm_scan
    LDA pl_shield_lo,X : ORA pl_shield_hi,X : BEQ ttm_scan_next
    INC tmp+2
    LDA pl_shield_lo,X : CMP tmp : LDA pl_shield_hi,X : SBC tmp+1 : BCS ttm_scan_next
    LDA pl_shield_lo,X : STA tmp : LDA pl_shield_hi,X : STA tmp+1
.ttm_scan_next
    DEX : BPL ttm_scan
    LDA tmp+2 : BEQ ttm_exit
    \ per shield = max(1, needed / count), at most the smallest shield
    LDA hit_p : STA num : LDA hit_p+1 : STA num+1 : LDA #0 : STA num+2
    LDA tmp+2 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : ORA num+1 : BNE ttm_per
    INC num
.ttm_per
    LDA num : CMP tmp : LDA num+1 : SBC tmp+1 : BCC ttm_take
    LDA tmp : STA num : LDA tmp+1 : STA num+1
.ttm_take
    LDX #3
.ttm_shield
    LDA pl_shield_lo,X : ORA pl_shield_hi,X : BEQ ttm_shield_next
    LDA hit_p : ORA hit_p+1 : BEQ ttm_done
    \ t = min(per, needed)
    LDA num : STA tmp : LDA num+1 : STA tmp+1
    LDA hit_p : CMP tmp : LDA hit_p+1 : SBC tmp+1 : BCS ttm_t
    LDA hit_p : STA tmp : LDA hit_p+1 : STA tmp+1
.ttm_t
    SEC
    LDA pl_shield_lo,X : SBC tmp : STA pl_shield_lo,X
    LDA pl_shield_hi,X : SBC tmp+1 : STA pl_shield_hi,X
    SEC
    LDA hit_p : SBC tmp : STA hit_p
    LDA hit_p+1 : SBC tmp+1 : STA hit_p+1
    CLC
    LDA pl_energy : ADC tmp : STA pl_energy
    LDA pl_energy+1 : ADC tmp+1 : STA pl_energy+1
.ttm_shield_next
    DEX : BPL ttm_shield
    JMP ttm_pass
.ttm_done
    RTS

\ Half the maximum phaser power: scout 150, warbird 300, cube 700
.enemy_half_lo EQUB LO(75), LO(150), LO(350)
.enemy_half_hi EQUB HI(75), HI(150), HI(350)

.fire_kind      EQUB 0
.fire_seq       SKIP 3
.fire_i         EQUB 0
.fire_target    EQUB 0
.actor          EQUB 0
.hit_p          EQUW 0
.hit_abs        EQUW 0
.hit_q          EQUB 0
.hit_rx         EQUB 0
.hit_ry         EQUB 0

.str_phaser_miss       EQUS "Sensor malfunction caused phaser to miss target", 0
.str_torpedo_miss      EQUS "Sensor malfunction caused torpedo to miss target", 0
.str_shields_down      EQUS " shields down", 0
.str_shields_holding   EQUS " shields holding", 0
.str_shieldgen_offline EQUS "Shield generators critically damaged, shields offline", 0
.str_sensors_offline   EQUS "Sensors critically damaged, short range scanners offline", 0
.str_computer_offline  EQUS "Computer critically damaged, computer offline", 0
.str_destroyed_by      EQUS " destroyed by enemy phasers", 0
.str_critical_by       EQUS " critically damaged by enemy phasers", 0
.str_sustained         EQUS " sustained ", 0
.str_damage            EQUS " damage", 0
