\ ---------------------------------------------------------------------------
\ Combat effects, drawn with EOR so they leave the scanner as it was:
\ phaser beams (player red, enemy yellow), torpedoes, explosions, and enemies
\ turning to face the player before they fire.
\ ---------------------------------------------------------------------------
BEAM_STEP = 8                           \ pixels per frame as a beam grows
BEAM_HOLD = 12                          \ frames a beam stays on

\ ---- Player phaser: from our ship to the target ----
.fx_player_phaser
    LDA #SND_PHASER : JSR play_sound
    JSR set_beam_from_player
    LDA #1 : STA beam_n
    LDA #RED : JSR set_colour
    JSR beam_run                        \ grow
    LDX #BEAM_HOLD : JSR wait_frames
    JMP beam_run                        \ the same pixels again: gone

\ Beam slot 0 from the player to enemy fire_target
.set_beam_from_player
    LDA pl_sect : JSR sector_centre : STA beam_x0 : STY beam_y0
    LDX fire_target : LDA en_sect,X : JSR sector_centre
    STA beam_x1 : STY beam_y1
    RTS

\ A = centre x, Y = centre y of sector A
.sector_centre
    PHA : LSR A : LSR A : LSR A : TAX : LDY cell_cy,X
    PLA : AND #7 : TAX : LDA cell_cx,X
    RTS

.cell_cx FOR i, 0, 7 : EQUB GRID_X0 + i * CELL + 12 : NEXT
.cell_cy FOR i, 0, 7 : EQUB GRID_Y0 + i * CELL + 12 : NEXT

\ EOR beam_n lines progressively, BEAM_STEP pixels a frame each
.beam_run
    LDX #0
.br_init
    LDA beam_x0,X : STA lx0 : LDA beam_y0,X : STA ly0
    LDA beam_x1,X : STA lx1 : LDA beam_y1,X : STA ly1
    JSR line_init
    LDA #0 : STA beam_done,X
    INX : CPX beam_n : BNE br_init
.br_frame
    LDA #0 : STA br_active
    LDX #0
.br_slot
    LDA beam_done,X : BNE br_slot_next
    INC br_active
    LDA #BEAM_STEP : STA br_count
.br_pixel
    JSR line_plot
    JSR line_step : BCS br_end
    DEC br_count : BNE br_pixel
    JMP br_slot_next
.br_end
    LDA #1 : STA beam_done,X
.br_slot_next
    INX : CPX beam_n : BNE br_slot
    JSR wait_frame
    LDA br_active : BNE br_frame
    RTS

\ ---- Torpedo: a red blob travelling to the target ----
.fx_torpedo
    LDA #SND_TORPEDO : JSR play_sound
    JSR set_beam_from_player
    LDA beam_x0 : STA lx0 : LDA beam_y0 : STA ly0
    LDA beam_x1 : STA lx1 : LDA beam_y1 : STA ly1
    LDX #0 : JSR line_init
    LDA #RED : JSR set_colour
    JSR torpedo_blob
.ft_frame
    JSR wait_frame
    JSR torpedo_blob                    \ erase
    LDX #0 : JSR line_step : BCS ft_done
    LDX #0 : JSR line_step : BCS ft_done
    JSR torpedo_blob
    JMP ft_frame
.ft_done
    RTS

\ EOR a 2x2 blob at the slot 0 position
.torpedo_blob
    LDX #0 : LDA ln_x : STA tb_x : LDA ln_y : STA tb_y
    JSR line_plot
    INC ln_x : JSR line_plot
    INC ln_y : JSR line_plot
    DEC ln_x : JSR line_plot
    DEC ln_y
    RTS

\ ---- Explosion: a growing dashed ring while the target flickers ----
.fx_explosion
    LDA #SND_EXPLOSION : JSR play_sound
    LDX fire_target : LDA en_sect,X : JSR sector_centre
    STA lx0 : STY ly0
    LDA #WHITE : JSR set_colour
    LDA #2 : STA fx_r
