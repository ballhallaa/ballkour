#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# How many lines Export Course logs between waits, in its longer loops
macro EXPORT_LINES = 10


# Export Course: the whole course to the Inspector log, which is all tools/editor.py import
# needs, on any computer (user, 2026-11-20). Its lines, each "editor export ...":
#   start <last CP> <vect(cpDefaults' sizes)> <vect(its ring colors and light shaft's)>,
#   course <id>
#   <name>, author <name>, map <name>, mode <name>, team <1 or 2>, lobby <its spot, 0 for
#   the usual one> <its angle> <its tilt>, then per CP: cp <cp> <location>
#   <vect(abilities)> <ring> <end ring> <where its jump lands> <rules> <vect(its own ring,
#   end ring and light shaft colors)> (CP_COLOR_SLOT), orb <cp> <location> <size>, object <cp>
#   <kind> <size> <strength> <location>, bot <cp> <location> (its bot spot), and hint <cp>
#   start/point/action/end (read by tools/hints.py's recordings_from_log); last <location>
#   <ring> <vect(its own ring color, 0, 0)> <vect(abilities)> <rules> (its abilities and
#   rules, for its next CP's jump), then the last CP's orbs and objects as orb and object
#   lines, and end. The last line's zeroes were the light shafts' colors, kept so every
#   number stays where the import reads it.
# From the Wheel rule once the wheel is shut, so it can wait between lines and nothing's
# edited meanwhile.
def exportCourse():
    @Name "Export Course"

    if isEditorOn:
        doneSound()
        enableInspector()
        logToInspector(
            "editor export start {} {} {}".format(
                lastCp,
                vect(cpDefaults[0], cpDefaults[1], cpDefaults[2]),
                vect(cpDefaults[3], cpDefaults[4], cpDefaults[5])
            )
        )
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
        # Each CP copied into editorScratch, an object into cpOrbScratch, and its hint's place
        # in the hint arrays (hintCp, -1 for none) into editorExportHint, as indexing cps and
        # the hint arrays over again in every line cost ~250 elements. The last CP logs its own
        # line, with no jump or hint, but its orbs and objects like any CP's, so ones placed
        # before its next CP exists come back with the import (user, 2026-11-23); play builds
        # leave them out (Checkpoint: Expand Data)
        for eventPlayer.editorExportCp in range(lastCp + 1):
            editorScratch = cps[eventPlayer.editorExportCp]
            if eventPlayer.editorExportCp < lastCp:
                logToInspector(
                    "editor export cp {} {} {}".format(
                        eventPlayer.editorExportCp,
                        editorScratch[0],
                        "{} {} {}".format(
                            vect(editorScratch[2], editorScratch[3], editorScratch[4]),
                            editorScratch[1],
                            "{} {} {}".format(
                                editorScratch[8],
                                editorScratch[7],
                                "{} {}".format(
                                    editorScratch[18],
                                    vect(
                                        editorScratch[CP_COLOR_SLOT],
                                        editorScratch[CP_COLOR_SLOT + 1],
                                        editorScratch[CP_COLOR_SLOT + 2]
                                    )
                                )
                            )
                        )
                    )
                )
            else:
                logToInspector(
                    "editor export last {} {} {}".format(
                        editorScratch[0],
                        editorScratch[1],
                        "{} {} {}".format(
                            vect(editorScratch[CP_COLOR_SLOT], 0, 0),
                            vect(editorScratch[2], editorScratch[3], editorScratch[4]),
                            editorScratch[18]
                        )
                    )
                )
            # Its goal orbs and objects, one line each, goal orbs as kind OBJECT_ORB, which
            # the import puts back on the CP's line and cpExtraOrbs (tools/editor.py)
            for eventPlayer.editorExportItem in range(len(editorScratch[5])):
                cpOrbScratch = editorScratch[5][eventPlayer.editorExportItem]
                logToInspector(
                    "editor export object {} {} {}".format(
                        eventPlayer.editorExportCp,
                        cpOrbScratch[2],
                        "{} {} {}".format(
                            cpOrbScratch[1], cpOrbScratch[3], cpOrbScratch[0]
                        )
                    )
                )
            # Its boop-practice bot spot, if it has one
            if editorScratch[BOT_SPOT]:
                logToInspector(
                    "editor export bot {} {}".format(
                        eventPlayer.editorExportCp, editorScratch[BOT_SPOT]
                    )
                )
            eventPlayer.editorExportHint = hintScratch[eventPlayer.editorExportCp]
            if (
                eventPlayer.editorExportCp < lastCp
                and eventPlayer.editorExportHint >= 0
                and len(hintRoutes[eventPlayer.editorExportHint]) > 1
            ):
                editorScratch = hintRoutes[eventPlayer.editorExportHint]
                cpOrbScratch = hintTimes[eventPlayer.editorExportHint]
                logToInspector(
                    "editor export hint {} start {}".format(
                        eventPlayer.editorExportCp, len(editorScratch)
                    )
                )
                for eventPlayer.editorExportItem in range(len(editorScratch)):
                    logToInspector(
                        "editor export hint {} point {} {}".format(
                            eventPlayer.editorExportCp,
                            cpOrbScratch[eventPlayer.editorExportItem],
                            editorScratch[eventPlayer.editorExportItem]
                        )
                    )
                    # A wait every EXPORT_LINES points, as a hint just recorded has one a tick
                    if eventPlayer.editorExportItem % EXPORT_LINES == EXPORT_LINES - 1:
                        wait()
                editorScratch = hintActions[eventPlayer.editorExportHint]
                cpOrbScratch = hintAnchors[eventPlayer.editorExportHint]
                for eventPlayer.editorExportItem in range(len(editorScratch)):
                    logToInspector(
                        "editor export hint {} action {} {}".format(
                            eventPlayer.editorExportCp,
                            editorScratch[eventPlayer.editorExportItem],
                            cpOrbScratch[eventPlayer.editorExportItem]
                        )
                    )
                logToInspector(
                    "editor export hint {} end".format(eventPlayer.editorExportCp)
                )
            wait()
        logToInspector("editor export end")
        if not isDebugOn:
            disableInspector()
        eventPlayer.editorExporting = false
        # Exported, so Export Reminder's HUD text has done its job
        isExportReminderOn = false
        smallMessage(eventPlayer, editorSays(L_EXPORTED))
        doneSound()
