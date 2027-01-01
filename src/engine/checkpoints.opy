#!mainFile "../main.opy"
#!rulePrefix "Checkpoint"

# Whether checkpoints can have objects past goal orbs (cpObjects) and rules (cpRules:
# freewalk, bhops): in the course maker, and on courses whose
# checkpoints.opy sets CP_OBJECTS or FREEWALK, which tools/course_maker.py does once a checkpoint
# has them, so other courses leave them out. Here rather than in declarations.opy, as a macro's names have to exist where it's
# defined.
macro HAS_OBJECTS = CP_OBJECTS or isEditorOn
macro HAS_FREEWALK = FREEWALK or isEditorOn


# The bhops a player's CP allows (CP_BHOPS), 7 for any number: its rules are only read with
# HAS_FREEWALK (Expand Data), so it's Ballkour's one bhop without
macro bhopLimit(player):
    (bhopsOf(player.cpData[18]) if HAS_FREEWALK else 1)


# How long a landing may touch the ground before its jump still counts as a bhop, on a CP
# that allows more than one: none made a second bhop impossible, and 0.15 s was too long
# (user, 2026-11-29, who picked 48 ms in a lab)
macro BHOP_GRACE = 0.048


# Every object is drawn (Load Objects) and touched at 0.6 of its size, like the checkpoint
# orbs. A new freewalk cloud's size, until Grab changes it (user, 2026-11-19).
macro CLOUD_SIZE = 1


# A checkpoint's orbs from cpExtraOrbs (Expand Data), their checkpoint in [3] (strength) put
# back to their size
macro orbsOnCp(cp):
    cpOrbScratch.filter(lambda orb: orb[3] == cp).map(
        lambda orb: [orb[0], orb[1], OBJECT_ORB, orb[1]]
    )


rule "Expand Data":
    # Unpacks each map's cps and fills in what it leaves out, so cps[i] becomes:
    # [0]cpLocation [1]cpSize [2]grapples [3]0, was the shield bounces (gone, user, 2026-12-20)
    # [4]isPiledriverAllowed [5]things [7]nextCpLocation [8]nextCpSize
    # grapples count + ABILITY_COOLDOWN * cooldown (ABILITY_ANY)
    # and the final checkpoint becomes [0]cpLocation [1]cpSize
    # things are its goal orbs and objects, each [location, size, kind, strength], or null
    # without any: the goal orbs first (OBJECT_ORB), the line's orb then the map's cpExtraOrbs
    # for it, each at its own size (cpExtraOrbs' y, or cpDefaults[1] for 0), then cpObjects.
    # One list, so they share one cap and one path in the course maker (merged 2026-11-26: −~760
    # elements in the 2026-11-22 lab).
    # cpSize and nextCpSize come from cpDefaults, unless the map's cpSizes changes them
    # nextCpLocation is the next checkpoint's, unless the map's cpLandings puts it elsewhere.
    # Checkpoint (No Skipping) then teleports the player from there to the checkpoint.
    # It all takes a while, as Decompress Scratch waits between ticks, so its loops with a
    # wait() count with hintDecodeIndex (Decompress Routes starts after it): other rules loop
    # with index meanwhile. Whatever needs the CPs waits for lastCp, set at the end.
    # ballkour.com's Import knows the packed blocks by the order they're unpacked in here
    # (course-maker/import.js blockNames), so keep it.
    cpOrbScratch = []
    if cpExtraOrbs:
        hintScratch = cpExtraOrbs
        decompressScratch()
        # Each pair, vect(checkpoint, size, 0) then the orb, as the orb it becomes, with its
        # checkpoint where its strength goes (an orb has none) until it's put on it (below)
        cpOrbScratch = hintScratch.filter(lambda pair, i: not i % 2).map(
            lambda pair, i: [
                hintScratch[i * 2 + 1],
                pair.y if pair.y else cpDefaults[1],
                OBJECT_ORB,
                # Rounded, as the unpacked number can be a hair off (80.0001), and
                # orbsOnCp's == then missed the CP's orbs (Gibraltar 80, 84, 99)
                round(pair.x)
            ]
        )
    # cpSizes and cpLandings are compressed too, as a vect() is ~7 elements. A map
    # without them leaves them empty arrays, which read as false.
    if cpSizes:
        hintScratch = cpSizes
        decompressScratch()
        cpSizes = hintScratch
    if cpLandings:
        hintScratch = cpLandings
        decompressScratch()
        cpLandings = hintScratch
    # cps stays packed until after its first wait, as the lobby reads CP 0's place in the
    # match's first tick (Lobby: Load Buttons)
    hintScratch = cps
    decompressScratch()
    cps = []
    # Up to the last CP, rounded down, as its line can have a second vector (its abilities,
    # below)
    for hintDecodeIndex in range(floor((len(hintScratch) - 1) / 3)):
        # 10 CPs a tick, as building a 250-CP course's in one tick closed the server
        # (2026-11-20 lab), and 25 were Rialto's heaviest ticks after unpacking (2026-12-29)
        if hintDecodeIndex % 10 == 9:
            wait()
        # The orbs first, so the list can be checked for being empty
        cps[hintDecodeIndex] = (
            [
                [
                    hintScratch[hintDecodeIndex * 3 + 2],
                    cpDefaults[1],
                    OBJECT_ORB,
                    cpDefaults[1]
                ]
            ]
            if hintScratch[hintDecodeIndex * 3 + 2] != vect(0, 0, 0)
            else []
        ).concat(orbsOnCp(hintDecodeIndex))
        cps[hintDecodeIndex] = [
            hintScratch[hintDecodeIndex * 3],
            cpDefaults[0],
            # How many grapples each attempt gets, and their cooldown (ABILITY_ANY),
            # rounded so they compare exactly. The line's shield bounces are left out (gone,
            # user, 2026-12-20).
            round(hintScratch[hintDecodeIndex * 3 + 1].x),
            0,
            hintScratch[hintDecodeIndex * 3 + 1].z != 0,
            cps[hintDecodeIndex] if len(cps[hintDecodeIndex]) else null,
            null,
            hintScratch[(hintDecodeIndex + 1) * 3],
            cpDefaults[2]
        ]
    wait()
    # The last CP, where the loop leaves hintDecodeIndex
    cps[hintDecodeIndex] = [hintScratch[hintDecodeIndex * 3], cpDefaults[0]]
    # The last CP has no jump, so no line orb, but the course maker can put orbs on it for the jump
    # its next CP will take, before that CP exists (user, 2026-11-23): all in cpExtraOrbs,
    # which course maker builds read here and play builds leave out, as a run ends on the last CP.
    # Its abilities too, which play out on it in the course maker, to plan that jump (user,
    # 2026-11-23): its line's second vector, or without one any grapples and the
    # piledriver (what new CPs once got, so older courses' data leaves it out).
    if isEditorOn:
        editorScratch = (
            hintScratch[hintDecodeIndex * 3 + 1]
            if len(hintScratch) > hintDecodeIndex * 3 + 1
            else vect(ABILITY_ANY, 0, 1)
        )
        hintScratch = orbsOnCp(hintDecodeIndex)
        cps[hintDecodeIndex] = [
            cps[hintDecodeIndex][0],
            cpDefaults[0],
            round(editorScratch.x),
            0,
            editorScratch.z != 0,
            hintScratch if len(hintScratch) else null
        ]
    if HAS_FREEWALK:
        # cps[i] gains [18]rules, past the player's own
        # cpData slots, which read as false
        if cpRules:
            hintScratch = cpRules
            decompressScratch()
            for index in range(len(hintScratch)):
                cpOrbScratch = cps[hintScratch[index].x]
                cpOrbScratch[18] = hintScratch[index].y
                cps[hintScratch[index].x] = cpOrbScratch
    if HAS_OBJECTS:
        # Then the objects, after the orbs in [5] (cpObjects). Each one's kind and size come
        # out of its code (OBJECT_CODE_KINDS), and its value goes in [3]: its size, which
        # was a bounce pad's strength (gone, user, 2026-12-20).
        if cpObjects:
            hintScratch = cpObjects
            decompressScratch()
            # A pair's first vector at index, as index * 2 cost elements at every read
            for index in range(0, len(hintScratch), 2):
                # The pair's first vector, read once, as each read cost 5 elements (−~27,
                # 2026-11-24): editorScratch, free this early (the course maker's scratch, and
                # Enable Freecam's freecamStartPos, which sets it before reading it)
                editorScratch = hintScratch[index]
                # The last CP's only in course maker builds, as its orbs (above)
                if not isEditorOn and editorScratch.x >= len(cps) - 1:
                    continue
                cpOrbScratch = cps[editorScratch.x]
                # A freewalk cloud's cloud effects are made only once a CP has one
                if (
                    round(editorScratch.z * 100) % OBJECT_CODE_KINDS
                    == OBJECT_FREEWALK_CLOUD
                ):
                    effectSlots[2] = true
                cpOrbScratch[5] = (cpOrbScratch[5] if cpOrbScratch[5] else []).concat(
                    [
                        [
                            hintScratch[index + 1],
                            floor(round(editorScratch.z * 100) / OBJECT_CODE_KINDS)
                            / OBJECT_SIZE_STEPS,
                            round(editorScratch.z * 100) % OBJECT_CODE_KINDS,
                            editorScratch.y
                        ]
                    ]
                )
                cps[editorScratch.x] = cpOrbScratch
    # Through cpOrbScratch, done with by now, as each nested write cost ~30 elements more
    # (−~50, 2026-11-24), and the line itself in hintScratch, which is read 5 times
    for hintDecodeIndex in range(len(cpSizes)):
        if hintDecodeIndex % 25 == 24:
            wait()
        hintScratch = cpSizes[hintDecodeIndex]
        cpOrbScratch = cps[hintScratch.x]
        if hintScratch.y:
            cpOrbScratch[1] = hintScratch.y
        if hintScratch.z:
            cpOrbScratch[8] = hintScratch.z
        cps[hintScratch.x] = cpOrbScratch
    for index in range(len(cpLandings) / 2):
        # Through hintScratch, which is done with, since a nested write costs ~30 elements more
        hintScratch = cps[cpLandings[index * 2].x - 1]
        hintScratch[7] = cpLandings[index * 2 + 1]
        cps[cpLandings[index * 2].x - 1] = hintScratch
    # The CPs' own colors (CP_COLOR_SLOT), compressed in cpDefaults[7]: vect(checkpoint,
    # which, color) each, which as CP_COLOR_SLOT's PART and color a ringColors index + 1.
    # Then dropped, as every client keeps cpDefaults.
    if cpDefaults[7]:
        hintScratch = cpDefaults[7]
        decompressScratch()
        for index in range(len(hintScratch)):
            cpOrbScratch = cps[hintScratch[index].x]
            cpOrbScratch[CP_COLOR_SLOT + hintScratch[index].y] = hintScratch[index].z
            cps[hintScratch[index].x] = cpOrbScratch
        cpDefaults[7] = 0
    # Every CP is ready
    lastCp = len(cps) - 1


