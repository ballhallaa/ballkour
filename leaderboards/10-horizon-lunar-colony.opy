#!mainFile "../src/courses/10-horizon-lunar-colony/10-horizon-lunar-colony.opy"

rule "Leaderboard":
    # Not in course maker builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
