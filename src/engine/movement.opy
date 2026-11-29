#!mainFile "../main.opy"
#!rulePrefix "Movement"


rule "Jumping":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.isInLobby == false
    @Condition eventPlayer.isInFreemode == false
    @Condition eventPlayer.isJumping() == true
    @Condition eventPlayer.spectating[0] == false

    eventPlayer.cpData[9] = true
    eventPlayer.cpData[10] = true
    waitUntil(eventPlayer.isOnGround(), 0.016)
    eventPlayer.cpData[9] = false


rule "Bhopping":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.isJumping() == true
    @Condition eventPlayer.isInFreemode == false
    @Condition eventPlayer.isInLobby == false
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
        > eventPlayer.cpData[1]
    )
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[7])
        > eventPlayer.cpData[8]
    )

    # Not a bounce pad's landing, so the ball can jump on from it. Freewalk's ground
    # still counts: it only makes touching the ground safe, or the ball could bhop on at 15+ m/s
    # forever and keep its speed (user, 2026-11-26)
    # cpData[11] counts them, up to what the CP allows (bhopLimit), never for any number
    if eventPlayer.cpData[11] < bhopLimit(eventPlayer) % 7:
        waitUntil(eventPlayer.isOnGround(), Math.INFINITY)
        if (
            distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
            and not eventPlayer.cpData[26] == 1
            if HAS_OBJECTS
            else distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            eventPlayer.cpData[11] += 1
        # The next bhop's jump may be on its way already, before the rule could start
        # again: its landing counts too (more than one bhop only). Off the ground first, or
        # the landing just counted counts again (user, 2026-11-26: 2 bhops reset after the
        # first, as it read the ground a tick on).
        if HAS_FREEWALK and eventPlayer.cpData[11] < bhopLimit(eventPlayer) % 7:
            waitUntil(not eventPlayer.isOnGround(), 0.1)
            # Apart, as together OverPy spells the rule's conditions out (~70 elements)
            if not eventPlayer.isOnGround():
                if RULE_CONDITION:
                    loop()


rule "Grapple Use":
    @Event eachPlayer
    @Condition eventPlayer.isFiringSecondaryFire() == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition eventPlayer.spectating[0] == false

    # An anti-grapple orb (OBJECT_ANTI_GRAPPLE) stops it as it's fired: the claw goes where
    # the view points from the eyes, up to GRAPPLE_RANGE, and pulls from the ball's centre
    # (0.7 m up), so a line from there to that spot through the orb's sphere (0.6 of its
    # size), or ending in it, or starting in it, lets go at once. Only as it's fired, and
    # not counted, so the grapple's back once the button is let go of (user, 2026-11-25).
    # In Freemode too, but not as the editor's Freecam cat.
    if HAS_OBJECTS and not (isEditorOn and eventPlayer.getHero() == Hero.JETPACK_CAT):
        grappleFrom = eventPlayer.getPosition() + vect(0, 0.7, 0)
        grappleRay = (
            raycast(
                eventPlayer.getEyePosition(),
                eventPlayer.getEyePosition()
                + eventPlayer.getFacingDirection() * GRAPPLE_RANGE,
                null,
                null,
                false
            ).getHitPosition()
            - grappleFrom
        )
        # Each orb's distance from the line's nearest point to it
        if eventPlayer.cpData[5].any(
            lambda thing: thing[2] == OBJECT_ANTI_GRAPPLE
            and distance(
                thing[0],
                grappleFrom
                + grappleRay
                * min(
                    max(
                        dotProduct(thing[0] - grappleFrom, grappleRay)
                        / dotProduct(grappleRay, grappleRay),
                        0
                    ),
                    1
                )
            )
            <= thing[1] * 0.6
        ):
            eventPlayer.setSecondaryFireEnabled(false)
            playEffect(
                eventPlayer, DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer, 100
            )
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
            enableGrappleLater()
            return
    # Each attempt gets the CP's grapples (abilityCount of cpData[2]), counted in cpData[19]
    # until the next attempt (Checkpoint: Reset Player), or until back on the checkpoint's
    # ground. A refresh orb gives some back, past the CP's own too (Refresh Abilities).
    if not isFreePlay(eventPlayer):
        eventPlayer.cpData[19]++
    waitUntil(not eventPlayer.isFiringSecondaryFire(), Math.INFINITY)
    # Even at 0%, the grapple is on cooldown for about a second after its release. It gets the
    # CP's cooldown instead (abilityCooldown), or on Senimar's courses the game's own
    # (GRAPPLE_COOLDOWN), but none for a grapple a reset or the checkpoint already gave back
    # (cpData[19] is 0 again), nor in Freemode or Assist Mode.
    if not GRAPPLE_COOLDOWN or isFreePlay(eventPlayer) or eventPlayer.cpData[19] == 0:
        eventPlayer.setAbilityCooldown(
            Button.SECONDARY_FIRE,
            abilityCooldown(eventPlayer.cpData[2])
            * (not isFreePlay(eventPlayer) and eventPlayer.cpData[19] != 0)
        )
    if not isFreePlay(eventPlayer) and not hasUsesLeft(
        eventPlayer.cpData[2], eventPlayer.cpData[19]
    ):
        # Back on the next attempt: a reset or another checkpoint (Checkpoint: Enable Grapple
        # Later), being on the checkpoint's ground (Reset Useless Jump/Grapple/Shield
        # Bounce/Bhop), or a refresh orb
        eventPlayer.setSecondaryFireEnabled(false)


rule "Shield Bounce Use":
    @Event eachPlayer
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_2) == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    # Its push would float a player away from the lobby, which has no gravity
    @Condition eventPlayer.isInLobby == false
    # Not as part of the editor's chords, with Interact or Melee, while its wheel is closed
    # (Editor: Wheel)
    @Condition isEditorChord(eventPlayer) == false
    # Nor as the editor's Freecam cat, whose Ability 2 boosts (Editor: Freecam Speed)
    @Condition (isEditorOn and eventPlayer.getHero() == Hero.JETPACK_CAT) == false
    # One of the attempt's shield bounces left, refresh orbs' included, off the CP's cooldown
    # (cpData[13], when it ends)
    @Condition (
        isFreePlay(eventPlayer)
        or (
            hasUsesLeft(eventPlayer.cpData[3], eventPlayer.cpData[14])
            and getTotalTimeElapsed() >= eventPlayer.cpData[13]
        )
    ) == true

    eventPlayer.applyImpulse(
        Vector.UP,
        (
            (10 - 1.25 * max(0, eventPlayer.getSpeed() - 10))
            if eventPlayer.getSpeed() < 18
            else 0
        ),
        Relativity.TO_WORLD,
        Impulse.CANCEL_CONTRARY_MOTION_XYZ
    )
    eventPlayer.applyImpulse(
        normalize(vect(eventPlayer.getVelocity().x, 0, eventPlayer.getVelocity().z)),
        min(
            distance(
                vect(0, 0, 0),
                vect(eventPlayer.getVelocity().x, 0, eventPlayer.getVelocity().z)
            ),
            10
        )
        * 0.5
        + max(
            0,
            min(
                distance(
                    vect(0, 0, 0),
                    vect(eventPlayer.getVelocity().x, 0, eventPlayer.getVelocity().z)
                ),
                20
            )
            - 10
        )
        * 0.2,
        Relativity.TO_WORLD,
        Impulse.INCORPORATE_CONTRARY_MOTION
    )
    eventPlayer.setHealth(575)
    if isFreePlay(eventPlayer):
        eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
        eventPlayer.setAbility2Enabled(true)
        # Holding the button bounces again every 0.5s. Releasing aborts the wait, so taps
        # still bounce right away
        wait(0.5, Wait.ABORT_WHEN_FALSE)
        loop()
    else:
        # Counted like the grapple (cpData[14]), then the CP's cooldown, which the condition
        # waits out (cpData[13]) and the button shows
        eventPlayer.cpData[14]++
        recordShieldBounce()
        eventPlayer.cpData[13] = getTotalTimeElapsed() + abilityCooldown(
            eventPlayer.cpData[3]
        )
        eventPlayer.setAbilityCooldown(
            Button.ABILITY_2, abilityCooldown(eventPlayer.cpData[3])
        )
        if not hasUsesLeft(eventPlayer.cpData[3], eventPlayer.cpData[14]):
            eventPlayer.setAbility2Enabled(false)


