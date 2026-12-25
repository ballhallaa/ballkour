#!mainFile "../main.opy"
#!rulePrefix "Orb Checkpoint"

# A checkpoint with goal orbs (cpData[6]) is left like any other, with or without a grapple (user,
# 2026-11-22). The orbs don't allow the ground: like any checkpoint, only freewalk does
# (Mistake: Missed Checkpoint). Reaching the next checkpoint without them all is a mistake
# (Completion: Checkpoint (No Skipping)).


# Orbs and objects aren't used up while the editor's Grab holds something, nor in Freemode
# (isObjectKept, Movement)


# Goal orbs are grabbed where the ball looks touching them (orbGap).
# The ball's centre is 0.7 m up from its position, and in-game a size-1 orb visibly touches the
# ball 1.24 m from there. The eyes aren't checked: in ball form they sit 1.83 m up, above the
# ball.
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


# The things (cpData[5]) the ball touches: goal orbs not used yet (orbGap), and anti-orbs
# where their sphere (0.6 of their size) touches the ball, whose centre is 0.7 m up from its
# position. Not grapple orbs or anti-grapple orbs, which the ball goes through and only the
# grapple uses (Movement: Grapple Use), nor freewalk clouds (isInCloud). Filtered as
# themselves, not by index, as each cpData[5][i] cost ~9 elements, each with its place in [4]
# (thing.concat): .index() of an array in an array of arrays gave -1, so a goal orb took
# 2^(place+1) grabs to count (the 2026-11-22 lab's video).
macro objectsTouched(player):
    player.cpData[5].map(lambda thing, i: thing.concat([i])).filter(
        lambda thing: (
            thing[2] == OBJECT_ANTI_ORB
            and distance(player.getPosition() + vect(0, 0.7, 0), thing[0])
            <= thing[1] * 0.6 + 0.7
        )
        or (
            thing[2] == OBJECT_ORB
            and not hasUsedObject(player, thing[4])
            and orbGap(player, thing[0]) <= thing[1] * 0.6 + 0.7
        )
    )


# Whether the ball touches a freewalk cloud, by distance like an anti-orb: with orbGap,
# turning the camera at a cloud's edge would take its safe ground away
macro isInCloud(player):
    player.cpData[5].any(
        lambda thing: thing[2] == OBJECT_FREEWALK_CLOUD
        and distance(player.getPosition() + vect(0, 0.7, 0), thing[0])
        <= thing[1] * 0.6 + 0.7
    )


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

    # The ground is safe only while the ball is in a freewalk cloud (isGroundAllowed; user,
    # 2026-12-24: one touch made it safe everywhere until the reset). Written only as it goes
    # in or out, and not over an anti-orb's or a slow freewalk exit's mistake mark (2), which
    # stays until the reset. The cloud isn't used up and makes no sound (user, 2026-12-24).
    if HAS_OBJECTS:
        if eventPlayer.cpData[26] != 2 and isInCloud(eventPlayer) != (
            eventPlayer.cpData[26] == 3
        ):
            eventPlayer.cpData[26] = 3 * (eventPlayer.cpData[26] != 3)
    # Checked every tick here rather than in a condition, so the touch test (~150 elements) is
    # written once. The first thing touched itself, as each cpData[5][i] cost ~13 elements, or 0
    # for none (an empty array's first). In its own variable, as a write to cpData every tick
    # would wake every condition that reads cpData, on every CP with goal orbs.
    # Only once near one, by distance alone: orbGap reaches at most 1 / sqrt(0.75) of its reach
    eventPlayer.touched = null
    if eventPlayer.cpData[5].any(
        lambda thing: distance(eventPlayer.getPosition() + vect(0, 0.7, 0), thing[0])
        <= (thing[1] * 0.6 + 0.7) * 1.16
    ):
        eventPlayer.touched = objectsTouched(eventPlayer)[0]
    if eventPlayer.touched:
        if eventPlayer.touched[2] == OBJECT_ORB:
            # A goal orb, used until the next attempt (Checkpoint: Reset Player) or coming to
            # rest back on the CP (Timer: Restart Checkpoint Timer), by its place in the
            # checkpoint's things, unless the editor's Grab holds something or in Freemode
            # (isObjectKept)
            if not isObjectKept:
                eventPlayer.usedThings += 2 ** eventPlayer.touched[4]
            playEffect(
                eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 100
            )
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
        elif (
            HAS_OBJECTS
            and not isObjectKept
            and (
                eventPlayer.cpData[12]
                or distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
                > eventPlayer.cpData[1]
            )
        ):
            # An anti-orb: a mistake, none in Freemode. Missed Checkpoint reads it here
            # rather than testing the anti-orbs itself (~48 elements a test), and its
            # reset clears it (Checkpoint: Reset Player). Anywhere, end ring included,
            # once the ball has left the CP's ring this attempt ([12]; user, 2026-12-14:
            # a piledrive into one in the end ring cleared the CP). Not before: the mark
            # stays until that reset, so one touched on the CP reset the ball as it left
            # the ring, out of the anti-orb by then (user, 2026-11-24: a start inside
            # one). The rule polls every tick, so leaving the ring still inside one
            # marks it then.
            eventPlayer.cpData[26] = 2
    wait()
    if RULE_CONDITION:
        loop()
