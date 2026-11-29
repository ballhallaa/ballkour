#!include "../../VERSION"
#!include "../../game-settings.opy"
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# The grapple's cooldown, in %: the game's own, as in Senimar's original (5 s after a fireball,
# less without one). Resets clear it (Checkpoint: Reset Player).
#!define GRAPPLE_COOLDOWN 100
#!define COURSE_ID 10
#!define COURSE_NAME "Horizon Lunar Colony"
settings courseSettings(N/A, N/A, "skirmish": {"enabledMaps": [{"horizonLunarColony": ["972777519512068154"]}], "enablePerks": false})
# The course's original author, credited under BALLKOUR.COM
#!define COURSE_AUTHOR "Senimar"

#!include "../../declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work, e.g. wait(0) for wait() (OverPy: Workshop
# still waits a tick). Measured 2026-11-22: about -1,000 on an editor build.
#!optimizeForSize
#!rulePrefix "Course"
#!include "../../../leaderboards/10-horizon-lunar-colony.opy"
#!include "checkpoints.opy"
#!include "hints.opy"
#!include "../../ballkour.opy"