# A CP's start and end ring for cpRings, and its CP + 1, so an unset slot holds none
macro ringsOf(DATA, RING_CP):
    [DATA].map(lambda cp: [cp[0], cp[1], cp[7], cp[8], (RING_CP) + 1])[0]


# A moved ring showed at its new place with its old size for ~5 frames, as its radius reaches
# clients after its position (user's video, Eichenwalde CP 0 to 1, 2026-11-30). So a ring is
# only moved while hidden: the hidden pair goes to a CP it isn't at yet, and is switched to
# 0.1 s later, then moves on to the next CP, so a cleared CP's switch is instant. Run with
# startRule (NOOP), and it starts over while the view keeps changing (a Prev./Next CP hold).
def stageCpRings():
    @Name "Stage CP Rings"

    eventPlayer.cpRings[3] = eventPlayer.viewCp
    wait(0.1)
    if eventPlayer.cpRings[3] != eventPlayer.viewCp:
        loop()
    if eventPlayer.cpRings[1 - eventPlayer.cpRings[2]][4] == eventPlayer.viewCp + 1:
        eventPlayer.cpRings[2] = 1 - eventPlayer.cpRings[2]
    wait(0.15)
    if eventPlayer.cpRings[3] != eventPlayer.viewCp:
        loop()
    if (
        eventPlayer.viewCp >= 0
        and eventPlayer.viewCp < lastCp
        and eventPlayer.cpRings[eventPlayer.cpRings[2]][4] == eventPlayer.viewCp + 1
    ):
        eventPlayer.cpRings[1 - eventPlayer.cpRings[2]] = ringsOf(
            cps[eventPlayer.viewCp + 1], eventPlayer.viewCp + 1
        )


# Whenever viewCpData changes (Load Data, Sync Viewed Checkpoint), for CP cpRings[4]: the
# shown pair updates in place if it's that CP's (a course maker edit), the hidden pair is switched
# to if it's already there (a cleared CP), else the hidden pair moves there and Stage CP Rings
# switches to it, the old CP's rings staying up meanwhile (user's pick over none, lab B,
# 2026-11-30)
def showCpRings():
    @Name "Show CP Rings"

    if eventPlayer.cpRings[eventPlayer.cpRings[2]][4] == eventPlayer.cpRings[4] + 1:
        eventPlayer.cpRings[eventPlayer.cpRings[2]] = ringsOf(
            eventPlayer.viewCpData, eventPlayer.cpRings[4]
        )
    elif (
        eventPlayer.cpRings[1 - eventPlayer.cpRings[2]][4] == eventPlayer.cpRings[4] + 1
    ):
        eventPlayer.cpRings[2] = 1 - eventPlayer.cpRings[2]
    else:
        eventPlayer.cpRings[1 - eventPlayer.cpRings[2]] = ringsOf(
            eventPlayer.viewCpData, eventPlayer.cpRings[4]
        )
    startRule(stageCpRings, AsyncBehavior.NOOP)


