#!include "../../VERSION"
#!include "../../game-settings.opy"
# Players start on team 2, the map's other spawn
#!allowMacroRedeclaration
#!define PLAYER_TEAM Team.2
#!define TEAM_NUMBER 2
#!define TEAM_SLOTS "team1Slots": 0, "team2Slots": 12
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# Published from ballkour.com (tools/course.py)
# The grapple's cooldown, in %: none, as Movement: Grapple Use also clears what's left of it
#!define GRAPPLE_COOLDOWN 0
#!define COURSE_ID 16
#!define COURSE_NAME "Rialto"
# Who made the course, credited under BALLKOUR.COM
#!define COURSE_AUTHOR "JakobOnEdge & ballhallaa"
settings courseSettings("skirmish": {"enabledMaps": ["rialto"], "enablePerks": false})

#!include "../../declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work (OverPy)
#!optimizeForSize
#!rulePrefix "Course"
#!include "../../../leaderboards/16-rialto.opy"
#!include "checkpoints.opy"
#!include "hints.opy"
#!include "../../ballkour.opy"
