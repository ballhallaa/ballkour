#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# How many hint lines are logged between waits
macro EXPORT_LINES = 10

# The live export (user, 2026-12-19: Export Course's tens of thousands of Inspector lines
# crashed the game as the Inspector opened): the course goes into the Inspector log as it's
# edited, for tools/editor.py import and ballkour.com, so there's nothing to export and
# nothing's lost if the game closes. Once the match has started, the whole course (Live
# Export), then each edit's CPs as they are after it (Live Edits), and a CP coming in or going
# out as a shift line (Shift CPs). The importers play the edits onto the course
# (course_import.py's latest_export, ballkour.com's editor/import.js). The lines, each
# "editor export ...":
#   start <last CP> <vect(cpDefaults' sizes)> <vect(its ring colors and light shaft's)>
#   <blankCps>, course <id> <name>, author <name>, map <name>, mode <name>, team <1 or 2>,
#   point <its control point, 0 for none>, lobby <its spot, 0 for the usual one> <its angle>
#   <its tilt>, then each CP (Log CP), and end <blankCps>. Older builds' start lines had
#   another number past the colors, so the importers read blankCps from end and defaults.
#   Then each edit: defaults, as start, then each CP it changed (Log CP), and shift <CP> 1
#   for a CP that came in there, shift <CP> -1 for one that went out.
# Log CP's lines: cp <cp> <location> <vect(abilities)> <ring> <end ring> <where its jump
#   lands> <rules> <vect(its own ring, end ring and light shaft colors)> (CP_COLOR_SLOT), or
#   for the last CP last <location> <ring> <vect(its own ring color, 0, 0)> <vect(abilities)>
#   <rules> (its abilities and rules, for its next CP's jump); then its goal orbs and objects,
#   object <cp> <kind> <size> <strength> <location>, its bot spot, bot <cp> <location>, and,
#   but for the last CP, its hint: hint <cp> start/point/action/end (read by tools/hints.py's
#   recordings_from_log), or hint <cp> none for none. An edit's CPs log their hints only
#   when a hint changed or Undo or Redo ran (liveHints): the importers keep each CP's hint
#   through its other edits and shifts. The last line's zeroes were the light shafts' colors,
#   kept so every number stays where the importers read it.


# A wait between lines, the Inspector's recording off meanwhile: on, it records every action
# of every rule, which is what filled it with tens of thousands of lines
macro liveWait():
    if not isDebugOn:
        disableInspector()
    wait()
    enableInspector()


# The defaults line, start in the course's and defaults in an edit's. Its last CP checks the
# importers' count after the edits, and blankCps keeps a course with no start or finish
# placed from being imported.
def logDefaults():
    @Name "Log Defaults"

    if isEditorOn:
        logToInspector(
            "editor export {} {} {}".format(
                "start" if liveState != LIVE_ON else "defaults",
                lastCp,
                "{} {} {}".format(
                    vect(cpDefaults[0], cpDefaults[1], cpDefaults[2]),
                    vect(cpDefaults[3], cpDefaults[4], cpDefaults[5]),
                    blankCps
                )
            )
        )


