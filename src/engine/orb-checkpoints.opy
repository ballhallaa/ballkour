#!mainFile "../main.opy"
#!rulePrefix "Orb Checkpoint"

# A checkpoint with goal orbs (cpData[6]) is left like any other, with or without a grapple (user,
# 2026-11-22). The orbs don't allow the ground: like any checkpoint, only freewalk does
# (Mistake: Missed Checkpoint). Reaching the next checkpoint without them all is a mistake
# (Completion: Checkpoint (No Skipping)).


# While the editor's Grab holds something (placing, moving or adding), orbs and objects
# aren't used up: one placed where the ball is would be, and Reset CP leaves the host be
# until it's dropped (user, 2026-11-22). They still play their sound and do what they do.
macro isHostHolding = (
    isEditorOn and eventPlayer == editorPlayer and editorPage == EDITOR_GRABBING
)
# Objects in Freemode work the same way (user, 2026-11-24): there to practice on, but not
# used up, as Freemode doesn't touch the attempt it goes back to
macro isObjectKept = isHostHolding or eventPlayer.isInFreemode


# Goal orbs, refresh orbs and jump clouds are grabbed where the ball looks touching them (orbGap).
# The ball's centre is 0.7 m up from its position, and in-game a size-1 orb visibly touches the
# ball 1.24 m from there. Unlike Fasteroid's fork of the Giga editor, the eyes aren't checked:
# in ball form they sit 1.83 m up, above the ball.
# The gap as the camera sees it: depth doesn't show on screen, so an orb just behind or in
# front of the ball looks touching from further away. Sideways and vertically the reach is the
# orb's radius + 0.3 m, along the view direction up to radius + 0.5 m
# (1 - (1.3 / 1.5)^2 = 0.25).
macro orbGap(player, orb):
    sqrt(
        dotProduct(
            orb - player.getPosition() - vect(0, 0.7, 0),
            orb - player.getPosition() - vect(0, 0.7, 0)
        )
        - dotProduct(
            orb - player.getPosition() - vect(0, 0.7, 0), player.getFacingDirection()
        )
        ** 2
        * 0.25
    )


# The things (cpData[5]) the ball touches: goal orbs, refresh orbs and jump clouds not used
# yet (orbGap), and anti-orbs and bounce pads where their sphere (0.6 of their size) touches
# the ball, whose centre is 0.7 m up from its position. Not anti-grapple orbs, which the ball
# goes through. Filtered as themselves, not by index, as each
# cpData[5][i] cost ~9 elements, each with its place in [4] (thing.concat): .index() of an
# array in an array of arrays gave -1, so a goal orb took 2^(place+1) grabs to count (the
# 2026-11-22 lab's video).
macro objectsTouched(player):
    player.cpData[5].map(lambda thing, i: thing.concat([i])).filter(
        lambda thing: (
            not isUsable(thing[2])
            and distance(player.getPosition() + vect(0, 0.7, 0), thing[0])
            <= thing[1] * 0.6 + 0.7
        )
        or (
            isUsable(thing[2])
            # Anti-grapple orbs only stop the grapple (Movement: Grapple Use)
            and thing[2] != OBJECT_ANTI_GRAPPLE
            and not hasUsedObject(player, thing[4])
            and orbGap(player, thing[0]) <= thing[1] * 0.6 + 0.7
        )
    )


# A refresh orb's abilities (its kind, touched the orb itself): its grapples and shield
# bounces (its strength) come back, past the checkpoint's own too (counted used below 0), off
# cooldown; a piledriver the checkpoint has off gives one use (cpData[24])
def refreshAbilities():
    @Name "Refresh Abilities"

    if HAS_OBJECTS:
        cpOrbScratch = eventPlayer.touched[2]
        if cpOrbScratch % 2 == 1:
            eventPlayer.cpData[19] -= abilityCount(eventPlayer.touched[3])
            eventPlayer.setSecondaryFireEnabled(true)
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
        if floor(cpOrbScratch / 2) % 2 == 1:
            eventPlayer.cpData[14] -= abilityCooldown(eventPlayer.touched[3])
            eventPlayer.cpData[13] = 0
            eventPlayer.setAbility2Enabled(true)
            eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
        if cpOrbScratch >= 4 and not eventPlayer.cpData[4]:
            if not hasRefreshed(eventPlayer, REFRESH_PILEDRIVER):
                eventPlayer.cpData[24] += REFRESH_PILEDRIVER
            eventPlayer.allowButton(Button.CROUCH)


