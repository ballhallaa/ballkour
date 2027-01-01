#!mainFile "../main.opy"
#!rulePrefix "Timer"


rule "Start/Resume Run":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition inLobby(eventPlayer) == false
    # Practice Mode's run waits until it's turned off
    @Condition (eventPlayer.isInFreemode or eventPlayer.isInPracticeMode) == false
    @Condition eventPlayer.isRunPaused == true
    @Condition eventPlayer.runCurrentCp < lastCp
    @Condition isSpectating(eventPlayer) == false
    @Condition not isInStartRing(eventPlayer, eventPlayer.getPosition())

    startRunTimer()


# Leaving a CP skipped to is what disqualifies the skip (Run: isOnSkippedCp). A run only
# resumes above or in Mistake: Missed Checkpoint, and a skip always pauses it first.
def startRunTimer():
    @Name "Start Run Timer"

    if isOnSkippedCp(eventPlayer):
        eventPlayer.isRunLegit = false
    eventPlayer.isRunPaused = false
    chaseAtRate(eventPlayer.runTime, Math.INFINITY, 1)


rule "Update Run Format":
    @Event eachPlayer
    @Condition eventPlayer.isTimerActive == false
    # Practice Mode's run is paused, but its attempts are timed
    @Condition (not eventPlayer.isRunPaused or eventPlayer.isInPracticeMode) == true
    @Condition eventPlayer.isRunLoaded == true
    @Condition isDebugOn == false

    eventPlayer.isTimerActive = true
    while not eventPlayer.isRunPaused or eventPlayer.isInPracticeMode:
        # Slower in course maker builds, as each pass updates the times' texts
        wait(0.1 if isEditorOn else 0.016 + getServerLoad() * 0.001)
        # Written only as it changes (timesRed)
        eventPlayer.timeToFormat = (
            (eventPlayer.cpTime > eventPlayer.attemptCpBest)
            + 2
            * (eventPlayer.runTime - eventPlayer.splitStart > eventPlayer.splitCpBest)
            + 4 * (eventPlayer.runTime - eventPlayer.splitStart > eventPlayer.paceSplit)
        )
        if eventPlayer.timesRed != eventPlayer.timeToFormat:
            eventPlayer.timesRed = eventPlayer.timeToFormat
        eventPlayer.timeToFormat = eventPlayer.runTime
        formatTime()
        eventPlayer.runTimeFormatted = eventPlayer.timeFormatted
        # The scorecard's time column ticks with each runner's own seconds
        if hasScorecard:
            if floor(eventPlayer.timeToFormat) != eventPlayer.scorecardSecond:
                eventPlayer.scorecardSecond = floor(eventPlayer.timeToFormat)
                scorecardDirty = true
        eventPlayer.timeToFormat = eventPlayer.runTime - eventPlayer.splitStart
        formatTime()
        eventPlayer.splitTimeFormatted = eventPlayer.timeFormatted
        eventPlayer.timeToFormat = eventPlayer.cpTime
        formatTime()
        eventPlayer.cpTimeFormatted = eventPlayer.timeFormatted
        if eventPlayer.isInAssistMode:
            eventPlayer.timeToFormat = eventPlayer.runGroundTime
            formatTime()
            eventPlayer.runGroundTimeFormatted = eventPlayer.timeFormatted
        # Until the current split passes the average, Pace stays what Load Pace set
        if eventPlayer.runTime - eventPlayer.splitStart > eventPlayer.paceSplit:
            eventPlayer.timeToFormat = (
                eventPlayer.paceEta
                + eventPlayer.runTime
                - eventPlayer.splitStart
                - eventPlayer.paceSplit
            )
            formatTime()
            eventPlayer.paceEtaFormatted = eventPlayer.timeFormatted
    # The scorecard shows ground times under a minute in hundredths, which change between
    # its rebuilds, so it rebuilds once more with the paused run's final ground time
    if hasScorecard:
        if eventPlayer.isRunAssisted:
            scorecardDirty = true
    eventPlayer.isTimerActive = false


def formatTime():
    @Name "Format Time"

    eventPlayer.timeToFormat = round(eventPlayer.timeToFormat * 100) / 100
    # Every part is built from a whole number, since a number's text drops trailing zeros
    # (65.10 would show as 1:05.1)
    eventPlayer.timeFormatted = "{}.{}".format(
        (
            (floor(eventPlayer.timeToFormat % 60) + 100).substring(1, 2)
            if eventPlayer.timeToFormat >= 60
            else floor(eventPlayer.timeToFormat)
        ),
        (round(eventPlayer.timeToFormat % 1 * 100) + 100).substring(1, 2)
    )
    if eventPlayer.timeToFormat >= 3600:
        eventPlayer.timeFormatted = "{}:{}:{}".format(
            floor(eventPlayer.timeToFormat / 3600),
            (floor(eventPlayer.timeToFormat % 3600 / 60) + 100).substring(1, 2),
            eventPlayer.timeFormatted
        )
    elif eventPlayer.timeToFormat >= 60:
        eventPlayer.timeFormatted = "{}:{}".format(
            floor(eventPlayer.timeToFormat / 60), eventPlayer.timeFormatted
        )


