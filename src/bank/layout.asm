\ ---------------------------------------------------------------------------
\ Screen layout
\ ---------------------------------------------------------------------------
CELL        = 24
SRS_X0      = 3                 \ scanner outer border
SRS_Y0      = 12
SRS_X1      = SRS_X0 + 1 + 8 * CELL
SRS_Y1      = SRS_Y0 + 1 + 8 * CELL
GRID_X0     = SRS_X0 + 1        \ first cell (multiple of 4: cells are byte aligned)
GRID_Y0     = SRS_Y0 + 1

STATUS_Y0   = SRS_Y1 + 5       \ menu button, stardate, quadrant
STATUS_Y1   = STATUS_Y0 + 14

SIDE_X0     = 202
SIDE_X1     = 316
SIDE_Y0     = SRS_Y0
SIDE_Y1     = STATUS_Y1
SIDE_IN_X0  = SIDE_X0 + 4
SIDE_IN_X1  = SIDE_X1 - 4

BTN_Y0      = STATUS_Y1 + 5
BTN_Y1      = BTN_Y0 + 14

GAUGE_HULL_Y    = SIDE_Y0 + 4
GAUGE_ENERGY_Y  = GAUGE_HULL_Y + 15
GAUGE_SHGEN_Y   = GAUGE_ENERGY_Y + 15
SHIELDS_Y       = GAUGE_SHGEN_Y + 16
DIAL_CX         = 291           \ DIAL_CX - 7 must be a multiple of 4
DIAL_CY         = SHIELDS_Y + 20
SHIELD_BTN_Y0   = SHIELDS_Y + 46
SHIELD_BTN_Y1   = SHIELD_BTN_Y0 + 12
SIDE_RULE_Y     = SHIELD_BTN_Y1 + 5
TARGETS_Y       = SIDE_RULE_Y + 5
TARGET_SIZE     = 31
PHASER_Y        = TARGETS_Y + TARGET_SIZE + 4
TEMP_Y          = PHASER_Y + 15
LASER_Y         = TEMP_Y + 15
TABS_Y0         = SIDE_Y1 - 13
