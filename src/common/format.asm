\ ---------------------------------------------------------------------------
\ Shared by both sideways RAM banks: number formatting, layout tables and
\ the strings both banks draw.
\ ---------------------------------------------------------------------------

\ wval/wmax = system X
.load_system
    LDA sys_lo,X : STA wval : LDA sys_hi,X : STA wval+1
    LDA sys_max_lo,X : STA wmax : LDA sys_max_hi,X : STA wmax+1
    RTS

\ numbuf = "x,y" for a 0-63 position in A; strp = numbuf
.format_xy
    PHA : AND #7 : ORA #'0' : STA numbuf
    LDA #',' : STA numbuf+1
    PLA : LSR A : LSR A : LSR A : ORA #'0' : STA numbuf+2
    LDA #0 : STA numbuf+3
    LDA #LO(numbuf) : STA strp : LDA #HI(numbuf) : STA strp+1
    RTS

\ numbuf = stardate (2509.1 + elapsed/100) to one decimal place; strp = numbuf
.format_stardate
    CLC                                 \ + 0.05 to round, like toFixed(1)
    LDA elapsed : ADC #5 : STA num : LDA elapsed+1 : ADC #0 : STA num+1
    LDA #0 : ADC #0 : STA num+2
    LDA #10 : STA den : LDA #0 : STA den+1
    JSR div24x16                        \ tenths elapsed
    CLC : LDA num : ADC #LO(25091) : STA num
    LDA num+1 : ADC #HI(25091) : STA num+1
    LDA #0 : STA num+2
    JSR div24x16                        \ whole stardates, remainder = tenths
    LDA rem : PHA
    LDA num : STA wval : LDA num+1 : STA wval+1
    JSR format_u16
    LDX #&FF
.fs_end
    INX : LDA numbuf,X : BNE fs_end
    LDA #'.' : STA numbuf,X
    PLA : ORA #'0' : STA numbuf+1,X
    LDA #0 : STA numbuf+2,X
    RTS

.grid_x_lo  FOR i, 0, 7 : EQUB LO(GRID_X0 + i * CELL) : NEXT
.grid_x_hi  FOR i, 0, 7 : EQUB HI(GRID_X0 + i * CELL) : NEXT
.grid_y     FOR i, 0, 7 : EQUB GRID_Y0 + i * CELL : NEXT
.cell_col   FOR i, 0, 7 : EQUB (GRID_X0 + i * CELL) DIV 4 : NEXT


\ ---- Strings ----
.str_stardate       EQUS "Stardate ", 0
.str_quadrant       EQUS "Quadrant 0,0", 0
.str_long_range     EQUS "LONG RANGE", 0
.str_status         EQUS "STATUS", 0
.str_logs           EQUS "LOGS", 0
.str_hull           EQUS "Hull", 0
.str_energy         EQUS "Main Energy", 0
.str_shgen          EQUS "Shield Gens", 0
.str_fore           EQUS "Fore", 0
.str_stbd           EQUS "Stbd", 0
.str_aft            EQUS "Aft", 0
.str_port           EQUS "Port", 0
.str_transfer       EQUS "TRANSFER", 0
.str_equalize       EQUS "EQUALIZE", 0
.str_no_targets     EQUS "No targets selected", 0
.str_phaser_energy  EQUS "Energy", 0
.str_temperature    EQUS "Temperature", 0
.str_status_g       EQUS "Status", 0
.str_phasers_tab    EQUS "Phasers", 0
.str_torpedoes_tab  EQUS "Torpedoes", 0
.str_phasers_btn    EQUS "PHASERS", 0
.str_torpedo_btn    EQUS "TORPEDO", 0
.str_empty          EQUS 0

.shield_long_lo EQUB LO(str_fore), LO(str_starboard), LO(str_aft), LO(str_port)
.shield_long_hi EQUB HI(str_fore), HI(str_starboard), HI(str_aft), HI(str_port)
.str_starboard  EQUS "Starboard", 0

.system_name_lo
    EQUB LO(str_hull), LO(str_sys_sensors), LO(str_sys_computer), LO(str_sys_deflectors)
    EQUB LO(str_sys_warp), LO(str_sys_impulse), LO(str_sys_shieldgen), LO(str_sys_comms)
    EQUB LO(str_sys_life), LO(str_sys_converter), LO(str_sys_tubes), LO(str_sys_lasers)
.system_name_hi
    EQUB HI(str_hull), HI(str_sys_sensors), HI(str_sys_computer), HI(str_sys_deflectors)
    EQUB HI(str_sys_warp), HI(str_sys_impulse), HI(str_sys_shieldgen), HI(str_sys_comms)
    EQUB HI(str_sys_life), HI(str_sys_converter), HI(str_sys_tubes), HI(str_sys_lasers)
.str_sys_sensors    EQUS "Sensors", 0
.str_sys_computer   EQUS "Computer", 0
.str_sys_deflectors EQUS "Deflectors", 0
.str_sys_warp       EQUS "Warp engines", 0
.str_sys_impulse    EQUS "Impulse drive", 0
.str_sys_shieldgen  EQUS "Shield generators", 0
.str_sys_comms      EQUS "Communications", 0
.str_sys_life       EQUS "Life support", 0
.str_sys_converter  EQUS "Energy converter", 0
.str_sys_tubes      EQUS "Torpedo tubes", 0
.str_sys_lasers     EQUS "Lasers", 0
