#!mainFile "../main.opy"
#!rulePrefix ""


# Which course this is, which the imports check a log for (tools/inspector_log.py), and the
# source code's link, in one line (user, 2026-11-20: a line less), logged before
# Initialize turns the Inspector off. Courses made with the editor have no number (-1).
rule "Source Code":
    logToInspector(
        f"Welcome to Ballkour's course {COURSE_ID} ({COURSE_NAME})! Code: ballkour.com/source-code"
        if COURSE_ID >= 0
        else f"Welcome to {COURSE_NAME}! Code: ballkour.com/source-code"
    )


#!rulePrefix "Match"


rule "Initialize":
    # First, before any text reads them (atMark)
    if isEditorOn:
        hudPageTexts = AT_MARKS
    else:
        editorItems = AT_MARKS
    disableAnnouncer()
    disableGamemodeCompletion()
    setMatchTime(0)
    # Off in every build while the match's first ticks build the course's data and texts.
    # +inspector builds turn it on after (Inspector After Startup), and editor builds just
    # for Export Course.
    disableInspector()
    if isLobbyStatsOn:
        players = []
        # lobbyStats[i]: [0]players [1]rejoins [2]legitRuns [3]totalRunTime [4]totalRunTimeFormatted [5]totalMistakes [6]avgRunTime [7]avgRunTimeFormatted [8]avgMistakes
        lobbyStats = [0, 0, 0, 0, "00:00.00", 0, 0, "00:00.00", 0]
    # Not in editor builds, which have no leaderboards (their rule is left out) or run end
    if not isEditorOn:
        # timeToBeat[0] and [1]: the regular and assisted leaderboards' 10th place times in seconds,
        # each 0 while its leaderboard has fewer than 10 runs. A run's completion text shows the one
        # for the leaderboard it goes on.
        timeToBeat = [0, 0]
        timeToBeatFormatted = ["00:00.00", "00:00.00"]
        for lbRank in range(2):
            if [lb, assistedLb][lbRank][10] != null:
                timeToBeatFormatted[lbRank] = (
                    [lb, assistedLb][lbRank][10].split(",")[1].replace(" ", "")
                )
                # Reads [H:]M:SS.cc left to right: each ":" carries the units read so far into the next
                # one, which leaves the seconds and hundredths in lbObj as one number (SScc)
                lbObj = 0
                for index in range(strLen(timeToBeatFormatted[lbRank])):
                    if timeToBeatFormatted[lbRank].charAt(index) == ":":
                        timeToBeat[lbRank] = (timeToBeat[lbRank] + lbObj) * 60
                        lbObj = 0
                    elif timeToBeatFormatted[lbRank].charAt(index) != ".":
                        lbObj = lbObj * 10 + "0123456789".strIndex(
                            timeToBeatFormatted[lbRank].charAt(index)
                        )
                timeToBeat[lbRank] += lbObj / 100
    nameplateObjs = []
    tinyNameplateObjs = []


rule "Inspector After Startup":
    @Condition isDebugOn == true

    # Once Decompress Routes has decoded the hints (it clears hintData), the host has joined,
    # and the Fence Breaker is done (it sets fenceBreaker, -1 until then, to null)
    waitUntil(
        hintData == null
        and hostPlayer.hasSpawned()
        and not hostPlayer.isLoading
        and fenceBreaker == null,
        Math.INFINITY
    )
    enableInspector()
    # Sets the Source Code rule's line apart from the debug logs that follow
    logToInspector(
        "----------------------------------------------------------------------"
    )


rule "Start Elapsed Timer":
    chaseAtRate(elapsedTime, Math.INFINITY, 1)


# For Lobby Stats, and for the editor's Export Reminder while it shows (Load HUD). Formats
# before waiting, so Export Reminder's text doesn't open on the last one's time.
rule "Format Elapsed Time":
    @Event eachPlayer
    @Condition (isLobbyStatsOn and not isDebugOn or isExportReminderOn) == true
    @Condition eventPlayer == hostPlayer

    eventPlayer.timeToFormat = elapsedTime
    formatTime()
    elapsedTimeFormatted = eventPlayer.timeFormatted
    wait(0.1)
    if RULE_CONDITION:
        loop()


rule "Start Editor":
    @Condition isEditorOn == true

    # A blank course (Editor: Blank Course) is one as soon as Expand Data has built its CPs,
    # before anyone sees them, so its rings stay hidden and its hint shows right away. Marked
    # at the host's spawn, they still showed for about a second while the host loaded in
    # (user, 2026-11-21), and marked at their join, the hint came late and the rings flashed
    # where the join had moved them. Set before anyone spawns: set once the host had, it
    # sometimes came after the host's join had marked a blank course and wiped that, so its
    # rings and flag showed under them (user, 2026-11-21).
    # And so does Record Hints, on every course (user, 2026-11-22)
    isRecordingHints = true
    waitUntil(lastCp >= 0 and len(cps) > lastCp, Math.INFINITY)
    if lastCp == 1 and cps[0][0] == vect(0, 0, 0) and cps[1][0] == vect(0, 0, 0):
        blankCps = 2


