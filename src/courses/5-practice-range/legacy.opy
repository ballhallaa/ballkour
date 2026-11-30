#!mainFile "5-practice-range.opy"

rule "Legacy Leaderboard":
    # Not in editor builds, which have no lobby to show it
    @Condition isEditorOn == false

    # The top 10 from before May 2026 (history.json's "legacy" on leaderboard-data), which
    # doesn't change anymore, laid out like lb: legacyLb[i]: [0]name [1]time [2]mistakes. Its
    # times were only to the second.
    legacyLb = []
    legacyLb[1] = "BLACKMILES, 6:05.--, 7"
    legacyLb[2] = "BLINKZ, 6:06.--, 1"
    legacyLb[3] = "BESII, 7:30.--, 35"
    legacyLb[4] = "SPIZ, 8:14.--, 26"
    legacyLb[5] = "CHRIS90123, 11:04.--, 53"
    legacyLb[6] = "CURIOUSSPIDY, 11:16.--, 59"
    legacyLb[7] = "ZAZZLEBLOOM, 11:30.--, 64"
    legacyLb[8] = "DVD, 12:44.--, 61"
    legacyLb[9] = "LEG1ON, 13:19.--, 54"
    legacyLb[10] = "SULFUROUS, 14:36.--, 113"