def loadCpData():
    @Name "Load Data"

    # eventPlayer.cpData[i]: [0]cpLocation [1]cpSize [2]grapples [3]0 [4]isPiledriverAllowed [5]things (Expand Data) [6]orbMask [7]nextCpLocation [8]nextCpSize [9]isJumping [10]hasJumped [11]hasBhopped [12]hasLeftStart [13]with HAS_FREEWALK, until when a piledrive's landing may stand still (PILEDRIVE_GRACE) [14]unused (the shield bounce's, gone) [15]isPiledriving [16]unused (usedThings, now) [17]with HAS_FREEWALK, whether in a landing's bhop grace (Mistake: Missed Checkpoint)
    # [19]grapplesUsed; with HAS_FREEWALK,
    # [18]rules; with HAS_OBJECTS, [26]3 while in a freewalk cloud, 2 once
    # an anti-orb is touched (Orb Checkpoint: Touch Object) or, with HAS_FREEWALK, a freewalk CP's start ring is left too slowly
    # (Timer: Start Checkpoint Timer), until the reset.
    # Copying the checkpoint leaves [9] onwards unset, which reads as false. usedThings starts at 0
    # since Touch Object adds to it. [6] is a bit for each of its orbs, the first things in
    # [5]: all of them grabbed is usedThings == [6], and 0 (null) without any.
    eventPlayer.cpData = cps[eventPlayer.runCurrentCp]
    eventPlayer.cpData[6] = (
        2 ** len(eventPlayer.cpData[5].filter(lambda thing: thing[2] == OBJECT_ORB)) - 1
    )
    # The finish has its own abilities in the course maker, for the jump its next CP will take
    # (Expand Data; user, 2026-11-23), which count per attempt there as on any CP once
    # Freemode is off. But no end ring: its size -1 counts the player outside it, so leaving
    # the ring resets them (user, 2026-11-23: walking out of it on the finish without
    # Freemode did nothing).
    if isEditorOn and eventPlayer.runCurrentCp >= lastCp:
        eventPlayer.cpData[8] = -1
    # The CP's effects too (Load Objects), as the course maker changes the CP without changing
    # viewCp. A spectator's view is another CP's, which Sync Viewed Checkpoint keeps.
    if not isSpectating(eventPlayer):
        eventPlayer.viewCpData = eventPlayer.cpData
        eventPlayer.cpRings[4] = eventPlayer.runCurrentCp
        showCpRings()
        resolveCpColors()
        eventPlayer.viewHasHint = cpHint(eventPlayer.runCurrentCp)
    eventPlayer.usedThings = 0
    eventPlayer.cpTime = 0
    eventPlayer.splitStart = eventPlayer.runTime
    # The run can be paused here (after a go-back or skip), which stops the formatting loop
    eventPlayer.cpTimeFormatted = "0.00"
    eventPlayer.timesRed = 0
    eventPlayer.splitTimeFormatted = "0.00"
    # The live times turn red past these, which they never are on a CP that hasn't been cleared yet
    eventPlayer.attemptCpBest = (
        eventPlayer.attemptBests[eventPlayer.runCurrentCp]
        if eventPlayer.attemptClears[eventPlayer.runCurrentCp]
        else Math.INFINITY
    )
    eventPlayer.splitCpBest = (
        eventPlayer.splitBests[eventPlayer.runCurrentCp]
        if eventPlayer.splitClears[eventPlayer.runCurrentCp]
        else Math.INFINITY
    )
    loadPace()


# A CP's grapples (cpData[2]): how many each attempt gets, and the seconds between them
# (ABILITY_ANY)
macro abilityCount(value):
    (value % ABILITY_COOLDOWN)


macro abilityCooldown(value):
    floor(value / ABILITY_COOLDOWN)


# Whether the attempt has one left, with USED of them used (cpData[19])
macro hasUsesLeft(value, used):
    (abilityCount(value) == ABILITY_ANY or used < abilityCount(value))


# The grapple the attempt allows, after a reset or a new checkpoint turns it off: once
# Secondary Fire is let go, so a grapple held through the reset doesn't fire again and use
# one of the attempt's grapples, and a tick later, as one set in the reset's tick stayed
# disabled until a jump (tested 2026-11-17). Run with startRule, so the reset itself isn't
# delayed, and NOOP rather than RESTART: restarting a subroutine mid-wait can crash the server
# (OverPy w_start_rule_crash), and a running one already checks the attempt's grapples when
# it ends.
def enableGrappleLater():
    @Name "Enable Grapple Later"

    waitUntil(not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE), Math.INFINITY)
    wait()
    if (
        (isEditorOn or eventPlayer.runCurrentCp < lastCp)
        and not isSpectating(eventPlayer)
        and (
            isFreePlay(eventPlayer)
            or hasUsesLeft(eventPlayer.cpData[2], eventPlayer.cpData[19])
        )
    ):
        eventPlayer.setSecondaryFireEnabled(true)


def setCpAbilities():
    @Name "Set Abilities"

    if isSpectating(eventPlayer):
        return
    # The course maker's finish too, whose abilities plan its next CP's jump (Expand Data)
    if (isEditorOn or eventPlayer.runCurrentCp < lastCp) and not isFreePlay(
        eventPlayer
    ):
        # Any number of grapples stays on, as Ballkour's always has. Counted ones wait to be
        # let go of (Enable Grapple Later).
        eventPlayer.setSecondaryFireEnabled(
            abilityCount(eventPlayer.cpData[2]) == ABILITY_ANY
        )
        startRule(enableGrappleLater, AsyncBehavior.NOOP)
        # Adaptive Shield's off, as the shield bounce it was went (user, 2026-12-20). Its
        # button still reads as held, for Ultimate + Ability 2 and the course maker's chords.
        eventPlayer.setAbility2Enabled(false)
        if not eventPlayer.cpData[4]:
            eventPlayer.disallowButton(Button.CROUCH)
        else:
            eventPlayer.allowButton(Button.CROUCH)
    else:
        eventPlayer.setSecondaryFireEnabled(true)
        # Not for Freecam's cat while the course maker is busy: the wheel keeps Crouch off until
        # it's let go of, and Undo or Redo turning it back on flew the cat down (user,
        # 2026-11-21)
        if not (
            isEditorOn
            and eventPlayer == editorPlayer
            and editorPage != -1
            and eventPlayer.getHero() == Hero.JETPACK_CAT
        ):
            eventPlayer.allowButton(Button.CROUCH)
        # Off for the ball, as above, but there for the course maker's Freecam cat, whose Ability
        # 2 changes its speed (Course Maker: Freecam)
        eventPlayer.setAbility2Enabled(eventPlayer.getHero() == Hero.JETPACK_CAT)


