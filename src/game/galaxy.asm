\ ---------------------------------------------------------------------------
\ Galaxy generation (models/gameFactory.ts, universePosition.ts) and the
\ sector map of the current quadrant.
\ ---------------------------------------------------------------------------
GEN_BITMAP = SCRATCH            \ 4096 bits: one per sector in the galaxy (512 bytes)
CNT_ENEMY  = SCRATCH            \ after generation: per-quadrant counts for the LRS
CNT_BASE   = SCRATCH + 64
CNT_STAR   = SCRATCH + 128

FILTER_NONE = 0 : FILTER_NO_ENEMY = 1 : FILTER_NO_BASE = 2

.new_game
    \ seed from the timers and the mouse
    LDA &FE45 : EOR frame : EOR mouse_x : STA seed
    LDA &FE49 : EOR mouse_y : ORA #1 : STA seed+1

    LDX #0 : TXA
.ng_clear
    STA GEN_BITMAP,X : STA GEN_BITMAP+256,X
    INX : BNE ng_clear

    \ player
    LDA #FILTER_NONE : STA gen_filter
    JSR random_free_position
    LDA gen_q : STA pl_quad : STA target_quad
    LDA gen_s : STA pl_sect

    \ stars
    LDX #0
.ng_star
    STX gen_i
    JSR random_free_position
    LDX gen_i
    LDA gen_q : STA star_quad,X
    LDA gen_s : STA star_sect,X
    INX : CPX #NUM_STARS : BNE ng_star

    \ enemies: scouts, warbirds, then cubes in quadrants with no other enemy
    LDX #0
.ng_enemy
    STX gen_i
    LDA #FILTER_NONE
    CPX #NUM_SCOUTS + NUM_WARBIRDS : BCC ng_filter
    LDA #FILTER_NO_ENEMY
.ng_filter
    STA gen_filter
    JSR random_free_position
    LDX gen_i
    LDA gen_q : STA en_quad,X
    LDA gen_s : STA en_sect,X
    LDA #EN_SCOUT
    CPX #NUM_SCOUTS : BCC ng_type
    LDA #EN_WARBIRD
    CPX #NUM_SCOUTS + NUM_WARBIRDS : BCC ng_type
    LDA #EN_CUBE
.ng_type
    STA en_type,X
    TAY
    LDA enemy_hull_lo,Y : STA en_hull_lo,X
    LDA enemy_hull_hi,Y : STA en_hull_hi,X
    LDA enemy_shield_lo,Y : STA en_shield_lo,X
    LDA enemy_shield_hi,Y : STA en_shield_hi,X
    JSR rand : AND #7 : LDX gen_i : STA en_dir,X
    INX : CPX #NUM_ENEMIES : BNE ng_enemy

    \ starbases: at most one per quadrant
    LDA #FILTER_NO_BASE : STA gen_filter
    LDX #0
.ng_base
    STX gen_i
    JSR random_free_position
    LDX gen_i
    LDA gen_q : STA base_quad,X
    LDA gen_s : STA base_sect,X
    LDA #LO(10000) : STA base_energy_lo,X
    LDA #HI(10000) : STA base_energy_hi,X
    LDA #100 : STA base_torps,X
    INX : CPX #NUM_BASES : BNE ng_base

    \ the ship
    LDA #LO(PLAYER_MAX_ENERGY) : STA pl_energy : LDA #HI(PLAYER_MAX_ENERGY) : STA pl_energy+1
    LDA #7 : STA pl_warp
    LDX #3
.ng_shields
    LDA #LO(SHIELD_MAX) : STA pl_shield_lo,X
    LDA #HI(SHIELD_MAX) : STA pl_shield_hi,X
    DEX : BPL ng_shields
    LDX #NUM_SYSTEMS - 1
.ng_systems
    LDA sys_max_lo,X : STA sys_lo,X
    LDA sys_max_hi,X : STA sys_hi,X
    LDA #0 : STA sys_priority,X
    DEX : BPL ng_systems
    LDA #MAX_TORPEDOES : STA pl_torps
    LDA #LO(375) : STA pl_laser_power : LDA #HI(375) : STA pl_laser_power+1
    LDA #0
    STA pl_laser_temp : STA pl_laser_temp+1
    STA pl_raised : STA pl_docked
    STA elapsed : STA elapsed+1
    STA killed : STA killed+1 : STA killed+2
    LDA #&FF : STA pl_targets : STA pl_targets+1 : STA pl_targets+2
    LDA #NUM_ENEMIES : STA enemies_left

    \ only the 3x3 block around the start is mapped
    LDX #63 : LDA #0
.ng_unmap
    STA mapped,X : DEX : BPL ng_unmap
    JMP map_around_player

\ Pick a random quadrant and sector that is free and passes gen_filter.
\ Returns gen_q, gen_s and marks the sector as used.
.random_free_position
    LDA #0 : STA gen_tries
.rfp_try
    JSR rand : AND #63 : STA gen_q
    JSR rand : AND #63 : STA gen_s
    JSR gen_bitmap_ptr
    LDA (ptr),Y : AND gen_bit : BNE rfp_try
    \ quadrant filters (give up on them after 255 tries so we never hang)
    INC gen_tries : BEQ rfp_ok
    LDA gen_filter : BEQ rfp_ok
    CMP #FILTER_NO_BASE : BEQ rfp_base
    LDX gen_i : BEQ rfp_ok             \ enemies placed so far: 0..gen_i-1
.rfp_en
    DEX
    LDA en_quad,X : CMP gen_q : BEQ rfp_try
    TXA : BNE rfp_en
    JMP rfp_ok
.rfp_base
    LDX gen_i : BEQ rfp_ok
