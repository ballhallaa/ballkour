#!mainFile "../../main.opy"
#!rulePrefix "Course Maker"

# The CP or hint an Undo or Redo step is on (Undo or Redo): hudBoxTop, which only the lobby
# uses, and course maker builds have none
macro stepCp = hudBoxTop

# Undo and Redo: each edit's step (Save Undo), and taking it back or doing it again


# sayLater's message (Course Maker), with Undo's or Redo's word before it (stepSaidAs)
def sayStep():
    @Name "Say Step"

    if isEditorOn:
        # See sayLater: 0.25 s and 0.5 s were still sometimes wrong after a hint save. From
        # the last edit: one more meanwhile starts the 1 s over.
        waitUntil(getTotalTimeElapsed() >= stepSaidAt + 1, Math.INFINITY)
        # Undo's and Redo's words have the step's at their @0, so without one it's only that
        smallMessage(
            eventPlayer,
            (
                editorSays(L_UNDONE - 1 + stepSaidAs) if stepSaidAs else atMark(0)
            ).replace(atMark(0), stepMessage(stepSaid))
        )
        if stepSaidToo >= 0:
            smallMessage(eventPlayer, stepMessage(stepSaidToo))


# A hint's step: saved (the hint recorder's) or deleted (Delete Hint)
macro hintStepLabel = L_HINT_SAVED if editorPick == PICK_HINT else L_HINT_DELETE


# Save Route's message, said before it saves (see there)
def sayHintSaved():
    @Name "Say Hint Saved"

    if isEditorOn:
        sayRecorded(L_HINT_SAVED)


def saveUndo():
    @Name "Save Undo"

    # Before an edit, what it's about to change goes on Undo's stack, as many as UNDO_STEPS,
    # and Redo's is cleared, as when editing text. Only what the edit changes (STEP_*):
    # copying everything, hints included, for each edit made the game fall further behind
    # with every edit and closed the server (the paraiso-lab-no-undo lab, 2026-11-19), and so
    # did a copy of every CP for Add CP and Delete CP (their CP count fell seconds
    # behind, 2026-11-19 labs).
    if isEditorOn:
        # Show Nearby CPs checks its drawn CPs for changes after this
        editorNearIds[1] = NEAR_EDITED
        # The label for the step, worked out once (editLabel is a macro) and kept in
        # editorRedo, which is cleared below anyway. Delete Hint's, and Add CP's on the CP it
        # adds, by their own.
        editorRedo = editLabel() + UNDO_CP * editorCp + UNDO_NOUN * grabNoun()
        if editorPick == PICK_HINT_DELETE:
            editorRedo = L_HINT_DELETE + UNDO_CP * editorCp
        elif editorPage == EDITOR_START and editorItems[editorPick] == L_CP_ADD:
            editorRedo = L_CP_ADD_NAME + UNDO_CP * (editorCp + 1)
        # A hint's is said a tick ahead (Say Hint Saved)
        if editorPick != PICK_HINT:
            sayLater(editorRedo, 0)
        doneSound()
        if editorPick == PICK_HINT or editorPick == PICK_HINT_DELETE:
            # Logged again after it, hint and all (Live Edits)
            liveMark(eventPlayer.runCurrentCp, eventPlayer.runCurrentCp, true)
            # The CP's hint as it was
            editorUndo[len(editorUndo)] = [
                STEP_HINT,
                hintStepLabel + UNDO_CP * eventPlayer.runCurrentCp,
                hintCp(eventPlayer.runCurrentCp),
                hintRoutes[hintCp(eventPlayer.runCurrentCp)],
                hintTimes[hintCp(eventPlayer.runCurrentCp)],
                hintActions[hintCp(eventPlayer.runCurrentCp)],
                hintAnchors[hintCp(eventPlayer.runCurrentCp)]
            ]
        elif editorPage == EDITOR_START and editorItems[editorPick] == L_CP_ADD:
            # [STEP_ADD_DELETE, label, unused (was its DEDs), where the CP comes in, the CP
            # before it, the CP, its hint's place (hintCp), the hint's place of the CP before
            # it, joined to the step before it (a paste's, pasteJoin)]
            editorUndo[len(editorUndo)] = [
                STEP_ADD_DELETE,
                L_CP_ADD_NAME + UNDO_CP * (editorCp + 1),
                [],
                editorCp + 1,
                cps[editorCp],
                editorScratch,
                -1,
                hintScratch[editorCp],
                pasteJoin
            ]
            # Its jump goes to the new CP now (Add Checkpoint), and those past it move up
            reloadOthersOn(editorCp, editorCp)
        elif editorPage == EDITOR_START and editorItems[editorPick] == L_CP_DELETE:
            editorUndo[len(editorUndo)] = [
                STEP_ADD_DELETE,
                L_CP_DELETE_NAME + UNDO_CP * editorCp,
                [],
                editorCp,
                cps[editorCp - 1] if editorCp > 0 else 0,
                cps[editorCp],
                hintScratch[editorCp],
                # Delete on the last CP drops the hint of the CP before it (Delete
                # Checkpoint)
                hintScratch[editorCp - 1] if editorCp > 0 else -1
            ]
            # Theirs is the next CP now, or the CP before jumps to it
            reloadOthersOn(editorCp - 1, editorCp)
        else:
            # The CP, and the one before it, whose jump Move Starting Point can move. For
            # Select's end ring, the CP and the one after it, whose start takes its size
            # when it's on that start (Drop Grab).
            cpOrbScratch = editorCp + (
                editorPage == EDITOR_GRABBING and editorGrab[0] == GRAB_END
            )
            editorUndo[len(editorUndo)] = [
                STEP_CP,
                editorRedo,
                cpOrbScratch,
                cps[cpOrbScratch - 1] if cpOrbScratch > 0 else 0,
                cps[cpOrbScratch]
            ]
            # The same two CPs, for everyone on them
            reloadOthersOn(cpOrbScratch - 1, cpOrbScratch)
        if len(editorUndo) > UNDO_STEPS:
            del editorUndo[0]
        editorRedo = []


