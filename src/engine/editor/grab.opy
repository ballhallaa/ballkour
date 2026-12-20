#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# Select (Grab): what it would take (Find Grab), holding it (Grab Mode) and dropping it
# (Drop Grab), and the HUD's keys for it (Sync Grab HUD)


# Select holding a CP's ring on the previous CP's end ring, or an end ring on the next
# CP's start, as they were picked up: Melee + Interact picks whether the other goes with it
# (editorGrab[25], both as it starts; user, 2026-11-23)
macro grabShared():
    (
        not isAiming
        and (
            (
                editorGrab[0] == GRAB_CP
                and editorCp > 0
                and distance(cps[editorCp - 1][7], cps[editorCp][0]) <= ROUTE_SAME_SPOT
            )
            or (
                editorGrab[0] == GRAB_END
                and distance(cps[editorCp][7], cps[editorCp + 1][0]) <= ROUTE_SAME_SPOT
            )
        )
    )


def syncGrabHud():
    @Name "Sync Grab HUD"

    # What Grab's HUD lines show (editorHud), set where it changes: the same values again,
    # as when it's held still, don't count as a change. Size and strength go in their own
    # globals (grabSizeShown), so a resize doesn't rewrite editorHud. The size always has
    # two decimals, so its width holds still while resizing (user, 2026-12-17: x.95, x,
    # x.05 flickered). In steps of 1 / GRAB_ROUND, where Drop Grab puts it (a raw 2.47 was
    # shown, 2026-12-17), counted as whole steps, which split exactly into digits. One
    # write, so the HUD never reads a half-made value (the number blinked out with a step
    # count written first and the text after, the same tick).
    if isEditorOn:
        grabSizeShown = "{}.{}{}".format(
            floor(round(editorGrab[3] * GRAB_ROUND) / GRAB_ROUND),
            floor(round(editorGrab[3] * GRAB_ROUND) / (GRAB_ROUND / 10)) % 10,
            round(editorGrab[3] * GRAB_ROUND) * (100 / GRAB_ROUND) % 10
        )
        grabStrengthShown = round(editorGrab[8] * GRAB_ROUND) / GRAB_ROUND
        eventPlayer.editorHud = [
            null,
            null,
            editorGrab[10],
            editorGrab[6],
            grabNeedsReset(),
            editorGrab[0] == GRAB_OBJECT and editorGrab[5] == OBJECT_BOUNCE_PAD,
            # Select holding a CP's ring (1), for Delete CP, or an end ring placed apart
            # (2), for Delete Endpoint, or a goal orb or object (3), for Remove Object
            # (Wheel). An end ring on the next CP's start is Delete CP for that CP with
            # Both Rings, and in Select mode, which holds nothing (user, 2026-11-26), but
            # has no Delete with This Ring Only (user, 2026-11-25: Delete Endpoint
            # deleted that CP; 2026-11-22: a Delete that only refused let go of the ring
            # like Discard). Select mode's pick too (Repeat Mode), whose Melee + Ability 2
            # deletes it unselected (user, 2026-11-25), not a blank course's hidden ring.
            (
                editorGrab[0] <= GRAB_END
                and not isAiming
                and not isGrabHidden
                and (
                    editorGrab[0] == GRAB_CP
                    or editorPage == EDITOR_REPEAT
                    or editorGrab[25]
                    or distance(cps[editorCp][7], cps[editorCp + 1][0])
                    > ROUTE_SAME_SPOT
                )
            )
            * (
                1
                + (
                    editorGrab[0] == GRAB_END
                    and distance(cps[editorCp][7], cps[editorCp + 1][0])
                    > ROUTE_SAME_SPOT
                )
            )
            + 3 * (grabFloats() and not editorGrab[6])
            # The CP's bot spot (4), for Remove Bot
            + 4 * (editorGrab[0] == GRAB_BOT and not editorGrab[6]),
            # Which of the CP's own rings goes gray where it stood (Resolve Colors), so the
            # held one stands apart from it (user, 2026-11-22): its ring (1) or end ring
            # (2) as Select holds it, and the end ring while placing, as Place End moves
            # it and Place Start's new CP takes its spot. 0 once Grab ends (Grab Mode),
            # and in Select mode, which only marks it.
            (2 if isAiming else editorGrab[0] + 1)
            * (editorGrab[0] <= GRAB_END and editorPage == EDITOR_GRABBING),
            # Moved since Select took it, for Reset (Melee + Primary Fire): not a new
            # one being added or placed, which has nowhere to go back to
            grabMoved and not editorGrab[6] and not isAiming,
            # Holding a ring that shares its spot (grabShared): both rings (1) or this one
            # only (2), for Melee + Interact's line
            (1 + (not editorGrab[25])) * editorGrab[26]
        ]
        # That ring gray, or back in its color (Resolve Colors)
        if eventPlayer.ringColor[CP_SHOWN_AT + 3] != eventPlayer.editorHud[7]:
            resolveCpColors()


