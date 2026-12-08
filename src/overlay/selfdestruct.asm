\ ---------------------------------------------------------------------------
\ Self-destruct (StartSelfDestruct.tsx, SelfDestructAnimation.tsx): confirm,
\ then a five second countdown that can be aborted, then the end. Bank B.
\ ---------------------------------------------------------------------------
SD_CX = (OV_X0 + OV_X1 + 1) DIV 2
SD_ACT_Y0 = OV_Y1 - 42 : SD_ACT_Y1 = SD_ACT_Y0 + 14
SD_ABORT_Y0 = OV_Y1 - 22 : SD_ABORT_Y1 = SD_ABORT_Y0 + 14

.draw_self_destruct
    WRECT OV_X0, OV_Y0, OV_X1, OV_Y1
    LDA #RED : STA wcol : LDA #0 : STA wdis : JSR draw_panel
    LDA #LO(SD_CX) : STA bc_cx : LDA #HI(SD_CX) : STA bc_cx+1
    LDA #2 : STA big_scale
    STR str_danger : LDA #OV_Y0 + 10 : LDY #RED : JSR big_centred_at
    LDX #0
.dsd_line
    STX sd_i
    LDA sd_text_lo,X : STA strp : LDA sd_text_hi,X : STA strp+1
    LDA #OV_IN_X0 : STA gx : LDA #0 : STA gx+1
    TXA : ASL A : ASL A : ADC sd_i : ASL A : ADC #OV_Y0 + 40 : STA gy   \ 10 per line
    LDA #WHITE : JSR draw_text
    LDX sd_i : INX : CPX #5 : BNE dsd_line
    WRECT OV_IN_X0, SD_ACT_Y0, OV_IN_X1, SD_ACT_Y1
    LDA #RED : STA wcol
    STR str_activate : JSR draw_button
    \ fall through

.draw_abort_button
    WRECT OV_IN_X0, SD_ABORT_Y0, OV_IN_X1, SD_ABORT_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    STR str_abort : JMP draw_button

.self_destruct_click
    JSR ov_outside : BCS sdc_done
    LDA #OV_CLOSE : STA ov_action
    LDA hy : CMP #SD_ABORT_Y0 : BCS sdc_done        \ ABORT (or below)
    CMP #SD_ACT_Y0 : BCC sdc_nothing
    JMP self_destruct_countdown
.sdc_nothing
    LDA #OV_NONE : STA ov_action
.sdc_done
    RTS

\ 5, 4, 3, 2, 1 - with ABORT still working - then DESTRUCT!! and the end
.self_destruct_countdown
    JSR read_buttons : LDA buttons : STA sd_old     \ the click that got us here
    LDA #5 : STA sd_count
.sdcd_digit
    RECT OV_IN_X0, OV_Y0 + 4, OV_IN_X1, SD_ABORT_Y0 - 2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA #1 : STA big_scale
    STR str_countdown : LDA #OV_Y0 + 20 : LDY #RED : JSR big_centred_at
    LDA sd_count : ORA #'0' : STA str_digit
    LDA #8 : STA big_scale
    STR str_digit : LDA #OV_Y0 + 50 : LDY #RED : JSR big_centred_at
    LDA #SND_BEEP : JSR play_sound
    \ the rest of the second (drawing took some), watching for ABORT
    LDA #38 : STA sd_wait
    JSR pointer_show
.sdcd_wait
    JSR wait_frame
    JSR pointer_moved : BEQ sdcd_still
    JSR pointer_hide : JSR pointer_show
.sdcd_still
    JSR read_buttons
    LDA sd_old : EOR #&FF : AND buttons : AND #1
    LDX buttons : STX sd_old
    CMP #0 : BEQ sdcd_no_click
    SEI : LDA mouse_y : STA hy : CLI
    LDA hy : CMP #SD_ABORT_Y0 : BCC sdcd_no_click
    CMP #SD_ABORT_Y1 + 1 : BCS sdcd_no_click
    JSR pointer_hide
    LDA #OV_CLOSE : STA ov_action        \ aborted
    RTS
.sdcd_no_click
    DEC sd_wait : BNE sdcd_wait
    JSR pointer_hide
    DEC sd_count : BEQ sdcd_destruct
    JMP sdcd_digit
.sdcd_destruct

    \ DESTRUCT!! flashing every 150ms for three seconds
    RECT OV_IN_X0, OV_Y0 + 4, OV_IN_X1, OV_Y1 - 2
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA #20 : STA sd_count
.sdcd_flash
    LDA #3 : STA big_scale
    STR str_destruct
    LDA sd_count : AND #1 : BEQ sdcd_red
    LDY #BLACK : BNE sdcd_draw
.sdcd_red
    LDY #RED
.sdcd_draw
    LDA #OV_Y0 + 80 : JSR big_centred_at
    LDX #7 : JSR ov_wait
    DEC sd_count : BNE sdcd_flash
    LDA #SND_BIG_EXPLOSION : JSR play_sound
    LDA #GAME_DEFEAT : STA game_state
    LDA #OV_GAMEOVER : STA ov_action
    RTS

.sd_i     EQUB 0
.sd_count EQUB 0
.sd_wait  EQUB 0
.sd_old   EQUB &FF
.str_digit EQUS "5", 0
.sd_text_lo EQUB LO(str_sd1), LO(str_sd2), LO(str_sd3), LO(str_sd4), LO(str_sd5)
.sd_text_hi EQUB HI(str_sd1), HI(str_sd2), HI(str_sd3), HI(str_sd4), HI(str_sd5)
.str_danger     EQUS "DANGER!!", 0
.str_sd1        EQUS "Activating self-destruct will", 0
.str_sd2        EQUS "result in total loss of ship", 0
.str_sd3        EQUS "and crew. Once activated you", 0
.str_sd4        EQUS "will have 5 seconds to stop", 0
.str_sd5        EQUS "the countdown.", 0
.str_activate   EQUS "ACTIVATE SELF-DESTRUCT", 0
.str_abort      EQUS "ABORT", 0
.str_countdown  EQUS "SELF-DESTRUCT IN", 0
.str_destruct   EQUS "DESTRUCT!!", 0
