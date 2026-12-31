#!mainFile "../../main.opy"
#!rulePrefix "Hint Recorder"

# The editor's editorPick while a hint is saved, which can happen with the wheel open
# (Editor: Save Undo)
macro PICK_HINT = -5
# And while the route's goal orbs are saved (Record Goal Orbs)
macro PICK_ORBS = -6
# And while the Checkpoints page's Delete Hint deletes the CP's (Editor: Choose), past
# Copy's and Paste's picks
macro PICK_HINT_DELETE = -9

# The Goal Orb page's Record Goal Orbs, on or off (user, 2026-11-24): every CP the editor
# clears gets goal orbs along the route it rolled while Primary Fire had them on
# (isPlacingOrbs), in place of its own (none placed keeps them, Record Goal Orbs). Every
# global is taken, so it's assistedRunCount, which editor builds never use (as blankCps).
macro isRecordingOrbs = assistedRunCount


# Meanwhile Primary Fire only toggles that (Editor: Place Goal Orbs): it's held back for the
# editor, as it took the ball out of its roll and shot (user, 2026-11-25). Whatever gives it
# back (Controls: HUD Input, Editor: Wheel, Hold Mode Keys) leaves it held back meanwhile,
# and Record Goal Orbs gives it back as it turns off (givePrimaryBack).
macro isPrimaryHeldBack(PLAYER):
    (isEditorOn and isRecordingOrbs and PLAYER == editorPlayer)


# Where those goal orbs go, picked as the route is recorded: lobbyLook, which only the
# lobby uses, and editor builds have none
#!define hintRecordOrbs lobbyLook
# When its last point was, in a lobby-only variable too, as every player variable is taken
#!define hintRecordLast hudRows
# Whether a route's going, for the editor's HUD (Ready or Active), written only as it
# changes: reading the route itself, the HUD updated with every point
#!define isRouteActive hudAim
# How far apart, at least (user, 2026-11-24: 7.5 m, after trying 3 and 5), until a CP's
# EDITOR_OBJECT_SLOTS spread them out (Record Goal Orbs)
macro ORB_SPACING = 7.5


# The CP the hint recorder is on ([3]), and it with the one before and the one after, each at
# its number % 3 ([0] to [2]), in a lobby-only variable, as every player variable is taken
#!define hintRecordCp hudAimNext


# The one of those at SLOT
macro recordedCpAt(SLOT):
    (eventPlayer.runCurrentCp + (SLOT + 4 - eventPlayer.runCurrentCp % 3) % 3 - 1)


