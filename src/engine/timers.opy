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
        # Slower in editor builds, as each pass updates the times' texts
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
        # The scorecard's time column ticks with each runner's own seconds. The editor has none.
        if hasSettingsPage:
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
    if hasSettingsPage:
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
    # Standing still: on the ground, slower than STILL_SPEED, with no movement input, not
    # grappling or jumping. A route can pass back through the start ring and go on, keeping
    # its time and grabbed orbs (user, 2026-11-26: Rialto CP 57), and holds no key for a
    # moment as it goes from one to another, which gave the orbs back at 18 m/s (user's
    # video, 2026-12-28).
    @Condition (
        eventPlayer.isOnGround()
        and eventPlayer.getSpeed() < STILL_SPEED
        and eventPlayer.getThrottle() == vect(0, 0, 0)
        and not eventPlayer.isFiringSecondaryFire()
        and not eventPlayer.isJumping()
    ) == true

    eventPlayer.isCpTimerActive = false
    resetCpTimer()
    # The attempt starts over, so its goal orbs and grapple orbs come back
    eventPlayer.usedThings = 0