.rfp_b
    DEX
    LDA base_quad,X : CMP gen_q : BEQ rfp_try
    TXA : BNE rfp_b
.rfp_ok
    JSR gen_bitmap_ptr
    LDA (ptr),Y : ORA gen_bit : STA (ptr),Y
    RTS

\ ptr/Y/gen_bit address the bitmap bit for gen_q, gen_s: byte q*8 + s/8
.gen_bitmap_ptr
    LDA gen_s : AND #7 : TAX : LDA bit_masks,X : STA gen_bit
    LDA #0 : STA ptr+1
    LDA gen_q : ASL A : ASL A : ASL A : ROL ptr+1
    STA ptr
    LDA gen_s : LSR A : LSR A : LSR A
    CLC : ADC ptr : STA ptr
    LDA ptr+1 : ADC #HI(GEN_BITMAP) : STA ptr+1    \ GEN_BITMAP is page aligned
    LDY #0
    RTS

.bit_masks  EQUB 1, 2, 4, 8, 16, 32, 64, 128

\ ---- Current quadrant ----

\ Fill secmap for pl_quad; quad_base = starbase here or &FF
.build_secmap
    LDX #63 : LDA #CELL_EMPTY
.bs_clear
    STA secmap,X : DEX : BPL bs_clear
    LDA #&FF : STA quad_base
    LDX #NUM_STARS - 1
.bs_stars
    LDA star_quad,X : CMP pl_quad : BNE bs_ns
    LDY star_sect,X : LDA #CELL_STAR : STA secmap,Y
.bs_ns
    DEX : CPX #&FF : BNE bs_stars
    LDX #NUM_ENEMIES - 1
.bs_enemies
    LDA en_type,X : CMP #EN_DEAD : BEQ bs_ne
    LDA en_quad,X : CMP pl_quad : BNE bs_ne
    LDY en_sect,X : TXA : ORA #CELL_ENEMY : STA secmap,Y
.bs_ne
    DEX : BPL bs_enemies
    LDX #NUM_BASES - 1
.bs_bases
    LDA base_quad,X : CMP pl_quad : BNE bs_nb
    STX quad_base
    LDY base_sect,X : LDA #CELL_BASE : STA secmap,Y
.bs_nb
    DEX : BPL bs_bases
    LDY pl_sect : BMI bs_done            \ &FF: player not placed yet
    LDA #CELL_PLAYER : STA secmap,Y
.bs_done
    RTS

\ A = number of enemies in the current quadrant (Z set if none)
.enemies_here
    LDX #63 : LDY #0
.eh_loop
    LDA secmap,X : BPL eh_next
    INY
.eh_next
    DEX : BPL eh_loop
    TYA
    RTS

\ Mark the 3x3 quadrants around the player as mapped
.map_around_player
    LDA pl_quad : AND #7 : STA gen_s      \ x
    LDA pl_quad : LSR A : LSR A : LSR A : STA gen_q   \ y
    LDA #&FF : STA gen_tries               \ dy -1..1
.map_row
    CLC : LDA gen_q : ADC gen_tries : CMP #8 : BCS map_next_row
    ASL A : ASL A : ASL A : STA gen_bit
    LDX #&FF                               \ dx -1..1
.map_col
    TXA : CLC : ADC gen_s : CMP #8 : BCS map_next_col
    ORA gen_bit : TAY : LDA #1 : STA mapped,Y
.map_next_col
    INX : CPX #2 : BNE map_col
.map_next_row
    INC gen_tries : LDA gen_tries : CMP #2 : BNE map_row
    RTS

\ Count enemies, starbases and stars in every quadrant for the LRS
.count_quadrants
    LDX #0 : TXA
.cq_clear
    STA CNT_ENEMY,X : STA CNT_BASE,X : STA CNT_STAR,X
    INX : CPX #64 : BNE cq_clear
    LDX #NUM_STARS - 1
.cq_stars
    LDY star_quad,X : LDA CNT_STAR,Y : CLC : ADC #1 : STA CNT_STAR,Y
    DEX : CPX #&FF : BNE cq_stars
    LDX #NUM_ENEMIES - 1
.cq_enemies
    LDA en_type,X : CMP #EN_DEAD : BEQ cq_ne
    LDY en_quad,X : LDA CNT_ENEMY,Y : CLC : ADC #1 : STA CNT_ENEMY,Y
.cq_ne
    DEX : BPL cq_enemies
    LDX #NUM_BASES - 1
.cq_bases
    LDY base_quad,X : LDA CNT_BASE,Y : CLC : ADC #1 : STA CNT_BASE,Y
    DEX : BPL cq_bases
    RTS

.gen_q      EQUB 0
.gen_s      EQUB 0
.gen_i      EQUB 0
.gen_bit    EQUB 0
.gen_filter EQUB 0
.gen_tries  EQUB 0

\ Per enemy type: scout, warbird, cube
.enemy_hull_lo   EQUB LO(100), LO(200), LO(2000)
.enemy_hull_hi   EQUB HI(100), HI(200), HI(2000)
.enemy_shield_lo EQUB LO(200), LO(350), LO(1500)
.enemy_shield_hi EQUB HI(200), HI(350), HI(1500)

\ System maximums, in SYS_* order
MACRO SYSMAX hi
    IF hi
        EQUB HI(750), HI(200), HI(200), HI(200), HI(300), HI(300)
        EQUB HI(200), HI(200), HI(300), HI(200), HI(300), HI(200)
    ELSE
        EQUB LO(750), LO(200), LO(200), LO(200), LO(300), LO(300)
        EQUB LO(200), LO(200), LO(300), LO(200), LO(300), LO(200)
    ENDIF
ENDMACRO
.sys_max_lo SYSMAX FALSE
.sys_max_hi SYSMAX TRUE
