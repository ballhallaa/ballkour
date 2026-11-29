#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# What the wheel's options do to the course: CPs (Add, Delete, Checkpoint Option),
# goal orbs and objects, and what Remove Object would take


def findRemovePick():
    @Name "Find Remove Pick"

    # What Remove Object takes: of the CP's goal orbs and objects, the one the least off the
    # view (editorDir from editorEye), as it is in repeat mode, so on the wheel too. In
    # editorGrab, for the red sphere that marks it: [11]its index in cps[i][5], -1 for none
    # [16]its location [17]its size.
    if isEditorOn:
        editorScratch = cps[editorCp][5] if cps[editorCp][5] else []
        editorGrab[11] = -1
        if len(editorScratch) > 0:
            editorGrab[11] = sorted(
                editorScratch.map(lambda thing, i: i),
                lambda i: angleBetweenVectors(
                    editorDir, editorScratch[i][0] - editorEye
                )
            )[0]
            editorGrab[16] = editorScratch[editorGrab[11]][0]
            editorGrab[17] = editorScratch[editorGrab[11]][1]


# A blank course (tools/editor.py new): two CPs at vect(0, 0, 0), where nothing's placed,
# marked blank (blankCps 2) as Expand Data builds them (Match: Start Editor). The first
# player in puts them where they stand, so starting on CP 0 leaves everyone in the spawn room, and
# nothing shows. Place Start then places the start, and Place End the finish, where the
# editor aims (Checkpoint Option), and the rest of the editor works as on any course
# (user, 2026-11-20: the whole wheel from the start, no placeholders to move).
def startBlankCourse():
    @Name "Blank Course"

    if isEditorOn:
        if blankCps == 2 and cps[0][0] == vect(0, 0, 0):
            setCpSlotAt(0, 0, eventPlayer.getPosition())
            setCpSlotAt(0, 7, eventPlayer.getPosition())
            setCpSlotAt(1, 0, eventPlayer.getPosition())


def addCp():
    @Name "Add Checkpoint"

    # A new CP where Grab put it (editorAim), at its size, after the current one, whose jump
    # now goes to it. It gets the Defaults page's grapples and shield bounces (user,
    # 2026-11-23) and the current CP's piledriver, and its own jump goes where the current
    # one's did.
    if isEditorOn:
        if lastCp >= MAX_CPS:
            smallMessage(eventPlayer, editorSays(L_TOO_MANY_CPS))
            refusedSound()
            return
        if editorChoice == L_PASTE:
            # Paste's: the CP's row as copied (Copy's OBJECT_CP), its jump going where the
            # current CP's did, at that end ring's size, as below (none past the last CP)
            editorScratch = editorClip[pasteAt][3]
            editorScratch[7] = cps[editorCp + 1][0]
            editorScratch[8] = cps[editorCp][8]
        elif editorCp == lastCp:
            # The new last CP, with a new CP's abilities, as the last CP has its own for its
            # next CP's jump (Expand Data)
            editorScratch = [
                editorAim,
                editorGrab[3],
                editorSettings[SET_GRAPPLE],
                editorSettings[SET_SHIELD],
                true
            ]
        else:
            editorScratch = [
                editorAim,
                editorGrab[3],
                editorSettings[SET_GRAPPLE],
                editorSettings[SET_SHIELD],
                cps[editorCp][4],
                null,
                null,
                cps[editorCp + 1][0],
                # The end ring that was there, on the next CP's ring, keeps its size
                cps[editorCp][8]
            ]
        # And new CPs' rules (Defaults: Checkpoints), but a pasted one keeps its own
        if editorChoice != L_PASTE:
            editorScratch[18] = editorSettings[SET_RULES]
        saveUndo()
        # The current CP's end ring goes onto the new CP's ring at its size, so the two stay
        # one ring (user, 2026-11-23: Place Start sized only the new CP's ring). Slot by
        # slot, so the CP keeps its own colors (CP_COLOR_SLOT).
        # Past the last CP, it becomes a CP with a jump, and the new one the last. It keeps the
        # abilities, goal orbs and objects it had as the last CP, which were for this jump
        # (user, 2026-11-23).
        readCpRow()
        cpOrbScratch[7] = editorAim
        cpOrbScratch[8] = editorGrab[3]
        writeCpRow()
        cps = (
            cps.slice(0, editorCp + 1)
            .concat([editorScratch])
            .concat(cps.slice(editorCp + 1, Math.INFINITY))
        )
        lastCp++
        # CP numbers past it move up, for players and their stats (Shift CPs; Save Undo
        # reloads those on this one)
        shiftCpsPast(editorCp, 1)
        # The hints (hintCp) of the CPs after it move up one
        hintScratch = (
            hintScratch.slice(0, editorCp + 1)
            .concat([-1])
            .concat(hintScratch.slice(editorCp + 1, Math.INFINITY))
        )
        # The host goes onto the new CP at once, as Next Checkpoint would (user,
        # 2026-11-24). Checkpoint Option loads it and puts them on its ring.
        pauseRun()
        if editorCp + 1 == lastCp and eventPlayer.runFurthestCp < lastCp:
            eventPlayer.isRunLegit = false
        eventPlayer.runCurrentCp = editorCp + 1
        syncSpectatorCps()
        showCpNameplate()
        resetCpMistakes()


