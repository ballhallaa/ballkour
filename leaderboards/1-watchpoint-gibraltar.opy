#!mainFile "../src/courses/1-watchpoint-gibraltar/1-watchpoint-gibraltar.opy"

rule "Leaderboard":
    # Not in course maker builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    lb[1] = "BRONZE5BALL, 3:54.23, 5"  # discord: #6vjZYTpNQIY3fTKaLuxiCUT5iVw
    lb[2] = "COLDSKIN, 4:05.81, 2"  # discord: #1k666uWzglpZBGcmcJ8ZNE0keWs
    lb[3] = "JAKOBONEDGE, 4:21.96, 12"  # discord: #KQOKp2S2TitspY-YOmeF7_JCm9E
    lb[4] = "BACKLINEREIN, 4:34.15, 15"  # discord: #HXWZ8CLFgA2suRKu26xbBewLSIw
    lb[5] = "DVD, 5:02.50, 15"  # discord: #S0oa_x99i9ezuO11EWLVrFDEDsE
    lb[6] = "GAMINGCHAIR, 5:08.37, 16"  # discord: #6yI7hYYoAbxxUI1fwIB6Vbr2WH4
    lb[7] = "BLOWSKI, 5:40.50, 24"  # discord: #HkFp9rIUQaB_eq4jAwB9AkLkIEI
    lb[8] = "安宁, 5:51.20, 40"  # discord: #Q4QYi2RwWz3DYdp8342MOTzY4cI
    lb[9] = "KINGO, 6:26.18, 37"  # discord: #BX5sMv2HUdW33o0nVSQenNzsybo
    lb[10] = "VANESSA, 6:59.56, 58"  # discord: #PZaGzf9fqqK1uiq9iHkQodCKk6o
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
    assistedLb[1] = "BRONZE5BALL, 3:24.59, 6.22"  # discord: #6vjZYTpNQIY3fTKaLuxiCUT5iVw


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
