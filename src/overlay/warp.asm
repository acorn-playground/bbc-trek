\ ---------------------------------------------------------------------------
\ Warp effect (effects/WarpingAnimation.tsx): stars streaming out from the
\ centre of the scanner, faster and faster, then a white flash. Bank B.
\ Stars move in 8.8 fixed point relative to the centre; each frame their
\ speed grows by an eighth.
\ ---------------------------------------------------------------------------
WS_STARS  = 40
WS_FRAMES = 70
WS_CX = GRID_X0 + 4 * CELL
WS_CY = GRID_Y0 + 4 * CELL
WS_EDGE = 4 * CELL - 1                  \ furthest a star can be from the centre

.warp_animation
    LDA #SND_WARP : JSR play_sound
    RECT GRID_X0, GRID_Y0, GRID_X0 + 8 * CELL - 1, GRID_Y0 + 8 * CELL - 1
    LDA #BLACK : JSR set_colour : JSR fill_rect
    LDX #WS_STARS - 1
.wa_init
    LDA #0 : STA ws_na,X
    JSR ws_spawn
    \ spread them out to start with
    JSR rand : AND #15 : STA ws_steps
    LDX ws_x
.wa_pre
    JSR ws_move
    DEC ws_steps : BPL wa_pre
    DEX : BPL wa_init
    LDA #WS_FRAMES : STA ws_frame
.wa_frame
    LDX #WS_STARS - 1
.wa_star
    \ each star shows where it is and where it was: a streak that
    \ lengthens as it speeds up
    LDA ws_na,X : BEQ wa_shift
    LDA ws_ax,X : STA gx : LDA ws_ay,X : STA gy : JSR ws_xor   \ erase the older one
.wa_shift
    LDA ws_nb,X : STA ws_na,X
    LDA ws_bx,X : STA ws_ax,X : LDA ws_by,X : STA ws_ay,X
    JSR ws_move
    JSR ws_onscreen : BCS wa_respawn
    LDA ws_px_hi,X : CLC : ADC #WS_CX : STA ws_bx,X : STA gx
    LDA ws_py_hi,X : CLC : ADC #WS_CY : STA ws_by,X : STA gy
    LDA #1 : STA ws_nb,X
    JSR ws_xor
    JMP wa_next
.wa_respawn
    JSR ws_spawn
.wa_next
    DEX : BPL wa_star
    JSR wait_frame
    DEC ws_frame : BNE wa_frame
    \ the flash
    RECT GRID_X0, GRID_Y0, GRID_X0 + 8 * CELL - 1, GRID_Y0 + 8 * CELL - 1
    LDA #WHITE : JSR set_dither25 : JSR fill_rect
    LDX #3 : JSR ov_wait
    LDA #WHITE : JSR set_dither50 : JSR fill_rect
    LDX #3 : JSR ov_wait
    LDA #WHITE : JSR set_colour : JSR fill_rect
    LDX #8 : JMP ov_wait

\ New star X at the centre with a random direction (not drawn yet)
.ws_spawn
    LDA #0 : STA ws_nb,X
    STA ws_px_lo,X : STA ws_px_hi,X : STA ws_py_lo,X : STA ws_py_hi,X
    STX ws_x
    JSR rand : LDX ws_x : STA ws_vx_lo,X
    LDA #0 : LDY ws_vx_lo,X : BPL ws_vxp
    LDA #&FF
.ws_vxp
    STA ws_vx_hi,X
    JSR rand : LDX ws_x : STA ws_vy_lo,X
    LDA #0 : LDY ws_vy_lo,X : BPL ws_vyp
    LDA #&FF
.ws_vyp
    STA ws_vy_hi,X
    RTS

\ v += v / 8; p += v (signed 16 bit)
.ws_move
    LDA ws_vx_hi,X : STA tmp+1 : LDA ws_vx_lo,X : STA tmp
    JSR asr3
    CLC : LDA ws_vx_lo,X : ADC tmp : STA ws_vx_lo,X
    LDA ws_vx_hi,X : ADC tmp+1 : STA ws_vx_hi,X
    CLC : LDA ws_px_lo,X : ADC ws_vx_lo,X : STA ws_px_lo,X
    LDA ws_px_hi,X : ADC ws_vx_hi,X : STA ws_px_hi,X
    LDA ws_vy_hi,X : STA tmp+1 : LDA ws_vy_lo,X : STA tmp
    JSR asr3
    CLC : LDA ws_vy_lo,X : ADC tmp : STA ws_vy_lo,X
    LDA ws_vy_hi,X : ADC tmp+1 : STA ws_vy_hi,X
    CLC : LDA ws_py_lo,X : ADC ws_vy_lo,X : STA ws_py_lo,X
    LDA ws_py_hi,X : ADC ws_vy_hi,X : STA ws_py_hi,X
    RTS

\ tmp (16 bit signed) >>= 3
.asr3
    LDY #3
.asr_loop
    LDA tmp+1 : CMP #&80 : ROR tmp+1 : ROR tmp
    DEY : BNE asr_loop
    RTS

\ C set if star X has left the scanner
.ws_onscreen
    LDA ws_px_hi,X : CLC : ADC #WS_EDGE : CMP #2 * WS_EDGE + 1 : BCS wo_done
    LDA ws_py_hi,X : CLC : ADC #WS_EDGE : CMP #2 * WS_EDGE + 1
.wo_done
    RTS

\ EOR a white pixel at gx (low byte), gy; X preserved
.ws_xor
    STX ws_x
    LDA #0 : STA gx+1
    JSR plot_xor
    LDX ws_x
    RTS

.ws_frame   EQUB 0
.ws_steps   EQUB 0
.ws_x       EQUB 0
.ws_na      SKIP WS_STARS            \ older point drawn?
.ws_ax      SKIP WS_STARS
.ws_ay      SKIP WS_STARS
.ws_nb      SKIP WS_STARS            \ newer point drawn?
.ws_bx      SKIP WS_STARS
.ws_by      SKIP WS_STARS
.ws_px_lo   SKIP WS_STARS
.ws_px_hi   SKIP WS_STARS
.ws_py_lo   SKIP WS_STARS
.ws_py_hi   SKIP WS_STARS
.ws_vx_lo   SKIP WS_STARS
.ws_vx_hi   SKIP WS_STARS
.ws_vy_lo   SKIP WS_STARS
.ws_vy_hi   SKIP WS_STARS
