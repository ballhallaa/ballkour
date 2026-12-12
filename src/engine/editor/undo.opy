#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# The CP or hint an Undo or Redo step is on (Undo or Redo): hudBoxTop, which only the lobby
# uses, and editor builds have none
macro stepCp = hudBoxTop
# The step Say Step says (Save Undo): hudPageTopRunsText, which only the lobby's HUD page
# uses, and editor builds have none
macro stepSaid = hudPageTopRunsText

# Undo and Redo: each edit's step (Save Undo), and taking it back or doing it again


# A step's message, said a tick after Save Undo from the step it put on Undo's stack (its
# label, CP and noun, as Undo says it). A message reads its variables late, so said at
# once, one worked out from what the edit set just now read the page and pick from before
# (user, 2026-11-23: resizing CP 7's end ring said "Export Course (CP 7)"), and it took a
# message per label and noun, ~1,000 elements (2026-11-24 trim). A tick later wasn't always
# enough: placing an anti-orb said the hint recorded before it (user, 2026-11-24), so 0.1 s
# (user's pick). Two saves in that time say the last one's. It reads the step from
# stepSaid, one number: a player's copy of editorUndo, which holds whole CPs, can still lack
# the step 0.1 s later, and placing a bounce pad on CP 8 said "(CP 0)" (user, 2026-11-28).
def sayStep():
    @Name "Say Step"

    wait(0.1)
    smallMessage(
        eventPlayer,
        editorSaysNounOnCp(
            stepSaid % UNDO_CP,
            floor(stepSaid / UNDO_NOUN),
            floor(stepSaid / UNDO_CP) % (UNDO_NOUN / UNDO_CP)
        )
    )


# A hint's step: saved (the hint recorder's) or deleted (Delete Hint). Only for the undo
# step, which the server keeps: a message reads editorPick late, once it's -1 again
macro hintStepLabel = L_HINT_SAVED if editorPick == PICK_HINT else L_HINT_DELETE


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
        # editorRedo, which is cleared below anyway
        editorRedo = editLabel() + UNDO_CP * editorCp + UNDO_NOUN * grabNoun()
        # What was done is said from its step (Say Step), but a hint's and recorded goal
        # orbs', which a clear can save both of in one tick, are said now by constant labels,
        # and so is Delete Hint (Choose). Their CP is editorCp, set before: the message is
        # read late, after the clear has moved runCurrentCp on, and a label picked from
        # editorPick read it as -1 (Hint Saved said "Delete Hint (CP 15)" for CP 14, user,
        # 2026-12-12)
        if editorPick == PICK_HINT:
            smallMessage(eventPlayer, editorSaysOnCp(L_HINT_SAVED, editorCp))
        elif editorPick == PICK_HINT_DELETE:
            smallMessage(eventPlayer, editorSaysOnCp(L_HINT_DELETE, editorCp))
        elif editorPick == PICK_ORBS:
            smallMessage(eventPlayer, editorSaysOnCp(L_ORBS_RECORDED, editorCp))
        elif editorPage == EDITOR_START and editorItems[editorPick] == L_CP_ADD:
            # Add CP too: it rewrites every CP that tick, so a tick later the game's copy of
            # the stack can still lack the step, and Say Step said "(CP 0)" for the first
            # edit after a restart (user, 2026-11-24). editorCp was set before the press.
            smallMessage(eventPlayer, editorSaysOnCp(L_CP_ADD_NAME, editorCp + 1))
        elif editorPage == EDITOR_START and editorItems[editorPick] == L_CP_DELETE:
            # Delete CP too, which rewrites every CP the same way: Say Step said just
            # "(CP 80)", without its label (user, 2026-11-25)
            smallMessage(eventPlayer, editorSaysOnCp(L_CP_DELETE_NAME, editorCp))
        else:
            stepSaid = editorRedo
            startRule(sayStep, AsyncBehavior.NOOP)
        doneSound()
        if editorPick == PICK_HINT or editorPick == PICK_HINT_DELETE:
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


# Primary Fire back for PLAYER as Record Goal Orbs turns off (isPrimaryHeldBack), unless
# the wheel, Grab, repeat mode or the Controls list (Ultimate) hold it, which each give it
# back as they close
macro givePrimaryBack(PLAYER):
    if editorPage == -1 and not PLAYER.isHoldingButton(Button.ULTIMATE):
        PLAYER.allowButton(Button.PRIMARY_FIRE)