def deleteCp():
    @Name "Delete Checkpoint"

    # The CP before it jumps to the one after it now, and the host goes to the CP that takes
    # its place
    if isEditorOn:
        # A blank course has nothing placed to delete (its Delete is gray, Wheel's texts)
        if blankCps == 2:
            refusedSound()
            return
        if lastCp < 2:
            # One of the last two: the course goes back to blank (Blank Course), to start
            # over without pasting a new build (user, 2026-11-22). Both CPs come back as a
            # blank course's, where the host is, without their orbs, objects or hints. One
            # Undo step brings it all back: both CPs and blankCps, as a blank course's Place
            # keeps them (Checkpoint Option), then the hints (hintScratch).
            editorNearIds[1] = NEAR_EDITED
            smallMessage(eventPlayer, editorSaysOnCp(L_CP_DELETE_NAME, editorCp))
            doneSound()
            editorUndo[len(editorUndo)] = [
                STEP_CP,
                L_CP_DELETE_NAME + UNDO_CP * editorCp,
                1,
                cps[0],
                cps[1],
                blankCps,
                hintScratch
            ]
            if len(editorUndo) > UNDO_STEPS:
                del editorUndo[0]
            editorRedo = []
            hintScratch = [-1, -1]
            countHints()
            cps = [
                [
                    eventPlayer.getPosition(),
                    cps[0][1],
                    editorSettings[SET_GRAPPLE],
                    editorSettings[SET_SHIELD],
                    true,
                    null,
                    [],
                    eventPlayer.getPosition(),
                    editorSettings[SET_END]
                ],
                [
                    eventPlayer.getPosition(),
                    cps[1][1],
                    editorSettings[SET_GRAPPLE],
                    editorSettings[SET_SHIELD],
                    true
                ]
            ]
            blankCps = 2
            reloadOthersOn(0, 1)
            # Freemode, as a blank course starts in (Reset)
            getAllPlayers().isInFreemode = true
            eventPlayer.runCurrentCp = 0
            loadCpData()
            setCpAbilities()
            cpResetPlayer()
            return
        # The CP before it, read once: each cps[editorCp - 1] cost ~5 more (2026-11-26
        # trim). Save Undo leaves editorScratch be here.
        editorScratch = cps[editorCp - 1]
        if (
            editorCp == lastCp
            and distance(editorScratch[7], cps[editorCp][0]) > ROUTE_SAME_SPOT
        ):
            # The finish, with the jump to it landing elsewhere (its end ring placed
            # apart): the finish moves onto that end ring, at its size, so the jump still
            # lands on it (user, 2026-11-25: Delete took the end ring with it). Undo and
            # its message are Select's Move, as if dropped there; once they share the spot,
            # Delete deletes the finish.
            editorPage = EDITOR_GRABBING
            editorGrab[0] = GRAB_CP
            editorGrab[3] = editorScratch[8]
            editorGrab[4] = editorScratch[7]
            editorGrab[6] = false
            editorGrab[22] = cps[editorCp][0]
            editorGrab[23] = cps[editorCp][1]
            saveUndo()
            readCpRow()
            cpOrbScratch[0] = editorGrab[4]
            cpOrbScratch[1] = editorGrab[3]
            writeCpRow()
        else:
            saveUndo()
            if editorCp == lastCp:
                # The CP before it becomes the last, a location and a ring, without the
                # hint for the jump that went here (user, 2026-11-23: it still counted, 8/7
                # hints). Undo puts it back (Save Undo's [7]). It keeps its own ring color,
                # which a finish has too (CP_COLOR_SLOT), and its orbs,
                # objects, bot spot, abilities and rules (cpRules), as the last CP can
                # have them for the next CP added (user, 2026-11-23).
                cpOrbScratch = editorScratch.slice(0, 7)
                cpOrbScratch[18] = editorScratch[18]
                cpOrbScratch[CP_COLOR_SLOT] = editorScratch[CP_COLOR_SLOT]
                cpOrbScratch[BOT_SPOT] = editorScratch[BOT_SPOT]
                cps[editorCp - 1] = cpOrbScratch
                hintScratch[editorCp - 1] = -1
            elif (
                editorCp > 0
                and distance(editorScratch[7], cps[editorCp][0]) <= ROUTE_SAME_SPOT
                and (editorGrab[25] or not editorGrab[26])
            ):
                # The jump that landed on it lands on the next CP's start now. One placed
                # elsewhere stays where it was (user, 2026-11-25), and so does one Select
                # held with This Ring Only (grabShared): the CP before ends there and
                # teleports to the next CP's start (user, 2026-11-25). The wheel's Delete
                # has neither, as Find Grab rebuilt editorGrab.
                cpOrbScratch = editorScratch
                cpOrbScratch[7] = cps[editorCp + 1][0]
                cps[editorCp - 1] = cpOrbScratch
            cps = cps.slice(0, editorCp).concat(cps.slice(editorCp + 1, Math.INFINITY))
            lastCp--
            shiftCpsPast(editorCp, -1)
            # Its hint (hintCp) goes, and those of the CPs after it move down one
            del hintScratch[editorCp]
            countHints()
        # The host stays on their CP, the deleted one's place if it was theirs, as Select can
        # delete the next CP through this CP's end ring (Grab Mode)
        eventPlayer.runCurrentCp = min(eventPlayer.runCurrentCp, lastCp)
        loadCpData()
        setCpAbilities()
        cpResetPlayer()