# CP liveCp's lines (see above). Each CP's row copied into liveRow, and its hint's place
# into liveHintAt, as indexing cps and the hint arrays over again in every line cost ~250
# elements. The last CP has no jump or hint, but its orbs and objects like any CP's, so ones
# placed before its next CP exists come back with the import (user, 2026-11-23); play builds
# leave them out (Checkpoint: Expand Data).
def logCp():
    @Name "Log CP"

    if isEditorOn:
        liveRow = cps[liveCp]
        if liveCp < lastCp:
            logToInspector(
                "editor export cp {} {} {}".format(
                    liveCp,
                    liveRow[0],
                    "{} {} {}".format(
                        vect(liveRow[2], liveRow[3], liveRow[4]),
                        liveRow[1],
                        "{} {} {}".format(
                            liveRow[8],
                            liveRow[7],
                            "{} {}".format(
                                liveRow[18],
                                vect(
                                    liveRow[CP_COLOR_SLOT],
                                    liveRow[CP_COLOR_SLOT + 1],
                                    liveRow[CP_COLOR_SLOT + 2]
                                )
                            )
                        )
                    )
                )
            )
        else:
            logToInspector(
                "editor export last {} {} {}".format(
                    liveRow[0],
                    liveRow[1],
                    "{} {} {}".format(
                        vect(liveRow[CP_COLOR_SLOT], 0, 0),
                        vect(liveRow[2], liveRow[3], liveRow[4]),
                        liveRow[18]
                    )
                )
            )
        # Its goal orbs and objects, one line each, goal orbs as kind OBJECT_ORB, which
        # the import puts back on the CP's line and cpExtraOrbs (tools/editor.py)
        for liveItem in range(len(liveRow[5])):
            logToInspector(
                "editor export object {} {} {}".format(
                    liveCp,
                    liveRow[5][liveItem][2],
                    "{} {} {}".format(
                        liveRow[5][liveItem][1],
                        liveRow[5][liveItem][3],
                        liveRow[5][liveItem][0]
                    )
                )
            )
        # Its boop-practice bot spot, if it has one
        if liveRow[BOT_SPOT]:
            logToInspector("editor export bot {} {}".format(liveCp, liveRow[BOT_SPOT]))
        if liveCp == lastCp:
            return
        liveHintAt = hintScratch[liveCp]
        if liveHintAt < 0 or len(hintRoutes[liveHintAt]) < 2:
            logToInspector("editor export hint {} none".format(liveCp))
            return
        # The whole course's hints, but an edit's only with liveHints
        if liveState == LIVE_ON and not liveHints:
            return
        logToInspector(
            "editor export hint {} start {}".format(liveCp, len(hintRoutes[liveHintAt]))
        )
        for liveItem in range(len(hintRoutes[liveHintAt])):
            logToInspector(
                "editor export hint {} point {} {}".format(
                    liveCp,
                    hintTimes[liveHintAt][liveItem],
                    hintRoutes[liveHintAt][liveItem]
                )
            )
            # A wait every EXPORT_LINES points, as a hint just recorded has one a tick
            if liveItem % EXPORT_LINES == EXPORT_LINES - 1:
                liveWait()
        for liveItem in range(len(hintActions[liveHintAt])):
            logToInspector(
                "editor export hint {} action {} {}".format(
                    liveCp,
                    hintActions[liveHintAt][liveItem],
                    hintAnchors[liveHintAt][liveItem]
                )
            )
        logToInspector("editor export hint {} end".format(liveCp))


# The whole course, once the match has started, as Inspector After Startup waits: after
# Decompress Routes has decoded the hints, the host has joined (a blank course's CPs go where
# they stand, Blank Course) and the Fence Breaker is done. One CP a tick, as one tick of it
# all could close the server. A CP coming in or going out meanwhile (LIVE_AGAIN) starts it
# over: its end line never comes, so the importers read the next one.
rule "Live Export":
    @Condition isEditorOn == true

    liveTo = -1
    liveFrom = MAX_CPS + 1
    liveHints = false
    liveState = 0
    waitUntil(
        hintData == null
        and hostPlayer.hasSpawned()
        and not hostPlayer.isLoading
        and fenceBreaker == null,
        Math.INFINITY
    )
    enableInspector()
    logDefaults()
    logToInspector("editor export course {} {}".format(COURSE_ID, COURSE_NAME))
    logToInspector("editor export author {}".format(COURSE_AUTHOR))
    logToInspector("editor export map {}".format(getCurrentMap()))
    logToInspector("editor export mode {}".format(getCurrentGamemode()))
    # The team players start on (PLAYER_TEAM), which the import keeps
    logToInspector("editor export team {}".format(TEAM_NUMBER))
    # The control point it's on (CONTROL_POINT, 0 for none), which the import keeps
    logToInspector("editor export point {}".format(CONTROL_POINT))
    # The lobby (tools/editor.py lobby, from the lobby finder): where it holds players'
    # eyes, 0 for the usual spot above CP 0, the horizontal angle they face and how far
    # down it's tilted (cpDefaults[9], [6] and [8]), so an import keeps it
    logToInspector(
        "editor export lobby {} {} {}".format(
            cpDefaults[9], cpDefaults[6], cpDefaults[8]
        )
    )
    for liveCp in range(lastCp + 1):
        logCp()
        liveWait()
        if liveState == LIVE_AGAIN:
            loop()
    logToInspector("editor export end {}".format(blankCps))
    if not isDebugOn:
        disableInspector()
    # Edits made meanwhile are logged again (Live Edits)
    liveState = LIVE_ON


# Each edit's CPs (liveMark), a tick after it, so after its writes. One CP at a time from
# liveFrom, which an edit made while a hint's lines wait can move back, and liveTo forward.
rule "Live Edits":
    @Condition isEditorOn == true
    @Condition liveState == LIVE_ON
    @Condition liveTo >= 0

    wait()
    enableInspector()
    logDefaults()
    while liveFrom <= min(liveTo, lastCp):
        liveCp = max(0, liveFrom)
        liveFrom = liveCp + 1
        logCp()
    liveTo = -1
    liveFrom = MAX_CPS + 1
    liveHints = false
    if not isDebugOn:
        disableInspector()
    # Edge-triggered: an edit while it logged needs a second look
    if RULE_CONDITION:
        loop()
