#!mainFile "../../main.opy"
#!rulePrefix "Course Maker"

# How long a hint's line gets before it's logged. One more point or action still goes on it, up to
# 47 characters, and tight takes some out after. Each line costs the server about the same
# whatever its length, so a hint's points one to a line stuttered a CP clear with Record Hints
# on for about a second, and a wait between lines didn't help (user, 2026-12-21): each line is
# as full as is safe (user, 2026-12-31). One over ~500 characters stopped the logging for the
# rest of the match.
macro HINT_LINE_LENGTH = 350
# How many of a hint's points and actions are gathered between waits
macro HINT_WAIT = 48


# A line's numbers with nothing they can be read without (user, 2026-12-31: a smaller log):
# (14.00, 4.88, -107.30) as 14,4.88,-107.30. Only for lines of nothing but numbers past their
# letter, never one with a name.
macro tight(TEXT):
    TEXT.replace("(", "").replace(")", "").replace(", ", ",").replace(".00", "")


# One line, with the Inspector recording only for it: on for a whole CP, it also recorded
# every other action, liveRow's copy of the CP's row and all, which lagged the game even at
# one CP each 0.05 s (user, 2026-12-21: one CP a tick with this).
macro liveLog(TEXT):
    enableInspector()
    logToInspector(TEXT)
    if not isDebugOn:
        disableInspector()


# The live export (user, 2026-12-19: Export Course's tens of thousands of Inspector lines
# crashed the game as the Inspector opened): the course goes into the Inspector log as it's
# edited, for tools/course_maker.py import and ballkour.com, so there's nothing to export and
# nothing's lost if the game closes. Once the match has started, the whole course (Live
# Export), then each edit's CPs as they are after it (Live Edits), and a CP coming in or going
# out as a shift line (Shift CPs). The importers play the edits onto the course
# (course_import.py's latest_export, ballkour.com's course-maker/import.js). The lines start with
# one letter (user, 2026-12-31), and their numbers go through tight:
#   s <last CP> <vect(cpDefaults' sizes)> <vect(its ring colors and light shaft's)> <blankCps>:
#     the whole course starts
#   n <id> <name>, m <who> <name> (who made it, MAKER_LINES), @ <map>, g <mode>, t <team, 1 or
#     2>, p <its control point, 0 for none>, l <the lobby's spot, 0 for the usual one> <its
#     angle> <its tilt> (the lobby finder logs an n and its l lines too, with no s before)
#   then each CP (Log CP), and e <blankCps>: the whole course ends
#   d, as s: an edit starts, then each CP it changed (Log CP)
#   + <CP>, a CP came in there, and - <CP>, one went out
# Log CP's lines:
#   c <cp> <location> <vect(grapples, piledriver, rules)> <ring> <end ring> <where its jump
#     lands> <vect(its own ring, end ring, and light shaft colors)> (CP_COLOR_SLOT)
#   f <location> <ring> <its own ring color> <vect(grapples, piledriver, rules)>: the last CP, the
#     finish (for its next CP's jump)
#   o <cp> <kind> <size> <location>: each of its goal orbs and objects
#   h <cp> <how many points> <how many actions>, its points, <time> <location> each, then its
#     actions, <vect(start, end, kind)> <where a grapple landed, or 0> each: its hint, but for
#     the last CP. Past HINT_LINE_LENGTH the rest goes on another line, h and the next ones,
#     until it has as many of both as the first says. h <cp> 0 for no hint.
# An edit's CPs log their hints only when a hint changed or Undo or Redo ran (liveHints): the
# importers keep each CP's hint through its other edits and shifts. The piledriver is true or
# false, which only a vector logs as a number.
# The importers turn these into the lines builds from before 2026-12-31 logged, "editor export
# cp ..." and so on (course_import.py's old_lines), and read those from there, so older logs work
# as they are and a course's saved export stays the same.
# Who made it is one m line, or in a code from ballkour.com, one for each maker (MAKER_LINES).
#   The importers put the names together as the author. Builds from 2026-12-31 logged b
#   <author> in its place outside ballkour.com's codes, which they still read.
# A line of its own for each CP the editor clears outside Assist Mode, x <cp>
#   (Checkpoint (No Skipping)), and x alone before each whole course, so ballkour.com can tell
#   its maker which CPs they haven't cleared since they last changed them (clearedCps in its
#   course-maker/import.js). The importers skip both.


# A wait between lines. The Inspector's recording is only on for each line (liveLog): on,
# it records every action of every rule, which is what filled it with tens of thousands of
# lines.
macro liveWait():
    wait()