def stepAbility():
    @Name "Step Ability"

    # editorScratch, grapples or shield bounces as a CP holds them (ABILITY_ANY), a step less
    # with Primary Fire, more with Secondary Fire (wheelStep): how many, 0 to ABILITY_MAX then
    # any number, or for a cooldown option the seconds between them, 0 to ABILITY_MAX. Each
    # wraps around, past its most back to 0 and below 0 to its most (user, 2026-11-23). For a
    # CP's Grapples and Shield Bounces pages (Checkpoint Option) and Defaults: Checkpoints
    # (Choose).
    if isEditorOn:
        if editorChoice == L_COOLDOWN:
            editorScratch = abilityCount(editorScratch) + ABILITY_COOLDOWN * (
                (abilityCooldown(editorScratch) + wheelStep() + ABILITY_MAX + 1)
                % (ABILITY_MAX + 1)
            )
        else:
            # The count's place in 0 to ABILITY_MAX then any number, ABILITY_MAX + 2
            # places, as any number (ABILITY_ANY) skips the one between them
            cpOrbScratch = (
                abilityCount(editorScratch)
                - (abilityCount(editorScratch) == ABILITY_ANY)
                + wheelStep()
                + ABILITY_MAX
                + 2
            ) % (ABILITY_MAX + 2)
            editorScratch += (
                cpOrbScratch
                + (cpOrbScratch == ABILITY_MAX + 1)
                - abilityCount(editorScratch)
            )


