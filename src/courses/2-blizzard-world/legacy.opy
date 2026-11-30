#!mainFile "2-blizzard-world.opy"

rule "Legacy Leaderboard":
    # Not in editor builds, which have no lobby to show it
    @Condition isEditorOn == false

    # The top 10 from before May 2026 (history.json's "legacy" on leaderboard-data), which
    # doesn't change anymore, laid out like lb: legacyLb[i]: [0]name [1]time [2]mistakes. Its
    # times were only to the second.
    legacyLb = []
    legacyLb[1] = "BLACKMILES, 5:43.--, 6"
    legacyLb[2] = "MIDSHIVA, 5:58.--, 10"
    legacyLb[3] = "BLINKZ, 6:14.--, 14"
    legacyLb[4] = "PH-6310G, 6:27.--, 14"
    legacyLb[5] = "THEBOW, 6:38.--, 18"
    legacyLb[6] = "FLATO, 6:55.--, 13"
    legacyLb[7] = "COLTDOG12, 7:43.--, 27"
    legacyLb[8] = "LEG1ON, 8:05.--, 31"
    legacyLb[9] = "ICUP, 8:16.--, 37"
    legacyLb[10] = "FALLKEE, 8:25.--, 27"
