\ ---------------------------------------------------------------------------
\ Repairs, docking and sensor damage
\ (actions/playerTurn/repair.ts, docking.ts, sensors.ts)
\ ---------------------------------------------------------------------------
\ Repair points per day * 100: 323 crew * 25% * 0.75 a day, * 1.33 docked
DAILY_REPAIR        = 6056
DAILY_REPAIR_DOCKED = 8055

\ den = repair points per day * 100
.daily_repair
    LDA #LO(DAILY_REPAIR) : STA den : LDA #HI(DAILY_REPAIR) : STA den+1
    LDA pl_docked : BEQ dr_done
    LDA #LO(DAILY_REPAIR_DOCKED) : STA den : LDA #HI(DAILY_REPAIR_DOCKED) : STA den+1
.dr_done
    RTS

\ Repair for wval hundredths of a day (applyRepairForTime):
\ prioritised systems first, then the rest, sharing the points evenly
.apply_repair
    \ points = days * daily / 100 + leftover hundredths * daily / 10000
    LDA wval : STA num : LDA wval+1 : STA num+1 : LDA #0 : STA num+2
    LDA #100 : STA den : LDA #0 : STA den+1
    JSR div24x16                         \ num = whole days, rem = hundredths
    LDA rem : STA rp_frac
    JSR daily_repair
    LDA den : STA mulb : LDA den+1 : STA mulb+1
    LDA num : STA wval : LDA num+1 : STA wval+1
    JSR mul16x16
    LDA #100 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : STA rp_points : LDA num+1 : STA rp_points+1
    LDA rp_frac : STA wval : LDA #0 : STA wval+1
    JSR mul16x16                         \ mulb still holds the daily rate
    LDA #LO(10000) : STA den : LDA #HI(10000) : STA den+1
    JSR div24x16
    CLC
    LDA rp_points : ADC num : STA rp_points
    LDA rp_points+1 : ADC num+1 : STA rp_points+1
    LDA #1 : STA rp_pass                 \ 1: prioritised, 0: the rest
.ar_pass
    \ how many eligible systems still need repair?
    JSR rp_count : BNE ar_some
    JMP ar_next_pass
.ar_some
    LDA rp_points : ORA rp_points+1 : BNE ar_have_points
    RTS
.ar_have_points
    \ per system = max(1, points / count)
    LDA rp_points : STA num : LDA rp_points+1 : STA num+1 : LDA #0 : STA num+2
    LDA rp_n : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : ORA num+1 : BNE ar_per
    INC num
.ar_per
    LDX #NUM_SYSTEMS - 1
.ar_system
    JSR rp_eligible : BCC ar_system_next
    \ amount = min(per, damage, points)
    LDA num : STA tmp : LDA num+1 : STA tmp+1
    LDA rp_damage : CMP tmp : LDA rp_damage+1 : SBC tmp+1 : BCS ar_a1
    LDA rp_damage : STA tmp : LDA rp_damage+1 : STA tmp+1
.ar_a1
    LDA rp_points : CMP tmp : LDA rp_points+1 : SBC tmp+1 : BCS ar_a2
    LDA rp_points : STA tmp : LDA rp_points+1 : STA tmp+1
.ar_a2
    CLC
    LDA sys_lo,X : ADC tmp : STA sys_lo,X
    LDA sys_hi,X : ADC tmp+1 : STA sys_hi,X
    SEC
    LDA rp_points : SBC tmp : STA rp_points
    LDA rp_points+1 : SBC tmp+1 : STA rp_points+1
.ar_system_next
    DEX : BPL ar_system
    JMP ar_pass
.ar_next_pass
    DEC rp_pass : BMI ar_done
    JMP ar_pass
.ar_done
    RTS

\ C set if system X is in this pass and damaged; rp_damage = max - current.
\ The hull is only repaired when docked.
.rp_eligible
    LDA sys_priority,X : BEQ rpe_not_pri
    LDA #1
.rpe_not_pri
    CMP rp_pass : BNE rpe_no
    CPX #SYS_HULL : BNE rpe_damage
    LDA pl_docked : BEQ rpe_no
.rpe_damage
    SEC
    LDA sys_max_lo,X : SBC sys_lo,X : STA rp_damage
    LDA sys_max_hi,X : SBC sys_hi,X : STA rp_damage+1
    ORA rp_damage : BEQ rpe_no
    SEC
    RTS
.rpe_no
    CLC
    RTS

\ rp_n = eligible damaged systems in this pass, rp_total = their damage. Z set if none.
.rp_count
    LDA #0 : STA rp_n : STA rp_total : STA rp_total+1
    LDX #NUM_SYSTEMS - 1
.rpc_loop
    JSR rp_eligible : BCC rpc_next
    INC rp_n
    CLC
    LDA rp_total : ADC rp_damage : STA rp_total
    LDA rp_total+1 : ADC rp_damage+1 : STA rp_total+1
.rpc_next
    DEX : BPL rpc_loop
    LDA rp_n
    RTS

\ Repair time for pass A (1 prioritised, 0 the rest) in tenths of a day,
\ rounded up, into wval (calculateRepairCosts)
.repair_tenths
    STA rp_pass
    JSR rp_count
    LDA rp_total : STA wval : LDA rp_total+1 : STA wval+1
    LDA #LO(1000) : STA mulb : LDA #HI(1000) : STA mulb+1
    JSR mul16x16
    JSR daily_repair
    JSR div24x16
    LDA num : STA wval : LDA num+1 : STA wval+1
    LDA rem : ORA rem+1 : BEQ rt_exact
    INC wval : BNE rt_exact : INC wval+1