.fe_frame
    LDA fx_r : JSR circle_eor
    LDA fx_r : AND #4 : BEQ fe_wait     \ flicker the ship every other step
    JSR fx_target_sprite_xor
.fe_wait
    JSR wait_frame
    LDA #WHITE : JSR set_colour
    LDA fx_r : JSR circle_eor           \ erase
    LDA fx_r : AND #4 : BEQ fe_next
    JSR fx_target_sprite_xor            \ and back
.fe_next
    LDA #WHITE : JSR set_colour
    INC fx_r : INC fx_r
    LDA fx_r : CMP #24 : BCC fe_frame
    RTS

.fx_target_sprite_xor
    LDX fire_target : JSR enemy_sprite
    LDX fire_target : LDA en_sect,X : JMP blit_xor_sector

\ EOR the sprite at src onto sector A's cell
.blit_xor_sector
    PHA : AND #7 : TAX : LDA cell_col,X : STA fcol
    PLA : LSR A : LSR A : LSR A : TAX : LDA grid_y,X : STA gy
    LDA #6 : STA wx0 : LDA #CELL : STA wy0
    JMP blit_xor

\ ---- Enemy turn effects ----

\ Turn enemy 'actor' to face the player, a step at a time (cubes don't turn)
.fx_enemy_face
    LDX actor : LDA en_type,X : CMP #EN_CUBE : BEQ fef_done
    JSR facing_to_player : STA fx_r
.fef_step
    LDX actor : LDA en_dir,X : CMP fx_r : BEQ fef_done
    \ shortest way round
    LDA fx_r : SEC : SBC en_dir,X : AND #7 : CMP #5 : BCS fef_left
    INC en_dir,X : JMP fef_wrap
.fef_left
    DEC en_dir,X
.fef_wrap
    LDA en_dir,X : AND #7 : STA en_dir,X
    LDA en_sect,X : JSR draw_cell
    LDX #4 : JSR wait_frames
    JMP fef_step
.fef_done
    RTS

\ Yellow beams from the enemy's phaser points to the player
.fx_enemy_beam_on
    LDA pl_sect : JSR sector_centre
    STA beam_x1 : STA beam_x1+1 : STY beam_y1 : STY beam_y1+1
    LDX actor : LDA en_sect,X : JSR sector_centre : STA tmp : STY tmp+1
    LDX actor : LDA en_type,X : ASL A : ASL A : ASL A : ORA en_dir,X : TAY
    CLC : LDA tmp : ADC beam_dx0,Y : STA beam_x0
    CLC : LDA tmp+1 : ADC beam_dy0,Y : STA beam_y0
    CLC : LDA tmp : ADC beam_dx1,Y : STA beam_x0+1
    CLC : LDA tmp+1 : ADC beam_dy1,Y : STA beam_y0+1
    LDX actor : LDA en_type,X : CMP #EN_CUBE : BEQ febo_one
    LDA #2 : BNE febo_n
.febo_one
    LDA #1
.febo_n
    STA beam_n
    LDA #SND_ENEMY_PHASER : JSR play_sound
    LDA #YELLOW : JSR set_colour
    JSR beam_run
    LDX #BEAM_HOLD : JMP wait_frames

.fx_enemy_beam_off
    LDA #YELLOW : JSR set_colour
    JMP beam_run

\ Wait X frames, keeping tips timed
.wait_frames
    STX fx_wait
.wfs_loop
    JSR wait_frame
    JSR tip_tick
    DEC fx_wait : BNE wfs_loop
    RTS

.beam_n     EQUB 0
.beam_x0    SKIP 2
.beam_y0    SKIP 2
.beam_x1    SKIP 2
.beam_y1    SKIP 2
.beam_done  SKIP 2
.br_active  EQUB 0
.br_count   EQUB 0
.tb_x       EQUB 0
.tb_y       EQUB 0
.fx_r       EQUB 0
.fx_wait    EQUB 0
