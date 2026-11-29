#!mainFile "../main.opy"
#!rulePrefix "Mistake"


# A tip every 3rd mistake on a checkpoint (Add Mistake; user, 2026-11-26: was every 4th): a
# jump cloud's jump isn't used on touching it, so after one was touched this attempt, it
# says to jump. Before the reset clears the clouds used (Checkpoint: Reset Player). Here
# rather than in declarations.opy, as the macros it reads are defined later. Freewalk's
# tip is Missed Checkpoint's own.
def mistakeTips():
    @Name "Mistake Tips"

    # Jump clouds used are only ever in cpData[22] (hasUsedObject)
    if (
        HAS_OBJECTS
        and eventPlayer.cpMistakes[eventPlayer.runCurrentCp] % 3 == 0
        and eventPlayer.cpData[5].any(
            lambda thing, i: thing[2] == OBJECT_JUMP_CLOUD
            and floor(eventPlayer.cpData[22] / 2**i) % 2
        )
    ):
        smallMessage(eventPlayer, _("Jump after collecting white orb"))


rule "Missed Checkpoint":
    @Event eachPlayer
    @Condition isFreePlay(eventPlayer) == false
    # The ground, orb checkpoints' too (user, 2026-11-22: a goal orb doesn't allow it; their
    # rolling is freewalk's now), and a second bhop. With HAS_FREEWALK or HAS_OBJECTS, the
    # ground can be allowed (freewalk, a bounce pad), and touching an anti-orb or leaving a
    # freewalk CP's start ring too slowly is one too, as it counts in the air ([26] == 2).
    @Condition (
        (
            eventPlayer.isOnGround()
            and not isGroundAllowed(eventPlayer)
            or eventPlayer.cpData[9]
            and eventPlayer.cpData[11] >= bhopLimit(eventPlayer)
            or eventPlayer.cpData[26] == 2
        )
        if HAS_FREEWALK or HAS_OBJECTS
        else (
            eventPlayer.isOnGround() or eventPlayer.cpData[9] and eventPlayer.cpData[11]
        )
    ) == true
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.isInLobby
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.spectating[0] == false
    # Or, on the editor's finish, back in its own ring once Record Goal Orbs' route left it,
    # for a next CP that ends where it starts (user, 2026-11-25)
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
        > eventPlayer.cpData[1]
        or isEditorOn
        and eventPlayer.runCurrentCp >= lastCp
        and eventPlayer.cpData[12]
    ) == true
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[7])
        > eventPlayer.cpData[8]
    )
    @Condition eventPlayer.isDummy() == false

    # Bhop grace: on a CP that allows more than one bhop, a jump from the ground within
    # BHOP_GRACE is a bhop, not a landing (Already Bhopped still judges it)
    if HAS_FREEWALK and eventPlayer.isOnGround() and bhopLimit(eventPlayer) >= 2:
        waitUntil(eventPlayer.isJumping(), BHOP_GRACE)
        if eventPlayer.isJumping():
            return
    eventPlayer.isLoading = true
    addMistake()
    # Nothing says what a checkpoint's Grapple/Fireball or Fireball freewalk allows (its
    # sparkles only show it has one), so every 3rd mistake on one says so, but only a
    # landing, not a second bhop or an anti-orb in the air, nor a mistake of another rule,
    # like landing on the end ring without the goal orbs (user, 2026-11-26)
    if (
        HAS_FREEWALK
        and hasCpRule(eventPlayer, CP_FREEWALK)
        and eventPlayer.cpMistakes[eventPlayer.runCurrentCp] % 3 == 0
        and eventPlayer.isOnGround()
    ):
        smallMessage(
            eventPlayer,
            (
                _("Freewalk: the ground is safe at 15+ m/s")
                if hasCpRule(eventPlayer, CP_WALK)
                else _("Freewalk: the ground is safe while grappling or at 15+ m/s")
            )
        )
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
        if isOnSkippedCp(eventPlayer):
            eventPlayer.isRunLegit = false
        eventPlayer.isRunPaused = false
        chaseAtRate(eventPlayer.runTime, Math.INFINITY, 1)
    eventPlayer.isLoading = false


# Assist Mode's stand-in for Missed Checkpoint: instead of a mistake and a reset, the time on
# the ground in the same spots counts up, orb checkpoints' too.
rule "Ground Time":
    @Event eachPlayer
    @Condition eventPlayer.isInAssistMode == true
    @Condition (eventPlayer.isRunPaused or eventPlayer.isInFreemode) == false
    @Condition eventPlayer.runCurrentCp < lastCp
    # Not the ground Missed Checkpoint allows (freewalk, a bounce pad)
    @Condition (
        eventPlayer.isOnGround() and not isGroundAllowed(eventPlayer)
        if HAS_FREEWALK or HAS_OBJECTS
        else eventPlayer.isOnGround()
    ) == true
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.isInLobby
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.spectating[0] == false
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
        > eventPlayer.cpData[1]
    )
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[7])
        > eventPlayer.cpData[8]
    )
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
        and not eventPlayer.isInLobby
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition isFreePlay(eventPlayer) == false
    @Condition eventPlayer.isJumping() == true
    # Past the bhops the CP allows (bhopLimit). With none allowed, a jump begun out here
    # (cpData[9]), not the CP's own jump that was still rising as it left the ring.
    @Condition (
        (
            eventPlayer.cpData[11] >= bhopLimit(eventPlayer)
            and (eventPlayer.cpData[11] or eventPlayer.cpData[9])
        )
        if HAS_FREEWALK
        else eventPlayer.cpData[11]
    ) == true
    # Not on a CP with goal orbs (cpData[6], its orb mask)
    @Condition eventPlayer.cpData[6] == 0
    @Condition eventPlayer.spectating[0] == false
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
        > eventPlayer.cpData[1]
    )
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[7])
        > eventPlayer.cpData[8]
    )

    eventPlayer.isLoading = true
    addMistake()
    cpResetPlayer()
    eventPlayer.isLoading = false


rule "Environment Death":
    @Event playerDied
    # Players only: boop-practice bots come back their own way (Bot: Respawn)
    @Team PLAYER_TEAM
    @Condition (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        and eventPlayer.isHoldingButton(Button.ABILITY_1)
    ) == false
    @Condition eventPlayer.spectating[0] == false

    eventPlayer.isLoading = true
    if not eventPlayer.isInLobby:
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