macro viewedCp(player):
    (
        (
            player.spectating[4]
            if isFreecamDisconnected(player)
            else player.spectating[1].runCurrentCp
        )
        if isSpectating(player)
        else player.runCurrentCp
    )


# A viewCp the course maker sets on other players whose CP an edit changed (reloadOthersOn): only
# the editor's own CP was loaded again, so the others kept their copies, and a player on the
# last CP saw its new end ring at the map's origin, its copy's null, until Prev. CP and Next
# CP loaded it (user, 2026-11-24)
macro VIEW_RELOAD = -2


rule "Sync Viewed Checkpoint":
    @Event eachPlayer
    @Condition eventPlayer.viewCp != viewedCp(eventPlayer)

    if isEditorOn and eventPlayer.viewCp == VIEW_RELOAD:
        # Their run plays the CP as it is now, where they are, as the editor's does; loading
        # it shows it too (Load Data). Their own CP, as course maker builds have no spectating.
        eventPlayer.viewCp = eventPlayer.runCurrentCp
        loadCpData()
        setCpAbilities()
    else:
        eventPlayer.viewCp = viewedCp(eventPlayer)
        eventPlayer.viewCpData = cps[eventPlayer.viewCp]
        eventPlayer.cpRings[4] = eventPlayer.viewCp
        showCpRings()
        resolveCpColors()
        eventPlayer.viewHasHint = cpHint(eventPlayer.viewCp)
    # A change in the same tick as the sync (a restart right as a CP clears) doesn't retrigger
    # the rule, since its condition never reads false in between, so this rechecks a tick later.
    # Every tick during a Prev./Next CP hold too: pacing it to 0.1 s (lab R) lagged behind the
    # hold, and with lab R's other changes (nameplate and spectators synced at the hold's end,
    # no scorecard refresh while isLoading) a per-tick sync held on Rialto (lab G, user
    # confirmed 2026-11-27)
    wait()
    if RULE_CONDITION:
        loop()


# A checkpoint's orbs and objects show while it's viewed (isViewingOrb, isViewingObject),
# on a blank course too, so ones placed before its start and finish show (user,
# 2026-11-21), and in course maker builds on the last CP too, which can have them for its next
# CP's jump before that CP exists (user, 2026-11-23)
macro isViewingCpObjects(player):
    (not inLobby(player) and (isEditorOn or player.viewCp != lastCp))


# Its end ring, flag, and light shaft, though, show nothing on a blank course until its finish
# is placed (Course Maker: Blank Course), nor on the last CP, which has no end (its cpData[7] is
# null, so the flag sat at the map's origin: user, 2026-11-23). The whole macro picks, so
# builds without the course maker keep the plain check.
macro isViewingCp(player):
    (
        (isViewingCpObjects(player) and not blankCps and player.viewCp != lastCp)
        if isEditorOn
        else isViewingCpObjects(player)
    )


# Its start ring, and the freewalk effects in it, show in course maker builds on the last CP too
# (no end yet: user, 2026-11-26) and on a blank course's start once placed (Course Maker: Blank
# Course)
macro isViewingStart(player):
    ((not inLobby(player) and blankCps < 2) if isEditorOn else isViewingCp(player))


# usedThings keeps one bit per orb of the checkpoint, the first things in [5]: 1 for the
# first, 2 for the second... cpData[6] has them all (Load Data). Only the goal orbs' low
# bits, as grapple orbs' bits sit above them (hasGrappleOrbsLeft): compared whole, a
# grappled grapple orb made its CP a mistake to land on (2026-12-20).
macro hasAllOrbs(player):
    (player.usedThings % (player.cpData[6] + 1) == player.cpData[6])


# A grapple orb (OBJECT_GRAPPLE_ORB) the attempt hasn't grappled yet: its bit is in
# usedThings too, by its place in [5], past the goal orbs' (Movement: Grapple Use), so a
# reset or being back on the CP's ground brings it back like a goal orb. Not in [6], which
# would need a loop to work out, and whose goal orbs alone turn off Mistake: Jumping.
macro hasGrappleOrbsLeft(player):
    (
        HAS_OBJECTS
        and player.cpData[5].any(
            lambda thing, i: thing[2] == OBJECT_GRAPPLE_ORB
            and not floor(player.usedThings / 2**i) % 2
        )
    )


# The checkpoint's rules (cpRules: CP_FREEWALK, CP_WALK, CP_BHOPS)
macro hasCpRule(player, rule):
    (floor(player.cpData[18] / rule) % 2 == 1)


# A thing used this attempt: a goal orb grabbed or grapple orb grappled (its bit in
# usedThings), by its place in [5], one bit each
macro hasUsedObject(player, objectIndex):
    (floor(player.usedThings / 2**objectIndex) % 2 == 1)


# The ground outside a checkpoint that isn't a Missed Checkpoint (freewalkOf): any of it
# with freewalk On, unless the player stands still on it (user, 2026-12-27): slower than
# STILL_SPEED with no movement input, so turning around, which passes 0 m/s with a
# key held, is fine, and so is a piledrive's landing, which stops the ball, for
# PILEDRIVE_GRACE (user, 2026-12-31); at 15+ m/s with Grapple/Fireball or Fireball, and with Grapple/Fireball
# while the grapple is out too, so the ball can spin up to it on the ground outside the
# ring; and any of it while the ball is in a freewalk cloud (cpData[26] 3)
# The speeds and what else allows it are listed by freewalk: Off, Grapple/Fireball, On, and
# Fireball.
macro isGroundAllowed(player):
    (
        (
            HAS_FREEWALK
            and [freewalkOf(player.cpData[18])].any(
                lambda walk: player.getSpeed()
                >= [Math.INFINITY, 15, STILL_SPEED, 15][walk]
                or [
                    false,
                    player.isFiringSecondaryFire(),
                    # Its landing, whether Piledriving has seen it yet or not
                    player.getThrottle() != vect(0, 0, 0)
                    or player.cpData[15]
                    or getTotalTimeElapsed() < player.cpData[13]
                ][walk]
            )
        )
        or (HAS_OBJECTS and player.cpData[26] == 3)
    )


# Every goal orb and object, used or not, for the course maker while the wheel, Select, or Grab is
# up (editorPage != -1), as those can pick any of them: Select's pick sat on orbs grabbed on the
# run, hidden, so it looked off the ones shown (user's video, 2026-11-24)
macro editorSeesAll(player):
    (player == editorPlayer and editorPage != -1)


