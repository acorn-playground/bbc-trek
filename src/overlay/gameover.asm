\ ---------------------------------------------------------------------------
\ End of the game (GameOverAnimation.tsx, WarpingAnimation.tsx) with the
\ final score (models/scores.ts). Bank B.
\ ---------------------------------------------------------------------------
DISSOLVE_FRAMES = 60

.show_game_over
    LDA game_state : CMP #GAME_VICTORY : BNE sgo_defeat
    \ victory: warp away (WarpingAnimation with isGameOver)
    JSR warp_animation
    JSR cls_stars
    LDA #3 : STA big_scale
    STR str_you_won : LDA #60 : LDY #YELLOW : JSR big_centred
    JMP sgo_score
.sgo_defeat
    \ defeat: the ship breaks up (GameOverAnimation)
    LDA #SND_BIG_EXPLOSION : JSR play_sound
    LDA #DISSOLVE_FRAMES : STA go_frame
.sgo_dissolve
    LDA #24 : STA go_blocks
.sgo_block
    JSR rand : AND #63 : CMP #40 : BCS sgo_block
    ASL A : ASL A : ASL A : STA gx : LDA #0 : ROL A : STA gx+1
    CLC : LDA gx : ADC #7 : STA gx2 : LDA gx+1 : ADC #0 : STA gx2+1
    JSR rand : AND #&F8 : STA gy : ORA #7 : STA gy2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    DEC go_blocks : BNE sgo_block
    JSR wait_frame
    DEC go_frame : BNE sgo_dissolve
    JSR cls_stars
    LDA #3 : STA big_scale
    STR str_game_over : LDA #60 : LDY #RED : JSR big_centred
.sgo_score
    JSR compute_score
    JSR format_score
    LDX #&FF
.sgo_len
    INX : LDA numbuf,X : BNE sgo_len
.sgo_copy
    LDA numbuf,X : STA str_final_score_n,X
    DEX : BPL sgo_copy
    LDA #2 : STA big_scale
    STR str_final_score : LDA #120 : LDY #WHITE : JSR big_centred
    LDA #1 : STA big_scale
    STR str_click_again : LDA #200 : LDY #WHITE : JMP big_centred

.gameover_click
    LDA #OV_TITLE : STA ov_action
    RTS

.go_frame  EQUB 0
.go_blocks EQUB 0

\ score = 5 * scouts + 10 * warbirds + 50 * cubes - stardates taken
\         (rounded) - 250 if the ship was lost. Signed, in score.
.compute_score
    LDA killed : STA wval : LDA #0 : STA wval+1
    LDA #5 : JSR mul16x8
    LDA num : STA score : LDA num+1 : STA score+1
    LDA killed+1 : STA wval
    LDA #10 : JSR mul16x8
    CLC : LDA score : ADC num : STA score : LDA score+1 : ADC num+1 : STA score+1
    LDA killed+2 : STA wval
    LDA #50 : JSR mul16x8
    CLC : LDA score : ADC num : STA score : LDA score+1 : ADC num+1 : STA score+1
    \ time: (elapsed + 50) / 100
    CLC : LDA elapsed : ADC #50 : STA num : LDA elapsed+1 : ADC #0 : STA num+1
    LDA #0 : ADC #0 : STA num+2
    LDA #100 : STA den : LDA #0 : STA den+1
    JSR div24x16
    SEC : LDA score : SBC num : STA score : LDA score+1 : SBC num+1 : STA score+1
    LDA game_state : CMP #GAME_DEFEAT : BNE cs_done
    SEC : LDA score : SBC #LO(250) : STA score : LDA score+1 : SBC #HI(250) : STA score+1
.cs_done
    RTS

\ numbuf = score as signed decimal
.format_score
    LDA score+1 : BPL fsc_pos
    SEC : LDA #0 : SBC score : STA wval : LDA #0 : SBC score+1 : STA wval+1
    JSR format_u16
    LDX #&FF
.fsc_end
    INX : LDA numbuf,X : BNE fsc_end
.fsc_shift
    LDA numbuf,X : STA numbuf+1,X : DEX : BPL fsc_shift
    LDA #'-' : STA numbuf
    RTS
.fsc_pos
    LDA score : STA wval : LDA score+1 : STA wval+1
    JMP format_u16

.score              EQUW 0
.str_you_won        EQUS "YOU WON!!!", 0
.str_game_over      EQUS "GAME OVER", 0
.str_final_score    EQUS "FINAL SCORE "
.str_final_score_n  EQUS "000000", 0
.str_click_again    EQUS "Click to continue", 0
