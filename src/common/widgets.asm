\ ---------------------------------------------------------------------------
\ UI widgets: buttons, gauges, right-aligned text, the shield dial
\ ---------------------------------------------------------------------------

\ gx..gx2, gy..gy2 = wx0..wx1, wy0..wy1
.wrect_to_g
    LDA wx0 : STA gx : LDA wx0+1 : STA gx+1 : LDA wy0 : STA gy
    LDA wx1 : STA gx2 : LDA wx1+1 : STA gx2+1 : LDA wy1 : STA gy2
    RTS

\ Set the colour for widget outlines and labels: wcol, or a 50% dither of
\ it when wdis is non-zero (disabled)
.set_widget_colour
    LDA wdis : BNE swc_dim
    LDA wcol : JMP set_colour
.swc_dim
    LDA wcol : JMP set_dither50

\ Black box with a border in colour wcol
.draw_panel
    JSR wrect_to_g
    LDA #BLACK : JSR set_colour : JSR fill_rect
    JSR wrect_to_g
    JSR set_widget_colour : JMP frame_rect

\ Button: panel with the label at strp centred, in colour wcol.
\ Disabled buttons (wdis non-zero) have a dotted border.
.draw_button
    JSR draw_panel
    JSR text_width : STA tmp+2
    \ gx = wx0 + (wx1 - wx0 + 1 - width) / 2
    SEC : LDA wx1 : SBC wx0 : TAX       \ widths are < 256
    INX : TXA : SEC : SBC tmp+2 : LSR A
    CLC : ADC wx0 : STA gx
    LDA wx0+1 : ADC #0 : STA gx+1
    \ gy = wy0 + (height - 7) / 2
    SEC : LDA wy1 : SBC wy0 : SEC : SBC #6 : LSR A
    CLC : ADC wy0 : STA gy
    LDA wcol : JMP draw_text

\ Text at strp right-aligned to end at wx1, line gy, colour A
.draw_text_right
    PHA
    JSR text_width : STA tmp+2
    SEC : LDA wx1 : SBC tmp+2 : STA gx
    LDA wx1+1 : SBC #0 : STA gx+1
    PLA : JMP draw_text

\ Gauge from gl_x0 to gl_x1 at line wy0: label (strp) on the left,
\ "wval/wmax" on the right, then a bar coloured like RangedValue.color().
.draw_gauge
    LDA gl_x0 : STA gx : LDA gl_x0+1 : STA gx+1
    LDA wy0 : STA gy
    LDA gauge_label_col : JSR draw_text
    LDA gauge_broken : BEQ dg_known
    \ sensors can't read it (isBroken): "???/???" and an empty bar
    STR str_unknown
    LDA #0 : STA wval : STA wval+1
    JMP dg_value
.dg_known
    JSR format_fraction
.dg_value
    LDA gl_x1 : STA wx1 : LDA gl_x1+1 : STA wx1+1
    LDA #WHITE : JSR draw_text_right
    JSR gauge_colour : STA wcol
    \ fall through to the bar

\ Bar from gl_x0 to gl_x1 at wy0+9, wval/wmax full, in colour wcol
.draw_bar
    LDA gl_x0 : STA gx : LDA gl_x0+1 : STA gx+1
    LDA gl_x1 : STA gx2 : LDA gl_x1+1 : STA gx2+1
    CLC : LDA wy0 : ADC #9 : STA gy : ADC #2 : STA gy2
    LDA #WHITE : JSR set_dither25 : JSR fill_rect
    SEC : LDA gl_x1 : SBC gl_x0 : CLC : ADC #1
    JSR scale_value
    BEQ db_empty
    CLC : ADC gl_x0 : STA gx2
    LDA gl_x0+1 : ADC #0 : STA gx2+1
    LDA gx2 : BNE db_dec : DEC gx2+1
.db_dec
    DEC gx2
    LDA gl_x0 : STA gx : LDA gl_x0+1 : STA gx+1
    LDA wcol : JSR set_colour : JMP fill_rect
.db_empty
    RTS

\ A = colour for wval/wmax: red under 15%, yellow if the value is under 30,
\ otherwise white (RangedValue.color)
.gauge_colour
    LDA #100 : JSR scale_value
    CMP #15 : BCS gc_not_critical
    LDA #RED : RTS
.gc_not_critical
    LDA wval+1 : BNE gc_white
    LDA wval : CMP #30 : BCS gc_white
    LDA #YELLOW : RTS
.gc_white
    LDA #WHITE : RTS

.gl_x0  EQUW 0
.gl_x1  EQUW 0
.wdis   EQUB 0
.gauge_label_col EQUB WHITE
.gauge_broken    EQUB 0
.str_unknown     EQUS "???/???", 0

\ numbuf = "wval/wmax"; strp = numbuf
.format_fraction
    LDA wval : PHA : LDA wval+1 : PHA
    LDA wmax : STA wval : LDA wmax+1 : STA wval+1
    JSR format_u16
    LDX #0
.ff_save
    LDA numbuf,X : STA fracbuf,X : BEQ ff_saved
    INX : BNE ff_save
.ff_saved
    PLA : STA wval+1 : PLA : STA wval
    JSR format_u16
    LDX #&FF
.ff_end
    INX : LDA numbuf,X : BNE ff_end
    LDA #'/' : STA numbuf,X
    LDY #0
.ff_append
    INX : LDA fracbuf,Y : STA numbuf,X : BEQ ff_done
    INY : BNE ff_append
.ff_done
    LDA #LO(numbuf) : STA strp : LDA #HI(numbuf) : STA strp+1
    RTS
.fracbuf    SKIP 6