# A goal orb or object while it's there for the runner being viewed (the player, unless
# spectating): goal orbs and grapple orbs until used. Anti-orbs always: Touch Object never
# marks them used, so the same check keeps them. A disconnected spectator still has the
# runner they left for Reattach, but views another CP, so every one shows.
macro isViewingObject(player, objectIndex):
    (
        isViewingCpObjects(player)
        and player.viewCpData[5][objectIndex] != null
        and (
            (
                editorSeesAll(player)
                if isEditorOn
                else isSpectating(player) and isFreecamDisconnected(player)
            )
            or not floor(shownRunner(player).usedThings / 2**objectIndex) % 2
        )
    )


# isViewingObject for a freewalk cloud's cloud, at its SLOT if it's of KIND: always there, as
# touching it doesn't use it up (user, 2026-12-24)
macro isViewingKind(player, SLOT, KIND):
    (isViewingCpObjects(player) and player.viewCpData[5][SLOT][2] == KIND)


# The color (ringColors' index) a player sees for the CP they view: PART 0 its ring, 1 its
# end ring, 2 its end ring's light shaft. Worked out once, after their lobby
# picks (Resolve Colors), as working it out in every effect cost ~1,000 elements.
macro ringColorIndex(player, PART):
    player.ringColor[CP_SHOWN_AT + (PART)]


# Whenever the CP they view, their lobby picks, or the course's colors change (Load Data, Sync
# Viewed Checkpoint, Lobby: Select Input, the course maker's Colors pages). Each is their lobby
# pick, unless it's Course Default (RING_COURSE), which they start on: their pick wins over a
# CP's own color (user, 2026-11-23). Then the CP's own (CP_COLOR_SLOT, the course maker's CP Colors
# page), else the course's (cpDefaults, its Defaults: Colors page), the light shaft's too
# (user, 2026-11-30). The course maker has no lobby, so there it's the course's.
def resolveCpColors():
    @Name "Resolve Colors"

    eventPlayer.ringColor = eventPlayer.ringColor.slice(0, CP_SHOWN_AT).concat(
        [0, 1, 2].map(
            lambda part: (
                (
                    eventPlayer.viewCpData[CP_COLOR_SLOT + part] - 1
                    if eventPlayer.viewCpData[CP_COLOR_SLOT + part]
                    else cpDefaults[3 + part]
                )
                if isEditorOn or eventPlayer.ringColor[part] == RING_COURSE
                else eventPlayer.ringColor[part]
            )
        )
    )
    # In the course maker, gray where the ring Grab holds stood (Sync Grab HUD's editorHud[7]: 1
    # the CP's ring, 2 its end ring), so the held one stands apart from it (user,
    # 2026-11-22). Here, in the course maker's own colors, rather than in the rings' color:
    # reading editorPlayer there drew a phantom ring sliding to each new CP (user,
    # 2026-11-29). Then which ring it grayed, so Sync Grab HUD resolves again only when that
    # changes, and both colors as they were, for Grab's preview of the held ring (grabColor).
    if isEditorOn:
        eventPlayer.ringColor = (
            eventPlayer.ringColor.slice(0, CP_SHOWN_AT)
            .concat(
                [0, 1].map(
                    lambda part: (
                        RING_GRAY
                        if eventPlayer == editorPlayer
                        and eventPlayer.editorHud[7] == part + 1
                        else eventPlayer.ringColor[CP_SHOWN_AT + part]
                    )
                )
            )
            .concat(
                [
                    eventPlayer.ringColor[CP_SHOWN_AT + 2],
                    eventPlayer.editorHud[7],
                    eventPlayer.ringColor[CP_SHOWN_AT],
                    eventPlayer.ringColor[CP_SHOWN_AT + 1]
                ]
            )
        )


# Color Cycle: a bold color a second, around the color wheel (user, 2026-11-23). On purpose,
# as no effect's color reaches players more often than about once a second: a smooth cycle
# held, then jumped 25 to 60 degrees, whatever drove it (2026-11-23 labs: chased timers,
# Update Every Frame, steps, swapped or recreated rings). Timed by elapsedTime, a chased
# global (Start Elapsed Timer). Every Workshop color but white, gray, and black (user,
# 2026-11-23), red first: ringColors[0] has them hue by hue from yellow (1) to orange (12),
# so red (11) starts the lap.
macro CYCLE_COLORS = 12

# How often Flag Cycle blends the flag's color (10 a second looked as smooth as every tick)
macro FLAG_STEP = 0.1


macro ringCycleIndex():
    ((floor(elapsedTime) + 10) % CYCLE_COLORS + 1)


# Worked out in ringCycle as it changes, in the tick elapsedTime passes a second, rather
# than in every ring and the flag: a color reading the chased elapsedTime is worked out on
# every frame, which cost ~60 FPS in the rings and ~115 in the flag's smooth blend (2026-11-25
# FPS labs, Gibraltar 240 → 355), and each client's elapsedTime runs behind the server's, so
# the two drifted apart (user's video, 2026-11-25). The flag blends on the server instead
# (Flag Cycle). A loop timed to the next second, not a condition on
# elapsedTime: a rule condition can miss a chased variable's changes (OverPy
# w_ow2_rule_condition_chase).
rule "Ring Cycle":
    ringCycle = ringCycleIndex()
    wait(1 - elapsedTime % 1)
    loop()


# The end ring's flag blends from each Color Cycle color to the next, worked out on the server
# every FLAG_STEP: an icon shows each new color smoothly where effects step (2026-11-26 lab:
# smooth at 10 a second and every tick alike, no FPS cost either way, user). Half a second
# behind the rings, so each color peaks mid-way through its ring's second.
rule "Flag Cycle":
    @Condition isLobbyFinderOn == false
    flagColor = (
        [elapsedTime + 11.5]
        .map(
            lambda step: ringColors[4][floor(step) % CYCLE_COLORS] * (1 - step % 1)
            + ringColors[4][(floor(step) + 1) % CYCLE_COLORS] * (step % 1)
        )
        .map(lambda blend: rgb(blend.x, blend.y, blend.z))[0]
    )
    wait(FLAG_STEP)
    loop()


# The color a player sees for one of the CP's rings or its light shaft (PART as
# ringColorIndex): Color Cycle's, else the Workshop color at its index (Rainbow's red
# outer ring). One ringColors[0] read for both (2026-11-24 trim).
macro cpColorOf(player, PART):
    ringColors[0][
        # Read once, as a one-item map's element (the HUD page's trick, Lobby: Show HUD
        # Page), rather than for the test and again for the color (2026-11-26 trim)
        [ringColorIndex(player, PART)].map(
            lambda shown: ringCycle if shown == RING_CYCLE else shown
        )[0]
    ]