rule "Record Route":
    @Event eachPlayer
    @Condition isEditorOn == true
    # Turned on and off in the editor's wheel: Record Hints, or Record Goal Orbs, whose orbs
    # go along the same route
    @Condition (isRecordingHints or isRecordingOrbs) == true
    @Condition eventPlayer == editorPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not inLobby(eventPlayer)
    ) == true
    @Condition isFreePlay(eventPlayer) == false
    @Condition isSpectating(eventPlayer) == false
    # The last CP too while recording goal orbs, for the next CP's jump off it before that CP
    # exists (Missed Checkpoint places them; user, 2026-11-24)
    @Condition eventPlayer.runCurrentCp < lastCp + isRecordingOrbs

    if (
        eventPlayer.hintRecordCp[3] != eventPlayer.runCurrentCp
        or getTotalTimeElapsed() - eventPlayer.hintRecordLast > 0.3
        or (
            isInStartRing(eventPlayer, eventPlayer.getPosition())
            # In the start ring, reset (rooted), or at rest. Not just back in it: a route
            # can go out of the start ring, back through it, and end elsewhere (user,
            # 2026-11-25), and a failed attempt is reset anyway.
            and (
                eventPlayer.hasStatus(Status.ROOTED)
                # Back in an end ring on the start ring (a loop) is the route's end, which
                # the clear records, not a new route, and so is the finish's own ring once
                # left (Mistake: Missed Checkpoint; user, 2026-11-25)
                or not (
                    eventPlayer.cpData[12]
                    and (
                        isInEndRing(eventPlayer, eventPlayer.getPosition())
                        or eventPlayer.runCurrentCp >= lastCp
                    )
                )
                # Standing still, like Timer: Restart Checkpoint Timer: on the ground, slower
                # than STILL_SPEED, with no movement input. Without the speed, a route
                # passing back through at 18 m/s started over as it went from one key to
                # another (user, 2026-12-28). Not while grappling or jumping, which can start
                # a route without throttle.
                and eventPlayer.isOnGround()
                and eventPlayer.getSpeed() < STILL_SPEED
                and eventPlayer.getThrottle() == vect(0, 0, 0)
                and not eventPlayer.isFiringSecondaryFire()
                and not eventPlayer.isJumping()
            )
        )
    ):
        # Only as it changes, or the first time, not each time while standing in the ring
        if (
            eventPlayer.hintRecordCp[3] != eventPlayer.runCurrentCp
            or not eventPlayer.hintRecordCp[1]
        ):
            eventPlayer.hintRecordCp = [
                recordedCpAt(0),
                recordedCpAt(1),
                recordedCpAt(2),
                eventPlayer.runCurrentCp
            ]
        eventPlayer.hintRecording = [eventPlayer.getPosition()]
        if eventPlayer.isRouteActive:
            eventPlayer.isRouteActive = false
        eventPlayer.hintRecordTimes = [0]
        eventPlayer.hintRecordStart = getTotalTimeElapsed()
        eventPlayer.hintRecordActions = []
        eventPlayer.hintRecordAnchors = []
        eventPlayer.hintRecordOrbs = []
    elif len(eventPlayer.hintRecording) < 999:
        if not eventPlayer.isRouteActive:
            eventPlayer.isRouteActive = true
        eventPlayer.hintRecording.append(eventPlayer.getPosition())
        eventPlayer.hintRecordTimes.append(
            getTotalTimeElapsed() - eventPlayer.hintRecordStart
        )
        # Out of the start ring, which it has now left (Start Checkpoint Timer says so on
        # every CP but the finish)
        checkOffCp()
        if eventPlayer.isOffCp:
            eventPlayer.cpData[12] = true
            # A goal orb ORB_SPACING on from the last one (or the route's start), at the
            # ball's middle, 0.7 m up, where Grab Orb reaches from. Only while Primary Fire
            # has them on (isPlacingOrbs; user, 2026-11-25: a toggle, after holding it).
            if (
                isPlacingOrbs
                and distance(
                    eventPlayer.getPosition() + Vector.UP * 0.7,
                    (
                        eventPlayer.hintRecordOrbs.last()
                        if len(eventPlayer.hintRecordOrbs)
                        else eventPlayer.hintRecording[0]
                    )
                )
                >= ORB_SPACING
            ):
                eventPlayer.hintRecordOrbs.append(
                    eventPlayer.getPosition() + Vector.UP * 0.7
                )
    eventPlayer.hintRecordLast = getTotalTimeElapsed()
    wait(0.1)
    if RULE_CONDITION:
        loop()


rule "Record Grapple":
    @Event eachPlayer
    @Condition isEditorOn == true
    @Condition eventPlayer == editorPlayer
    @Condition eventPlayer.isFiringSecondaryFire() == true

    eventPlayer.hintActionStarts[1] = getTotalTimeElapsed()
    eventPlayer.hintGrappleAnchor = raycast(
        eventPlayer.getEyePosition(),
        eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * 20,
        null,
        getAllPlayers(),
        false
    ).getHitPosition()
    waitUntil(not eventPlayer.isFiringSecondaryFire(), Math.INFINITY)
    if eventPlayer.hintActionStarts[1]:
        eventPlayer.hintRecordActions.append(
            vect(eventPlayer.hintActionStarts[1], getTotalTimeElapsed(), 1)
        )
        eventPlayer.hintRecordAnchors.append(eventPlayer.hintGrappleAnchor)
        eventPlayer.hintActionStarts[1] = 0