.rt_exact
    RTS

\ Repair for wval tenths of a day as the player's action (repair.ts repair)
.repair_action
    LDA wval : STA tmp : LDA wval+1 : STA tmp+1
    ASL wval : ROL wval+1 : ASL wval : ROL wval+1   \ * 4
    CLC
    LDA wval : ADC tmp : STA wval : LDA wval+1 : ADC tmp+1 : STA wval+1
    ASL wval : ROL wval+1                           \ * 10: hundredths
    LDA wval : PHA : LDA wval+1 : PHA
    JSR apply_repair
    PLA : STA wval+1 : PLA : STA wval
    CLC
    LDA elapsed : ADC wval : STA elapsed
    LDA elapsed+1 : ADC wval+1 : STA elapsed+1
    JMP end_turn

\ ---- Docking ----

\ can_dock: a starbase here, communications working, next to it, shields down
.update_docking_state
    LDA #0 : STA can_dock
    LDX quad_base : BMI uds_done
    LDA pl_raised : BNE uds_done
    LDX #SYS_COMMS : JSR system_ok : BCC uds_done
    LDX quad_base
    LDA base_sect,X : AND #7 : STA tmp
    LDA pl_sect : AND #7 : SEC : SBC tmp : JSR abs_small : CMP #2 : BCS uds_done
    LDA base_sect,X : LSR A : LSR A : LSR A : STA tmp
    LDA pl_sect : LSR A : LSR A : LSR A : SEC : SBC tmp : JSR abs_small : CMP #2 : BCS uds_done
    INC can_dock
.uds_done
    RTS

.abs_small
    BPL as_done
    EOR #&FF : CLC : ADC #1
.as_done
    RTS

\ Dock and take on torpedoes and energy from the starbase's stocks
.dock
    LDA can_dock : BEQ dock_done
    LDA #1 : STA pl_docked
    LDX quad_base
    \ torpedoes
    LDA #MAX_TORPEDOES : SEC : SBC pl_torps
    CMP base_torps,X : BCC dk_torps
    LDA base_torps,X
.dk_torps
    STA tmp
    CLC : ADC pl_torps : STA pl_torps
    LDA base_torps,X : SEC : SBC tmp : STA base_torps,X
    \ energy
    SEC
    LDA #LO(PLAYER_MAX_ENERGY) : SBC pl_energy : STA tmp
    LDA #HI(PLAYER_MAX_ENERGY) : SBC pl_energy+1 : STA tmp+1
    LDA base_energy_lo,X : CMP tmp : LDA base_energy_hi,X : SBC tmp+1 : BCS dk_energy
    LDA base_energy_lo,X : STA tmp : LDA base_energy_hi,X : STA tmp+1
.dk_energy
    CLC
    LDA pl_energy : ADC tmp : STA pl_energy
    LDA pl_energy+1 : ADC tmp+1 : STA pl_energy+1
    SEC
    LDA base_energy_lo,X : SBC tmp : STA base_energy_lo,X
    LDA base_energy_hi,X : SBC tmp+1 : STA base_energy_hi,X
    STR str_docked : JSR log_white
    JMP end_turn
.dock_done
    RTS

.undock
    LDA #0 : STA pl_docked
    JSR begin_player_turn
    STR str_undocked : JMP log_white

\ ---- Sensors ----

\ Mark objects in this quadrant as sensor impaired as the sensors fail
.apply_sensor_damage
    LDX #SYS_SENSORS : JSR load_system
    LDA #100 : JSR scale_value : STA rp_pct
    CMP #61 : BCS asd_done
    \ objects here (not counting us)
    LDX #63 : LDY #0 : STY rp_n
.asd_count
    LDA secmap,X : BEQ asd_cn
    CMP #CELL_PLAYER : BEQ asd_cn
    INY
    LDA sensor_hit,X : BEQ asd_cn
    INC rp_n                             \ already impaired
.asd_cn
    DEX : BPL asd_count
    STY rp_total
    \ how many should be impaired: all below 20%, else n * (1 - health)
    LDA rp_pct : CMP #20 : BCC asd_target
    LDA #100 : SEC : SBC rp_pct : STA wval : LDA #0 : STA wval+1
    LDA rp_total : JSR mul16x8
    LDA #100 : STA den : LDA #0 : STA den+1
    JSR div24x16
    LDA num : STA rp_total
.asd_target
.asd_more
    LDA rp_n : CMP rp_total : BCS asd_done
    \ a random object that isn't impaired yet
.asd_pick
    JSR rand : AND #63 : TAX
    LDA secmap,X : BEQ asd_pick
    CMP #CELL_PLAYER : BEQ asd_pick
    LDA sensor_hit,X : BNE asd_pick
    LDA #SENSOR_NEW : STA sensor_hit,X   \ the scanner redraws it (sync_scanner)
    INC rp_n
    JMP asd_more
.asd_done
    RTS

.clear_sensor_hits
    LDX #63 : LDA #0
.csh_loop
    STA sensor_hit,X : DEX : BPL csh_loop
    RTS

.rp_points  EQUW 0
.rp_frac    EQUB 0
.rp_pass    EQUB 0
.rp_n       EQUB 0
.rp_damage  EQUW 0
.rp_total   EQUW 0
.rp_pct     EQUB 0
.str_docked   EQUS "Docked with starbase and resupplied, weapons offline", 0
.str_undocked EQUS "Undocked, weapons online", 0
