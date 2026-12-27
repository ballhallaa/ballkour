#!include "../../VERSION"
#!include "../../game-settings.opy"
# Players start on team 2, the map's other spawn
#!allowMacroRedeclaration
#!define PLAYER_TEAM Team.2
#!define TEAM_NUMBER 2
#!define TEAM_SLOTS "team1Slots": 0, "team2Slots": 12
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# The grapple's cooldown, in %: none, as Movement: Grapple Use also clears what's left of it
#!define GRAPPLE_COOLDOWN 0
#!define COURSE_ID 1
#!define COURSE_NAME "Watchpoint: Gibraltar"
# Who made the course, credited under BALLKOUR.COM
#!define COURSE_AUTHOR "Spiz & ballhallaa"
settings courseSettings("skirmish": {"enabledMaps": [{"watchpointGibraltar": ["972777519512068292"]}], "enablePerks": false})

#!include "../../declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work, e.g. wait(0) for wait() (OverPy: Workshop
# still waits a tick). Measured 2026-11-22: about -1,000 on an editor build.
#!optimizeForSize
#!rulePrefix "Course"
#!include "../../../leaderboards/1-watchpoint-gibraltar.opy"
# The legacy leaderboard, from before May 2026
#!include "legacy.opy"
#!include "checkpoints.opy"
#!include "hints.opy"
#!include "hint-texts.opy"
#!include "../../ballkour.opy"