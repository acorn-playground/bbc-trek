\ ---------------------------------------------------------------------------
\ Two sideways RAM banks: A (the main game screen) is normally paged in;
\ B holds the screens that are only shown now and then. Both start with the
\ same common block (font, widgets, formatting), so that code works in either.
\ ---------------------------------------------------------------------------

\ Call address X (lo) / Y (hi) in bank B, then page bank A back in
.call_bank_b
    STX cb_jsr+1 : STY cb_jsr+2
    LDA bank_b : STA ROMSEL_COPY : STA ROMSEL
.cb_jsr
    JSR &FFFF
    LDA bank_a : STA ROMSEL_COPY : STA ROMSEL
    RTS

MACRO CALL_B addr
    LDX #LO(addr) : LDY #HI(addr) : JSR call_bank_b
ENDMACRO