# A color's name (ringColors[1]) for index COLOR as PART shows it: the light shaft's (PART
# 2) Rainbow is None
macro colorNameIndex(COLOR, PART):
    (COLOR + (RING_NONE_NAME - RING_NONE) * ((PART) == 2 and COLOR == RING_NONE))


def addEffectSlots():
    @Name "Add Effect Slots"

    # A sphere for each goal orb and object, at 0.6 of its size, so it touches the ball (~0.7 m)
    # where Touch Object takes it, at 1.3 m for a size-1 orb: the Orb effect draws every size
    # the same. One effect per slot, as many as the checkpoint with the most things needs. Only
    # that many: each effect costs frames even while it shows nothing, and the course maker's 6
    # spare orbs and 8 spare objects took 360 FPS down to 120 (2026-11-19 lab), so the course maker
    # adds one when an edit needs it (Course Maker: Drop Grab, Undo, or Redo). Goal orbs orange,
    # anti-orbs red, anti-grapple orbs purple (user, 2026-11-25), grapple orbs sky blue
    # (2026-12-20). Freewalk clouds have a cloud instead (below).
    while effectSlots[0] < sorted(cps.map(lambda cp: len(cp[5]))).last():
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: isViewingObject(
                    localPlayer, evalOnce(effectSlots[0])
                )
                and (
                    not HAS_OBJECTS
                    or localPlayer.viewCpData[5][evalOnce(effectSlots[0])][2]
                    != OBJECT_FREEWALK_CLOUD
                )
            ),
            Effect.SPHERE,
            (
                # By kind (OBJECT_*): anti-orb, the gone kinds (refresh orbs, jump cloud,
                # bounce pad), grapple orb, anti-grapple orb, goal orb
                [
                    Color.RED,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    Color.SKY_BLUE,
                    Color.PURPLE,
                    Color.ORANGE
                ][localPlayer.viewCpData[5][evalOnce(effectSlots[0])][2]]
                if HAS_OBJECTS
                else Color.ORANGE
            ),
            localPlayer.viewCpData[5][evalOnce(effectSlots[0])][0],
            localPlayer.viewCpData[5][evalOnce(effectSlots[0])][1] * 0.6,
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        # A goal orb's orange arrow down, 0.8 m over its sphere, kept at the screen's edge while
        # it's off screen, so a long CP's orbs are found, until the runner grabs it (user,
        # 2026-11-26), and a grapple orb's sky blue one until it's grappled (user,
        # 2026-12-20). Not isViewingObject, whose spectator and course maker cases only matter for
        # spheres.
        createIcon(
            getAllPlayers().filter(
                lambda localPlayer: isViewingCpObjects(localPlayer)
                and (
                    # Kinds 10 and 12, either side of the anti-grapple orb's 11
                    abs(localPlayer.viewCpData[5][evalOnce(effectSlots[0])][2] - 11)
                    == 1
                    if HAS_OBJECTS
                    else localPlayer.viewCpData[5][evalOnce(effectSlots[0])][2]
                    == OBJECT_ORB
                )
                and not floor(
                    shownRunner(localPlayer).usedThings / 2 ** evalOnce(effectSlots[0])
                )
                % 2
            ),
            # The slot's thing read once
            [localPlayer.viewCpData[5][evalOnce(effectSlots[0])]].map(
                lambda thing: thing[0] + vect(0, thing[1] * 0.6 + 0.8, 0)
            )[0],
            Icon.ARROW_DOWN,
            IconReeval.VISIBILITY_POSITION_AND_COLOR,
            (
                (
                    Color.SKY_BLUE
                    if localPlayer.viewCpData[5][evalOnce(effectSlots[0])][2]
                    == OBJECT_GRAPPLE_ORB
                    else Color.ORANGE
                )
                if HAS_OBJECTS
                else Color.ORANGE
            )
        )
        effectSlots[0] += 1
    # A freewalk cloud's white cloud (user, 2026-11-26), at its sphere's size, in every slot
    # once a CP has one (effectSlots[2]), and not before, as effects that show nothing cost
    # frames. Every slot rather than only those with one, as working that out cost ~40
    # elements.
    if HAS_OBJECTS and effectSlots[2]:
        while effectSlots[1] < effectSlots[0]:
            createEffect(
                getAllPlayers().filter(
                    lambda localPlayer: isViewingKind(
                        localPlayer, evalOnce(effectSlots[1]), OBJECT_FREEWALK_CLOUD
                    )
                ),
                Effect.CLOUD,
                Color.WHITE,
                localPlayer.viewCpData[5][evalOnce(effectSlots[1])][0],
                localPlayer.viewCpData[5][evalOnce(effectSlots[1])][1] * 0.6,
                EffectReeval.VISIBILITY_POSITION_AND_RADIUS
            )
            effectSlots[1] += 1


