#!mainFile "../main.opy"
#!rulePrefix "Movement"


rule "Jumping":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition inLobby(eventPlayer) == false
    @Condition eventPlayer.isInFreemode == false
    @Condition eventPlayer.isJumping() == true
    @Condition isSpectating(eventPlayer) == false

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
    @Condition inLobby(eventPlayer) == false
    @Condition isOutsideRings(eventPlayer)

    # Freewalk's ground still counts: it only makes touching the ground safe, or the ball
    # could bhop on at 15+ m/s forever and keep its speed (user, 2026-11-26)
    # cpData[11] counts them, up to what the CP allows (bhopLimit), never for any number
    if eventPlayer.cpData[11] < bhopLimit(eventPlayer) % 7:
        waitUntil(eventPlayer.isOnGround(), Math.INFINITY)
        checkOffCp()
        if eventPlayer.isOffCp:
            eventPlayer.cpData[11] += 1
        # The next bhop's jump may be on its way already, before the rule could start
        # again: its landing counts too (more than one bhop only; past the CP's limit, the
        # check above ends the rule). Off the ground first, or the landing just counted counts
        # again (user, 2026-11-26: 2 bhops reset after the first, as it read the ground a tick
        # on).
        if HAS_FREEWALK:
            waitUntil(not eventPlayer.isOnGround(), 0.1)
            # Apart, as together OverPy spells the rule's conditions out (~70 elements)
            if not eventPlayer.isOnGround():
                if RULE_CONDITION:
                    loop()


# While the course maker's Grab holds something (placing, moving, or adding), orbs and objects
# aren't used up: one placed where the ball is would be, and Reset CP leaves the host be
# until it's dropped (user, 2026-11-22). They still play their sound and do what they do.
macro isHostHolding = (
    isEditorOn and eventPlayer == editorPlayer and editorPage == EDITOR_GRABBING
)
# Objects in Freemode work the same way (user, 2026-11-24): there to practice on, but not
# used up, as Freemode doesn't touch the attempt it goes back to. Here, as Grapple Use's
# grapple orbs read it too (Orb Checkpoint: Touch Object's things)
macro isObjectKept = isHostHolding or eventPlayer.isInFreemode


# How far past a grapple orb's sphere the claw may land and still grapple it (Grapple Use).
# The line drifts from the crosshair by 0.1-0.2 m with distance (user's labs, 2026-12-21), but
# at 0.2, one landing visibly below the orb counted (user's clip, 2026-12-28).
macro GRAPPLE_ORB_SLACK = 0.1

# How far above the eyes the ball's camera looks from, rolling (Grapple Use: grapple orbs
# and anti-grapple orbs). A line from there along the facing sat on the crosshair with 0.9 at
# ~15 m (user's lab, 2026-12-20), and with 0.7-0.75 at ~10 m (user's clip, 2026-12-28). The
# mech's view is first-person, from the eyes.
macro GRAPPLE_ORB_RISE = 0.75


# The claw's radius (m): it catches on what's this close to the crosshair's line (Grapple Use).
# Measured from the user's clips (2026-12-28): it grabbed a lamppost with the crosshair up to
# ~0.3 m beside it, and a ledge ~0.27 m below, and went past the post at 0.3-0.35 m.
macro CLAW_RADIUS = 0.3


# How far a thing at POINT is from the grapple's line, grappleFrom to grappleFrom +
# grappleRay (Grapple Use): from the line's nearest point to it
macro grappleGap(POINT):
    distance(
        POINT,
        grappleFrom
        + grappleRay
        * min(
            max(
                dotProduct((POINT) - grappleFrom, grappleRay)
                / dotProduct(grappleRay, grappleRay),
                0
            ),
            1
        )
    )


# The speed (m/s) of a fireball, as for freewalk (Checkpoint: isGroundAllowed), and the most
# seconds of cooldown a grapple gets without reaching it
macro FIREBALL_SPEED = 15
macro GRAPPLE_SLOW_COOLDOWN = 1