# Where Find Grab's list has Show Nearby CPs' rings, after everything on the CP
macro nearbyStart():
    (len(editorScratch) - len(editorNearIdx))


def findGrab():
    @Name "Find Grab"

    # What Grab would take: of the CP's ring, its end ring (the last CP has none), its bot
    # spot, its goal orbs and objects (one list, cps[i][5]) and the rings Show Nearby CPs draws
    # (GRAB_NEARBY_CP), the one the least
    # off the view. One on the same spot as another (an end ring on the next CP) loses to
    # the one before it.
    # editorGrab: [0]kind (GRAB_*) [1]index [2]distance from the eye [3]size [4]location
    # [5]an object's kind, -1 for the rest [8]a bounce pad's strength
    # Worked out in its own variables (pickCp, pickResult, pickOrder), and into editorGrab
    # and editorPick only when it changed in Select, which looks again as the view moves
    # (Repeat Mode): reading cps ~15 times a search and rewriting editorGrab, which the
    # previews read, held Select over 100% load where idle was under 50 (selectlab S1-S4,
    # 2026-11-25)
    if isEditorOn:
        # The CP's data read once, and where the crosshair hits (pickResult until the pick
        # goes in it below)
        eventPlayer.pickCp = cps[editorCp]
        pickResult = aimHit()
        editorScratch = (
            [eventPlayer.pickCp[0]]
            # Its end ring, but the last CP's slot 7 is 0 once its later slots are set (its
            # colors, its bot), which took the place of what came after (user, 2026-11-23:
            # Select took the bot as an anti-orb)
            .concat(eventPlayer.pickCp.slice(7, editorCp < lastCp))
            # The CP's bot spot, if it has one
            .concat(
                [eventPlayer.pickCp[BOT_SPOT]] if eventPlayer.pickCp[BOT_SPOT] else []
            )
            .concat(
                eventPlayer.pickCp[5].map(lambda thing: thing[0])
                if eventPlayer.pickCp[5]
                else []
            )
            .concat(editorNearCps.map(lambda drawn: drawn[0]))
        )
        # Each ring's size by editorScratch's order (the CP's, its end ring's, then the
        # nearby CPs' as drawn), in pickOrder until the order replaces it below: reading cps
        # for each nearby ring in the sort closed the server looking around in Select on 250
        # CPs (user, 2026-11-22)
        pickOrder = [eventPlayer.pickCp[1], eventPlayer.pickCp[8]].concat(
            editorNearCps.map(lambda drawn: drawn[1])
        )
        # By index, as two can be on the same spot. A CP's or end ring (the first
        # 1 or 2, and the nearby CPs' at the end) aimed inside, away from its middle, counts as
        # RING_BAND_ANGLE off the view, and elsewhere a little more off than it is, so what's on
        # its middle wins.
        pickOrder = sorted(
            editorScratch.map(lambda spot, i: i),
            lambda i: (
                (
                    RING_BAND_ANGLE
                    if distance(pickResult, editorScratch[i]) > RING_INNER
                    and distance(pickResult, editorScratch[i])
                    <= pickOrder[i - nearbyStart() + 2 if i >= nearbyStart() else i]
                    else angleBetweenVectors(
                        eventPlayer.getFacingDirection(),
                        editorScratch[i] - eventPlayer.getEyePosition()
                    )
                    + 0.5
                )
                # A blank course's hidden rings last (isGrabHidden)
                + 1000 * (i < 2 and blankCps > 1 - i)
                if i < 1 + (editorCp < lastCp) or i >= nearbyStart()
                else angleBetweenVectors(
                    eventPlayer.getFacingDirection(),
                    editorScratch[i] - eventPlayer.getEyePosition()
                )
            )
        )
        # A cycle press steps from the pick (or the crosshair's, before the first) along the
        # crosshair's order, and the pick stays on that spot
        if grabCycleStep:
            grabCycle = pickOrder[
                (
                    pickOrder.index(pickOrder[0] if grabCycle < 0 else grabCycle)
                    + grabCycleStep
                    + len(pickOrder)
                )
                % len(pickOrder)
            ]
            grabCycleStep = 0
        # The pick's index in editorScratch, from here on
        pickOrder = (
            pickOrder[0]
            if grabCycle < 0 or grabCycle >= len(editorScratch)
            else grabCycle
        )
        # Its kind from where it is in the list: where each kind starts (CP, end ring, bot
        # spot, goal orbs and objects, nearby CPs), the last at or before it. An empty kind
        # starts where the next does.
        pickResult = [
            0,
            [
                0,
                1,
                1 + (editorCp < lastCp),
                1 + (editorCp < lastCp) + (eventPlayer.pickCp[BOT_SPOT] != null),
                nearbyStart()
            ]
        ]
        pickResult[0] = len(pickResult[1].filter(lambda start: start <= pickOrder)) - 1
        pickResult[1] = pickOrder - pickResult[1][pickResult[0]]
        pickResult[2] = distance(eventPlayer.getEyePosition(), editorScratch[pickOrder])
        pickResult[3] = [
            eventPlayer.pickCp[1],
            eventPlayer.pickCp[8],
            BOT_RING,
            eventPlayer.pickCp[5][pickResult[1]][1],
            editorNearCps[pickResult[1]][1]
        ][pickResult[0]]
        pickResult[4] = editorScratch[pickOrder]
        pickResult[5] = (
            eventPlayer.pickCp[5][pickResult[1]][2]
            if pickResult[0] == GRAB_OBJECT
            else -1
        )
        pickResult[8] = eventPlayer.pickCp[5][pickResult[1]][3]
        # Always as the wheel opens, and as Select starts or after its Delete (pickShown 0),
        # each a clean editorGrab, whose later slots Grab used (Delete Checkpoint reads [25]
        # and [26])
        if (
            editorPage != EDITOR_REPEAT
            or pickShown == 0
            or pickResult[0] != editorGrab[0]
            or pickResult[1] != editorGrab[1]
            or pickResult[3] != editorGrab[3]
            or pickResult[4] != editorGrab[4]
            or pickOrder != editorPick
        ):
            editorPick = pickOrder
            editorGrab = pickResult


