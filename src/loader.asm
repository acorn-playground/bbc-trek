\ ---------------------------------------------------------------------------
\ Loader: finds a free sideways RAM bank, loads BANK into it, loads CORE and
\ moves it down to CORE_ORG, then starts the game.
\ ---------------------------------------------------------------------------
ld_src = &80
ld_dst = &82

ORG LOADER_ORG
.loader_start
    LDX #LO(msg_loading) : LDY #HI(msg_loading) : JSR loader_print

    \ Look for two writable banks with nothing registered in the ROM type table
    LDA ROMSEL_COPY : STA old_bank
    LDA #&FF : STA bank_a : STA bank_b
    LDX #15
.find_bank
    LDA ROM_TYPES,X : BNE next_bank
    STX ROMSEL_COPY : STX ROMSEL
    LDA &8008 : EOR #&FF : STA &8008
    CMP &8008 : PHP
    EOR #&FF : STA &8008            \ put it back
    PLP : BNE next_bank
    LDA bank_a : BPL found_second
    STX bank_a : JMP next_bank
.found_second
    STX bank_b : JMP found_banks
.next_bank
    DEX : BPL find_bank
    JSR restore_bank
    LDX #LO(msg_noram) : LDY #HI(msg_noram) : JSR loader_print
    RTS

.found_banks
    JSR restore_bank
    \ bank A: the whole image
    LDX #LO(cmd_bank_a) : LDY #HI(cmd_bank_a) : JSR OSCLI
    SEI
    LDA bank_a : STA ROMSEL_COPY : STA ROMSEL
    LDA #HI(LOAD_ADDR) : LDX #HI(BANK_ORG) : LDY #&40 : JSR copy_pages
    \ bank B: the common block from the same image, then its own code
    LDA bank_b : STA ROMSEL_COPY : STA ROMSEL
    LDA #HI(LOAD_ADDR) : LDX #HI(BANK_ORG) : LDY #HI(common_end - BANK_ORG) : JSR copy_pages
    JSR restore_bank
    CLI
    LDX #LO(cmd_bank_b) : LDY #HI(cmd_bank_b) : JSR OSCLI
    SEI
    LDA bank_b : STA ROMSEL_COPY : STA ROMSEL
    LDA #HI(LOAD_ADDR) : LDX #HI(common_end) : LDY #HI(BANK_LIMIT - common_end) : JSR copy_pages
    JSR restore_bank
    CLI

    LDX #LO(cmd_core) : LDY #HI(cmd_core) : JSR OSCLI
    SEI
    LDA bank_a : STA ROMSEL_COPY : STA ROMSEL
    LDA #HI(LOAD_ADDR) : LDX #HI(CORE_ORG) : LDY #HI(STATE_ORG - CORE_ORG) : JSR copy_pages
    CLI
    JMP core_entry

.restore_bank
    LDA old_bank : STA ROMSEL_COPY : STA ROMSEL
    RTS

\ Copy Y pages from page A to page X
.copy_pages
    STA ld_src+1 : STX ld_dst+1
    LDA #0 : STA ld_src : STA ld_dst
    LDX #0
.cp_loop
    LDA (ld_src,X) : STA (ld_dst,X)
    INC ld_src : INC ld_dst : BNE cp_loop
    INC ld_src+1 : INC ld_dst+1
    DEY : BNE cp_loop
    RTS

.loader_print
    STX ld_src : STY ld_src+1
    LDY #0
.lp_loop
    LDA (ld_src),Y : BEQ lp_done
    JSR OSWRCH : INY : BNE lp_loop
.lp_done
    RTS

.old_bank   EQUB 0
.msg_loading EQUS "BBC-Trek loading...", 13, 10, 0
.msg_noram  EQUS "Needs 32K of free sideways RAM", 13, 10, 0
.cmd_bank_a EQUS "LOAD BANKA 3000", 13
.cmd_bank_b EQUS "LOAD BANKB 3000", 13
.cmd_core   EQUS "LOAD CORE 3000", 13
.loader_end

