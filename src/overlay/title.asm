\ ---------------------------------------------------------------------------
\ Title screen (TitleScreen.tsx) and a short ABOUT page. Bank B.
\ ---------------------------------------------------------------------------
TITLE_X = 48                            \ must be a multiple of 4
TITLE_Y = 52
TBN_Y0 = 186 : TBN_Y1 = TBN_Y0 + 14       \ the three buttons
TBN_W = 80 : TBN_GAP = 8
TBN_X0 = (320 - 3 * TBN_W - 2 * TBN_GAP) DIV 2
ABOUT_Y = 56

\ Clear the screen to black with a scattering of stars
.cls_stars
    RECT 0, 0, 319, 255
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA #90 : STA ts_rows
.cs_star
    JSR rand : STA gx : LDA #0 : STA gx+1
    JSR rand : AND #1 : BEQ cs_x
    LDA gx : CMP #64 : BCS cs_x
    INC gx+1
.cs_x
    JSR rand : STA gy
    JSR rand : AND #3 : BEQ cs_white
    LDA #RED : BNE cs_col
.cs_white
    LDA #WHITE
.cs_col
    JSR set_colour : JSR plot
    DEC ts_rows : BNE cs_star
    RTS

\ Centre the string at strp at big_scale on the screen, line A, colour Y
.big_centred
    PHA
    LDA #LO(160) : STA bc_cx : LDA #HI(160) : STA bc_cx+1
    PLA
    \ fall through

\ ...centred on x = bc_cx instead
.big_centred_at
    STA gy : STY ts_col
    JSR text_width_big : LSR A : STA tmp+2
    SEC : LDA bc_cx : SBC tmp+2 : STA gx
    LDA bc_cx+1 : SBC #0 : STA gx+1
    LDA ts_col : JMP draw_text_big
.bc_cx  EQUW 160

.draw_title
    LDA #0 : STA about_shown
    JSR cls_stars
    LDA #4 : STA big_scale
    STR str_bbc_trek : LDA #14 : LDY #WHITE : JSR big_centred
    JSR draw_title_ship
    JSR draw_title_buttons
    XY 292, 244
    STR str_version : LDA #WHITE : JMP draw_text

.draw_title_buttons
    LDA #WHITE : STA wcol
    LDA #0 : STA wdis
    WRECT TBN_X0, TBN_Y0, TBN_X0 + TBN_W - 1, TBN_Y1
    STR str_new_game : JSR draw_button
    \ CONTINUE only with a game in progress
    LDA game_started : EOR #1 : STA wdis
    LDA game_state : BEQ dtb_cont
    LDA #1 : STA wdis
.dtb_cont
    WRECT TBN_X0 + TBN_W + TBN_GAP, TBN_Y0, TBN_X0 + 2 * TBN_W + TBN_GAP - 1, TBN_Y1
    STR str_continue : JSR draw_button
    LDA #0 : STA wdis
    WRECT TBN_X0 + 2 * (TBN_W + TBN_GAP), TBN_Y0, TBN_X0 + 3 * TBN_W + 2 * TBN_GAP - 1, TBN_Y1
    STR str_about : JMP draw_button

\ Expand the 1-bit image to white pixels on screen
.draw_title_ship
    LDA #LO(title_image) : STA src : LDA #HI(title_image) : STA src+1
    LDA #TITLE_Y : STA ts_y
    LDA #TITLE_H : STA ts_rows
.dts_row
    LDA #TITLE_X DIV 4 : STA fcol
    LDA ts_y : STA gy
    JSR calc_col_ptr : STY ts_line
    LDA #TITLE_W DIV 8 : STA ts_bytes
.dts_byte
    LDY #0 : LDA (src),Y : STA ts_b
    INC src : BNE dts_s : INC src+1
.dts_s
    LDA ts_b : LSR A : LSR A : LSR A : LSR A : TAY
    LDA nibble_white,Y : LDY ts_line : STA (ptr),Y
    JSR dts_next_col
    LDA ts_b : AND #&0F : TAY
    LDA nibble_white,Y : LDY ts_line : STA (ptr),Y
    JSR dts_next_col
    DEC ts_bytes : BNE dts_byte
    INC ts_y
    DEC ts_rows : BNE dts_row
    RTS
.dts_next_col
    CLC : LDA ptr : ADC #8 : STA ptr : BCC dnc_done : INC ptr+1
.dnc_done
    RTS

\ 4 pixels (bit 3 = leftmost) -> Mode 1 byte in white
.nibble_white
    FOR n, 0, 15
        EQUB ((n AND 8) DIV 8) * &88 + ((n AND 4) DIV 4) * &44 + ((n AND 2) DIV 2) * &22 + (n AND 1) * &11
    NEXT

