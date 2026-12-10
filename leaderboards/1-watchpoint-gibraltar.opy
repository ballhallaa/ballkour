#!mainFile "../src/courses/1-watchpoint-gibraltar/1-watchpoint-gibraltar.opy"

rule "Leaderboard":
    # Not in editor builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    lb[1] = "BALLHALLAA, 3:54.23, 5"  # discord: #t2Jb6kuu_etvVtwVSds_9PXciKY
    lb[2] = "COLDSKIN, 4:05.81, 2"  # discord: #GCtziZOkC4LG0KgMUUetgfPaMAs
    lb[3] = "JAKOBONEDGE, 4:21.96, 12"  # discord: #xAANLZ46tEeTDtQSig0vZvGt2XY
    lb[4] = "BACKLINEREIN, 4:34.15, 15"  # discord: #iqOQsm1QS3nIJvZzHsSTVcooSD8
    lb[5] = "DVD, 5:02.50, 15"  # discord: #GeYcFTIeKR6pumhk1gXJ2_O6kNQ
    lb[6] = "GAMINGCHAIR, 5:08.37, 16"  # discord: #FpzrOLaZoZF0Um7g9uXGc3HMwYQ
    lb[7] = "BLOWSKI, 5:40.50, 24"  # discord: #0gjamQYDY9Alq0fpqdNRTbH1q1I
    lb[8] = "安宁, 5:51.20, 40"  # discord: #vZT-6rA9mDSP9ZQcD5v5QGvvy0c
    lb[9] = "KINGO, 6:26.18, 37"  # discord: #afKFN2bEmC54XVyW5esM0AUdlBA
    lb[10] = "VANESSA, 6:59.56, 58"  # discord: #VooRMmv4pvFn0C06iqPFlcu71C4
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
    assistedLb[1] = "BALLHALLAA, 3:24.59, 6.22"  # discord: #t2Jb6kuu_etvVtwVSds_9PXciKY


def loadRunInfo():
    @Name "Leaderboard Run Info"

    # lbRunInfo(rank, submission date (UTC, YYYY-MM-DD), video link without https://)
    lbRunInfo(1, "2026-06-02", "youtu.be/Rkz9kWNEiHM")
    lbRunInfo(2, "2026-08-26", "youtu.be/xDH0hywqCtc")
    lbRunInfo(3, "2026-06-11", "youtu.be/L3tIoo9Ue40")
    lbRunInfo(4, "2026-05-13", "youtu.be/SDw339nB_dw")
    lbRunInfo(5, "2026-05-07", "youtu.be/RXrrX5Sj_L0")
    lbRunInfo(6, "2026-05-07", "youtu.be/Ufn1zTb1Upo")
    lbRunInfo(7, "2026-06-13", "medal.tv/games/overwatch/clips/mTEZK5NUYrfkDFtcS")
    lbRunInfo(8, "2026-06-12", "medal.tv/games/overwatch/clips/mTG72hXv3vOdGEDPP")
    lbRunInfo(9, "2026-06-10", "youtu.be/OaXIV4kSh_k")
    lbRunInfo(10, "2026-09-30", "medal.tv/games/overwatch/clips/nDcPQeGIujXfUqe5G")
    assistedLbRunInfo(1, "2026-11-14", "youtu.be/yMpIBgLnTsM")
