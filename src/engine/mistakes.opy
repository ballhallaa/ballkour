#!mainFile "../main.opy"
#!rulePrefix "Mistake"


rule "Missed Checkpoint":
    @Event eachPlayer
    @Condition isFreePlay(eventPlayer) == false
    # The ground, orb checkpoints' too (user, 2026-11-22: a goal orb doesn't allow it; their
    # rolling is freewalk's now), and a second bhop. With HAS_FREEWALK or HAS_OBJECTS, the
    # ground can be allowed (freewalk, a freewalk cloud), and touching an anti-orb or leaving a
    # freewalk CP's start ring too slowly is one too, as it counts in the air ([26] == 2).
    @Condition (
        (HAS_FREEWALK or HAS_OBJECTS)
        and eventPlayer.cpData[26] == 2
        or (
            (
                eventPlayer.isOnGround()
                and not isGroundAllowed(eventPlayer)
                or eventPlayer.cpData[9]
                and eventPlayer.cpData[11] >= bhopLimit(eventPlayer)
            )
            if HAS_FREEWALK or HAS_OBJECTS
            else (
                eventPlayer.isOnGround()
                or eventPlayer.cpData[9]
                and eventPlayer.cpData[11]
            )
        )
        # Or, on the editor's finish, which has no end ring, back in its own ring once Record
        # Goal Orbs' route left it, for a next CP that ends where it starts (user, 2026-11-25)
        and (
            isEditorOn
            and eventPlayer.runCurrentCp >= lastCp
            and eventPlayer.cpData[12]
            or isOutsideRings(eventPlayer)
        )
    ) == true
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not inLobby(eventPlayer)
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition isSpectating(eventPlayer) == false
    @Condition eventPlayer.isDummy() == false

    # Bhop grace: on a CP that allows more than one bhop, a jump from the ground within
    # BHOP_GRACE is a bhop, not a landing (Already Bhopped still judges it). Rolling into the
    # end ring meanwhile doesn't clear it (cpData[17]; Completion), as without the grace. An
    # anti-orb's mark gets none: a jump doesn't take it back.
    if (
        HAS_FREEWALK
        and eventPlayer.isOnGround()
        and bhopLimit(eventPlayer) >= 2
        and eventPlayer.cpData[26] != 2
    ):
        eventPlayer.cpData[17] = true
        waitUntil(eventPlayer.isJumping(), BHOP_GRACE)
        # Or a reset or another CP (which unset [17]), a mode without mistakes, the lobby, or
        # spectating came first
        if (
            inLobby(eventPlayer)
            or isSpectating(eventPlayer)
            or isFreePlay(eventPlayer)
            or eventPlayer.isLoading
            or not eventPlayer.cpData[17]
            or eventPlayer.isJumping()
        ):
            eventPlayer.cpData[17] = false
            return
        eventPlayer.cpData[17] = false
    eventPlayer.isLoading = true
    addMistake()
    # What's left to do on the CP (user, 2026-12-01), before the reset, which clears what it
    # checks
    cpTips()
    # The editor's last CP has no end ring to clear, so Record Goal Orbs places the goal orbs
    # its jump recorded as it ends on the ground, for the CP that comes next, again on each
    # landing until the editor leaves it (user, 2026-11-24)
    if (
        isEditorOn
        and isRecordingOrbs
        and eventPlayer == editorPlayer
        and eventPlayer.runCurrentCp >= lastCp
    ):
        recordGoalOrbs()
    cpResetPlayer()
    # Practice Mode's run stays paused, and so does a finished one (editor builds' finish
    # without Freemode)
    if (
        eventPlayer.isRunPaused
        and not eventPlayer.isInPracticeMode
        and eventPlayer.runCurrentCp < lastCp
    ):
        # Like Timer: Start/Resume Run, when the player lands outside a CP skipped to as they
        # leave it, before that rule runs
        startRunTimer()
    eventPlayer.isLoading = false


# Assist Mode's stand-in for Missed Checkpoint: instead of a mistake and a reset, the time on
# the ground in the same spots counts up, orb checkpoints' too.
rule "Ground Time":
    @Event eachPlayer
    @Condition eventPlayer.isInAssistMode == true
    @Condition (eventPlayer.isRunPaused or eventPlayer.isInFreemode) == false
    @Condition eventPlayer.runCurrentCp < lastCp
    # Not the ground Missed Checkpoint allows (freewalk, a freewalk cloud)
    @Condition (
        eventPlayer.isOnGround() and not isGroundAllowed(eventPlayer)
        if HAS_FREEWALK or HAS_OBJECTS
        else eventPlayer.isOnGround()
    ) == true
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not inLobby(eventPlayer)
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition isSpectating(eventPlayer) == false
    @Condition isOutsideRings(eventPlayer)
    @Condition eventPlayer.isDummy() == false

    # Rechecks every tick while it counts: a Wait Until on the rule's conditions would spell
    # them all out again
    chaseAtRate(eventPlayer.runGroundTime, Math.INFINITY, 1)
    wait()
    if RULE_CONDITION:
        loop()
    stopChasingVariable(eventPlayer.runGroundTime)


rule "Already Bhopped":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not inLobby(eventPlayer)
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition isFreePlay(eventPlayer) == false
    @Condition eventPlayer.isJumping() == true
    # Past the bhops the CP allows (bhopLimit). With none allowed, a jump begun out here
    # (cpData[9]), not the CP's own jump that was still rising as it left the ring. On CPs with
    # goal orbs too: left out, from when their ground was safe, they had no limit past one bhop,
    # as Missed Checkpoint's grace leaves the jump to this rule (user's clip, 2026-12-30).
    @Condition (
        (
            eventPlayer.cpData[11] >= bhopLimit(eventPlayer)
            and (eventPlayer.cpData[11] or eventPlayer.cpData[9])
        )
        if HAS_FREEWALK
        else eventPlayer.cpData[11]
    ) == true
    @Condition isSpectating(eventPlayer) == false
    @Condition isOutsideRings(eventPlayer)

    eventPlayer.isLoading = true
    addMistake()
    # What's left to do on the CP, as in Missed Checkpoint
    cpTips()
    cpResetPlayer()
    eventPlayer.isLoading = false


rule "Environment Death":
    @Event playerDied
    @Condition (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        and eventPlayer.isHoldingButton(Button.ABILITY_1)
    ) == false
    @Condition isSpectating(eventPlayer) == false

    eventPlayer.isLoading = true
    if not inLobby(eventPlayer):
        # Freemode's falls go back to the CP too, without the mistake (user, 2026-11-25: was
        # the walkable spot nearest the fall, always inside the map, so a CP out of bounds
        # couldn't be got back to). Teleported while dead, then resurrected there: lab
        # 2026-11-25 kept players out of bounds with this order.
        cpResetPlayer()
        if not eventPlayer.isInFreemode:
            addMistake()
        eventPlayer.resurrect()
    else:
        eventPlayer.resurrect()
        loadLobby()
    eventPlayer.isLoading = false
