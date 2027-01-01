#!mainFile "../src/courses/2-blizzard-world/2-blizzard-world.opy"

rule "Leaderboard":
    # Not in course maker builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    lb[1] = "JAKOBONEDGE, 5:58.17, 22"  # discord: #KQOKp2S2TitspY-YOmeF7_JCm9E
    lb[2] = "BRONZE5BALL, 7:14.76, 16"  # discord: #6vjZYTpNQIY3fTKaLuxiCUT5iVw
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []


def loadRunInfo():
    @Name "Leaderboard Run Info"

    # lbRunInfo(rank, submission date (UTC, YYYY-MM-DD), video link without https://)
    lbRunInfo(1, "2026-11-22", "youtu.be/QB3yyRvsHng")
    lbRunInfo(2, "2026-06-05", "youtu.be/hNSpNvWyNcI")