.title_click
    LDA #OV_NONE : STA ov_action
    LDA about_shown : BEQ tic_title
    \ ABOUT: the BACK button
    LDA hy : CMP #ABOUT_BTN_Y0 : BCC tic_done
    CMP #ABOUT_BTN_Y1 + 1 : BCS tic_done
    JMP draw_title
.tic_title
    LDA hy : CMP #TBN_Y0 : BCC tic_done
    CMP #TBN_Y1 + 1 : BCS tic_done
    LDA hx+1 : BNE tic_about
    LDA hx : CMP #TBN_X0 : BCC tic_done
    CMP #TBN_X0 + TBN_W : BCS tic_not_new
    LDA #OV_NEW_GAME : STA ov_action
    RTS
.tic_not_new
    CMP #TBN_X0 + 2 * TBN_W + TBN_GAP : BCS tic_about
    LDA game_started : BEQ tic_done
    LDA game_state : BNE tic_done
    LDA #OV_CONTINUE : STA ov_action
    RTS
.tic_about
    JMP draw_about
.tic_done
    RTS

\ ---- ABOUT ----
ABOUT_BTN_Y0 = 220 : ABOUT_BTN_Y1 = ABOUT_BTN_Y0 + 14
.draw_about
    LDA #1 : STA about_shown
    RECT 0, ABOUT_Y - 4, 319, 255
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDA #ABOUT_Y : STA ts_y
    LDX #0
.da_line
    STX ts_b
    LDA about_lo,X : STA strp : LDA about_hi,X : STA strp+1
    LDA #20 : STA gx : LDA #0 : STA gx+1
    LDA ts_y : STA gy
    LDA about_col,X : JSR draw_text
    CLC : LDA ts_y : ADC #11 : STA ts_y
    LDX ts_b : INX : CPX #ABOUT_LINES : BNE da_line
    WRECT 120, ABOUT_BTN_Y0, 199, ABOUT_BTN_Y1
    LDA #WHITE : STA wcol : LDA #0 : STA wdis
    STR str_back : JMP draw_button

ABOUT_LINES = 13
.about_lo
    EQUB LO(about_0)
    EQUB LO(about_1)
    EQUB LO(about_2)
    EQUB LO(about_3)
    EQUB LO(about_4)
    EQUB LO(about_5)
    EQUB LO(about_6)
    EQUB LO(about_7)
    EQUB LO(about_8)
    EQUB LO(about_9)
    EQUB LO(about_10)
    EQUB LO(about_11)
    EQUB LO(about_12)
.about_hi
    EQUB HI(about_0)
    EQUB HI(about_1)
    EQUB HI(about_2)
    EQUB HI(about_3)
    EQUB HI(about_4)
    EQUB HI(about_5)
    EQUB HI(about_6)
    EQUB HI(about_7)
    EQUB HI(about_8)
    EQUB HI(about_9)
    EQUB HI(about_10)
    EQUB HI(about_11)
    EQUB HI(about_12)
.about_col
    EQUB YELLOW, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, YELLOW

.ts_y       EQUB 0
.ts_rows    EQUB 0
.ts_bytes   EQUB 0
.ts_line    EQUB 0
.ts_b       EQUB 0
.ts_col     EQUB 0
.about_shown EQUB 0

.str_bbc_trek    EQUS "BBC-TREK", 0
.str_version    EQUS "v1.00", 0
.str_new_game   EQUS "NEW GAME", 0
.str_continue   EQUS "CONTINUE", 0
.str_about      EQUS "ABOUT", 0
.str_back       EQUS "BACK", 0
.about_0 EQUS "BBC-Trek for the BBC Micro", 0
.about_1 EQUS "A port of TS-Trek by James Randall, based on", 0
.about_2 EQUS "the classic mainframe game of Star Trek.", 0
.about_3 EQUB 0
.about_4 EQUS "The enemy have invaded your part of the galaxy", 0
.about_5 EQUS "and you're the only ship that can stop them.", 0
.about_6 EQUS "Drag your ship to move within a quadrant.", 0
.about_7 EQUS "Click an enemy to target it, then fire phasers", 0
.about_8 EQUS "or torpedoes. Click the shield dial to raise", 0
.about_9 EQUS "your shields or top them up. Use LONG RANGE to", 0
.about_10 EQUS "warp between quadrants and dock at starbases", 0
.about_11 EQUS "to resupply and repair.", 0
.about_12 EQUS "Played with an AMX mouse.", 0