def recordGoalOrbs():
    @Name "Record Goal Orbs"

    # A clear with Record Goal Orbs on (Completion): the CP's goal orbs become those the route
    # rolled picked (Record Route), one Undo step. Not one in the end ring, where the clear
    # lands, and not for a route that didn't start in the CP's own ring, as a hint isn't.
    if isEditorOn:
        # One CP's worth, saved or not, then it turns itself off, but not in Practice Mode,
        # whose clears replay the same CP (user, 2026-11-24), nor on the finish, whose
        # landings do, until the editor leaves it (Record Goal Orbs Off the Finish)
        if not eventPlayer.isInPracticeMode and eventPlayer.runCurrentCp < lastCp:
            isRecordingOrbs = false
            givePrimaryBack(eventPlayer)
        if (
            len(eventPlayer.hintRecording) == 0
            or distance(eventPlayer.hintRecording[0], eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            return
        editorScratch = eventPlayer.hintRecordOrbs.filter(
            lambda orb: distance(orb - Vector.UP * 0.7, eventPlayer.cpData[7])
            > eventPlayer.cpData[8]
        )
        if len(editorScratch) == 0:
            return
        # Before cpOrbScratch, which Save Undo uses as its own scratch: set after it, the
        # undo step's CP number landed in the CP's things as an object (user's export,
        # 2026-11-25: "object 52 0 0 0 52", which broke the import)
        editorCp = eventPlayer.runCurrentCp
        editorPick = PICK_ORBS
        saveUndo()
        editorPick = -1
        # The CP's objects stay, after the orbs (cps[i][5]), and the orbs get what's left of
        # what a CP holds (EDITOR_OBJECT_SLOTS): more, spread evenly along them, first one kept
        cpOrbScratch = (
            cps[eventPlayer.runCurrentCp][5] if cps[eventPlayer.runCurrentCp][5] else []
        ).filter(lambda thing: thing[2] != OBJECT_ORB)
        if len(editorScratch) > EDITOR_OBJECT_SLOTS - len(cpOrbScratch):
            editorScratch = editorScratch.filter(
                lambda orb, i: floor(
                    i * (EDITOR_OBJECT_SLOTS - len(cpOrbScratch)) / len(editorScratch)
                )
                > floor(
                    (i - 1)
                    * (EDITOR_OBJECT_SLOTS - len(cpOrbScratch))
                    / len(editorScratch)
                )
            )
        # Its orb mask, as Load Data works it out
        eventPlayer.cpData[6] = 2 ** len(editorScratch) - 1
        # At its page's Orb Size (user, 2026-11-24: their own, not the Defaults page's)
        editorScratch = editorScratch.map(
            lambda orb: [
                orb,
                editorSettings[SET_REC_ORB],
                OBJECT_ORB,
                editorSettings[SET_REC_ORB]
            ]
        ).concat(cpOrbScratch)
        setCpSlot(5, editorScratch if len(editorScratch) > 0 else null)
        # And in the editor's own copy, which Practice Mode's clears and the finish's
        # landings replay without loading the CP again: the old orbs came back there (user,
        # 2026-11-24). Only the orbs, as loading it would reset Practice Mode's paused split.
        eventPlayer.cpData[5] = editorScratch
        eventPlayer.viewCpData[5] = editorScratch
        addEffectSlots()


# Record Goal Orbs stays on while the editor is on the finish, where each landing records the
# jump off it again (Mistake: Missed Checkpoint), and turns off once they leave it, Add CP
# moving the finish past them included (user, 2026-11-24). A global rule, as eachPlayer ones
# are full (workshop-eachplayer-rule-budget).
rule "Record Goal Orbs Off the Finish":
    @Condition isEditorOn == true
    @Condition isRecordingOrbs == true
    @Condition editorPlayer.runCurrentCp >= lastCp

    waitUntil(editorPlayer.runCurrentCp < lastCp, Math.INFINITY)
    isRecordingOrbs = false
    givePrimaryBack(editorPlayer)


# With Record Goal Orbs on, Primary Fire turns goal orbs along the route on (Record Route)
# and off again (user, 2026-11-25: a toggle, after holding it). With the wheel closed and
# not in Grab or repeat mode, whose picks it is. A global rule, like the one above.
rule "Place Goal Orbs":
    @Condition isEditorOn == true
    @Condition isRecordingOrbs == true
    @Condition editorPage == -1
    @Condition editorPlayer.isHoldingButton(Button.PRIMARY_FIRE) == true

    # Not with Ultimate (Prev. CP, Prev. Language), as it goes down: in a condition, letting
    # go of Ultimate first would have toggled it
    if editorPlayer.isHoldingButton(Button.ULTIMATE):
        return
    isPlacingOrbs = not isPlacingOrbs
    # A fixed label each way, like Record Goal Orbs
    if isPlacingOrbs:
        smallMessage(editorPlayer, editorSays(L_ORB_PLACE_OFF + 1))
    else:
        smallMessage(editorPlayer, editorSays(L_ORB_PLACE_OFF))


def stepEdits():
    @Name "Undo or Redo"

    # Undo (editorPick PICK_UNDO) or Redo: the newest step on its stack comes back, and what
    # it swapped out goes in its place, so the step moves to the other stack and can come back
    # again. Each keeps the edit's label ([1]), so both say which edit they took back or did
    # again.
    if isEditorOn:
        editorNearIds[1] = NEAR_EDITED
        if len(editorRedo if editorPick == PICK_REDO else editorUndo) == 0:
            smallMessage(
                eventPlayer, editorSays(L_NOTHING_UNDO + (editorPick == PICK_REDO))
            )
            refusedSound()
            return
        # Said from the stack before it changes, as the game already has it (Save Undo). The
        # step's label read once, mapping over a one-item array of it (2026-11-26 trim).
        smallMessage(
            eventPlayer,
            editorSays(L_UNDONE + (editorPick == PICK_REDO)).replace(
                atMark(0),
                [(editorRedo if editorPick == PICK_REDO else editorUndo).last()[1]].map(
                    lambda step: editorSaysNounOnCp(
                        step % UNDO_CP,
                        floor(step / UNDO_NOUN),
                        floor(step / UNDO_CP) % (UNDO_NOUN / UNDO_CP)
                    )
                )[0]
            )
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
