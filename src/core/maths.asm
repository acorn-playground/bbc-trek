\ ---------------------------------------------------------------------------
\ Integer maths
\ ---------------------------------------------------------------------------

\ num (24 bit) = wval (16 bit) * A (8 bit)
.mul16x8
    STA tmp
    LDA #0 : STA num : STA num+1 : STA num+2
    LDA wval : STA tmp+1 : LDA wval+1 : STA tmp+2 : LDA #0 : STA tmp+3
    LDX #8
.mul_loop
    LSR tmp : BCC mul_skip
    CLC
    LDA num : ADC tmp+1 : STA num
    LDA num+1 : ADC tmp+2 : STA num+1
    LDA num+2 : ADC tmp+3 : STA num+2
.mul_skip
    ASL tmp+1 : ROL tmp+2 : ROL tmp+3
    DEX : BNE mul_loop
    RTS

\ num (24 bit) = wval * mulb (both 16 bit; the product must fit in 24 bits)
.mul16x16
    LDA #0 : STA num : STA num+1 : STA num+2
    LDA wval : STA tmp+1 : LDA wval+1 : STA tmp+2 : LDA #0 : STA tmp+3
    LDA mulb : STA tmp : LDA mulb+1 : STA tmp+4
    LDX #16
.m16_loop
    LSR tmp+4 : ROR tmp : BCC m16_skip
    CLC
    LDA num : ADC tmp+1 : STA num
    LDA num+1 : ADC tmp+2 : STA num+1
    LDA num+2 : ADC tmp+3 : STA num+2
.m16_skip
    ASL tmp+1 : ROL tmp+2 : ROL tmp+3
    DEX : BNE m16_loop
    RTS

\ num (24 bit) = num / den (16 bit), remainder in rem
.div24x16
    LDA #0 : STA rem : STA rem+1
    LDX #24
.div_loop
    ASL num : ROL num+1 : ROL num+2
    ROL rem : ROL rem+1
    SEC
    LDA rem : SBC den : TAY
    LDA rem+1 : SBC den+1 : BCC div_skip
    STA rem+1 : STY rem
    INC num
.div_skip
    DEX : BNE div_loop
    RTS

\ A = wval * A / wmax (bar lengths). Result must fit in 8 bits.
.scale_value
    JSR mul16x8
    LDA wmax : STA den : LDA wmax+1 : STA den+1
    ORA den : BEQ sv_zero
    JSR div24x16
    LDA num
    RTS
.sv_zero
    LDA #0
    RTS

\ A = next pseudo-random byte (16-bit Galois LFSR, 8 steps)
.rand
    LDX #8
    LDA seed
.rand_bit
    ASL A : ROL seed+1 : BCC rand_nofb
    EOR #&2D
.rand_nofb
    DEX : BNE rand_bit
    STA seed
    RTS
.seed   EQUW &ACE1