def stepEdits():
    @Name "Undo or Redo"

    # Undo (editorPick PICK_UNDO) or Redo: the newest step on its stack comes back, and what
    # it swapped out goes in its place, so the step moves to the other stack and can come back
    # again. Each keeps the edit's label ([1]), so both say which edit they took back or did
    # again.
    if isEditorOn:
        editorNearIds[1] = NEAR_EDITED
        # Which, branched on here: the message would read editorPick late, after the wheel
        # has moved it with the aim
        if editorPick == PICK_REDO and not len(editorRedo):
            smallMessage(eventPlayer, editorSays(L_NOTHING_UNDO + 1))
            refusedSound()
            return
        if editorPick != PICK_REDO and not len(editorUndo):
            smallMessage(eventPlayer, editorSays(L_NOTHING_UNDO))
            refusedSound()
            return
        # Said from the step's label, read here before it moves to the other stack (Say Step)
        sayLater(
            (editorRedo if editorPick == PICK_REDO else editorUndo).last()[1],
            1 + (editorPick == PICK_REDO)
        )
        doneSound()
        # A paste's steps (pasteJoin) all at once (user, 2026-11-27): Undo goes on while the
        # step it took back was joined to the one before it, Redo while the next one is
        while true:
            if editorPick == PICK_UNDO:
                editorScratch = editorUndo.last()
                del editorUndo[len(editorUndo) - 1]
            else:
                editorScratch = editorRedo.last()
                del editorRedo[len(editorRedo) - 1]
            # The CP or hint the step is on, read once (its [3] for Add CP and Delete CP, else its
            # [2]), as each read of the slot cost 5 elements: −~100 (2026-11-24)
            stepCp = editorScratch[2 + (editorScratch[0] == STEP_ADD_DELETE)]
            if editorScratch[0] == STEP_CP:
                cpOrbScratch = [cps[stepCp - 1] if stepCp > 0 else 0, cps[stepCp]]
                if stepCp > 0:
                    cps[stepCp - 1] = editorScratch[3]
                cps[stepCp] = editorScratch[4]
                editorScratch[3] = cpOrbScratch[0]
                editorScratch[4] = cpOrbScratch[1]
                # For everyone on them too (Save Undo)
                reloadOthersOn(stepCp - 1, stepCp)
                # A blank course's start or finish (Checkpoint Option): how far along it was
                if len(editorScratch) > 5:
                    cpOrbScratch = blankCps
                    blankCps = editorScratch[5]
                    editorScratch[5] = cpOrbScratch
                # Delete on the last two CPs (Delete Checkpoint): their hints too
                if len(editorScratch) > 6:
                    cpOrbScratch = hintScratch
                    hintScratch = editorScratch[6]
                    editorScratch[6] = cpOrbScratch
                    countHints()
            elif editorScratch[0] == STEP_HINT:
                cpOrbScratch = [
                    hintRoutes[stepCp],
                    hintTimes[stepCp],
                    hintActions[stepCp],
                    hintAnchors[stepCp]
                ]
                hintRoutes[stepCp] = editorScratch[3]
                hintTimes[stepCp] = editorScratch[4]
                hintActions[stepCp] = editorScratch[5]
                hintAnchors[stepCp] = editorScratch[6]
                editorScratch[3] = cpOrbScratch[0]
                editorScratch[4] = cpOrbScratch[1]
                editorScratch[5] = cpOrbScratch[2]
                editorScratch[6] = cpOrbScratch[3]
            else:
                # Add CP or Delete CP: the CP at stepCp comes back in (Undo of a
                # delete, Redo of an add) or goes out again, and the CP before it swaps its jump
                # and its hint's place
                if stepCp > 0:
                    cpOrbScratch = cps[stepCp - 1]
                    cps[stepCp - 1] = editorScratch[4]
                    editorScratch[4] = cpOrbScratch
                    cpOrbScratch = hintScratch[stepCp - 1]
                    hintScratch[stepCp - 1] = editorScratch[7]
                    editorScratch[7] = cpOrbScratch
                if (editorScratch[1] % UNDO_CP == L_CP_ADD_NAME) == (
                    editorPick == PICK_REDO
                ):
                    reloadOthersOn(stepCp - 1, stepCp - 1)
                    cps = (
                        cps.slice(0, stepCp)
                        .concat([editorScratch[5]])
                        .concat(cps.slice(stepCp, Math.INFINITY))
                    )
                    lastCp++
                    shiftCpsPast(stepCp - 1, 1)
                    hintScratch = (
                        hintScratch.slice(0, stepCp)
                        .concat([editorScratch[6]])
                        .concat(hintScratch.slice(stepCp, Math.INFINITY))
                    )
                else:
                    reloadOthersOn(stepCp - 1, stepCp)
                    cps = cps.slice(0, stepCp).concat(
                        cps.slice(stepCp + 1, Math.INFINITY)
                    )
                    lastCp--
                    shiftCpsPast(stepCp, -1)
                    editorScratch[6] = hintScratch[stepCp]
                    del hintScratch[stepCp]
            # Logged again after it, hints and all (Live Edits): a hint's step, its CP, by its
            # hint's place, and the CPs of the others, which Reload Others marked, may bring a
            # CP back with its hint
            if editorScratch[0] == STEP_HINT:
                liveMark(hintScratch.index(stepCp), hintScratch.index(stepCp), true)
            liveHints = true
            if editorPick == PICK_UNDO:
                editorRedo[len(editorRedo)] = editorScratch
            else:
                editorUndo[len(editorUndo)] = editorScratch
            # The host plays their CP as it is now, and the Abilities page shows its abilities
            eventPlayer.runCurrentCp = min(eventPlayer.runCurrentCp, lastCp)
            editorCp = eventPlayer.runCurrentCp
            countHints()
            loadCpData()
            # A CP's colors Undo or Redo brought back, for everyone (resyncCpColors). Only for
            # those, as the resync restarts a hint playing (Hints: Playback).
            if editorScratch[1] % UNDO_CP == L_COLORS:
                resyncCpColors()
            setCpAbilities()
            # Orbs or objects Undo or Redo brings back may need their effects
            addEffectSlots()
            # The open page shows what Undo or Redo brought back: the Abilities page's states, the
            # Objects page's Remove pick
            loadWheelPage()
            throttleCpEdit()
            if not (
                (editorScratch[8] and len(editorUndo))
                if editorPick == PICK_UNDO
                else (len(editorRedo) and editorRedo.last()[8])
            ):
                break


# The wheel's Undo and Redo show gray with nothing to take back or do again (Wheel's texts),
# by their stacks' sizes, kept here as they change
rule "Count Steps":
    @Condition isEditorOn == true
    @Condition editorCounts[2] != len(editorUndo) or editorCounts[3] != len(editorRedo)

    editorCounts[2] = len(editorUndo)
    editorCounts[3] = len(editorRedo)
    # Edge-triggered: two changes in one tick need a second look
    wait()
    if RULE_CONDITION:
        loop()
