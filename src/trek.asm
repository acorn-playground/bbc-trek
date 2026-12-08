\ ---------------------------------------------------------------------------
\ BBC-Trek for the BBC Micro - top level
\ Build: tools/build.sh   (makes build/trek.ssd)
\ ---------------------------------------------------------------------------
INCLUDE "src/defs.asm"
INCLUDE "src/state.asm"
INCLUDE "src/macros.asm"
INCLUDE "src/bank/layout.asm"

\ Loader first: the emulator's assemble tool runs the first file saved
INCLUDE "src/loader.asm"
SAVE "LOADER", loader_start, loader_end

\ ---- Core: low memory, always present ----
ORG CORE_ORG
GUARD CORE_LIMIT
.core_start
INCLUDE "src/core/main.asm"
INCLUDE "src/core/irq.asm"
INCLUDE "src/core/gfx.asm"
INCLUDE "src/core/text.asm"
INCLUDE "src/core/maths.asm"
INCLUDE "src/core/pointer.asm"
INCLUDE "src/core/line.asm"
INCLUDE "src/core/banks.asm"
INCLUDE "src/core/sound.asm"
INCLUDE "src/game/galaxy.asm"
INCLUDE "src/game/turn.asm"
INCLUDE "src/game/repair.asm"
.core_end
SAVE "CORE", core_start, core_end, core_entry, LOAD_ADDR

\ ---- Bank A: the main game screen ----
\ It starts with the common block, which the loader also copies into bank B.
ORG BANK_ORG
GUARD BANK_LIMIT
.bank_a_start
INCLUDE "build/font.asm"
INCLUDE "src/common/widgets.asm"
INCLUDE "src/common/format.asm"
INCLUDE "build/tables.asm"
ALIGN &100
.common_end
INCLUDE "src/game/combat.asm"
INCLUDE "src/bank/screen.asm"
INCLUDE "src/bank/input.asm"
INCLUDE "src/bank/log.asm"
INCLUDE "src/bank/fx.asm"
INCLUDE "src/bank/panel.asm"
INCLUDE "src/bank/popover.asm"
INCLUDE "build/sprites.asm"
INCLUDE "build/dial.asm"
.bank_a_end
SAVE "BANKA", bank_a_start, bank_a_end, 0, LOAD_ADDR

\ ---- Bank B: occasional screens, after its copy of the common block ----
CLEAR common_end, BANK_LIMIT
ORG common_end
GUARD BANK_LIMIT
.bank_b_start
INCLUDE "src/overlay/overlays.asm"
INCLUDE "src/overlay/gameover.asm"
INCLUDE "src/overlay/lrs.asm"
INCLUDE "src/overlay/warp.asm"
INCLUDE "src/overlay/title.asm"
INCLUDE "src/overlay/selfdestruct.asm"
INCLUDE "build/title.asm"
.bank_b_end
SAVE "BANKB", bank_b_start, bank_b_end, 0, LOAD_ADDR

PRINT "Core:   ", ~core_start, "-", ~core_end, " (", CORE_LIMIT - core_end, " bytes free)"
PRINT "Common: ", ~bank_a_start, "-", ~common_end
PRINT "Bank A: ", ~bank_a_start, "-", ~bank_a_end, " (", BANK_LIMIT - bank_a_end, " bytes free)"
PRINT "Bank B: ", ~bank_b_start, "-", ~bank_b_end, " (", BANK_LIMIT - bank_b_end, " bytes free)"
PRINT "Zero page used to ", ~zp_end
