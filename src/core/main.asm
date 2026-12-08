\ ---------------------------------------------------------------------------
\ Core entry point and main loop
\ ---------------------------------------------------------------------------
.core_entry
    LDX #&FF : TXS
    LDX #0
.ce_vdu
    LDA init_vdu,X : JSR OSWRCH
    INX : CPX #init_vdu_end - init_vdu : BNE ce_vdu

    LDA #LO(160) : STA mouse_x : LDA #HI(160) : STA mouse_x+1
    LDA #128 : STA mouse_y
    LDA #0 : STA ptr_on
    JSR irq_install

    LDA #0 : STA fill_xor
    JSR sound_init
    JMP game_main

.init_vdu
    EQUB 22, 1                          \ MODE 1
    EQUB 23, 1, 0, 0, 0, 0, 0, 0, 0, 0  \ cursor off
.init_vdu_end
