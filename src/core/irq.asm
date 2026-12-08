\ ---------------------------------------------------------------------------
\ Interrupts: AMX mouse movement (user VIA CB1/CB2) and a vsync frame counter.
\ Everything else is passed on to the OS.
\ ---------------------------------------------------------------------------
.irq_install
    SEI
    LDA IRQ1V : STA old_irq : LDA IRQ1V+1 : STA old_irq+1
    LDA #LO(irq_handler) : STA IRQ1V
    LDA #HI(irq_handler) : STA IRQ1V+1
    LDA #0 : STA UVIA_DDRB              \ port B all inputs
    \ CB1 negative edge; CB2 negative edge in independent mode, so reading
    \ port B (which clears CB1) does not lose a pending Y movement
    LDA UVIA_PCR : AND #&0F : ORA #&20 : STA UVIA_PCR
    LDA #&18 : STA UVIA_IFR             \ clear pending CB1/CB2
    LDA #&98 : STA UVIA_IER             \ enable CB1 + CB2
    CLI
    RTS

.irq_handler
    LDA SVIA_IFR : AND #2 : BEQ irq_not_vsync
    INC frame                           \ leave the flag for the OS to clear
.irq_not_vsync
    LDA UVIA_IFR : AND #&18 : BEQ irq_chain
    STA mouse_ifr                       \ reading port B clears CB1
    LDA UVIA_ORB : STA mouse_orb
    LDA mouse_ifr : AND #&10 : BEQ irq_no_x
    LDA mouse_orb : AND #1 : BEQ irq_left
    \ right
    LDA mouse_x : CMP #LO(319) : LDA mouse_x+1 : SBC #HI(319) : BCS irq_no_x
    INC mouse_x : BNE irq_no_x : INC mouse_x+1
    JMP irq_no_x
.irq_left
    LDA mouse_x : ORA mouse_x+1 : BEQ irq_no_x
    LDA mouse_x : BNE irq_l1 : DEC mouse_x+1
.irq_l1
    DEC mouse_x
.irq_no_x
    LDA mouse_ifr : AND #&08 : BEQ irq_done
    STA UVIA_IFR                        \ clear CB2 (independent mode)
    LDA mouse_orb : AND #4 : BEQ irq_down
    LDA mouse_y : BEQ irq_done          \ up
    DEC mouse_y : JMP irq_done
.irq_down
    LDA mouse_y : CMP #255 : BEQ irq_done
    INC mouse_y
.irq_done
    LDA SVIA_IFR : AND #2 : BNE irq_chain   \ let the OS see a pending vsync
    LDA &FC                             \ OS saved A here
    RTI
.irq_chain
    JMP (old_irq)

\ Read the mouse buttons into 'buttons' (bit 0 left, 1 middle, 2 right)
.read_buttons
    LDA UVIA_ORB : EOR #&FF
    LSR A : LSR A : LSR A : LSR A : LSR A
    STA buttons
    RTS

\ Wait for the next vsync
.wait_frame
    LDA frame
.wf_loop
    CMP frame : BEQ wf_loop
    RTS