# The goal orb or grapple orb in touched, used until the next attempt (Checkpoint: Reset
# Player) or being back on the CP's ground (Timer: Restart Checkpoint Timer): its bit in
# usedThings, by its place in the checkpoint's things, unless the course maker's Grab holds
# something or in Freemode (isObjectKept), and its sound
def useTouchedOrb():
    @Name "Use Touched Orb"

    if not isObjectKept:
        eventPlayer.usedThings += 2 ** eventPlayer.touched[4]
    playEffect(eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 100)


rule "Grapple Use":
    @Event eachPlayer
    @Condition eventPlayer.isFiringSecondaryFire() == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition isSpectating(eventPlayer) == false

    # The claw goes where the crosshair is, up to GRAPPLE_RANGE. Rolling, the crosshair is
    # on the ball's camera, which can't be read, but looks along the facing from about
    # GRAPPLE_ORB_RISE above the eyes; the mech's view is from the eyes. In Freemode too,
    # but not as the course maker's Freecam cat.
    if HAS_OBJECTS and not (isEditorOn and eventPlayer.getHero() == Hero.JETPACK_CAT):
        grappleFrom = eventPlayer.getEyePosition() + vect(
            0, GRAPPLE_ORB_RISE * eventPlayer.isUsingAbility1(), 0
        )
        # Where the claw lands, until it's made the claw's line below: the first thing hit by
        # the crosshair's line (angle 0) or 8 around it, CLAW_RADIUS away, as the claw is as
        # thick as that and one line went past a post it grabbed (user, 2026-12-28). It's how
        # far along the crosshair's line that is, not the hit itself: the nearest hit on a
        # post was the highest line's, 0.3 m above the claw. First, sideways from the line,
        # for those 8.
        grappleRay = normalize(
            crossProduct(eventPlayer.getFacingDirection(), Vector.UP)
        )
        grappleRay = (
            grappleFrom
            + eventPlayer.getFacingDirection()
            * sorted(
                [0, 45, 90, 135, 180, 225, 270, 315, 360]
                .map(
                    lambda angle: grappleFrom
                    + (
                        grappleRay * cosDeg(angle)
                        + crossProduct(grappleRay, eventPlayer.getFacingDirection())
                        * sinDeg(angle)
                    )
                    * (CLAW_RADIUS * (angle != 0))
                )
                .map(
                    lambda start: distance(
                        start,
                        raycast(
                            start,
                            start + eventPlayer.getFacingDirection() * GRAPPLE_RANGE,
                            null,
                            null,
                            false
                        ).getHitPosition()
                    )
                )
            )[0]
        )
        # A grapple orb (OBJECT_GRAPPLE_ORB) is grappled by the claw landing in it, within
        # GRAPPLE_ORB_SLACK of its sphere. Not by going through it to a wall or ground
        # behind (user, 2026-12-28: the orb on a lamppost, grappled past the post). The
        # first not grappled yet, its place carried in [4] (Orb Checkpoint: objectsTouched).
        # touched is Touch Object's, which writes it again next tick.
        eventPlayer.touched = (
            eventPlayer.cpData[5]
            .map(lambda thing, i: thing.concat([i]))
            .filter(
                lambda thing: thing[2] == OBJECT_GRAPPLE_ORB
                and not hasUsedObject(eventPlayer, thing[4])
                and distance(thing[0], grappleRay) <= thing[1] * 0.6 + GRAPPLE_ORB_SLACK
            )[0]
        )
        # An anti-grapple orb (OBJECT_ANTI_GRAPPLE) stops it as it's fired: the claw pulls
        # from the ball's centre (0.7 m up), so a line from there to where the crosshair's
        # line hits, through the orb's sphere (0.6 of its size), or ending in it, or
        # starting in it, lets go at once, and grapples no grapple orb. Only as it's fired,
        # and not counted, so the grapple's back once the button is let go of (user,
        # 2026-11-25).
        grappleFrom = eventPlayer.getPosition() + vect(0, 0.7, 0)
        grappleRay -= grappleFrom
        if eventPlayer.cpData[5].any(
            lambda thing: thing[2] == OBJECT_ANTI_GRAPPLE
            and grappleGap(thing[0]) <= thing[1] * 0.6
        ):
            eventPlayer.setSecondaryFireEnabled(false)
            playEffect(
                eventPlayer, DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer, 100
            )
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
            enableGrappleLater()
            return
        # The grapple orb found above
        if eventPlayer.touched:
            useTouchedOrb()
    # Each attempt gets the CP's grapples (abilityCount of cpData[2]), counted in cpData[19]
    # until the next attempt (Checkpoint: Reset Player), or until back on the checkpoint's
    # ground.
    if not isFreePlay(eventPlayer):
        eventPlayer.cpData[19]++
    # Whether it reached fireball at any point before its release, for its cooldown below
    waitUntil(
        not eventPlayer.isFiringSecondaryFire()
        or eventPlayer.getSpeed() >= FIREBALL_SPEED,
        Math.INFINITY
    )
    eventPlayer.hasFireballed = eventPlayer.getSpeed() >= FIREBALL_SPEED
    waitUntil(not eventPlayer.isFiringSecondaryFire(), Math.INFINITY)
    # Even at 0%, the grapple is on cooldown for about a second after its release. It gets the
    # CP's cooldown instead (abilityCooldown), or on Senimar's courses the game's own
    # (GRAPPLE_COOLDOWN), but none for a grapple a reset or the checkpoint already gave back
    # (cpData[19] is 0 again), nor in Freemode or Assist Mode. One that never reached fireball
    # gets GRAPPLE_SLOW_COOLDOWN at most, as in the game (user, 2026-12-26).
    if not GRAPPLE_COOLDOWN or isFreePlay(eventPlayer) or eventPlayer.cpData[19] == 0:
        eventPlayer.setAbilityCooldown(
            Button.SECONDARY_FIRE,
            min(
                abilityCooldown(eventPlayer.cpData[2]),
                ABILITY_MAX if eventPlayer.hasFireballed else GRAPPLE_SLOW_COOLDOWN
            )
            * (not isFreePlay(eventPlayer) and eventPlayer.cpData[19] != 0)
        )
    if not isFreePlay(eventPlayer) and not hasUsesLeft(
        eventPlayer.cpData[2], eventPlayer.cpData[19]
    ):
        # Back on the next attempt: a reset or another checkpoint (Checkpoint: Enable Grapple
        # Later) or being on the checkpoint's ground (Reset Useless Jump/Grapple/Bhop)
        eventPlayer.setSecondaryFireEnabled(false)