rule "Record Piledrive":
    @Event eachPlayer
    @Condition isEditorOn == true
    @Condition eventPlayer == editorPlayer
    @Condition eventPlayer.cpData[15] == true

    eventPlayer.hintActionStarts[2] = getTotalTimeElapsed()
    waitUntil(not eventPlayer.cpData[15], Math.INFINITY)
    if eventPlayer.hintActionStarts[2]:
        eventPlayer.hintRecordActions.append(
            vect(eventPlayer.hintActionStarts[2], getTotalTimeElapsed(), 2)
        )
        eventPlayer.hintRecordAnchors.append(0)
        eventPlayer.hintActionStarts[2] = 0


rule "Record Jump":
    @Event eachPlayer
    @Condition isEditorOn == true
    @Condition eventPlayer == editorPlayer
    @Condition eventPlayer.isJumping() == true

    eventPlayer.hintRecordActions.append(
        vect(getTotalTimeElapsed(), getTotalTimeElapsed() + 0.25, 4)
    )
    eventPlayer.hintRecordAnchors.append(0)


def saveHintRoute():
    @Name "Save Route"

    # Wrapped so builds without +editor leave the subroutine out entirely
    if isEditorOn:
        if not len(eventPlayer.hintRecording) or not isInStartRing(
            eventPlayer, eventPlayer.hintRecording[0]
        ):
            return
        # A hint saved is an edit Undo can take back (Editor: Save Undo). Its message says
        # so even with the wheel open or Grab holding something: the wheel looks again
        # before its next pick.
        if hintScratch[eventPlayer.runCurrentCp] < 0:
            hintScratch[eventPlayer.runCurrentCp] = max(
                len(hintRoutes), sorted(hintScratch).last() + 1
            )
        # Hint Saved goes out a tick before the route globals and Undo's copy of them are
        # written, though it reads nothing they'd make late (sayRecorded)
        sayHintSaved()
        wait()
        # Save Undo's message names the CP from editorCp (Record Goal Orbs sets it too)
        editorCp = eventPlayer.runCurrentCp
        editorPick = PICK_HINT
        saveUndo()
        editorPick = -1
        eventPlayer.hintRecording.append(eventPlayer.getPosition())
        eventPlayer.hintRecordTimes.append(
            getTotalTimeElapsed() - eventPlayer.hintRecordStart
        )
        if eventPlayer.hintActionStarts[1]:
            eventPlayer.hintRecordActions.append(
                vect(eventPlayer.hintActionStarts[1], getTotalTimeElapsed(), 1)
            )
            eventPlayer.hintRecordAnchors.append(eventPlayer.hintGrappleAnchor)
            eventPlayer.hintActionStarts[1] = 0
        if eventPlayer.hintActionStarts[2]:
            eventPlayer.hintRecordActions.append(
                vect(eventPlayer.hintActionStarts[2], getTotalTimeElapsed(), 2)
            )
            eventPlayer.hintRecordAnchors.append(0)
            eventPlayer.hintActionStarts[2] = 0
        hintRoutes[hintCp(eventPlayer.runCurrentCp)] = eventPlayer.hintRecording
        hintTimes[hintCp(eventPlayer.runCurrentCp)] = eventPlayer.hintRecordTimes
        hintActions[hintCp(eventPlayer.runCurrentCp)] = (
            eventPlayer.hintRecordActions.map(
                lambda span: vect(
                    max(0, span.x - eventPlayer.hintRecordStart),
                    span.y - eventPlayer.hintRecordStart,
                    span.z
                )
            )
        )
        hintAnchors[hintCp(eventPlayer.runCurrentCp)] = eventPlayer.hintRecordAnchors
        countHints()
