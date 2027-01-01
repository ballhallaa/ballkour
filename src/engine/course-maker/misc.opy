#!mainFile "../../main.opy"
#!rulePrefix "Course Maker"

# The first page's Show Nearby CPs (Choose turns it on and off). Its Server Load and
# Location went to fit 250 CPs, and Out of Bounds for more CPs (user, 2026-11-27).


# Where CP JUMP_CP's jump lands: its end ring, or its own location on the last CP. The Of
# forms take the CP's data (CP_DATA, cps[JUMP_CP]) already read.
macro nearLandingOf(CP_DATA, JUMP_CP):
    (CP_DATA[7] if JUMP_CP < lastCp else CP_DATA[0])


macro nearLanding(JUMP_CP):
    nearLandingOf(cps[JUMP_CP], JUMP_CP)


# Whether CP JUMP_CP's end ring is its own, away from the next CP's ring (hasOwnEnd), which
# Show Nearby CPs then draws too
macro nearOwnEndOf(CP_DATA, JUMP_CP):
    (JUMP_CP < lastCp and distance(CP_DATA[7], cps[JUMP_CP + 1][0]) > ROUTE_SAME_SPOT)


macro nearOwnEnd(JUMP_CP):
    nearOwnEndOf(cps[JUMP_CP], JUMP_CP)


# Whether the CP drawn at STALE_AT (its index in editorNearIdx) changed since: moved, resized, or deleted
macro nearStale(STALE_AT):
    (
        editorNearCps[STALE_AT][0] != cps[editorNearIdx[STALE_AT]][0]
        or editorNearCps[STALE_AT][1] != cps[editorNearIdx[STALE_AT]][1]
        or editorNearCps[STALE_AT][2] != nearLanding(editorNearIdx[STALE_AT])
        or editorNearCps[STALE_AT][3] != cps[editorNearIdx[STALE_AT]][8]
        or editorNearCps[STALE_AT][4] != nearOwnEnd(editorNearIdx[STALE_AT])
    )


