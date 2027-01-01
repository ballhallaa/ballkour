#!setupTags
# Translated in translations/<language>.po (see tools/translations.py)
#!translations en de es fr it ja ko pl pt ru th tr zh_cn zh_tw
#!disableTranslationSourceLines
# Each player's language is a player variable, set from their game's in Player: Joins, so
# the lobby's language list can change it, or Prev./Next Language in course maker builds. People in
# spectator slots see English.
#!translateWithPlayerVar noDetectionRule noTlErr
#!useVariableForCompressionAlphabet
#!rulePrefixTemplate f"{$prefix}: {$rule}" if $prefix and $rule else $rule

#!include "engine/match.opy"
#!include "engine/players.opy"
#!include "engine/run.opy"
#!include "engine/checkpoints.opy"
# After checkpoints.opy, as the lobby floats above CP 0, which Expand Data unpacks
#!include "engine/lobby.opy"
#!include "engine/hints.opy"
#!include "engine/course-maker/hint-recorder.opy"
# The labels first, as course-maker.opy's macros name them
#!include "engine/course-maker/labels.opy"
#!include "engine/course-maker/labels-packed.opy"
#!include "engine/course-maker/course-maker.opy"
#!include "engine/course-maker/hud.opy"
#!include "engine/course-maker/misc.opy"
#!include "engine/course-maker/freecam.opy"
# The Wheel rule last of the course maker's rules, as it was in one file
#!include "engine/course-maker/wheel.opy"
#!include "engine/course-maker/grab.opy"
#!include "engine/course-maker/repeat.opy"
#!include "engine/course-maker/options.opy"
#!include "engine/course-maker/undo.opy"
#!include "engine/course-maker/export.opy"
#!include "engine/timers.opy"
#!include "engine/splits.opy"
#!include "engine/movement.opy"
#!include "engine/mistakes.opy"
#!include "engine/orb-checkpoints.opy"
#!include "engine/completion.opy"
#!include "engine/controls.opy"
#!include "engine/lobby-finder.opy"
#!include "engine/faq.opy"