def dropGrab():
    @Name "Drop Grab"

    # What Grab held goes where it is now. After an add (startAddGrab), it's added there now:
    # a goal orb past the CP's last orb, as orbs come first (cps[i][5]), anything else past its
    # last, as many as there are now: adding in a row, the last place or a remove (Wheel)
    # changed that.
    if isEditorOn:
        # CP Start's Place or Move or CP End's Move (Checkpoint Option): the option, as if
        # picked on its page, where the ring is and at its size, so Undo and its message
        # are the option's
        if isAiming:
            editorGrab[3] = round(editorGrab[3] * GRAB_ROUND) / GRAB_ROUND
            editorAim = editorGrab[4]
            editorPick = editorGrab[1]
            editorPage = repeatPage
            cpOption()
            return
        # Picked up and put back as it was: nothing to undo (user, 2026-11-21: no "Placed")
        if not editorGrab[6] and not (grabMoved or grabResized or grabRestrengthened):
            doneSound()
            return
        saveUndo()
        editorGrab[3] = round(editorGrab[3] * GRAB_ROUND) / GRAB_ROUND
        if editorGrab[0] == GRAB_OBJECT:
            # A CP without any has null for them
            editorScratch = cps[editorCp][5] if cps[editorCp][5] else []
            if editorGrab[6]:
                editorGrab[1] = (
                    len(editorScratch.filter(lambda thing: thing[2] == OBJECT_ORB))
                    if editorGrab[5] == OBJECT_ORB
                    else len(editorScratch)
                )
            editorGrab[8] = round(editorGrab[8] * GRAB_ROUND) / GRAB_ROUND
            # In its place, or an add put in before what follows it
            setCpSlot(
                5,
                editorScratch.slice(0, editorGrab[1])
                .concat([[editorGrab[4], editorGrab[3], editorGrab[5], editorGrab[8]]])
                .concat(
                    editorScratch.slice(
                        editorGrab[1] + (not editorGrab[6]), Math.INFINITY
                    )
                )
            )
        elif editorGrab[0] == GRAB_BOT:
            # The CP's bot spot (one a CP, so Spawn Bot moves it), which each player's bot
            # goes to (Bot: Sync)
            readCpRow()
            cpOrbScratch[BOT_SPOT] = editorGrab[4]
            writeCpRow()
        else:
            if editorGrab[0] == GRAB_END:
                # Picked up on the next CP's start, that ring goes with it unless Melee
                # + Interact chose this one only (grabShared). Dropped on that start from
                # elsewhere, it's that ring too: its size goes to both (user, 2026-11-22:
                # resizing one left the other as it was).
                if editorGrab[26]:
                    if editorGrab[25]:
                        cpOrbScratch = cps[editorCp + 1]
                        cpOrbScratch[0] = editorGrab[4]
                        cpOrbScratch[1] = editorGrab[3]
                        cps[editorCp + 1] = cpOrbScratch
                elif distance(editorGrab[4], cps[editorCp + 1][0]) <= ROUTE_SAME_SPOT:
                    setCpSlotAt(editorCp + 1, 1, editorGrab[3])
                readCpRow()
                cpOrbScratch[7] = editorGrab[4]
                cpOrbScratch[8] = editorGrab[3]
                writeCpRow()
            else:
                # As Move Starting Point: the jump to it follows it unless it lands
                # elsewhere, at its size too, in one write, or Melee + Interact chose this
                # one only (grabShared)
                if editorGrab[25] and editorGrab[26]:
                    cpOrbScratch = cps[editorCp - 1]
                    cpOrbScratch[7] = editorGrab[4]
                    cpOrbScratch[8] = editorGrab[3]
                    cps[editorCp - 1] = cpOrbScratch
                readCpRow()
                cpOrbScratch[0] = editorGrab[4]
                cpOrbScratch[1] = editorGrab[3]
                writeCpRow()
        # The host plays the CP as it is now
        loadCpData()
        # An orb or object more than any CP had needs its effect (Checkpoint: Add Effect
        # Slots)
        addEffectSlots()