def resetDefault():
    @Name "Reset Default"

    # The Defaults option looked at back to what it started at (Wheel's Melee; user,
    # 2026-11-23): a size or strength (SET_DEFAULTS), a color (SET_COLORS), or new CPs'
    # grapples or shield bounces, how many back to any number of grapples or one shield
    # bounce and a cooldown to 0. Not an edit, like the rest of the page, except on CP
    # Colors.
    if isEditorOn:
        editorChoice = editorItems[editorPick]
        # Not the options that only open their pages: Defaults: Objects' Refresh Orb, Jump
        # Cloud and Bounce Pad, Checkpoints' Grapple, Shield Bounce, Ring Size and Freewalk
        if editorChoice >= L_SET_OPENERS:
            return
        if editorPage == EDITOR_CP_COLORS:
            # A CP's own color back to the course's (Course Default), which is an edit
            editorCp = eventPlayer.runCurrentCp
            saveUndo()
            setCpSlot(CP_COLOR_SLOT + editorChoice - L_SET_COLOR, 0)
            loadCpData()
            resyncCpColors()
        elif editorPage == EDITOR_SET_REFRESH and editorChoice != L_SET_ANTI_ORB + 2:
            # The refresh orb's grapples, shield bounces or piledriver: all it gives back,
            # as it started (REFRESH_START)
            editorSettings[SET_REFRESH] = REFRESH_START
            editorItems = refreshItems(L_SET_ANTI_ORB + 2)
        elif editorChoice >= L_GRAPPLES:
            cpOrbScratch = SET_GRAPPLE + isShieldItem(editorChoice)
            editorSettings[cpOrbScratch] = (
                abilityCount(editorSettings[cpOrbScratch])
                if editorChoice == L_COOLDOWN
                else editorSettings[cpOrbScratch]
                - abilityCount(editorSettings[cpOrbScratch])
                + ABILITY_ANY
                - (ABILITY_ANY - 1) * isShieldItem(editorChoice)
            )
        # New CPs' bhops back to one
        elif editorChoice == L_BHOPS:
            editorSettings[SET_RULES] %= CP_BHOPS
        elif editorChoice >= L_SET_COLOR:
            cpDefaults[3 + editorChoice - L_SET_COLOR] = editorSettings[
                SET_COLORS + editorChoice - L_SET_COLOR
            ]
            resyncCpColors()
        # Not Record Goal Orbs' On/Off, beside its size
        elif editorChoice >= L_SET_ORB:
            editorSettings[setOf(editorChoice) + 1] = slotDefault(editorChoice)
        doneSound()