rule "Touch Object":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not eventPlayer.isInLobby
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.spectating[0] == false
    # In Freemode too (isObjectKept), but not as the editor's Freecam cat, which flies
    # through them
    @Condition (isEditorOn and eventPlayer.getHero() == Hero.JETPACK_CAT) == false
    # A checkpoint without goal orbs or objects leaves cpData[5] null
    @Condition eventPlayer.cpData[5] != false

    # Checked every tick here rather than in a condition, so the touch test (~150 elements) is
    # written once. The first thing touched itself, as each cpData[5][i] cost ~13 elements, or 0
    # for none (an empty array's first). In its own variable, as a write to cpData every tick
    # would wake every condition that reads cpData, on every CP with goal orbs.
    eventPlayer.touched = objectsTouched(eventPlayer)[0]
    if eventPlayer.touched:
        if isUsable(eventPlayer.touched[2]):
            # Used until the next attempt (Checkpoint: Reset Player), by its place in the
            # checkpoint's things, unless the editor's Grab holds something or in Freemode
            # (isObjectKept): a goal orb in [16], whose bits coming to rest back on the CP
            # clears (Timer: Restart Checkpoint Timer), the rest in [22]
            if not isObjectKept:
                eventPlayer.cpData[22 - 6 * (eventPlayer.touched[2] == OBJECT_ORB)] += (
                    2 ** eventPlayer.touched[4]
                )
            playEffect(
                eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 100
            )
            if HAS_OBJECTS:
                if eventPlayer.touched[2] == OBJECT_JUMP_CLOUD:
                    # One jump in the air at its strength, the last cloud's (Mid-Air Jump).
                    # Freemode's is dropped as it ends (Controls: Freemode).
                    eventPlayer.cpData[23] = eventPlayer.touched[3]
                elif eventPlayer.touched[2] == OBJECT_FREEWALK_CLOUD:
                    # The ground is safe until the reset (isGroundAllowed), but not after an
                    # anti-orb's mistake mark (2)
                    eventPlayer.cpData[26] = max(eventPlayer.cpData[26], 3)
                elif (
                    eventPlayer.touched[2] != OBJECT_ORB
                    and not eventPlayer.isInFreemode
                ):
                    # A refresh orb, not in Freemode, which has every ability already: what
                    # it gave back would last into the attempt
                    refreshAbilities()
            # Not used up, it does it once until the ball leaves it: out past where orbGap
            # can reach (1 / sqrt(0.75) of its reach), so not again at the edge
            if isObjectKept:
                waitUntil(
                    distance(
                        eventPlayer.getPosition() + vect(0, 0.7, 0),
                        eventPlayer.touched[0]
                    )
                    > (eventPlayer.touched[1] * 0.6 + 0.7) * 1.16,
                    Math.INFINITY
                )
        elif HAS_OBJECTS:
            # A bounce pad, as the anti-orb is the other kind left
            if eventPlayer.touched[2]:
                # The ground around it isn't a mistake while it's touched (isGroundAllowed),
                # read here once for the rules that check it (user's lab, 2026-11-20:
                # landings held up), unless a freewalk cloud's safe ground (3) or an
                # anti-orb's mistake mark (2) is there already
                eventPlayer.cpData[26] = max(eventPlayer.cpData[26], 1)
                # Up at its strength, whatever the ball was falling at, and once until it's
                # left (directional pads went, user, 2026-11-27: didn't like their bounce)
                eventPlayer.applyImpulse(
                    Vector.UP,
                    eventPlayer.touched[3],
                    Relativity.TO_WORLD,
                    Impulse.CANCEL_CONTRARY_MOTION_XYZ
                )
                playEffect(
                    eventPlayer, DynamicEffect.EXPLOSION_SOUND, null, eventPlayer, 100
                )
                waitUntil(
                    distance(
                        eventPlayer.getPosition() + vect(0, 0.7, 0),
                        eventPlayer.touched[0]
                    )
                    > eventPlayer.touched[1] * 0.6 + 0.7,
                    1
                )
                if eventPlayer.cpData[26] == 1:
                    eventPlayer.cpData[26] = 0
            elif (
                not isObjectKept
                and distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
                > eventPlayer.cpData[1]
            ):
                # An anti-orb: a mistake, none in Freemode. Missed Checkpoint reads it here
                # rather than testing the anti-orbs itself (~48 elements a test), and its
                # reset clears it (Checkpoint: Reset Player). Only outside the CP's ring, like
                # Missed Checkpoint: the mark stays until that reset, so one touched on the CP
                # reset the ball as it left the ring, out of the anti-orb by then (user,
                # 2026-11-24: a start inside one). The rule polls every tick, so leaving the
                # ring still inside one marks it then.
                eventPlayer.cpData[26] = 2
    wait()
    if RULE_CONDITION:
        loop()


# A jump cloud's jump: Jump pressed in the air, not held from the ground, pushes the ball up at
# the cloud's strength (cpData[23]), however it was falling
rule "Mid-Air Jump":
    @Event eachPlayer
    @Condition HAS_OBJECTS == true
    @Condition eventPlayer.cpData[23] > 0
    @Condition eventPlayer.isOnGround() == false
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == false
    @Condition eventPlayer.spectating[0] == false

    waitUntil(
        eventPlayer.isHoldingButton(Button.JUMP)
        or eventPlayer.isOnGround()
        or eventPlayer.cpData[23] <= 0,
        Math.INFINITY
    )
    if (
        eventPlayer.isHoldingButton(Button.JUMP)
        and not eventPlayer.isOnGround()
        and eventPlayer.cpData[23] > 0
    ):
        eventPlayer.applyImpulse(
            Vector.UP,
            eventPlayer.cpData[23],
            Relativity.TO_WORLD,
            Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
        eventPlayer.cpData[23] = 0
        playEffect(
            eventPlayer, DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer, 100
        )