rule "Piledriving":
    @Event eachPlayer
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition isSpectating(eventPlayer) == false

    # A CP without the piledriver says so each time Crouch goes down in the air, where Set
    # Abilities turned it off, to the player and everyone spectating them (user,
    # 2026-12-01), apart from those with Checkpoint Messages off (HUD page). The rule ends
    # there, without the piledrive Record Piledrive waits for, so the next press runs it again.
    # Not the course maker's Interact Crouch (Wheel) or its keys while a page is open, nor
    # Freecam's cat.
    if (
        (
            not (eventPlayer == editorPlayer and editorPage != -1)
            if isEditorOn
            else not inLobby(eventPlayer) and eventPlayer.runCurrentCp < lastCp
        )
        and not isFreePlay(eventPlayer)
        and not eventPlayer.cpData[4]
        and not eventPlayer.isOnGround()
        and eventPlayer.getHero() == Hero.WRECKING_BALL
        and not eventPlayer.isHoldingButton(Button.INTERACT)
    ):
        smallMessage(cpMessageViewers(), _("Piledriver Disabled"))
        return
    # Crouch on the ground is no piledrive
    if eventPlayer.isOnGround():
        return
    eventPlayer.cpData[15] = true
    waitUntil(eventPlayer.isOnGround(), Math.INFINITY)
    eventPlayer.cpData[15] = false
    # The landing stops the ball, which freewalk On would take for standing still
    # (Checkpoint: isGroundAllowed)
    if HAS_FREEWALK:
        eventPlayer.cpData[13] = getTotalTimeElapsed() + PILEDRIVE_GRACE