# Every effect here reads the viewed CP from viewCpData, the player's own copy of it, rather
# than from cps: a write to cps made all of them update for everyone, and the course maker's edits
# held the server load at 255% (2026-11-19 labs: Move CP ~170% before, ~30% after).
# Not in the lobby finder, which never shows a course's rings (in the lobby, inLobby), nor
# Freewalk Effects, Rainbow Rings, and Flag Cycle
rule "Load Objects":
    @Condition isLobbyFinderOn == false
    # Around the color wheel, then gray and black. A course's are cpDefaults[3] to [5]: a
    # white (0) ring and a Color Cycle (16) end ring (user, 2026-11-23) with a gray (13)
    # light shaft, unless it changes them.
    ringColors = [
        [
            Color.WHITE,
            Color.YELLOW,
            Color.LIME_GREEN,
            Color.GREEN,
            Color.TURQUOISE,
            Color.AQUA,
            Color.SKY_BLUE,
            Color.BLUE,
            Color.VIOLET,
            Color.PURPLE,
            Color.ROSE,
            Color.RED,
            Color.ORANGE,
            Color.GRAY,
            Color.BLACK,
            # Rainbow's outer ring, and Color Cycle's stand-in where one color must do: the
            # course maker's Grab preview of a Color Cycle ring (grabColor) shows red, not white
            # (user, 2026-11-23); the rings themselves step (ringCycleIndex)
            Color.RED,
            Color.RED
        ],
        [
            _("White"),
            _("Yellow"),
            _("Lime Green"),
            _("Green"),
            _("Turquoise"),
            _("Aqua"),
            _("Sky Blue"),
            _("Blue"),
            _("Violet"),
            _("Purple"),
            _("Rose"),
            _("Red"),
            _("Orange"),
            _("Gray"),
            _("Black"),
            _("Rainbow"),
            _("Color Cycle"),
            # The lobby's (RING_COURSE), and the light shaft's RING_NONE (colorNameIndex)
            _("Course Default"),
            _("None")
        ],
        "<fgFFFFFFFF>`<fgFFFF00FF>`<fgA0E81BFF>`<fg45FF57FF>`<fg00E697FF>`<fg00EAEAFF>`<fg6CBEF4FF>`<fg27AAFFFF>`<fg6432FFFF>`<fgA149C5FF>`<fgFF3291FF>`<fgC80013FF>`<fgEC9900FF>`<fg7F7F7FFF>`<fg000000FF>`<fgFFFFFFFF>`<fgFFFFFFFF>`<fgFFFFFFFF>`<fgFFFFFFFF>".split(
            "`"
        ),
        # [3] Rainbow Rings' effects, made when they're needed
        [],
        # [4] The flag's Color Cycle (Flag Cycle): ringCycleIndex's colors as RGB, in its
        # order, their <fg> tags' (red, orange, yellow, lime green, green, turquoise, aqua,
        # sky blue, blue, violet, purple, rose). Not each as one number: Overwatch caps a
        # number at 10,000,000, which turned every color with much red gray (2026-12-28)
        [
            vect(200, 0, 19),
            vect(236, 153, 0),
            vect(255, 255, 0),
            vect(160, 232, 27),
            vect(69, 255, 87),
            vect(0, 230, 151),
            vect(0, 234, 234),
            vect(108, 190, 244),
            vect(39, 170, 255),
            vect(100, 50, 255),
            vect(161, 73, 197),
            vect(255, 50, 145)
        ]
    ]
    # Two start rings and two end rings that follow the checkpoint, shown in turn so neither
    # moves while shown (Show CP Rings), each end ring with its light shaft. Per-size rings
    # closed Rialto's normal builds (36 sizes): 72 made at the hero pick and re-sent at each
    # Ring Cycle step, and made on demand they cost a 255% load block each while scrolling
    # CPs (labs J-P). Created at match start, as they need no CP data: the course maker has no
    # lobby, so the host spawns onto the course, and created with the rest below, they showed a
    # second late (user, 2026-11-21). Tick 0 isn't the few ticks in that lost them (ring labs).
    # The course maker shows the last CP's too, which a run never lands on but the course maker
    # moves and resizes (user, 2026-11-19: it disappeared there)
    for index in range(2):
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: isViewingStart(localPlayer)
                and localPlayer.cpRings[2] == evalOnce(index)
            ),
            Effect.RING,
            cpColorOf(localPlayer, 0),
            localPlayer.cpRings[evalOnce(index)][0],
            localPlayer.cpRings[evalOnce(index)][1],
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: isViewingCp(localPlayer)
                and localPlayer.cpRings[2] == evalOnce(index)
            ),
            Effect.RING,
            cpColorOf(localPlayer, 1),
            localPlayer.cpRings[evalOnce(index)][2],
            localPlayer.cpRings[evalOnce(index)][3],
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        # The end ring's light shaft, on every end ring (user, 2026-11-30: fly-through CPs,
        # which had the only ones, are gone), unless its color is None
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: isViewingCp(localPlayer)
                and localPlayer.cpRings[2] == evalOnce(index)
                and ringColorIndex(localPlayer, 2) != RING_NONE
            ),
            Effect.LIGHT_SHAFT,
            cpColorOf(localPlayer, 2),
            localPlayer.cpRings[evalOnce(index)][2],
            localPlayer.cpRings[evalOnce(index)][3],
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
    # The flag too, which reads no CP data either
    createIcon(
        getAllPlayers().filter(lambda localPlayer: isViewingCp(localPlayer)),
        localPlayer.viewCpData[7] - vect(0, 0.5, 0),
        Icon.FLAG,
        IconReeval.VISIBILITY_POSITION_AND_COLOR,
        # The end ring's color, but Color Cycle's blended on the server (Flag Cycle)
        (
            flagColor
            if ringColorIndex(localPlayer, 1) == RING_CYCLE
            else cpColorOf(localPlayer, 1)
        )
    )
    # Once Expand Data has built every CP
    waitUntil(lastCp >= 0, 5)
    # The rest only once the host is in: created the few ticks in that Expand Data took,
    # the rings and orbs never showed in normal builds (one created at match start did), and a
    # fixed second later worked once but not on the next build. Likely effects created while
    # the host's client is still loading get lost. 2026-11-21 ring labs. A tick after the
    # spawn is enough (orb lab A, 2026-11-21: the orbs showed as the host appeared, where a
    # second's wait left them out that long).
    waitUntil(hostPlayer.hasSpawned(), Math.INFINITY)
    wait()
    addEffectSlots()
    if HAS_FREEWALK and not isEditorOn:
        # Each start ring size, for the freewalk effects
        cpRingSizes = []
        for index in range(lastCp):
            if cps[index][1] not in cpRingSizes:
                cpRingSizes.append(cps[index][1])


# Whether a player views a CP with freewalk (freewalkOf), whose start ring then has its
# effect, or a CP whose freewalk passes FX_CHECK, given its freewalk
macro isViewingFreewalk(player):
    (isViewingStart(player) and player.viewCpData[18] % CP_BHOPS >= CP_FREEWALK)


# Whether rules have one freewalk (freewalkOf), each with its own effect
macro isWalkOf(RULES, WALK):
    (freewalkOf(RULES) == WALK)


macro isViewingRule(player, WALK):
    (isViewingStart(player) and isWalkOf(player.viewCpData[18], WALK))


