\ ---------------------------------------------------------------------------
\ Machine and memory map
\ ---------------------------------------------------------------------------
\ Core code is loaded at &3000 then copied down to CORE_ORG (overwriting the
\ filing system workspace, so no disc access once the game is running).
\ Game code and data live in one 16K sideways RAM bank, found by the loader.
\ The same files run on a Master 128 and on a Model B with sideways RAM.

CORE_ORG    = &0E00
CORE_LIMIT  = &2800             \ code below here, game state above
STATE_ORG   = &2800
STATE_LIMIT = &3000
LOG_BUF     = &0400             \ 768 bytes: message log (language workspace, unused)
SCRATCH     = &0900             \ 512 bytes of workspace (OS serial/cassette buffers)
LOAD_ADDR   = &3000
BANK_ORG    = &8000
BANK_LIMIT  = &C000
LOADER_ORG  = &7400

SCREEN      = &3000
ROW_BYTES   = 640               \ bytes per character row in Mode 1

\ OS
OSWRCH      = &FFEE
OSWORD      = &FFF1
OSBYTE      = &FFF4
OSCLI       = &FFF7
IRQ1V       = &0204
ROMSEL_COPY = &F4
ROMSEL      = &FE30
ROM_TYPES   = &02A1

\ User VIA (AMX mouse): CB1 = X clock, PB0 = X direction,
\ CB2 = Y clock, PB2 = Y direction (set = up), PB5-7 = buttons (0 = pressed)
UVIA_ORB    = &FE60
UVIA_DDRB   = &FE62
UVIA_PCR    = &FE6C
UVIA_IFR    = &FE6D
UVIA_IER    = &FE6E
SVIA_IFR    = &FE4D             \ bit 1 = vsync (CA1)

\ Colours (Mode 1 default palette)
BLACK  = 0
RED    = 1
YELLOW = 2
WHITE  = 3

\ ---------------------------------------------------------------------------
\ Zero page (&00-&8F is free: no BASIC is running)
\ ---------------------------------------------------------------------------
ORG &00
.ptr        SKIP 2              \ screen pointer
.src        SKIP 2              \ data pointer
.strp       SKIP 2              \ string pointer
.tmp        SKIP 5
.gx         SKIP 2              \ x0 (0-319)
.gy         SKIP 1              \ y0 (0-255, 0 = top)
.gx2        SKIP 2              \ x1
.gy2        SKIP 1              \ y1
.gc0        SKIP 1              \ colour byte for even rows
.gc1        SKIP 1              \ colour byte for odd rows
.fmask      SKIP 1
.fnmask     SKIP 1
.fcol       SKIP 1
.fcol0      SKIP 1
.fcolend    SKIP 1
.fmaskL     SKIP 1
.fmaskR     SKIP 1
.fcount     SKIP 1
.tbits      SKIP 1
.tcol       SKIP 1              \ text colour (0-3)
.num        SKIP 3              \ maths: 24-bit operand / result
.den        SKIP 2
.rem        SKIP 2
.numbuf     SKIP 12             \ decimal conversion output (zero terminated)
.mouse_x    SKIP 2
.mouse_y    SKIP 1
.mouse_ifr  SKIP 1              \ IRQ only
.mouse_orb  SKIP 1              \ IRQ only
.frame      SKIP 1              \ incremented every vsync
.ptr_x      SKIP 2              \ where the pointer is drawn
.ptr_y      SKIP 1
.ptr_on     SKIP 1
.buttons    SKIP 1              \ bit 0 left, 1 middle, 2 right
.old_irq    SKIP 2
.wx0        SKIP 2              \ widget params
.wy0        SKIP 1
.wx1        SKIP 2
.wy1        SKIP 1
.wcol       SKIP 1
.wval       SKIP 2
.wmax       SKIP 2
.bank_a     SKIP 1              \ sideways RAM bank numbers
.bank_b     SKIP 1
.tx0        SKIP 2              \ text drawing
.ty0        SKIP 1
.trow       SKIP 1
.cwidth     SKIP 1
.fill_xor   SKIP 1              \ bit 7 set: fill_rect EORs instead of writing
.mulb       SKIP 2              \ mul16x16 multiplier
.li         SKIP 1
.lj         SKIP 1
.hx         SKIP 2              \ mouse position when clicked
.hy         SKIP 1
.lx0        SKIP 1              \ line / circle endpoints
.ly0        SKIP 1
.lx1        SKIP 1
.ly1        SKIP 1              \ loop index for UI code (not touched by core routines)
.zp_end