def cpOption():
    @Name "Checkpoint Option"

    # The current CP's edits
    if isEditorOn:
        editorChoice = editorItems[editorPick]
        # The last CP has no end ring. Its abilities can be edited, for its next CP's jump
        # (user, 2026-11-23).
        if editorCp >= lastCp and editorPage == EDITOR_END:
            smallMessage(eventPlayer, editorSays(L_LAST_CP_END))
            refusedSound()
            return
        # Select's Delete Endpoint, with the end already on the next CP's start
        if (
            editorChoice == L_END_DELETE
            and distance(cps[editorCp][7], cps[editorCp + 1][0]) <= 0.1
        ):
            refusedSound()
            return
        if repeatPage != editorPage and isAimedCpOption():
            # Picked on the wheel, it closes into Grab, holding its ring where the
            # crosshair is, with Grab's keys to move, size and lock it (user, 2026-11-21:
            # as adding objects), until Interact places it (Drop Grab). Refused here, not
            # after aiming.
            if blankCps == 2 and editorChoice == L_END_HERE:
                smallMessage(eventPlayer, editorSays(L_BLANK_START_FIRST))
                refusedSound()
            elif editorChoice == L_CP_ADD and not blankCps and lastCp >= MAX_CPS:
                smallMessage(eventPlayer, editorSays(L_TOO_MANY_CPS))
                refusedSound()
            else:
                # [1] the option's place on the page, the size a new CP's ring or the
                # ring's own
                repeatPage = editorPage
                editorGrab = [
                    (GRAB_END if editorChoice == L_END_HERE else GRAB_CP),
                    editorPick,
                    AIM_DISTANCE,
                    (
                        cps[editorCp][8]
                        if editorChoice == L_END_HERE
                        else editorSettings[SET_RING]
                    ),
                    editorAim,
                    -1
                ]
                editorPage = EDITOR_GRABBING
                doneSound()
            return
        if blankCps and isAimedCpOption():
            # A blank course's start, then its finish (Blank Course). Set Endpoint places the
            # finish too, as the first CP's end is the finish, but not the start (refused
            # above; user, 2026-11-21: it set an end that didn't show). An Undo step of its
            # own: both CPs (STEP_CP on CP 1) and how far along the course was, [5]blankCps
            # (Undo or Redo), as Save Undo would take Add CP for adding one (user, 2026-11-21).
            # By its full name (CP Start's Create or Move, as CP End's Create is CP Start's)
            # A constant label, as Drop Grab set editorPick just now and the message would
            # read it as before: -1, so "Export Course" (user, 2026-11-21)
            smallMessage(eventPlayer, editorSaysOnCp(L_CP_ADD_NAME, 2 - blankCps))
            editorUndo[len(editorUndo)] = [
                STEP_CP,
                editorChoice + L_CP_ADD_NAME - L_CP_ADD + UNDO_CP * (blankCps == 1),
                1,
                cps[0],
                cps[1],
                blankCps
            ]
            if len(editorUndo) > UNDO_STEPS:
                del editorUndo[0]
            editorRedo = []
            if blankCps == 2:
                setCpSlot(0, editorAim)
            setCpSlotAt(1, 0, editorAim)
            # The finish is CP 0's end ring, which a run lands in, so it takes Grab's size
            # there too ([8]): only CP 1's own ring had it, and the end ring stayed the
            # default size (user's video, 2026-11-22). One write, as each is a big one.
            cpOrbScratch = cps[0]
            cpOrbScratch[7] = editorAim
            if blankCps == 1:
                cpOrbScratch[8] = editorGrab[3]
            cps[0] = cpOrbScratch
            # At the size Grab gave it: the start's ring, then the finish's
            setCpSlotAt(2 - blankCps, 1, editorGrab[3])
            blankCps -= 1
            reloadOthersOn(0, 1)
            doneSound()
        elif editorChoice == L_CP_ADD:
            addCp()
        elif editorChoice == L_CP_DELETE:
            # Which loads its CP itself. Back to Select before the wait, or this page
            # showed the wheel meanwhile.
            deleteCp()
            editorPage = EDITOR_REPEAT
            throttleCpEdit()
            return
        elif editorChoice == L_BHOPS:
            # The CP's bhops (CP_BHOPS), a step (Step Ability: 0 to 5, then any number) on the
            # Abilities page itself
            saveUndo()
            editorScratch = bhopsOf(cps[editorCp][18])
            # Which steps through cpOrbScratch, so the CP's read after
            stepAbility()
            readCpRow()
            cpOrbScratch[18] = withBhops(cpOrbScratch[18])
            writeCpRow()
        elif editorChoice >= L_WALK_OFF and editorPage == EDITOR_ABILITIES:
            # Freewalk, a step on its cycle (withWalkStep), or fly-through's On or Off, a
            # rule (cpRules) rather than an ability. Its new label first, which Save Undo
            # says (grabOrOptionLabel), then the rules by how far the label moved, from the
            # CP's (Save Undo uses cpOrbScratch). One write of the CP, as each is a big one.
            editorItems[editorPick] = (
                L_FLY_OFF + (cps[editorCp][18] % 2 == 0)
                if editorChoice >= L_FLY_OFF
                else L_WALK_OFF + freewalkOf(withWalkStep(cps[editorCp][18]))
            )
            saveUndo()
            readCpRow()
            cpOrbScratch[18] += (
                editorItems[editorPick] - L_FLY_OFF - cpOrbScratch[18] % 2
                if editorChoice >= L_FLY_OFF
                else CP_FREEWALK
                * (editorItems[editorPick] - L_WALK_OFF - freewalkOf(cpOrbScratch[18]))
            )
            # Grapple/Fireball gives the grapple any number of uses too, if it had none, the
            # usual way to reach its speed, in the same edit (one Undo). It can still be
            # taken away for a CP whose speed comes from a drop or a slam (user, 2026-11-19).
            editorScratch = editorItems[
                editorPick
            ] == L_WALK_OFF + FREEWALK_GRAPPLE and not abilityCount(cpOrbScratch[2])
            cpOrbScratch[2] += ABILITY_ANY * editorScratch
            writeCpRow()
            if editorScratch:
                loadWheelPage()
        elif editorPage >= EDITOR_GRAPPLE:
            # The Grapples or Shield Bounces page (user, 2026-11-23): how many or the cooldown
            # between them, a step (Step Ability)
            editorScratch = cps[editorCp][2 + (editorPage == EDITOR_SHIELD)]
            stepAbility()
            saveUndo()
            setCpSlot(2 + (editorPage == EDITOR_SHIELD), editorScratch)
        elif editorPage == EDITOR_ABILITIES:
            # The piledriver's On or Off, its new label first, which Save Undo says
            editorItems[editorPick] += 1 - (editorChoice % 2) * 2
            saveUndo()
            setCpSlot(4, cps[editorCp][4] == 0)
        else:
            saveUndo()
            # The jump lands where Grab put it, at its size, or back on the next CP
            if editorChoice == L_END_HERE:
                readCpRow()
                cpOrbScratch[7] = editorAim
                cpOrbScratch[8] = editorGrab[3]
                writeCpRow()
            else:
                setCpSlot(7, cps[editorCp + 1][0])
        # The host plays the CP as it is now
        eventPlayer.runCurrentCp = min(eventPlayer.runCurrentCp, lastCp)
        loadCpData()
        setCpAbilities()
        if editorChoice == L_CP_ADD:
            # Onto the CP Add Checkpoint just added (it moved runCurrentCp past editorCp;
            # a refused add or a blank course's Place leaves it on editorCp)
            if eventPlayer.runCurrentCp == editorCp + 1:
                cpResetPlayer()
                faceNextCp()
            # Grab's placement closes before the wait, or its page (still editorPage, as
            # Drop Grab ran it as if picked there) showed the wheel meanwhile (user's video,
            # 2026-11-21)
            if repeatPage == editorPage:
                editorPage = -1
            throttleCpEdit()