# Little Destructo - Fence Breaker, by FishoFire (version 1.0): breaks the map's props
# (fences, railings) with explosions in a grid around the map's objectives, so no course
# needs its own. It took the place of the DED bots, which a course had to have placed one by
# one and which cost the server a player's join (user, 2026-11-23, after a lab build of it
# worked). It starts at once, not once the host spawns as the DEDs did (user, 2026-11-23),
# so the props may be down before anyone sees them.
# How many explosions go off before a tick's wait, each one's radius (30, the most), how far
# apart they are, and the grid's side: FENCE_GRID x FENCE_GRID explosions centered on each
# point, about 480 m across. 42 m apart (radius x sqrt(2), the most with no gaps on the
# ground, so 432 explosions, ~2.4 s) broke Paraíso's props as 30 m did (768, ~4.3 s; user,
# 2026-11-23 fencegap lab). The farthest ground spot is then 29.7 m from a blast, so a prop
# much above or below an objective's height may be out of reach.
macro FENCE_PER_TICK = 3
macro FENCE_SIZE = 30
macro FENCE_GAP = 42
macro FENCE_GRID = 12


rule "Fence Breaker":
    # fenceBreaker: [0]how many have gone off around [1], the next point, then the rest of
    # the points: the payload on a map with only it, otherwise the 3 objectives. The
    # original's flags (Capture the Flag) and first spawn point ((Team) Deathmatch) are left
    # out, as every course is Skirmish or the Practice Range.
    fenceBreaker = [0]
    fenceBreaker.append(
        getPayloadPosition()
        if getPayloadPosition().x
        and not (getObjectivePosition(1) + getObjectivePosition(2))
        else [getObjectivePosition(0), getObjectivePosition(1), getObjectivePosition(2)]
    )
    while len(fenceBreaker) > 1:
        fenceBreaker[0] = 0
        while fenceBreaker[0] < FENCE_GRID * FENCE_GRID:
            # An orb that explodes where it starts, healing for 0, with no push
            createProjectile(
                Projectile.ORB,
                null,
                fenceBreaker[1]
                + FENCE_GAP
                * vect(
                    fenceBreaker[0] % FENCE_GRID - 0.5 * FENCE_GRID,
                    0,
                    floor(fenceBreaker[0] / FENCE_GRID) - 0.5 * FENCE_GRID
                ),
                Vector.DOWN,
                Relativity.TO_WORLD,
                ModifyHealth.HEAL,
                PLAYER_TEAM,
                0,
                0,
                FENCE_SIZE,
                DynamicEffect.GOOD_EXPLOSION,
                DynamicEffect.EXPLOSION_SOUND,
                1,
                1,
                0,
                0,
                0,
                0
            )
            fenceBreaker[0] += 1
            if not (fenceBreaker[0] % FENCE_PER_TICK):
                wait()
        del fenceBreaker[1]
    # Then the spots the grid misses on New Queen Street, one explosion each, as a course
    # may be made there (user, 2026-11-23). On other maps they go off wherever these are.
    fenceBreaker = [
        vect(8.276, 4.113, 15.261),
        vect(-8.319, 2.624, 14.245),
        vect(0, 4.821, 18.513)
    ]
    while len(fenceBreaker):
        createProjectile(
            Projectile.ORB,
            null,
            fenceBreaker[0],
            Vector.DOWN,
            Relativity.TO_WORLD,
            ModifyHealth.HEAL,
            PLAYER_TEAM,
            0,
            0,
            FENCE_SIZE,
            DynamicEffect.GOOD_EXPLOSION,
            DynamicEffect.EXPLOSION_SOUND,
            1,
            1,
            0,
            0,
            0,
            0
        )
        del fenceBreaker[0]
        wait()
    fenceBreaker = null


rule "Server Load HUD":
    @Condition isServerLoadOn == true

    # Overwatch shuts the server down as its load nears 100%, so this shows the host what pushes it up
    hudSubtext(
        hostPlayer,
        "Server Load: {}% | Avg: {}% | 10s Avg: {}% | Peak: {}%".format(
            round(getServerLoad()),
            round(getAverageServerLoad()),
            round(serverLoadAvg),
            round(getPeakServerLoad())
        ),
        HudPosition.RIGHT,
        3,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Avg only covers 2s and jumps around too much to compare builds by, so 10s Avg evens it out
    while true:
        serverLoadAvg += (getServerLoad() - serverLoadAvg) / 100
        wait(0.1)
