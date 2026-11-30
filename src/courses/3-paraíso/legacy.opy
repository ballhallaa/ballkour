#!mainFile "3-paraíso.opy"

rule "Legacy Leaderboard":
    # Not in editor builds, which have no lobby to show it
    @Condition isEditorOn == false

    # The top 10 from before May 2026 (history.json's "legacy" on leaderboard-data), which
    # doesn't change anymore, laid out like lb: legacyLb[i]: [0]name [1]time [2]mistakes. Its
    # times were only to the second.
    legacyLb = []
    legacyLb[1] = "BLACKMILES, 7:17.--, 12"
    legacyLb[2] = "FLATO, 7:49.--, 10"
    legacyLb[3] = "LEG1ON, 11:25.--, 47"
    legacyLb[4] = "CHRIS90123, 12:36.--, 84"
    legacyLb[5] = "CLAM, 12:46.--, 56"
    legacyLb[6] = "SPIZ, 13:44.--, 72"
    legacyLb[7] = "SULFUROUS, 15:59.--, 138"
    legacyLb[8] = "SHAMAN, 18:11.--, 122"
    legacyLb[9] = "SHAXX, 22:33.--, 310"
    legacyLb[10] = "LALO, 32:47.--, 336"