def objectOption():
    @Name "Object Option"

    # The Objects page's adds, the Refresh Orb page's Add, and Remove Object (Select's and
    # adding's Melee + Ability 2, Grab Mode). Every add starts where orbAtAim puts it,
    # then Grab holds it (startAddGrab).
    # The last CP too, for its next CP's jump before that CP exists (user, 2026-11-23)
    if isEditorOn:
        editorChoice = editorItems[editorPick]
        if editorChoice == L_OBJECT_REMOVE:
            # The goal orb or object Find Remove Pick found
            if editorGrab[11] < 0:
                smallMessage(eventPlayer, editorLabel(L_NO_OBJECTS))
                refusedSound()
                return
            saveUndo()
            editorScratch = cps[editorCp][5]
            del editorScratch[editorGrab[11]]
            setCpSlot(5, editorScratch if len(editorScratch) > 0 else null)
            # The next one marked right away
            findRemovePick()
        else:
            # Goal orbs and objects together (EDITOR_OBJECT_SLOTS)
            if len(cps[editorCp][5]) >= EDITOR_OBJECT_SLOTS:
                smallMessage(eventPlayer, editorLabel(L_TOO_MANY_OBJECTS))
                refusedSound()
                return
            if editorChoice == L_REFRESH_ADD and not editorSettings[SET_REFRESH]:
                smallMessage(eventPlayer, editorLabel(L_NO_REFRESH))
                refusedSound()
                return
            # [location, size, kind, strength] (Checkpoint: Expand Data), where below. Its
            # size is Grab's to give, by its kind (grabDefaultSize, Grab Mode).
            editorScratch = [
                0,
                0,
                (
                    OBJECT_ORB
                    if editorChoice == L_ORB_ADD
                    else (
                        OBJECT_ANTI_ORB
                        if editorChoice == L_ANTI_ORB
                        else (
                            OBJECT_ANTI_GRAPPLE
                            if editorChoice == L_ANTI_GRAPPLE
                            else (
                                OBJECT_JUMP_CLOUD
                                if editorChoice == L_CLOUD
                                else (
                                    OBJECT_BOUNCE_PAD
                                    if editorChoice == L_PAD
                                    else (
                                        OBJECT_FREEWALK_CLOUD
                                        if editorChoice == L_WALK_CLOUD
                                        else refreshKind()
                                    )
                                )
                            )
                        )
                    )
                ),
                # A refresh orb's strength is the grapples and shield bounces it gives back,
                # and both bounce pads start at the Defaults page's pad strength
                (
                    editorSettings[SET_CLOUD]
                    if editorChoice == L_CLOUD
                    else (
                        editorSettings[SET_REFRESH] % REFRESH_PILEDRIVER_ON
                        if editorChoice == L_REFRESH_ADD
                        else editorSettings[SET_PAD]
                    )
                )
            ]
        # Either add, one call, as startAddGrab is a macro (its copies cost elements). A
        # freewalk cloud's cloud effects come with the first (Add Effect Slots).
        if editorChoice == L_WALK_CLOUD:
            effectSlots[2] = true
        if editorChoice != L_OBJECT_REMOVE:
            editorScratch[0] = editorOrbAt
            startAddGrab(
                GRAB_OBJECT,
                editorScratch,
                (L_REFRESH if editorChoice == L_REFRESH_ADD else editorChoice)
            )
        # The host plays the CP as it is now
        loadCpData()
        setCpAbilities()