rule "Reset Useless Jump/Grapple/Bhop":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    # Grapples used, once below ABILITY_REFUND_SPEED, so one used in the
    # start ring doesn't come straight back while the ball still has its speed (user,
    # 2026-11-30). The used orbs come back in Timer: Restart Checkpoint Timer, by then too.
    # Nor while the grapple is out: one fired at rest in the ring came back in its own tick,
    # so its release got no cooldown (Grapple Use) and it could fire again at any speed.
    @Condition (
        eventPlayer.cpData[10]
        or eventPlayer.cpData[11]
        or (
            eventPlayer.cpData[19]
            and eventPlayer.getSpeed() < ABILITY_REFUND_SPEED
            and not eventPlayer.isFiringSecondaryFire()
        )
    ) == true
    @Condition inLobby(eventPlayer) == false
    @Condition (eventPlayer.isOnGround() or eventPlayer.cpData[9]) == true
    @Condition isSpectating(eventPlayer) == false
    @Condition isInStartRing(eventPlayer, eventPlayer.getPosition())

    eventPlayer.cpData[10] = false
    eventPlayer.cpData[11] = false
    # The grapples come back on the checkpoint, one fired from it included (the user's pick for
    # Senimar's courses, 2026-11-17), once slow enough and let go of. Off cooldown, as a reset
    # gives them (Checkpoint: Reset Player), not after the CP's cooldown (user, 2026-12-15).
    if (
        eventPlayer.getSpeed() < ABILITY_REFUND_SPEED
        and not eventPlayer.isFiringSecondaryFire()
    ):
        eventPlayer.cpData[19] = 0
        if abilityCount(eventPlayer.cpData[2]):
            eventPlayer.setSecondaryFireEnabled(true)
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
    # Too fast for the abilities above, but slow enough by now: the condition never read
    # false, so it wouldn't retrigger the rule (workshop-edge-triggered-sync)
    wait()
    if RULE_CONDITION:
        loop()


# Both Freecams' speed (Course Maker: Freecam, Spectator: Enable Freecam): again each time a key
# goes down or up, until the cat is gone. In editorFreecamAt: [4] the crawl on, [5] the keys
# last seen.
rule "Freecam Speed":
    @Event eachPlayer
    @Condition isFreecamCat == true
    @Condition freecamKeys != eventPlayer.editorFreecamAt[5]

    # Ability 2 just went down, not as part of a chord: the crawl on or off
    # A sound and a message say which (user, 2026-11-26), a fixed text each way
    # (workshop-localplayer-stale-message)
    if (
        eventPlayer.isHoldingButton(Button.ABILITY_2)
        and eventPlayer.editorFreecamAt[5] < 2
        and not freecamChord
    ):
        eventPlayer.editorFreecamAt[4] = not eventPlayer.editorFreecamAt[4]
        playEffect(eventPlayer, SOUND_DONE, null, eventPlayer, SOUND_VOLUME)
        if eventPlayer.editorFreecamAt[4]:
            smallMessage(eventPlayer, _("Slow Freecam: On"))
        else:
            smallMessage(eventPlayer, _("Slow Freecam: Off"))
    eventPlayer.editorFreecamAt[5] = freecamKeys
    eventPlayer.setMoveSpeed(freecamSpeed)
    # Rechecked a tick later, as a key change in the tick the rule sets [5] wouldn't start it
    # again (workshop-edge-triggered-sync)
    wait()
    if RULE_CONDITION:
        loop()
