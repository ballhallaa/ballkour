#!mainFile "4-eichenwalde.opy"

rule "Legacy Leaderboard":
    # Not in editor builds, which have no lobby to show it
    @Condition isEditorOn == false

    # The top 10 from before May 2026 (history.json's "legacy" on leaderboard-data), which
    # doesn't change anymore, laid out like lb: legacyLb[i]: [0]name [1]time [2]mistakes. Its
    # times were only to the second.
    legacyLb = []
    legacyLb[1] = "BLACKMILES, 7:07.--, 20"
    legacyLb[2] = "SENTENTIAL, 7:30.--, 21"
    legacyLb[3] = "FARTYPANTS, 9:31.--, 40"
    legacyLb[4] = "FLATO, 13:54.--, 87"
    legacyLb[5] = "SPIZ, 19:16.--, 146"
    legacyLb[6] = "GALACTICOW, 21:44.--, 226"
    legacyLb[7] = "HEXGOLO, 31:46.--, 373"
    legacyLb[8] = "LEG1ON, 32:18.--, 206"
    legacyLb[9] = "SULFUROUS, 40:36.--, 357"
    legacyLb[10] = "CHRIS90123, 51:16.--, 482"