# Step Route (Controls: Ultimate Input): Ultimate + Interact + Secondary Fire on, + Primary
# Fire back (user, 2026-11-23; was Ability 1, whose Ultimate combo, Freecam, ran as it went
# down). Interact goes down first, which alone is Freemode on letting go, so a fire joining
# in calls that off; either fire first is Prev. or Next CP.
macro ULT_ROUTE_BACK = 17
macro ULT_ROUTE_STEP = 18
# Held, the most stops a tick: each reads cps twice (hasOwnEnd), and each read a tick held
# Select ~2.5% higher (selectlab S2/S3, 2026-11-25)
macro ROUTE_HOLD_MOST = 2


# Whether the CP's jump lands somewhere other than the next CP (cpLandings), which Step Route
# stops at
macro hasOwnEnd(routeCp):
    (distance(cps[routeCp][7], cps[routeCp + 1][0]) > ROUTE_SAME_SPOT)


# Whether a player stands on their CP's own end (in its end ring)
macro isAtOwnEnd(player):
    (
        player.runCurrentCp < lastCp
        and distance(player.getPosition(), player.cpData[7]) <= player.cpData[8]
        and hasOwnEnd(player.runCurrentCp)
    )


# Step Route's keys, still held
macro routeHeld():
    (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        and eventPlayer.isHoldingButton(Button.INTERACT)
        and (
            eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
            if eventPlayer.ultInputKey == ULT_ROUTE_BACK
            else eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
        )
    )