# The effect in the start rings of CPs with freewalk WALK, RADIUS wide: that size's rings
# only, unless in the course maker, where one effect fits every size
macro freewalkEffect(WALK, RADIUS):
    if WALK == FREEWALK_ON:
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: (isEditorOn or localPlayer.viewCpData[1] == RADIUS)
                and isViewingRule(localPlayer, evalOnce(WALK))
            ),
            Effect.CLOUD,
            Color.WHITE,
            localPlayer.viewCpData[0],
            RADIUS,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
    else:
        createEffect(
            getAllPlayers().filter(
                lambda localPlayer: (isEditorOn or localPlayer.viewCpData[1] == RADIUS)
                and isViewingRule(localPlayer, evalOnce(WALK))
            ),
            Effect.SPARKLES,
            Color.AQUA if WALK == FREEWALK_GRAPPLE else Color.ORANGE,
            localPlayer.viewCpData[0],
            RADIUS,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
    onDemandFx[5].append(getLastCreatedEntity())


# Which start ring size (cpRingSizes) and freewalk Freewalk Effects is making effects for.
# Their own counters, as global rules that loop with index ran during the waits: reaching the
# CP refreshes the scorecard (Update Scorecard), which left index at the player count, so the
# effect was made for another ring size and showed on no freewalk CP. Every global is taken,
# so they're ones builds without the course maker never use.
macro fxSize = grabCycle
macro fxWalk = grabCycleStep


# Sparkles filling a freewalk CP's start ring, orange for Fireball and aqua for
# Grapple/Fireball (orange and blue tell apart with colour blindness), and a white cloud for
# On (user, 2026-11-26), so they show on the course (the fire effects need a visible hero to
# show on, fire lab 2). Only while someone views one (onDemandFx): one per start ring size a
# CP with the freewalk has, as a changing radius animates; the course maker builds' one follows the
# ring's size.
rule "Freewalk Effects":
    @Condition HAS_FREEWALK and not isLobbyFinderOn
    @Condition getAllPlayers().any(lambda p: isViewingFreewalk(p))

    if not onDemandFx[5]:
        if isEditorOn:
            for index in range(FREEWALK_GRAPPLE, FREEWALK_FIREBALL + 1):
                freewalkEffect(index, localPlayer.viewCpData[1])
        else:
            waitUntil(len(cpRingSizes) > 0, Math.INFINITY)
            for fxSize in range(len(cpRingSizes)):
                for fxWalk in range(FREEWALK_GRAPPLE, FREEWALK_FIREBALL + 1):
                    # If a CP of that size has it
                    if cps.any(
                        lambda cp: cp[1] == cpRingSizes[fxSize]
                        and isWalkOf(cp[18], fxWalk)
                    ):
                        # One per tick, like Load Objects' rings
                        wait()
                        freewalkEffect(fxWalk, evalOnce(cpRingSizes[fxSize]))
    # Kept while the rule's condition holds, checked every FX_KEEP s (its condition once,
    # not again in a Wait Until)
    wait(FX_KEEP)
    if RULE_CONDITION:
        loop()
    for index in range(len(onDemandFx[5])):
        destroyEffect(onDemandFx[5][index])
    onDemandFx[5] = []
    wait()
    if RULE_CONDITION:
        loop()


# Whether anyone sees a Rainbow ring (Rainbow Rings): their lobby pick, or the course's for
# the CP they view (ringColorIndex)
macro isRainbowInUse():
    getAllPlayers().any(
        lambda p: ringColorIndex(p, 0) == RING_RAINBOW
        or ringColorIndex(p, 1) == RING_RAINBOW
    )


# Rainbow's bands: RAINBOW_BANDS rings inside each red ring, orange to purple, each 3% of
# its size smaller, for a CP's ring then its end ring. Created only while someone sees one
# (effects that show nothing still cost frames), once the host is in, as effects created
# while they load never show (2026-11-21 ring labs). Their radius follows the CP's, so they
# grow or shrink into place where the ring's own swap at once. Kept RAINBOW_KEEP seconds
# after nobody sees one.
macro RAINBOW_KEEP = 5


rule "Rainbow Rings":
    @Condition isLobbyFinderOn == false
    @Condition isRainbowInUse()

    waitUntil(hostPlayer.hasSpawned(), Math.INFINITY)
    wait()
    # Not again when kept (below)
    if not rainbowRings:
        rainbowRings = []
        for index in range(2 * RAINBOW_BANDS):
            createEffect(
                getAllPlayers().filter(
                    lambda localPlayer: ringColorIndex(
                        localPlayer, evalOnce(floor(index / RAINBOW_BANDS))
                    )
                    == RING_RAINBOW
                    # As the end ring, which is simpler than the course maker's own checks for the
                    # CP's ring (and stays up while Grab holds one)
                    and isViewingCp(localPlayer)
                ),
                Effect.RING,
                evalOnce(
                    [
                        Color.ORANGE,
                        Color.YELLOW,
                        Color.GREEN,
                        Color.BLUE,
                        Color.VIOLET,
                        Color.PURPLE
                    ][index % RAINBOW_BANDS]
                ),
                localPlayer.viewCpData[evalOnce(7 * floor(index / RAINBOW_BANDS))],
                localPlayer.viewCpData[evalOnce(1 + 7 * floor(index / RAINBOW_BANDS))]
                * evalOnce(1 - 0.03 * (index % RAINBOW_BANDS + 1)),
                EffectReeval.VISIBILITY_POSITION_AND_RADIUS
            )
            rainbowRings.append(getLastCreatedEntity())
    # Kept a while after nobody sees one, as a CP of its own Rainbow between others would
    # make and destroy them at every CP: seen again by then, the rule starts over and keeps
    # them
    # Kept while the rule's condition holds, checked every RAINBOW_KEEP s (its condition once,
    # not again in a Wait Until)
    wait(RAINBOW_KEEP)
    if RULE_CONDITION:
        loop()
    for index in range(len(rainbowRings)):
        destroyEffect(rainbowRings[index])
    rainbowRings = []
    # Picked again in the same tick
    wait()
    if RULE_CONDITION:
        loop()


def faceNextCp():
    @Name "Face Next Checkpoint"

    # A blank course's start and finish sit where the host spawned (Course Maker: Blank Course),
    # so facing the finish looked straight down (user, 2026-11-21)
    if isEditorOn:
        if blankCps:
            return
    eventPlayer.setFacing(
        directionTowards(
            eventPlayer.getEyePosition(),
            (
                cps[eventPlayer.spectating[4]][7]
                if isSpectating(eventPlayer)
                else eventPlayer.cpData[7]
            )
        ),
        Relativity.TO_WORLD
    )


# Takes the ball's speed away
def stopBall():
    @Name "Stop Ball"

    eventPlayer.applyImpulse(
        eventPlayer.getVelocity() * -0.001,
        0.001,
        Relativity.TO_WORLD,
        Impulse.CANCEL_CONTRARY_MOTION_XYZ
    )


def cpResetPlayer():
    @Name "Reset Player"

    resetCpTimer()
    if not isSpectating(eventPlayer):
        eventPlayer.teleport(eventPlayer.cpData[0])
    else:
        eventPlayer.teleport(cps[eventPlayer.spectating[4]][0])
    stopBall()
    eventPlayer.setStatusEffect(null, Status.ROOTED, 0.3)
    # The course maker's finish too, as its abilities count per attempt (Load Data)
    if isEditorOn or eventPlayer.runCurrentCp < lastCp:
        # A new attempt gets its grapples back, off cooldown: on Senimar's courses too
        # (GRAPPLE_COOLDOWN), unlike his original (the user's pick, 2026-11-17)
        eventPlayer.cpData[19] = 0
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
        eventPlayer.usedThings = false
        eventPlayer.cpData[10] = false
        eventPlayer.cpData[11] = false
        eventPlayer.cpData[12] = false
        # And an anti-orb's or a slow freewalk exit's mistake mark (Timer: Start Checkpoint
        # Timer), or a freewalk cloud's safe ground
        if HAS_OBJECTS or HAS_FREEWALK:
            eventPlayer.cpData[26] = 0
        # And the bhop grace of the landing the reset cut short (Mistake: Missed Checkpoint)
        if HAS_FREEWALK:
            eventPlayer.cpData[17] = false
        setCpAbilities()