rule "Start Checkpoint Timer":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition inLobby(eventPlayer) == false
    @Condition eventPlayer.isInFreemode == false
    @Condition eventPlayer.runCurrentCp < lastCp
    @Condition isSpectating(eventPlayer) == false
    @Condition not isInStartRing(eventPlayer, eventPlayer.getPosition())

    eventPlayer.isCpTimerActive = true
    chaseAtRate(eventPlayer.cpTime, Math.INFINITY, 1)
    # Left the start ring this attempt, so an end ring on it can clear (Completion)
    eventPlayer.cpData[12] = true
    # Leaving the CP in Assist Mode makes the run an assisted one (Controls: Assist Mode)
    if eventPlayer.isInAssistMode and not eventPlayer.isRunFinished:
        eventPlayer.isRunAssisted = true
    # A Fireball freewalk CP is left like its ground is touched: at 15+ m/s, however the ball
    # leaves, a jump too (user, 2026-11-26: walking off Rialto CP 57's bridge into its end
    # ring cleared). Missed Checkpoint makes it a mistake through [26], as for an anti-orb.
    # Not Grapple/Fireball, whose ball can drop slowly off a ledge, like out of a building's
    # window, and only its ground counts (user, 2026-11-26).
    if (
        HAS_FREEWALK
        and not isFreePlay(eventPlayer)
        and freewalkOf(eventPlayer.cpData[18]) == FREEWALK_FIREBALL
        and eventPlayer.getSpeed() < 15
    ):
        eventPlayer.cpData[26] = 2


# The attempt's time back to 0, also while the run is paused (in or after Freemode), which
# stops the formatting loop
def resetCpTimer():
    @Name "Reset Checkpoint Timer"

    stopChasingVariable(eventPlayer.cpTime)
    eventPlayer.cpTime = 0
    eventPlayer.cpTimeFormatted = "0.00"
    eventPlayer.timesRed -= eventPlayer.timesRed % 2


# Standing still: on the ground, slower than STILL_SPEED, with no movement input, not
# grappling or jumping. A route can pass back through the start ring and go on, keeping its
# time (user, 2026-11-26: Rialto CP 57), and holds no key for a moment as it goes from one to
# another, at 18 m/s (user's video, 2026-12-28).
macro isStandingStill(player):
    (
        player.isOnGround()
        and player.getSpeed() < STILL_SPEED
        and player.getThrottle() == vect(0, 0, 0)
        and not player.isFiringSecondaryFire()
        and not player.isJumping()
    )


# Back on the start ring's ground: the used orbs come back, and once standing still, the time
# starts over too
rule "Restart Checkpoint Timer":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    # Left the ring, or grappled a grapple orb, whose bits sit above the goal orbs'
    # (Checkpoint: hasGrappleOrbsLeft), as one grappled from inside the ring stayed used
    # (user, 2026-12-28)
    @Condition (
        eventPlayer.isCpTimerActive
        or HAS_OBJECTS
        and eventPlayer.usedThings > eventPlayer.cpData[6]
    ) == true
    @Condition inLobby(eventPlayer) == false
    @Condition eventPlayer.isInFreemode == false
    @Condition eventPlayer.runCurrentCp < lastCp
    @Condition isSpectating(eventPlayer) == false
    @Condition isInStartRing(eventPlayer, eventPlayer.getPosition())
    # Not back in an end ring on the start ring, where the clear takes the CP's time
    @Condition not isInEndRing(eventPlayer, eventPlayer.getPosition())
    # On the ground, or jumping off it this tick (cpData[9]), where the ring's ground gives
    # something back, so the orbs couldn't be grabbed first and the CP then done without them
    # (user, 2026-12-30: holding a key kept them, as only standing still gave them back):
    # - Slow enough for its grapples, whatever keys are held
    # - Or back from outside (cpData[12] too, as the timer stays active through a reset and
    #   onto a new CP), on ground that would be a Missed Checkpoint anywhere else
    #   (isGroundAllowed). So a freewalk route still passes through at 15+ m/s with its orbs
    #   (Rialto CPs 57 and 59), and so does any in the air. Not in Assist Mode, where no
    #   ground is a mistake.
    @Condition (
        (eventPlayer.isOnGround() or eventPlayer.cpData[9])
        and (
            (
                eventPlayer.getSpeed() < ABILITY_REFUND_SPEED
                and not eventPlayer.isFiringSecondaryFire()
            )
            or (
                eventPlayer.isCpTimerActive
                and eventPlayer.cpData[12]
                and not eventPlayer.isInAssistMode
                and not isGroundAllowed(eventPlayer)
            )
        )
    ) == true

    # The goal orbs and grapple orbs come back
    eventPlayer.usedThings = 0
    if isStandingStill(eventPlayer):
        eventPlayer.isCpTimerActive = false
        resetCpTimer()
    else:
        # Once each time back, so an orb grabbed or grappled from inside the ring after that
        # counts, as on a new attempt. The time goes on, or rolling in fast and out again
        # would give a CP time with a flying start.
        waitUntil(
            not isInStartRing(eventPlayer, eventPlayer.getPosition())
            or isStandingStill(eventPlayer),
            Math.INFINITY
        )
        # Never without a wait: the conditions read the ball's position only 12.5 times a
        # second, so for up to 0.08 s after it leaves the ring they can still say it's in.
        # The wait above is over at once then, and going around like that without end in one
        # tick closed servers (user, 2026-12-31). By 0.1 s they know it left, so an orb
        # grabbed at the ring's edge on the way out isn't given back either.
        wait(0.016 if isStandingStill(eventPlayer) else 0.1)
        if RULE_CONDITION:
            loop()