rule "Piledriving":
    @Event eachPlayer
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition eventPlayer.spectating[0] == false

    eventPlayer.cpData[15] = true
    # A piledriver a refresh orb gave back on a checkpoint without it is used up in the air,
    # and goes once the ball lands, unless another one gives it back meanwhile
    if HAS_OBJECTS:
        if (
            not eventPlayer.cpData[4]
            and hasRefreshed(eventPlayer, REFRESH_PILEDRIVER)
            and not eventPlayer.isOnGround()
            and not isFreePlay(eventPlayer)
        ):
            eventPlayer.cpData[24] -= REFRESH_PILEDRIVER
            waitUntil(eventPlayer.isOnGround(), Math.INFINITY)
            if not hasRefreshed(eventPlayer, REFRESH_PILEDRIVER):
                eventPlayer.disallowButton(Button.CROUCH)
    waitUntil(eventPlayer.isOnGround(), Math.INFINITY)
    eventPlayer.cpData[15] = false


rule "Reset Useless Jump/Grapple/Shield Bounce/Bhop":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    # Grapples and shield bounces used (not refresh orbs' past the CP's own, below 0, which
    # stay until the reset). Not grabbed orbs, which only come back at rest in the start ring
    # (Timer: Restart Checkpoint Timer), as a route can pass back through it (user, 2026-11-26).
    @Condition (
        eventPlayer.cpData[10]
        or eventPlayer.cpData[11]
        or eventPlayer.cpData[14] > 0
        or eventPlayer.cpData[19] > 0
    ) == true
    @Condition eventPlayer.isInLobby == false
    @Condition (eventPlayer.isOnGround() or eventPlayer.cpData[9]) == true
    @Condition eventPlayer.spectating[0] == false
    @Condition (
        distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
        <= eventPlayer.cpData[1]
    )

    # The grapples come back on the checkpoint, one fired from it included (the user's pick for
    # Senimar's courses, 2026-11-17). Cooldowns keep running.
    eventPlayer.cpData[19] = min(eventPlayer.cpData[19], 0)
    if abilityCount(eventPlayer.cpData[2]):
        eventPlayer.setSecondaryFireEnabled(true)
    eventPlayer.cpData[10] = false
    eventPlayer.cpData[11] = false
    wait()
    if abilityCount(eventPlayer.cpData[3]):
        eventPlayer.cpData[14] = min(eventPlayer.cpData[14], 0)
        if not eventPlayer.isHoldingButton(Button.ABILITY_2):
            eventPlayer.setAbility2Enabled(true)
        # What's left of the CP's cooldown (cpData[13]), as the shield's own put the button on
        # one
        eventPlayer.setAbilityCooldown(
            Button.ABILITY_2, max(0, eventPlayer.cpData[13] - getTotalTimeElapsed())
        )


