#!include "../../VERSION"
#!include "../../game-settings.opy"
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# The grapple's cooldown, in %: none, as Movement: Grapple Use also clears what's left of it
#!define GRAPPLE_COOLDOWN 0
#!define COURSE_ID 3
#!define COURSE_NAME "Paraíso"
settings courseSettings(NT5G3K, MXJ0W, "skirmish": {"enabledMaps": ["paraiso"], "enablePerks": false})
# The course's original author, credited under BALLKOUR.COM
#!define COURSE_AUTHOR "Spiz"

#!include "../../declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work, e.g. wait(0) for wait() (OverPy: Workshop
# still waits a tick). Measured 2026-11-22: about -1,000 on an editor build.
#!optimizeForSize
#!rulePrefix "Course"
#!include "../../../leaderboards/3-paraíso.opy"
#!include "checkpoints.opy"


rule "Lobby":
    # The sun is behind the lobby's usual direction here
    lobbyAngle = 180


#!include "hints.opy"
#!include "../../ballkour.opy"