def deletePick():
    @Name "Delete Pick"

    # What Select holds, or Select mode marks (Repeat Mode), deleted by its kind
    # (editorHud[6], Sync Grab HUD), each as if picked on its page for Undo's label, then
    # back to Select mode: Melee + Ability 2 (user, 2026-11-25; Melee + Secondary Fire
    # until then, now Grab's Lock)
    if isEditorOn:
        if editorPlayer.editorHud[6] == 3:
            # A goal orb or object: Remove Object, that one (user, 2026-11-21: no way to
            # delete what was selected), as if picked on the Objects page
            editorGrab[11] = editorGrab[1]
            editorPage = EDITOR_OBJECTS
            editorItems = [L_OBJECT_REMOVE]
            editorPick = 0
            objectOption()
        elif editorPlayer.editorHud[6] == 4:
            # The CP's bot spot: Remove Bot, as if picked on the first page, with Spawn Bot
            editorPage = EDITOR_ROOT
            editorItems = [L_BOT_REMOVE]
            editorPick = 0
            saveUndo()
            setCpSlot(BOT_SPOT, 0)
        else:
            # A CP's ring: Delete CP, or its end ring's Delete Endpoint, as the CP Start
            # and CP End pages had (user, 2026-11-21). An end ring placed apart goes back
            # onto the next CP's start (2); one already there, with Both Rings or in
            # Select mode (1, Sync Grab HUD), deletes that next CP (user, 2026-11-26), and
            # the end ring moves on to the start after it (Delete Checkpoint).
            editorCp += editorGrab[0] == GRAB_END and editorPlayer.editorHud[6] == 1
            editorPage = EDITOR_END if editorPlayer.editorHud[6] == 2 else EDITOR_START
            editorItems = [
                L_END_DELETE if editorPlayer.editorHud[6] == 2 else L_CP_DELETE
            ]
            editorPick = 0
            cpOption()
        editorPage = EDITOR_REPEAT


# Adding, whether the CP has as many goal orbs and objects, together, as the editor shows
macro isAddFull():
    (editorGrab[0] != GRAB_BOT and len(cps[editorCp][5]) >= EDITOR_OBJECT_SLOTS)


# Whether Grab holds a goal orb or object (grabFloats), set as Grab Mode starts, as it reads
# it 9 times and what it holds doesn't change until it ends (~-35 elements, 2026-11-26). A
# lobby variable editor builds never use.
#!define grabHoldsObject eventPlayer.lbBoard