# Both Freecams' speed (Editor: Freecam, Spectator: Enable Freecam): again each time a key
# goes down or up, until the cat is gone. In editorFreecamAt: [4] the crawl on, [5] the keys
# last seen. A loop, as a key change in the tick the rule sets [5] wouldn't start it again
# (workshop-edge-triggered-sync).
rule "Freecam Speed":
    @Event eachPlayer
    @Condition isFreecamCat == true
    @Condition freecamKeys != eventPlayer.editorFreecamAt[5]

    while isFreecamCat:
        # Ability 2 just went down, not as part of a chord: the crawl on or off
        # A sound and a message say which (user, 2026-11-26), a fixed text each way
        # (workshop-localplayer-stale-message)
        if freecamKeys >= 2 and eventPlayer.editorFreecamAt[5] < 2 and not freecamChord:
            eventPlayer.editorFreecamAt[4] = not eventPlayer.editorFreecamAt[4]
            playEffect(eventPlayer, SOUND_DONE, null, eventPlayer, SOUND_VOLUME)
            if eventPlayer.editorFreecamAt[4]:
                smallMessage(eventPlayer, _("Slow Freecam: On"))
            else:
                smallMessage(eventPlayer, _("Slow Freecam: Off"))
        eventPlayer.editorFreecamAt[5] = freecamKeys
        eventPlayer.setMoveSpeed(freecamSpeed)
        waitUntil(
            not isFreecamCat or freecamKeys != eventPlayer.editorFreecamAt[5],
            Math.INFINITY
        )