rule "Sync Nearby CPs":
    @Condition isEditorOn == true
    @Condition (isShowingNearCps or len(editorNearIdx) > 0) == true

    # Two queues, made at each sort: editorNearPick, the CPs to draw (nearest first,
    # then the changed ones to draw again), and editorNearNext, the drawn ones to take down.
    # Each tick only reads the front of one: it draws while there's room, and at NEAR_CPS
    # takes one down first (user, 2026-11-22: filtering the whole queue every tick to pick
    # the next one closed the server flying around 250 CPs)
    # The drawn CP to take down this tick, by its place in editorNearIdx (-1 for none): one
    # take-down below for both queues, as each copy of it cost ~100 elements
    editorNearAt = -1
    if len(editorNearPick) and (
        len(editorNearIdx) < NEAR_CPS or not len(editorNearNext)
    ):
        if editorNearPick[0] in editorNearIdx:
            # Changed since it was drawn: take it down now, and draw it again next tick
            editorNearAt = editorNearIdx.index(editorNearPick[0])
        else:
            # The next CP to draw, unless it's past the last CP (deleted since)
            if editorNearPick[0] <= lastCp:
                # Its data, read once (the course maker's scratch, as nothing here waits)
                editorScratch = cps[editorNearPick[0]]
                createEffect(
                    editorPlayer,
                    Effect.RING,
                    Color.GRAY,
                    editorScratch[0],
                    editorScratch[1],
                    EffectReeval.VISIBILITY
                )
                editorNearIds.append(getLastCreatedEntity())
                createBeam(
                    editorPlayer,
                    Beam.GOOD,
                    editorScratch[0] + Vector.UP,
                    nearLandingOf(editorScratch, editorNearPick[0]) + Vector.UP,
                    Color.GRAY,
                    EffectReeval.VISIBILITY
                )
                editorNearIds.append(getLastCreatedEntity())
                # Its own end ring, or null in its place
                if nearOwnEndOf(editorScratch, editorNearPick[0]):
                    createEffect(
                        editorPlayer,
                        Effect.RING,
                        Color.GRAY,
                        editorScratch[7],
                        editorScratch[8],
                        EffectReeval.VISIBILITY
                    )
                    editorNearIds.append(getLastCreatedEntity())
                else:
                    editorNearIds.append(null)
                # Its number, just above its ring's middle, so each CP has 4 ids (user,
                # 2026-11-26)
                createInWorldText(
                    editorPlayer,
                    "CP {}".format(editorNearPick[0]),
                    editorScratch[0] + Vector.UP,
                    NEAR_TEXT_SIZE,
                    Clip.NONE,
                    WorldTextReeval.VISIBILITY,
                    Color.WHITE
                )
                editorNearIds.append(getLastCreatedText())
                editorNearCps.append(
                    [
                        [
                            editorScratch[0],
                            editorScratch[1],
                            nearLandingOf(editorScratch, editorNearPick[0]),
                            editorScratch[8],
                            nearOwnEndOf(editorScratch, editorNearPick[0])
                        ]
                    ]
                )
                editorNearIdx.append(editorNearPick[0])
            del editorNearPick[0]
    elif len(editorNearNext):
        # The next drawn CP to take down, if it's still drawn (index() is -1 if not)
        editorNearAt = editorNearIdx.index(editorNearNext[0])
        del editorNearNext[0]
    elif (
        len(editorNearIds) < 3
        or distance(editorPlayer.getPosition(), editorNearIds[0]) > NEAR_MOVE
        or editorNearIds[1] != editorPlayer.runCurrentCp
        or editorNearIds[2] != lastCp
        or not isShowingNearCps
        or blankCps
    ):
        # Moved, switched CP, added or deleted one, or turned off: sort again. The
        # first 3 ids are where it sorted, the CP it was on (-1 when off, so turning
        # it on sorts), and the last CP (user, 2026-11-22: sorting 250 CPs every
        # NEAR_REFRESH held the server at 255% standing still)
        editorNearIds[0] = editorPlayer.getPosition()
        editorNearIds[2] = lastCp
        # Which CPs it should draw now (none while it's off or the course is blank), then
        # the drawn ones that aren't among them, then the near ones not drawn and the
        # changed ones to draw again. Each list checks a CP by its own index: looking each
        # near CP up in the drawn list inside the changed check (index() per field) closed
        # the server flying around 250 CPs (user, 2026-11-22)
        editorNearPick = (
            # Each CP as (distance, index) in one pass, so the sort reads no cps
            sorted(
                cps.map(
                    lambda cp, i: vect(
                        distance(editorPlayer.getPosition(), cp[0]), i, 0
                    )
                ).filter(lambda entry: entry.y != editorPlayer.runCurrentCp),
                lambda entry: entry.x
            )
            .slice(0, NEAR_CPS)
            .map(lambda entry: entry.y)
            if isShowingNearCps and not blankCps
            else []
        )
        editorNearNext = editorNearIdx.filter(
            lambda cpIndex: cpIndex not in editorNearPick
        )
        # The drawn ones are only checked for changes after an edit (NEAR_EDITED, from Save
        # Undo or Undo/Redo): checking them every NEAR_REFRESH held the server at 255%
        # standing still, even with 20 drawn (user, 2026-11-22)
        if editorNearIds[1] == NEAR_EDITED:
            editorNearPick = editorNearPick.filter(
                lambda cpIndex: cpIndex not in editorNearIdx
            ).concat(
                editorNearIdx.map(lambda cpIndex, i: i)
                .filter(lambda i: editorNearIdx[i] in editorNearPick and nearStale(i))
                .map(lambda i: editorNearIdx[i])
            )
        else:
            editorNearPick = editorNearPick.filter(
                lambda cpIndex: cpIndex not in editorNearIdx
            )
        editorNearIds[1] = (
            editorPlayer.runCurrentCp if isShowingNearCps and not blankCps else -1
        )
        wait(NEAR_REFRESH)
    else:
        # Standing still with nothing edited: nothing to do
        wait(NEAR_REFRESH)
    # The drawn CP's rings, beam, and number down: its 4 ids (the end ring's null without
    # one), its copy, and its index
    if editorNearAt >= 0:
        destroyEffect(editorNearIds[editorNearAt * 4 + 3])
        destroyEffect(editorNearIds[editorNearAt * 4 + 4])
        if editorNearIds[editorNearAt * 4 + 5] != null:
            destroyEffect(editorNearIds[editorNearAt * 4 + 5])
        destroyInWorldText(editorNearIds[editorNearAt * 4 + 6])
        del editorNearIds[editorNearAt * 4 + 3]
        del editorNearIds[editorNearAt * 4 + 3]
        del editorNearIds[editorNearAt * 4 + 3]
        del editorNearIds[editorNearAt * 4 + 3]
        del editorNearCps[editorNearAt]
        del editorNearIdx[editorNearAt]
    wait()
    if RULE_CONDITION:
        loop()