# Grab: what it took follows the crosshair, an orb at its distance from the eye and the
# rest on the surface aimed at (or under it), until Melee drops it or Melee + Reload puts
# it back. Interact held edits it (isEditing), so Reload held alone resets the CP
# meanwhile (Controls: Reset Checkpoint Input; user, 2026-11-23).
# Each tick until it's dropped or put back, from the Wheel rule once the wheel closes
def grabMode():
    @Name "Grab Mode"

    if isEditorOn:
        editorPick = -1
        # Keys already down as it starts (the wheel's click, Select's) count once pressed
        # again
        setModeKeys()
        # -1 while a fire held as it starts (Interact + Primary Fire, Select's) is still down,
        # which isn't an edit: Select nudged what it took a tap closer (user, 2026-11-22:
        # Reset showed before anything moved)
        editorGrab[7] = -1
        editorGrab[9] = false
        # Something already there starts locked, keeping its exact spot until it's
        # moved (user, 2026-11-19: Select, not Grab); something just added follows the
        # aim, as there's no spot to keep yet, and so does a CP ring being placed
        editorGrab[10] = not editorGrab[6] and not isAiming
        # What it holds doesn't change until it ends (grabHoldsObject)
        grabHoldsObject = editorGrab[0] == GRAB_OBJECT
        # What Reset puts back (grabNeedsReset): strength only a bounce pad's, the rest
        # keeping theirs
        editorGrab[18] = grabDefaultSize()
        # Something just added starts at it too, as Object Option leaves its size to this
        # (each orb its kind's, Defaults: Objects)
        if editorGrab[6]:
            editorGrab[3] = editorGrab[18]
        editorGrab[19] = (
            grabDefaultStrength()
            if grabHoldsObject and editorGrab[5] == OBJECT_BOUNCE_PAD
            else editorGrab[8]
        )
        # Where it was, its size and strength, so the drop says what changed (editLabel)
        editorGrab[22] = editorGrab[4]
        editorGrab[23] = editorGrab[3]
        editorGrab[24] = editorGrab[8]
        # A shared spot's rings go together until Melee + Interact (grabShared), worked
        # out once here as each copy of it cost ~100 elements
        editorGrab[25] = true
        editorGrab[26] = grabShared()
        syncGrabHud()
        forgetGrabButtons()
        while editorPage == EDITOR_GRABBING:
            # Ultimate's Controls list takes the keys away itself (Controls: HUD Input)
            if eventPlayer.isHoldingButton(Button.ULTIMATE):
                forgetGrabButtons()
            holdModeKeys()
            # Adding, the next one goes on the CP you're on, as Prev./Next CP work
            # meanwhile (Controls: Ultimate Input; user, 2026-11-23)
            if editorGrab[6]:
                editorCp = eventPlayer.runCurrentCp
            # Jump jumps, or flies the cat up (user, 2026-11-19: the ball couldn't get
            # up anywhere), but it's the size's and Reset's key with Melee or Interact
            # held, and stays off until let go of
            editorGrab[14] = (
                editorGrab[14]
                or eventPlayer.isHoldingButton(Button.INTERACT)
                or eventPlayer.isHoldingButton(Button.MELEE)
            ) and eventPlayer.isHoldingButton(Button.JUMP)
            # Only as that changes (grabButtonsSent)
            grabButtonsNow = 1 + (
                editorGrab[14]
                or eventPlayer.isHoldingButton(Button.INTERACT)
                or eventPlayer.isHoldingButton(Button.MELEE)
            )
            if grabButtonsSent[0] != grabButtonsNow:
                grabButtonsSent[0] = grabButtonsNow
                if grabButtonsNow == 2:
                    eventPlayer.disallowButton(Button.JUMP)
                else:
                    eventPlayer.allowButton(Button.JUMP)
            # The cat flies on with its keys disallowed (Crouch flew it down, user,
            # 2026-11-19), so it's held where it is while editing, but only while a key of
            # an edit's chord is down: with Interact alone, it flies (user, 2026-11-24)
            if (
                eventPlayer.getHero() == Hero.JETPACK_CAT
                and isEditing()
                and (
                    eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                    or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                    or eventPlayer.isHoldingButton(Button.JUMP)
                    or eventPlayer.isHoldingButton(Button.ABILITY_2)
                    or eventPlayer.isHoldingButton(Button.CROUCH)
                )
            ):
                if not editorGrab[13]:
                    eventPlayer.startForcingPosition(eventPlayer.getPosition(), false)
                    editorGrab[13] = true
            elif editorGrab[13]:
                eventPlayer.stopForcingPosition()
                editorGrab[13] = false
            if (
                isEditing()
                and (
                    eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                    != eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                )
                and editorGrab[7] >= 0
                and (editorGrab[7] == 0 or editorGrab[27] == grabFireMode)
            ):
                # The hold's count: 1 the press, 2 waiting until HOLD_DELAY after it, by
                # the clock, then GRAB_HOLD + 1 and on, a tick each. Counted in ticks, the
                # wait took ~0.7s (user's video, 2026-11-28: this loop came round only
                # every ~3 ticks), while Prev./Next CP's goes by the clock. The wheel's
                # nextHeldPick holds when, as the wheel is closed in Grab.
                if editorGrab[7] == 0:
                    nextHeldPick = getTotalTimeElapsed() + HOLD_DELAY
                editorGrab[7] = (
                    editorGrab[7] + 1
                    if editorGrab[7] != 2
                    else (2 if getTotalTimeElapsed() < nextHeldPick else GRAB_HOLD + 1)
                )
                editorGrab[27] = grabFireMode
                # Each fire's step this tick, faster the longer it's held: Secondary
                # Fire's more, Primary Fire's less: GRAB_TAP once, then nothing until
                # HOLD_DELAY, GRAB_TAP again (like Prev./Next CP's second step; user,
                # 2026-11-28: the ramp's first ticks barely moved, which read as a long
                # wait), then the ramp, slower for sizes and strengths (Jump,
                # Ability 2)
                editorGrab[12] = (
                    1 if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) else -1
                ) * (
                    GRAB_TAP * (editorGrab[7] == 1 or editorGrab[7] == GRAB_HOLD + 1)
                    + (editorGrab[7] > GRAB_HOLD)
                    * grabMoveStep()
                    * (
                        GRAB_FINE_SCALE
                        if eventPlayer.isHoldingButton(Button.JUMP)
                        or eventPlayer.isHoldingButton(Button.ABILITY_2)
                        else 1
                    )
                )
                if eventPlayer.isHoldingButton(Button.JUMP):
                    # Not the bot's, which is always its hero's own size (user,
                    # 2026-11-23)
                    if editorGrab[0] != GRAB_BOT:
                        editorGrab[3] = min(
                            max(
                                editorGrab[3] + editorGrab[12],
                                (ORB_SIZE_MIN if grabHoldsObject else SIZE_MIN)
                            ),
                            (OBJECT_SIZE_MAX if grabHoldsObject else GRAB_SIZE_MAX)
                        )
                elif eventPlayer.isHoldingButton(Button.ABILITY_2):
                    # A bounce pad's strength, and nothing for the rest
                    if grabHoldsObject and editorGrab[5] == OBJECT_BOUNCE_PAD:
                        editorGrab[8] = min(
                            max(editorGrab[8] + editorGrab[12], STRENGTH_MIN),
                            STRENGTH_MAX
                        )
                elif not editorGrab[10] and grabHoldsObject:
                    # Unlocked, an orb or object goes closer or farther along the aim
                    editorGrab[2] = min(
                        max(editorGrab[2] + editorGrab[12], GRAB_NEAR), GRAB_REACH
                    )
                else:
                    # A ring unlocked sits where the aim meets the ground, which
                    # closer or farther barely moved (user, 2026-11-19), so editing it
                    # locks it, and it slides
                    editorGrab[10] = true
                    # Locked, it moves the way you look, rings too: Secondary Fire
                    # pushes it along your aim, Primary Fire pulls it back (user,
                    # 2026-11-19: any direction, not just closer and farther)
                    if grabHoldsObject:
                        editorGrab[4] = (
                            editorGrab[4]
                            + eventPlayer.getFacingDirection() * editorGrab[12]
                        )
                    else:
                        # A ring slides along the ground the way you face,
                        # flat, as along the aim it went into the floor or stuck on it
                        # (user, 2026-11-19): from SLIDE_LIFT up, to just short of a
                        # wall, then down onto what's under it, if that's still on. The
                        # way (slideDir) worked out once, in editorGrab[20].
                        editorGrab[20] = slideDir()
                        editorScratch = (
                            raycast(
                                editorGrab[4] + vect(0, SLIDE_LIFT, 0),
                                editorGrab[4]
                                + vect(0, SLIDE_LIFT, 0)
                                + editorGrab[20] * (abs(editorGrab[12]) + SURFACE_GAP),
                                null,
                                getAllPlayers(),
                                false
                            ).getHitPosition()
                            - editorGrab[20] * SURFACE_GAP
                        )
                        if (
                            dotProduct(editorScratch - editorGrab[4], editorGrab[20])
                            > 0
                        ):
                            editorGrab[4] = raycast(
                                editorScratch,
                                editorScratch - vect(0, GRAB_DROP, 0),
                                null,
                                getAllPlayers(),
                                false
                            ).getHitPosition()
            else:
                # Only a fire pressed after Interact, and Jump or Ability 2 for a size
                # or strength, edits: one held before, or while the others changed,
                # does nothing until let go of (-1) (user, 2026-11-23: Secondary Fire
                # then Interact moved it)
                editorGrab[7] = -(
                    eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                    or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                )
            if not editorGrab[10]:
                # Orbs and objects in the air, bounce pads too (the user, 2026-11-19: every object
                # spawns and moves alike), rings on surfaces
                if grabHoldsObject:
                    editorGrab[4] = (
                        eventPlayer.getEyePosition()
                        + eventPlayer.getFacingDirection() * editorGrab[2]
                    )
                else:
                    # Along the aim at its distance, or just short of a surface before it,
                    # then down onto what's under it, so closer and farther work on them
                    # too (user, 2026-11-19)
                    editorGrab[4] = (
                        raycast(
                            eventPlayer.getEyePosition(),
                            eventPlayer.getEyePosition()
                            + eventPlayer.getFacingDirection() * editorGrab[2],
                            null,
                            getAllPlayers(),
                            false
                        ).getHitPosition()
                        - eventPlayer.getFacingDirection() * 0.1
                    )
                    editorGrab[4] = raycast(
                        editorGrab[4],
                        editorGrab[4] - vect(0, GRAB_DROP, 0),
                        null,
                        getAllPlayers(),
                        false
                    ).getHitPosition()
            # Melee's chords (user, 2026-11-19; Interact's until 2026-11-23), not with
            # Ultimate, whose combos are the game's meanwhile (Ultimate + Interact turns
            # Freemode on or off and keeps holding), or Crouch, the wheel's. Melee tapped
            # alone places it: armed as
            # it goes down (editorGrab[9], when), and disarmed by a chord or by holding it
            # past PLACE_TAP (user, 2026-11-20: holding it for a chord placed it).
            if eventPlayer.isHoldingButton(
                Button.ULTIMATE
            ) or eventPlayer.isHoldingButton(Button.CROUCH):
                editorGrab[9] = false
                # The wheel's keys open it again, as in repeat mode (user, 2026-11-24):
                # this ends, and the Wheel rule, its keys still held, starts over with the
                # wheel open. An add's unplaced copy just goes, and something moved stays
                # where it was.
                if (
                    not eventPlayer.isHoldingButton(Button.ULTIMATE)
                    and eventPlayer.isHoldingButton(Button.INTERACT)
                    and (
                        pressedKey(Button.CROUCH, KEY_CROUCH)
                        or pressedKey(Button.INTERACT, KEY_INTERACT)
                    )
                ):
                    if not editorGrab[6]:
                        smallMessage(eventPlayer, editorLabel(L_CANCELED))
                    editorPage = -1
            elif eventPlayer.isHoldingButton(Button.MELEE):
                # Adding, what Melee + Ability 2 would remove, marked meanwhile (not
                # for a bot spot, which has no Remove Object)
                if editorGrab[6] and grabHoldsObject:
                    editorEye = eventPlayer.getEyePosition()
                    editorDir = eventPlayer.getFacingDirection()
                    findRemovePick()
                if pressedKey(Button.RELOAD, KEY_RELOAD) or (
                    pressedKey(Button.MELEE, KEY_MELEE)
                    and eventPlayer.isHoldingButton(Button.RELOAD)
                ):
                    if editorGrab[6]:
                        # Done adding: the unplaced copy just goes
                        doneSound()
                    else:
                        # Discard: it stays where it was
                        smallMessage(eventPlayer, editorLabel(L_CANCELED))
                        refusedSound()
                    # Grab mode carries on with the next
                    editorPage = EDITOR_REPEAT if repeatPage == EDITOR_ROOT else -1
                elif editorGrab[26] and pressedKey(Button.INTERACT, KEY_INTERACT):
                    # Both rings or this one only (grabShared)
                    editorGrab[9] = false
                    editorGrab[25] = not editorGrab[25]
                    doneSound()
                elif pressedKey(Button.SECONDARY_FIRE, KEY_SECONDARY):
                    # Locks it where it is, so you can look around at it, and lets it
                    # follow your aim again (user, 2026-11-19). Locked or not, Interact
                    # edits it. Melee + Secondary Fire, Melee + Ability 2 being the
                    # deletes' (user, 2026-11-25: swapped, so Select mode's is the same).
                    editorGrab[9] = false
                    editorGrab[10] = not editorGrab[10]
                    # Unlocked, it follows your aim again from as far as it is now
                    if not editorGrab[10]:
                        editorGrab[2] = min(
                            max(
                                distance(eventPlayer.getEyePosition(), editorGrab[4]),
                                GRAB_NEAR
                            ),
                            GRAB_REACH
                        )
                    doneSound()
                elif pressedKey(Button.JUMP, KEY_JUMP):
                    # Reset: its size and strength back to what a new one gets
                    # (Defaults)
                    editorGrab[9] = false
                    editorGrab[3] = editorGrab[18]
                    editorGrab[8] = editorGrab[19]
                elif editorPlayer.editorHud[8] and pressedKey(
                    Button.PRIMARY_FIRE, KEY_PRIMARY
                ):
                    # Reset: back where Select took it (user, 2026-11-22), locked there,
                    # as Select starts it, so the aim doesn't carry it off again. Melee +
                    # Primary Fire, the removes Melee + Ability 2 (user,
                    # 2026-11-24: swapped)
                    editorGrab[9] = false
                    editorGrab[4] = editorGrab[22]
                    editorGrab[10] = true
                elif (
                    editorGrab[6]
                    and grabHoldsObject
                    and pressedKey(Button.ABILITY_2, KEY_ABILITY_2)
                ):
                    # Adding, Remove Object without leaving add mode (user,
                    # 2026-11-20): as if picked on the Objects page, so Undo says
                    # Remove Object. editorItems is the wheel's, shut meanwhile.
                    editorGrab[9] = false
                    editorPage = EDITOR_OBJECTS
                    editorItems = [L_OBJECT_REMOVE]
                    editorPick = 0
                    objectOption()
                    editorPage = EDITOR_GRABBING
                    editorPick = -1
                elif editorPlayer.editorHud[6] and pressedKey(
                    Button.ABILITY_2, KEY_ABILITY_2
                ):
                    # Select holding something: its delete (Delete Pick), then back to
                    # Select mode
                    editorGrab[9] = false
                    deletePick()
                elif pressedKey(Button.MELEE, KEY_MELEE):
                    editorGrab[9] = (
                        getTotalTimeElapsed()
                        if not eventPlayer.isHoldingButton(Button.ABILITY_2)
                        and not eventPlayer.isHoldingButton(Button.JUMP)
                        and not eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                        and not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                        and not eventPlayer.isHoldingButton(Button.INTERACT)
                        else false
                    )
            elif editorGrab[9] and getTotalTimeElapsed() > editorGrab[9] + PLACE_TAP:
                # Held, not tapped: let go of, it places nothing
                editorGrab[9] = false
            elif editorGrab[9] and editorGrab[6] and isAddFull():
                # Adding on a CP that can't take another (moved there with Next CP): one with
                # as many as the editor shows. Still held, for another.
                editorGrab[9] = false
                smallMessage(eventPlayer, editorLabel(L_TOO_MANY_OBJECTS))
                refusedSound()
            elif editorGrab[9]:
                editorGrab[9] = false
                dropGrab()
                # An add hands you the next of its kind right away, at the size and
                # strength just placed, until Done (user, 2026-11-19). A CP has one bot
                # spot, so that one's done.
                if editorGrab[6] and editorGrab[0] != GRAB_BOT:
                    if isAddFull():
                        smallMessage(eventPlayer, editorLabel(L_TOO_MANY_OBJECTS))
                        refusedSound()
                        editorPage = -1
                    else:
                        editorGrab[10] = false
                else:
                    editorPage = EDITOR_REPEAT if repeatPage == EDITOR_ROOT else -1
            syncGrabHud()
            setModeKeys()
            wait()
        # The CP's rings back in their colors, in the tick it ends
        eventPlayer.editorHud[7] = 0
        if eventPlayer.ringColor[CP_SHOWN_AT + 3]:
            resolveCpColors()
        if editorGrab[13]:
            eventPlayer.stopForcingPosition()
            editorGrab[13] = false
        eventPlayer.allowButton(Button.JUMP)
        allowAbility(Button.ABILITY_2)
        # Crouch as the CP has it (Piledriver on or off), or the cat's
        setCpAbilities()
