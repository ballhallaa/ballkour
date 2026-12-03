#!mainFile "1-watchpoint-gibraltar.opy"

rule "Legacy Leaderboard":
    # Not in editor builds, which have no lobby to show it
    @Condition isEditorOn == false

    # The top 10 from before May 2026 (history.json's "legacy" on leaderboard-data), which
    # doesn't change anymore, laid out like lb: legacyLb[i]: [0]name [1]time [2]mistakes. Its
    # times were only to the second.
    legacyLb = []
    legacyLb[1] = "BLACKMILES, 4:30.--, 4"
    legacyLb[2] = "BALLHALLAA, 4:39.--, 9"
    legacyLb[3] = "KAMONIC, 4:49.--, 8"
    legacyLb[4] = "BOOPYDOOPY, 4:59.--, 7"
    legacyLb[5] = "MOISTKLEENEX, 5:01.--, 11"
    legacyLb[6] = "MIDSHIVA, 5:30.--, 19"
    legacyLb[7] = "FLATO, 5:55.--, 27"
    legacyLb[8] = "LYRA, 6:03.--, 25"
    legacyLb[9] = "KAATAAWU, 6:09.--, 30"
    legacyLb[10] = "DRFUNK, 6:29.--, 31"
