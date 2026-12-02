# The host's settings as they join: ballkour.com's course compiler rewrites this file with
# the player's picks before compiling a course in their browser. They're for hostPlayer only,
# set as they join (Player: Joins); everyone else starts as usual. HOST_SETTINGS 0 leaves all
# of it out of the build, as these defaults change nothing.
#!define HOST_SETTINGS 0
# [0]CP ring [1]end ring [2]end ring's light shaft, as ringColors indexes (0 White ... 16
# Color Cycle, Checkpoint: Load Objects), RING_COURSE (17) for the course's, like the lobby's
# Settings page
#!define HOST_RING_COLORS [17, 17, 17]
# The HUD lines turned off, by their HUD_ numbers (declarations.opy), like the HUD page.
# Disqualified (4) can't be.
#!define HOST_HUD_HIDDEN []
# Their language, by its place in ballkour.opy's #!translations (0 English, 1 German ...), or
# -1 for their game's, like the lobby's language list
#!define HOST_LANGUAGE -1
# 1 to start with hints on, as if turned on by hand, and in Assist Mode
#!define HOST_HINTS 0
#!define HOST_ASSIST 0
# [0]Reset CP [1]Reset Run: 1 for Press (at once), 0 for Hold, like the lobby's Settings
# page's Misc
#!define HOST_RESET_PRESS [0, 0]
# Where they start: 0 the lobby, 1 a run, 2 Freemode, 3 Practice Mode, 4 spectating, the
# last four as if they'd pressed Start or Spectate in the lobby
#!define HOST_START 0
