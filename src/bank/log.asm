\ ---------------------------------------------------------------------------
\ Game log (actions/logs.ts): messages are built in log_line, kept in a ring
\ of the last LOG_ENTRIES for the LOGS panel, and shown as a tip.
\ ---------------------------------------------------------------------------
LOG_ENTRIES = 16
LOG_LEN     = 48                        \ colour byte + text + 0

.log_start
    LDA #0 : STA log_pos : STA log_line
    RTS

\ Append the string at strp
.log_append
    LDY #0
.la_loop
    LDA (strp),Y : BEQ la_done
    LDX log_pos : CPX #LOG_LEN - 2 : BCS la_done
    STA log_line,X
    INC log_pos : INY : BNE la_loop
.la_done
    LDX log_pos : LDA #0 : STA log_line,X
    RTS

\ Append the name of shield hit_q
.log_shield_name
    LDX hit_q
    LDA shield_long_lo,X : STA strp : LDA shield_long_hi,X : STA strp+1
    JMP log_append

\ Log the string at strp on its own
.log_white
    JSR log_start : JSR log_append : JMP log_end_green
.log_red
    JSR log_start : JSR log_append
    \ fall through
.log_end_red
    LDA #RED : BNE log_end
.log_end_yellow
    LDA #YELLOW : BNE log_end
.log_end_green
    LDA #WHITE                          \ the original's green: white here
.log_end
    \ store colour + text in the ring
    STA log_colour
    LDX log_head
    LDA log_addr_lo,X : STA ptr : LDA log_addr_hi,X : STA ptr+1
    LDY #0 : LDA log_colour : STA (ptr),Y
.le_copy
    LDA log_line,Y : INY : STA (ptr),Y
    TAX : BNE le_copy                   \ up to and including the 0
    LDA log_head : CLC : ADC #1 : AND #LOG_ENTRIES - 1 : STA log_head
    LDA log_count : CMP #LOG_ENTRIES : BCS le_full
    INC log_count
.le_full
    \ white (green) messages don't pop up, like the original
    LDA log_colour : CMP #WHITE : BEQ le_done
    STR log_line : LDA log_colour
    JMP show_tip
.le_done
    RTS

.log_addr_lo FOR i, 0, LOG_ENTRIES - 1 : EQUB LO(LOG_BUF + i * LOG_LEN) : NEXT
.log_addr_hi FOR i, 0, LOG_ENTRIES - 1 : EQUB HI(LOG_BUF + i * LOG_LEN) : NEXT

.log_line   SKIP LOG_LEN
.log_pos    EQUB 0
.log_colour EQUB 0

