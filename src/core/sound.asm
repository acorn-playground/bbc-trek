\ ---------------------------------------------------------------------------
\ Sound effects through the OS (SOUND = OSWORD 7, ENVELOPE = OSWORD 8)
\ ---------------------------------------------------------------------------
SND_PHASER = 0 : SND_ENEMY_PHASER = 1 : SND_TORPEDO = 2 : SND_EXPLOSION = 3
SND_BIG_EXPLOSION = 4 : SND_SHIELDS_UP = 5 : SND_SHIELDS_DOWN = 6 : SND_BEEP = 7
SND_WARP = 8

\ Only envelopes 1-4 have a permanent home (&08C0); 5-16 would live in
\ &0900, which the game uses as workspace. So envelopes 1-3 are set up once
\ and the rest take turns in envelope 4, loaded just before they play.
.sound_init
    LDX #0
.si_env
    TXA : PHA
    CLC : ADC #LO(envelopes) : TAX
    LDA #HI(envelopes) : ADC #0 : TAY
    LDA #8 : JSR OSWORD
    PLA : CLC : ADC #14 : TAX
    CPX #3 * 14 : BNE si_env
    RTS

\ Play sound A
.play_sound
    ASL A : ASL A : ASL A               \ 8 bytes each
    TAX : LDY #0
.ps_copy
    LDA sounds,X : STA sound_block,Y
    INX : INY : CPY #8 : BNE ps_copy
    \ envelope 4 or above: load its shape into envelope 4
    LDA sound_block+3 : BNE ps_play     \ high byte set: a fixed volume
    LDA sound_block+2 : CMP #4 : BCC ps_play
    SEC : SBC #1 : STA tmp               \ envelope n is entry n-1
    ASL A : ASL A : ASL A : ASL A        \ * 16 ...
    SEC : SBC tmp : SBC tmp              \ ... - 2 = * 14
    TAX : LDY #0
.ps_env
    LDA envelopes,X : STA env_block,Y
    INX : INY : CPY #14 : BNE ps_env
    LDA #4 : STA env_block : STA sound_block+2
    LDX #LO(env_block) : LDY #HI(env_block) : LDA #8 : JSR OSWORD
.ps_play
    LDX #LO(sound_block) : LDY #HI(sound_block) : LDA #7 : JMP OSWORD

.sound_block SKIP 8
.env_block   SKIP 14

\ ENVELOPE N, T, PI1, PI2, PI3, PN1, PN2, PN3, AA, AD, AS, AR, ALA, ALD
MACRO ENV n, t, pi1, pi2, pi3, pn1, pn2, pn3, aa, ad, as, ar, ala, ald
    EQUB n, t, pi1 AND &FF, pi2 AND &FF, pi3 AND &FF, pn1, pn2, pn3
    EQUB aa AND &FF, ad AND &FF, as AND &FF, ar AND &FF, ala, ald
ENDMACRO
.envelopes
    ENV 1, 1, -6, -3, 0, 12, 20, 0, 126, -4, -4, -6, 126, 90      \ player phaser
    ENV 2, 1, 4, -4, 0, 3, 3, 0, 126, -3, -3, -6, 110, 80         \ enemy phaser
    ENV 3, 2, -2, 0, 0, 40, 0, 0, 100, -2, -2, -4, 100, 60        \ torpedo
    ENV 4, 3, 0, 0, 0, 0, 0, 0, 126, -5, -3, -3, 126, 100         \ explosion
    ENV 5, 6, -1, 0, 0, 40, 0, 0, 126, -2, -1, -2, 126, 110       \ big explosion
    ENV 6, 1, 4, 0, 0, 20, 0, 0, 100, -4, -4, -8, 100, 60         \ rising
    ENV 7, 1, -4, 0, 0, 20, 0, 0, 100, -4, -4, -8, 100, 60        \ falling

\ SOUND channel (&10 = flush), amplitude (envelope or -volume), pitch, duration
MACRO SND ch, amp, pitch, dur
    EQUW ch, amp AND &FFFF, pitch, dur
ENDMACRO
.sounds
    SND &11, 1, 220, 12                 \ phaser
    SND &12, 2, 120, 12                 \ enemy phaser
    SND &11, 3, 160, 20                 \ torpedo
    SND &10, 4, 6, 20                   \ explosion (white noise)
    SND &10, 5, 6, 60                   \ big explosion
    SND &13, 6, 100, 8                  \ shields up
    SND &13, 7, 180, 8                  \ shields down
    SND &13, -12, 160, 3                \ beep
    SND &11, 6, 40, 40                  \ warp
