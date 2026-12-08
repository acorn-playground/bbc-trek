\ ---------------------------------------------------------------------------
\ Game state (not saved in any file: set up by new_game)
\ Positions: quadrant q = qy*8 + qx, sector s = sy*8 + sx (0-63 each).
\ ---------------------------------------------------------------------------
NUM_STARS    = 129              \ the original's inclusive range() makes N+1 of each
NUM_SCOUTS   = 54
NUM_WARBIRDS = 36
NUM_CUBES    = 9
NUM_ENEMIES  = NUM_SCOUTS + NUM_WARBIRDS + NUM_CUBES
NUM_BASES    = 9
NUM_SYSTEMS  = 12

EN_SCOUT = 0 : EN_WARBIRD = 1 : EN_CUBE = 2 : EN_DEAD = &FF

\ Sector map cell values
CELL_EMPTY = 0 : CELL_PLAYER = 1 : CELL_STAR = 2 : CELL_BASE = 3 : CELL_ENEMY = &80

\ System indices (display and damage order)
SYS_HULL = 0 : SYS_SENSORS = 1 : SYS_COMPUTER = 2 : SYS_DEFLECTORS = 3
SYS_WARP = 4 : SYS_IMPULSE = 5 : SYS_SHIELDGEN = 6 : SYS_COMMS = 7
SYS_LIFE = 8 : SYS_CONVERTER = 9 : SYS_TUBES = 10 : SYS_LASERS = 11

\ Shield quadrants
SH_FORE = 0 : SH_STBD = 1 : SH_AFT = 2 : SH_PORT = 3

PLAYER_MAX_ENERGY = 3000
SHIELD_MAX        = 500
MAX_TORPEDOES     = 9
LASER_POWER_MAX   = 750
LASER_TEMP_MAX    = 1500

ORG STATE_ORG
.state_start
.en_type        SKIP NUM_ENEMIES
.en_quad        SKIP NUM_ENEMIES
.en_sect        SKIP NUM_ENEMIES
.en_dir         SKIP NUM_ENEMIES        \ facing, 0 = up, clockwise in 45 degree steps
.en_hull_lo     SKIP NUM_ENEMIES
.en_hull_hi     SKIP NUM_ENEMIES
.en_shield_lo   SKIP NUM_ENEMIES
.en_shield_hi   SKIP NUM_ENEMIES
.star_quad      SKIP NUM_STARS
.star_sect      SKIP NUM_STARS
.base_quad      SKIP NUM_BASES
.base_sect      SKIP NUM_BASES
.base_energy_lo SKIP NUM_BASES
.base_energy_hi SKIP NUM_BASES
.base_torps     SKIP NUM_BASES
.mapped         SKIP 64                 \ non-zero: quadrant shown on the long range scanner
.secmap         SKIP 64                 \ current quadrant, CELL_* per sector
.quad_base      SKIP 1                  \ index of the starbase in this quadrant, or &FF

.pl_quad        SKIP 1
.pl_sect        SKIP 1
.pl_energy      SKIP 2
.pl_warp        SKIP 1                  \ 1-10
.pl_shield_lo   SKIP 4
.pl_shield_hi   SKIP 4
.pl_raised      SKIP 1
.sys_lo         SKIP NUM_SYSTEMS
.sys_hi         SKIP NUM_SYSTEMS
.sys_priority   SKIP NUM_SYSTEMS
.pl_torps       SKIP 1
.pl_laser_power SKIP 2
.pl_laser_temp  SKIP 2
.pl_docked      SKIP 1
.pl_targets     SKIP 3                  \ enemy indices, &FF = empty
.elapsed        SKIP 2                  \ hundredths of a stardate since the start
.target_quad    SKIP 1                  \ long range scanner selection
.enemies_left   SKIP 1
.killed         SKIP 3                  \ scouts, warbirds, cubes destroyed
.game_started   SKIP 1                  \ a game exists (for CONTINUE)
.game_state     SKIP 1                  \ GAME_PLAYING / VICTORY / DEFEAT
.can_phasers    SKIP 1
.can_torpedoes  SKIP 1
.can_dock       SKIP 1
.log_head       SKIP 1                  \ message log ring (LOG_BUF)
.log_count      SKIP 1
.ov_action      SKIP 1                  \ what the player chose on a bank B screen
.ov_time        SKIP 2                  \ repair time chosen (tenths of a day)
.sensor_hit     SKIP 64                 \ per sector: object is sensor impaired
SENSOR_SEEN = 1 : SENSOR_NEW = 2        \ (NEW: not yet drawn with static)
.state_end

PRINT "State: ", ~state_start, "-", ~state_end
ASSERT state_end <= STATE_LIMIT
