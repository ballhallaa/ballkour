#!mainFile "../../main.opy"
#!rulePrefix "Editor"


# How far the eye moves (m) or the view turns (degrees) before Select looks again for what
# it would take (selectlab S4's, 2026-11-25)
macro PICK_MOVED = 0.02
macro PICK_TURNED = 0.2


# Repeat mode (EDITOR_REPEAT): what Interact + Primary Fire does is marked where you
# aim, now rather than as the wheel opened, and each press does it, its own
# edit for Undo (user, 2026-11-19).
def repeatMode():
    @Name "Repeat Mode"

    if isEditorOn:
        setModeKeys()
        # Select's pick follows the crosshair again, as after a grab
        grabCycle = -1
        grabCycleStep = 0
        # Marked again on the first tick, with its delete's HUD line (Sync Grab HUD), as
        # the last grab's is stale
        pickShown = 0
        while editorPage == EDITOR_REPEAT:
            holdModeKeys()
            # Each only as it changes: a write wakes all that reads it, the wheel's texts
            # (editorDir, editorCp) and previews (editorGrab) included, hidden or not
            # (selectlab S1-S4, 2026-11-25)
            if editorCp != eventPlayer.runCurrentCp:
                editorCp = eventPlayer.runCurrentCp
            # Copy's too (EDITOR_COPY, below EDITOR_ROOT) picks as Select does
            if repeatPage > EDITOR_ROOT:
                # Where the other pages' options place what they add, and their previews
                setEditorView()
            elif (
                pickShown == 0
                or grabCycleStep != 0
                or eventPlayer.pickView[2] != editorCp
                or eventPlayer.pickView[3] != len(editorNearCps)
                or distance(eventPlayer.pickView[0], eventPlayer.getEyePosition())
                >= PICK_MOVED
                or angleBetweenVectors(
                    eventPlayer.pickView[1], eventPlayer.getFacingDirection()
                )
                >= PICK_TURNED
            ):
                # Grab mode: what Grab would take, marked as on the wheel, made again where
                # it moves to (Show Pick), and what Melee + Ability 2 would delete. Only as
                # the view, the CP or the nearby rings change: every tick, Select held the
                # server at 85% looking around, 50% this way (selectlab S3/S4, 2026-11-25).
                eventPlayer.pickView = [
                    eventPlayer.getEyePosition(),
                    eventPlayer.getFacingDirection(),
                    editorCp,
                    len(editorNearCps)
                ]
                findGrab()
                if pickKey != pickShown:
                    showPick()
                    syncGrabHud()
            if eventPlayer.isHoldingButton(Button.ULTIMATE):
                pass
            elif (
                eventPlayer.isHoldingButton(Button.CROUCH)
                and eventPlayer.isHoldingButton(Button.INTERACT)
                and (
                    pressedKey(Button.CROUCH, KEY_CROUCH)
                    or pressedKey(Button.INTERACT, KEY_INTERACT)
                )
            ):
                # The wheel's keys open it again (user, 2026-11-23): this ends, and the
                # Wheel rule, its keys still held, starts over with the wheel open. Only
                # as one goes down: both still held from the wheel ended Select the tick
                # it started (user's video, 2026-11-24)
                editorPage = -1
            elif eventPlayer.isHoldingButton(Button.MELEE):
                # Done is Melee + Reload, as Grab's Discard (user, 2026-11-24; Melee +
                # Interact until then), and Select Interact + a fire; Reload alone still
                # resets the CP here (user, 2026-11-22)
                if pressedKey(Button.RELOAD, KEY_RELOAD) or (
                    pressedKey(Button.MELEE, KEY_MELEE)
                    and eventPlayer.isHoldingButton(Button.RELOAD)
                ):
                    # Copy's says how many it copied, Object for one (user, 2026-11-26), with a
                    # sound
                    if repeatPage == EDITOR_COPY and len(editorClip):
                        smallMessage(
                            eventPlayer,
                            editorLabel(L_COPIED - (len(editorClip) == 1)).replace(
                                # As text: a number put in as it is read -2147483648
                                atMark(0),
                                "{}".format(len(editorClip))
                            )
                        )
                        doneSound()
                    editorPage = -1
                elif repeatPage == EDITOR_COPY and pressedKey(
                    Button.SECONDARY_FIRE, KEY_SECONDARY
                ):
                    # Copy's Discard: out without copying, the clipboard back as it was
                    # (user, 2026-11-27: only Copy left it)
                    editorClip = clipBefore
                    smallMessage(eventPlayer, editorLabel(L_CANCELED))
                    doneSound()
                    editorPage = -1
                elif repeatPage == EDITOR_ROOT and (
                    pressedKey(Button.PRIMARY_FIRE, KEY_PRIMARY)
                    or pressedKey(Button.SECONDARY_FIRE, KEY_SECONDARY)
                ):
                    # Select's pick, one on (Secondary Fire) or back, which Find Grab
                    # takes next tick
                    grabCycleStep = (
                        pressedKey(Button.SECONDARY_FIRE, KEY_SECONDARY) * 2 - 1
                    )
                elif repeatPage == EDITOR_ROOT and pressedKey(
                    Button.ABILITY_2, KEY_ABILITY_2
                ):
                    # Select's pick deleted without selecting it first, as Select's
                    # Melee + Ability 2 (Delete Pick; user, 2026-11-25), then the pick
                    # follows the crosshair again, marked anew
                    if editorPlayer.editorHud[6]:
                        setEditorView()
                        deletePick()
                        grabCycle = -1
                        pickShown = 0
                    else:
                        refusedSound()
            elif eventPlayer.isHoldingButton(Button.INTERACT) and pressedKey(
                Button.PRIMARY_FIRE, KEY_PRIMARY
            ):
                setEditorView()
                # How far it is now: Find Grab keeps the pick it had while only the view moves,
                # with the distance from where it last changed (selectlab S4, 2026-11-25)
                editorGrab[2] = distance(editorEye, editorGrab[4])
                if repeatPage == EDITOR_ROOT and editorGrab[0] == GRAB_NEARBY_CP:
                    switchToNearbyCp()
                elif repeatPage == EDITOR_ROOT and isGrabHidden:
                    refusedSound()
                elif repeatPage == EDITOR_ROOT:
                    editorPage = EDITOR_GRABBING
                    doneSound()
                elif repeatPage == EDITOR_COPY:
                    # Copy: the goal orb, object, bot spot or ring picked (not a nearby
                    # CP's or a blank course's hidden one; user, 2026-11-26) goes on the
                    # clipboard, or off it if it's on it already (by where it is), marked
                    # meanwhile (a rose sphere, below). As in cps[i][5], from what Find Grab read of
                    # it: a bot spot's kind OBJECT_BOT (Find Grab's -1 for the rest). A
                    # ring is its CP, OBJECT_CP with its row, at its start: the end ring
                    # the CP it leads to (user, 2026-11-27: it refused end rings), so
                    # picked from either CP it's the same clipboard entry.
                    if editorGrab[0] < GRAB_NEARBY_CP and not isGrabHidden:
                        if editorGrab[0] <= GRAB_END:
                            editorScratch = cps[editorCp + editorGrab[0]]
                            editorScratch = [
                                editorScratch[0],
                                editorScratch[1],
                                OBJECT_CP,
                                editorScratch
                            ]
                        else:
                            editorScratch = [
                                editorGrab[4],
                                editorGrab[3],
                                editorGrab[5],
                                editorGrab[8]
                            ]
                        # Its rose sphere a little bigger than it (green's opposite, apart
                        # from Select's green pick; user, 2026-11-26), made or taken down
                        # alone: making them all again each time flashed them all, as a new
                        # effect grows in (user's video, 2026-11-27). Past Show Pick's in
                        # editorWheelIds ([9] on, in clipboard order), so Hide Wheel takes
                        # them down with the rest.
                        if editorScratch[0] in editorClip.map(lambda thing: thing[0]):
                            pasteAt = editorClip.map(lambda thing: thing[0]).index(
                                editorScratch[0]
                            )
                            destroyEffect(eventPlayer.editorWheelIds[9 + pasteAt])
                            del eventPlayer.editorWheelIds[9 + pasteAt]
                            del editorClip[pasteAt]
                        else:
                            editorClip.append([editorScratch])
                            createEffect(
                                editorPlayer,
                                Effect.SPHERE,
                                Color.ROSE,
                                editorScratch[0],
                                editorScratch[1] * 0.6 + 0.1,
                                EffectReeval.NONE
                            )
                            eventPlayer.editorWheelIds.append(getLastCreatedEntity())
                        doneSound()
                    else:
                        refusedSound()
                else:
                    # As if picked on its page, which Choose then repeats
                    editorPage = repeatPage
                    chooseOption()
                    editorPage = EDITOR_REPEAT
            setModeKeys()
            wait()
        allowAbility(Button.ABILITY_2)


def switchToNearbyCp():
    @Name "Switch To Nearby CP"

    # Select on a ring Show Nearby CPs draws (GRAB_NEARBY_CP): that CP becomes the current one,
    # with the host left where they are, so in Freemode, as they're off its ring (user,
    # 2026-11-21: just switch, no grab). Onto the last CP past the furthest cleared, it
    # disqualifies the run, as Next Checkpoint does.
    if isEditorOn:
        eventPlayer.isLoading = true
        if not eventPlayer.isInFreemode:
            freemodeInput()
        editorScratch = editorNearIdx[editorGrab[1]]
        if editorScratch == lastCp and eventPlayer.runFurthestCp < lastCp:
            eventPlayer.isRunLegit = false
        eventPlayer.runCurrentCp = editorScratch
        syncSpectatorCps()
        showCpNameplate()
        resetCpMistakes()
        loadCpData()
        setCpAbilities()
        eventPlayer.isLoading = false
        # The pick follows the crosshair again, now among the new CP's things
        grabCycle = -1
        doneSound()