# The defaults line, s in the course's and d in an edit's. Its last CP checks the
# importers' count after the edits, and blankCps keeps a course with no start or finish
# placed from being imported.
def logDefaults():
    @Name "Log Defaults"

    if isEditorOn:
        liveLog(
            tight(
                "{} {} {}".format(
                    "s" if liveState != LIVE_ON else "d",
                    lastCp,
                    "{} {} {}".format(
                        vect(cpDefaults[0], cpDefaults[1], cpDefaults[2]),
                        vect(cpDefaults[3], cpDefaults[4], cpDefaults[5]),
                        blankCps
                    )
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
            liveLog(
                tight(
                    "c {} {} {}".format(
                        liveCp,
                        liveRow[0],
                        "{} {} {}".format(
                            vect(liveRow[2], liveRow[4], liveRow[18]),
                            liveRow[1],
                            "{} {} {}".format(
                                liveRow[8],
                                liveRow[7],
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
            liveLog(
                tight(
                    "f {} {} {}".format(
                        liveRow[0],
                        liveRow[1],
                        "{} {}".format(
                            liveRow[CP_COLOR_SLOT],
                            vect(liveRow[2], liveRow[4], liveRow[18])
                        )
                    )
                )
            )
        # Its goal orbs and objects, one line each, goal orbs as kind OBJECT_ORB, which
        # the import puts back on the CP's line and cpExtraOrbs (tools/course_maker.py)
        for liveItem in range(len(liveRow[5])):
            liveLog(
                tight(
                    "o {} {} {}".format(
                        liveCp,
                        liveRow[5][liveItem][2],
                        "{} {}".format(
                            liveRow[5][liveItem][1], liveRow[5][liveItem][0]
                        )
                    )
                )
            )
        if liveCp == lastCp:
            return
        liveHintAt = hintScratch[liveCp]
        if liveHintAt < 0 or len(hintRoutes[liveHintAt]) < 2:
            liveLog("h {} 0".format(liveCp))
            return
        # The whole course's hints, but an edit's only with liveHints
        if liveState == LIVE_ON and not liveHints:
            return
        # Its points then its actions, as many to a line as fit, gathered in liveRow, which the
        # CP's lines are done with
        liveRow = "h {} {} {}".format(
            liveCp, len(hintRoutes[liveHintAt]), len(hintActions[liveHintAt])
        )
        for liveItem in range(
            len(hintRoutes[liveHintAt]) + len(hintActions[liveHintAt])
        ):
            if liveItem < len(hintRoutes[liveHintAt]):
                liveRow = "{} {} {}".format(
                    liveRow,
                    hintTimes[liveHintAt][liveItem],
                    hintRoutes[liveHintAt][liveItem]
                )
            else:
                liveRow = "{} {} {}".format(
                    liveRow,
                    hintActions[liveHintAt][liveItem - len(hintRoutes[liveHintAt])],
                    hintAnchors[liveHintAt][liveItem - len(hintRoutes[liveHintAt])]
                )
            if (
                strLen(liveRow) > HINT_LINE_LENGTH
                or liveItem
                == len(hintRoutes[liveHintAt]) + len(hintActions[liveHintAt]) - 1
            ):
                liveLog(tight(liveRow))
                liveRow = "h"
            # A wait every HINT_WAIT of them, as a hint just recorded has one a tick
            if liveItem % HINT_WAIT == HINT_WAIT - 1:
                liveWait()


# The whole course as the match starts, once Decompress Routes has decoded the hints
# (LIVE_FIRST) and the Fence Breaker is done, a few seconds in. It doesn't wait for the host
# to load in (user, 2026-12-26 and 2026-12-29): the log keeps lines from before that, and a
# blank course's CPs, which go where they stand, are logged as an edit (Blank Course). One CP
# a tick, as one tick of it all could close the server. A CP coming in or going out meanwhile
# (LIVE_AGAIN) starts it over: its e line never comes, so the importers read the next one.
# Again with liveState set to LIVE_AGAIN (user, 2026-12-21): by Misc.'s Log Course, a new
# host (Log For New Host), and the course maker passed on (handEditor), as their game's log may
# have none of it.
# The importers take the newest whole course and the edits after it. After Live Edits is
# done, as they share liveCp and the others (liveBusy): what it's logging comes again here.
rule "Live Export":
    @Condition isEditorOn == true
    @Condition (liveState == LIVE_AGAIN or liveState == LIVE_FIRST) == true

    liveTo = -1
    liveFrom = MAX_CPS + 1
    liveHints = false
    waitUntil(hintData == null and fenceBreaker == null and not liveBusy, Math.INFINITY)
    # So everyone knows it's going, as they all get the lag (user, 2026-12-21 and
    # 2026-12-30), each in their own language. None as it ends, which showed late. The first
    # one has its own (Say First Log).
    if liveState == LIVE_AGAIN:
        smallMessage(getAllPlayers(), editorLabelFor(localPlayer, L_LOGGING))
    # After the wait, so one set meanwhile doesn't start it over
    liveState = 0
    # That this build logs the CPs the editor clears
    liveLog("x")
    logDefaults()
    liveLog("n {} {}".format(COURSE_ID, COURSE_NAME))
    # Who made it: one line, or one for each maker (game-settings.opy)
    for liveCp in range(len(MAKER_LINES)):
        liveLog(MAKER_LINES[liveCp])
    liveLog("@ {}".format(getCurrentMap()))
    liveLog("g {}".format(getCurrentGamemode()))
    # The team players start on (PLAYER_TEAM), which the import keeps
    liveLog("t {}".format(TEAM_NUMBER))
    # The control point it's on (CONTROL_POINT, 0 for none), which the import keeps
    liveLog("p {}".format(CONTROL_POINT))
    # The lobby (tools/course_maker.py lobby, from the lobby finder): where it holds players'
    # eyes, 0 for the usual spot above CP 0, the horizontal angle they face, and how far
    # down it's tilted (cpDefaults[9], [6], and [8]), so an import keeps it
    liveLog(tight("l {} {} {}".format(cpDefaults[9], cpDefaults[6], cpDefaults[8])))
    for liveCp in range(lastCp + 1):
        logCp()
        liveWait()
        if liveState == LIVE_AGAIN:
            loop()
    liveLog("e {}".format(blankCps))
    # Edits made meanwhile are logged again (Live Edits)
    liveState = LIVE_ON


# Live Export's message for the log at the start, for everyone (user, 2026-12-30), near the
# middle of the screen as Export Reminder's was (user, 2026-12-29): the header in the HUD's red,
# past the course maker's lines and before the controls list (at 4), under blank lines, as a HUD
# text can't sit lower than its stack. Up from the first tick, not from the host's spawn, until
# FIRST_LOG_SHOWN seconds after the log is done (user, 2026-12-29): the host's game often gets in
# only as the log ends, ~5 s into the match, so 5 seconds from the start could be over before they
# see it. Hero select shows no HUD texts or messages (user, 2026-12-29).
macro FIRST_LOG_SHOWN = 5


rule "Say First Log":
    @Condition isEditorOn == true

    hudSubtext(
        getAllPlayers(),
        "\n\n\n\n\n\n\n\n\n\n\n",
        HudPosition.TOP,
        3,
        Color.WHITE,
        HudReeval.VISIBILITY
    )
    onDemandFx[3] = getLastCreatedText()
    hudHeader(
        getAllPlayers(),
        # In each one's game's language, as Player: Joins finds it, which it only does once
        # they've spawned. The first is English, which one it can't tell gets too. Overwatch won't
        # import the map's name split without updateEveryFrame.
        editorText[
            EDITOR_LANG_AT
            + max(
                1,
                __overpyTranslationHelper__.index(
                    updateEveryFrame(Map.ILIOS_RUINS).split([])
                )
            )
        ][L_LOGGING],
        HudPosition.TOP,
        3.01,
        HUD_RED,
        HudReeval.VISIBILITY_AND_STRING
    )
    onDemandFx[4] = getLastCreatedText()
    waitUntil(liveState == LIVE_ON, Math.INFINITY)
    wait(FIRST_LOG_SHOWN)
    destroyHudText(onDemandFx[3])
    destroyHudText(onDemandFx[4])


# The whole course again for a new host, as the one before left (Live Export), each host
# once. Not for the first host, marked as they join (Player: Joins), before they spawn: the
# log at the start is theirs. The mark is lbInfoRow, which only the lobby uses (not in course maker
# builds).
rule "Log For New Host":
    @Condition isEditorOn == true
    @Condition hostPlayer.hasSpawned() == true
    @Condition hostPlayer.lbInfoRow == 0

    hostPlayer.lbInfoRow = 1
    liveState = LIVE_AGAIN


# Each edit's CPs (liveMark), a tick after it, so after its writes. One CP at a time from
# liveFrom, which an edit made while a hint's lines wait can move back, and liveTo forward.
rule "Live Edits":
    @Condition isEditorOn == true
    @Condition liveState == LIVE_ON
    @Condition liveTo >= 0

    # Before its wait, so a Live Export from now on waits for it
    liveBusy = true
    wait()
    logDefaults()
    while liveFrom <= min(liveTo, lastCp):
        liveCp = max(0, liveFrom)
        liveFrom = liveCp + 1
        logCp()
    liveTo = -1
    liveFrom = MAX_CPS + 1
    liveHints = false
    liveBusy = false
    # Edge-triggered: an edit while it logged needs a second look
    if RULE_CONDITION:
        loop()
