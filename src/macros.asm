\ ---------------------------------------------------------------------------
\ Macros for setting up drawing and widget parameters
\ ---------------------------------------------------------------------------
MACRO XY x, y
    LDA #LO(x) : STA gx : LDA #HI(x) : STA gx+1
    LDA #y : STA gy
ENDMACRO

MACRO RECT x0, y0, x1, y1
    LDA #LO(x0) : STA gx : LDA #HI(x0) : STA gx+1 : LDA #y0 : STA gy
    LDA #LO(x1) : STA gx2 : LDA #HI(x1) : STA gx2+1 : LDA #y1 : STA gy2
ENDMACRO

MACRO WRECT x0, y0, x1, y1
    LDA #LO(x0) : STA wx0 : LDA #HI(x0) : STA wx0+1 : LDA #y0 : STA wy0
    LDA #LO(x1) : STA wx1 : LDA #HI(x1) : STA wx1+1 : LDA #y1 : STA wy1
ENDMACRO

MACRO STR s
    LDA #LO(s) : STA strp : LDA #HI(s) : STA strp+1
ENDMACRO

MACRO VAL v, m
    LDA #LO(v) : STA wval : LDA #HI(v) : STA wval+1
    LDA #LO(m) : STA wmax : LDA #HI(m) : STA wmax+1
ENDMACRO

MACRO REGION x0, y0, x1, y1, handler
    EQUW x0 : EQUB y0 : EQUW x1 : EQUB y1 : EQUW handler
ENDMACRO
