#!mainFile "../src/courses/13-neon-junction/13-neon-junction.opy"

rule "Leaderboard":
    # Not in editor builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes [3]alignmentSeparator, then a # discord: ID comment to link the player
    lb = []
    lb[1] = "FIZZY, 4:11.19, 18, '                              '"  # discord: 257553367574773760
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []


def loadRunInfo():
    @Name "Leaderboard Run Info"

    # lbRunInfo(rank, submission date (UTC, YYYY-MM-DD), video link without https://)
    lbRunInfo(1, "2026-08-04", "youtu.be/rNPnIf2-zvE")