# Whether the route goes on that way from the stop (cpHold[2] whether it's an end), as the
# Ultimate input checks before the first stop (ultCourseInputReady)
macro canStepRoute():
    (
        (eventPlayer.runCurrentCp > 0 or eventPlayer.cpHold[2])
        if eventPlayer.ultInputKey == ULT_ROUTE_BACK
        else eventPlayer.runCurrentCp < placedLastCp
    )


def stepRoute():
    @Name "Step Route"

    # The route one stop on or back (Controls: Ultimate Input), stopping at a CP's own end:
    # on, from a CP to its own end, and from there (or a CP without one) to the next CP; back,
    # from an end to its CP, and from a CP to the previous CP's own end, or that CP without
    # one. An end turns Freemode on, as standing in its ring would clear the CP, and a CP
    # turns it off again. editorScratch: whether the stop is an end.
    # Works while Grab moves something already placed too, to any CP (user, 2026-11-24:
    # CPs without their own end step from CP to CP): the drop still goes to the grabbed
    # thing's CP (editorCp).
    # Held, it goes on like Prev./Next CP (user, 2026-11-25): after the first stop and a
    # 0.25s wait, stops go by at their pace (cpHoldMoved), just moving the host along, and
    # the stop it's let go on loads as one stepped to.
    # cpHold: [0]when the pace starts, 0.25s from now [1]stops taken, -1 before the first
    # [2]whether the stop is a CP's own end (isAtOwnEnd, then kept up here) [3]the stops
    # taken by the end of this tick. A player variable, as editorScratch is Find Grab's too.
    if isEditorOn:
        eventPlayer.isLoading = true
        pauseRun()
        eventPlayer.cpHold = [getTotalTimeElapsed() + 0.25, -1, isAtOwnEnd(eventPlayer)]
        while eventPlayer.cpHold[1] < 0 or (routeHeld() and canStepRoute()):
            # At most ROUTE_HOLD_MOST a tick. Before the pace starts, cpHoldMoved is 0.
            eventPlayer.cpHold[3] = min(
                cpHoldMoved(), eventPlayer.cpHold[1] + ROUTE_HOLD_MOST
            )
            if eventPlayer.cpHold[1] < eventPlayer.cpHold[3]:
                while eventPlayer.cpHold[1] < eventPlayer.cpHold[3] and canStepRoute():
                    if (
                        eventPlayer.ultInputKey == ULT_ROUTE_BACK
                        and not eventPlayer.cpHold[2]
                    ):
                        eventPlayer.runCurrentCp--
                    # Back: the previous CP's own end, if it has one. On: this CP's. Either
                    # way, not from an end. One hasOwnEnd for both (2026-11-24 trim).
                    eventPlayer.cpHold[2] = not eventPlayer.cpHold[2] and hasOwnEnd(
                        eventPlayer.runCurrentCp
                    )
                    if (
                        eventPlayer.ultInputKey != ULT_ROUTE_BACK
                        and not eventPlayer.cpHold[2]
                    ):
                        eventPlayer.runCurrentCp++
                    eventPlayer.cpHold[1]++
                eventPlayer.teleport(
                    cps[eventPlayer.runCurrentCp][7 if eventPlayer.cpHold[2] else 0]
                )
                showCpNameplate()
            wait()
        resetCpMistakes()
        loadCpData()
        if eventPlayer.cpHold[2]:
            if not eventPlayer.isInFreemode:
                freemodeInput()
            eventPlayer.teleport(eventPlayer.cpData[7])
            eventPlayer.setFacing(
                directionTowards(
                    eventPlayer.cpData[7], cps[eventPlayer.runCurrentCp + 1][0]
                ),
                Relativity.TO_WORLD
            )
        else:
            eventPlayer.isInFreemode = false
            cpResetPlayer()
            setCpAbilities()
            faceNextCp()
        eventPlayer.isLoading = false
