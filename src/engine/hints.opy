#!mainFile "../main.opy"
#!rulePrefix "Hints"


# One symbol of a hintPack vector's, as its place in the alphabet. Not K or J for the
# symbol's place: OverPy reads those as the Workshop's global variables (it read every
# symbol from Global K's place, 2026-11-26).
macro hintSymbol(PACKED, SYMBOL_AT):
    hintAlphabetText.strIndex(PACKED.charAt(SYMBOL_AT))


def decompressScratch():
    @Name "Decompress Scratch"

    # The decoding is big, so hints and checkpoints share this one copy of it, all CP data
    # packed like hints, not compress() (2026-11-27 lab H1: −260 at 250 jumps). Its vectors
    # are split at each "0", and each number is 2 symbols of hintAlphabetText, the first in
    # hundredths, the second in HINT_BASE hundredths (hintPack). Not split into single
    # symbols with split([]) (lab H2): that leaves the string whole, and a course loaded with
    # 0 CPs in-game (2026-11-27).
    hintScratch = hintScratch.split(null[0]).map(
        lambda packed: vect(
            hintSymbol(packed, 0), hintSymbol(packed, 2), hintSymbol(packed, 4)
        )
        * 0.01
        + vect(hintSymbol(packed, 1), hintSymbol(packed, 3), hintSymbol(packed, 5))
        * (HINT_BASE / 100)
        - vect(HINT_OFFSET, HINT_OFFSET, HINT_OFFSET)
    )


def countHints():
    @Name "Count Hints"

    # The CPs with a hint, for the editor HUD (editorCounts[1]): only when hints change, as
    # counting them every 0.1 s kept a 250-CP course's server load at 255 (2026-11-20 lab)
    editorCounts[1] = len(hintScratch.filter(lambda slot: len(hintRoutes[slot]) > 1))


# How many CPs' routes each hintData block holds (tools/hints.py CPS_PER_RULE)
macro HINT_CPS = 10


rule "Decompress Routes":
    # hintData[b] holds CPs 10b to 10b + 9 (HINT_CPS) as one compressed vector array: per CP,
    # vect(keyframe count, action count, anchor count), then hintRoutes, hintTimes three to a
    # vector, hintActions and hintAnchors (one per action, or none). A CP without a hint is
    # vect(0, 0, 0), and the block's last ones can be left out. Each CP is cut off the front
    # of hintScratch as it's read, so nothing needs to keep its place.
    # One route per tick, since decoding every route at once is thousands of string lookups in the server's first tick.
    # It has its own counter because rules that can run mid-decode (Player: Leaves) loop with the global index.
    # It waits for Expand Data, which uses hintScratch too and takes a few ticks on a long course.
    waitUntil(lastCp >= 0 and len(cps) > lastCp, 5)
    for hintDecodeIndex in range(lastCp):
        if hintDecodeIndex % HINT_CPS == 0:
            hintScratch = hintData[hintDecodeIndex / HINT_CPS]
            # A block without hints is unset (tools/hints.py leaves it out)
            if hintScratch != null:
                decompressScratch()
            else:
                hintScratch = []
        hintRoutes[hintDecodeIndex] = hintScratch.slice(1, hintScratch[0].x)
        # Time i is the x, y or z of its vector, which a dot product with Left, Up or Forward picks out
        hintTimes[hintDecodeIndex] = hintRoutes[hintDecodeIndex].map(
            lambda keyframe, i: dotProduct(
                hintScratch[1 + hintScratch[0].x + floor(i / 3)],
                [Vector.LEFT, Vector.UP, Vector.FORWARD][i % 3]
            )
        )
        # The routes and times cut off, keeping the counts in front, so where the actions
        # and anchors start is worked out once (2026-11-26 trim)
        hintScratch = [hintScratch[0]].concat(
            hintScratch.slice(
                1 + hintScratch[0].x + floor((hintScratch[0].x + 2) / 3), Math.INFINITY
            )
        )
        hintActions[hintDecodeIndex] = hintScratch.slice(1, hintScratch[0].y)
        hintAnchors[hintDecodeIndex] = hintScratch.slice(
            1 + hintScratch[0].y, hintScratch[0].z
        )
        hintScratch = hintScratch.slice(
            1 + hintScratch[0].y + hintScratch[0].z, Math.INFINITY
        )
        wait()
    hintData = null
    # The alphabet's ~500 symbols, so they aren't sent again with each change to the counts
    editorCounts[0] = null
    # In the editor, which hint each CP plays (hintCp): Add CP and Delete CP shift this
    # short list instead of the 4 hint arrays, whose rewrites put the game seconds behind
    # (the editor's CP count lagged, 2026-11-19 labs)
    hintScratch = cps.map(lambda cp, i: i) if isEditorOn else null
    if isEditorOn:
        countHints()
        # The course can be logged now (Editor: Live Export)
        liveState = LIVE_FIRST
    # Players who loaded their CP before its hint was decoded
    for hintDecodeIndex in range(len(getAllPlayers())):
        getAllPlayers()[hintDecodeIndex].viewHasHint = cpHint(
            getAllPlayers()[hintDecodeIndex].viewCp
        )


macro activeHintActions(player):
    hintActions[hintCp(player.hintPlayCp)].filter(
        lambda span: span.x <= player.hintTime and player.hintTime < span.y
    )


# Whether anyone's hint is playing (Hint Effects)
macro isHintInUse():
    getAllPlayers().any(lambda p: p.isHintPlaying)


# The hint's orb and grapple beam, only while someone's hint plays (onDemandFx): effects that
# show nothing still take frames
rule "Hint Effects":
    @Condition isHintInUse()

    # Not again when kept (below)
    if not onDemandFx[0]:
        createEffect(
            getAllPlayers().filter(lambda localPlayer: localPlayer.isHintPlaying),
            Effect.ORB,
            localPlayer.hintColor,
            localPlayer.hintPos + vect(0, 1, 0),
            0.5,
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        onDemandFx[0] = getLastCreatedEntity()
        createBeam(
            getAllPlayers().filter(
                lambda localPlayer: localPlayer.isHintPlaying and localPlayer.hintAnchor
            ),
            Beam.GRAPPLE,
            localPlayer.hintPos + vect(0, 1, 0),
            localPlayer.hintAnchor,
            null,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        onDemandFx[1] = getLastCreatedEntity()
    # Kept while the rule's condition holds, checked every FX_KEEP s (its condition once,
    # not again in a Wait Until)
    wait(FX_KEEP)
    if RULE_CONDITION:
        loop()
    destroyEffect(onDemandFx[0])
    destroyEffect(onDemandFx[1])
    onDemandFx[0] = null
    onDemandFx[1] = null
    wait()
    if RULE_CONDITION:
        loop()


rule "Enable After Mistakes":
    @Event eachPlayer
    # Hints start off and turn on after 10 mistakes on one CP, until the player moves to another
    # CP. Once the player turns them off by hand, they never turn on by themselves again
    @Condition eventPlayer.runMistakes - eventPlayer.cpStartMistakes >= 10
    @Condition eventPlayer.isHintAutoOff == false

    # Hints the player turned on stay on when the CP changes
    if not eventPlayer.isHintOn:
        eventPlayer.isHintOn = true
        eventPlayer.isHintAutoOn = true


def resetCpMistakes():
    @Name "Reset CP Mistakes"

    # Called when the player moves to another CP (a clear, Prev/Next CP, a new run, or leaving
    # spectator on a different CP). Resetting the CP, the lobby, freemode and spectating don't
    # call it, so the CP's mistakes there keep counting toward hints
    eventPlayer.cpStartMistakes = eventPlayer.runMistakes
    if not isEditorOn:
        eventPlayer.cpStartGroundTime = eventPlayer.runGroundTime
    if eventPlayer.isHintAutoOn:
        eventPlayer.isHintOn = false
        eventPlayer.isHintAutoOn = false


rule "Playback":
    @Event eachPlayer
    @Condition eventPlayer.isHintOn == true
    @Condition eventPlayer.isInLobby == false
    @Condition eventPlayer.viewCp == viewedCp(eventPlayer)
    @Condition len(hintRoutes[hintCp(eventPlayer.viewCp)]) > 1

    stopChasingVariable(eventPlayer.hintPos)
    stopChasingVariable(eventPlayer.hintTime)
    eventPlayer.hintTime = -1
    eventPlayer.hintIndex = 0
    eventPlayer.hintPlayCp = eventPlayer.viewCp
    # The route being played, so it doesn't need looking up on every step
    eventPlayer.hintKeyframes = hintRoutes[hintCp(eventPlayer.viewCp)]
    eventPlayer.hintKeyframeTimes = hintTimes[hintCp(eventPlayer.viewCp)]
    eventPlayer.hintPos = eventPlayer.hintKeyframes[0]
    eventPlayer.hintColor = hintColors[0]
    eventPlayer.hintAnchor = null
    eventPlayer.isHintPlaying = true
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    eventPlayer.hintTime = 0
    eventPlayer.hintStep = 0
    chaseAtRate(eventPlayer.hintTime, Math.INFINITY, 1)
    while (
        eventPlayer.hintStep < eventPlayer.hintKeyframeTimes.last()
        and eventPlayer.hintPlayCp == eventPlayer.viewCp
    ):
        # Once per step, so the orb, trail and grapple beam don't each work these out every tick
        eventPlayer.hintColor = hintColors[
            sorted(activeHintActions(eventPlayer), lambda span: -(span.z % 4))[0].z
        ]
        eventPlayer.hintAnchor = hintAnchors[hintCp(eventPlayer.hintPlayCp)][
            hintActions[hintCp(eventPlayer.hintPlayCp)].index(
                activeHintActions(eventPlayer).filter(lambda span: span.z == 1)[0]
            )
        ]
        if eventPlayer.hintStep >= eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]:
            eventPlayer.hintIndex++
            # Hermite form first: [0]start [1]end [2]startVelocity [3]endVelocity
            eventPlayer.hintSpline = [
                eventPlayer.hintKeyframes[eventPlayer.hintIndex - 1],
                eventPlayer.hintKeyframes[eventPlayer.hintIndex],
                (
                    eventPlayer.hintKeyframes[eventPlayer.hintIndex]
                    - eventPlayer.hintKeyframes[max(eventPlayer.hintIndex - 2, 0)]
                )
                * (
                    (
                        eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]
                        - eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex - 1]
                    )
                    / (
                        eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]
                        - eventPlayer.hintKeyframeTimes[
                            max(eventPlayer.hintIndex - 2, 0)
                        ]
                    )
                ),
                (
                    eventPlayer.hintKeyframes[
                        min(
                            eventPlayer.hintIndex + 1,
                            len(eventPlayer.hintKeyframes) - 1
                        )
                    ]
                    - eventPlayer.hintKeyframes[eventPlayer.hintIndex - 1]
                )
                * (
                    (
                        eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]
                        - eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex - 1]
                    )
                    / (
                        eventPlayer.hintKeyframeTimes[
                            min(
                                eventPlayer.hintIndex + 1,
                                len(eventPlayer.hintKeyframes) - 1
                            )
                        ]
                        - eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex - 1]
                    )
                )
            ]
            # Then as a + b*s + c*s^2 + d*s^3, once per keyframe, since working the curve out on every step was
            # most of hint playback's server load. hintSpline: [0]a [1]b [2]c [3]d [4]startTime [5]duration
            eventPlayer.hintSpline = [
                eventPlayer.hintSpline[0],
                eventPlayer.hintSpline[2],
                3 * (eventPlayer.hintSpline[1] - eventPlayer.hintSpline[0])
                - 2 * eventPlayer.hintSpline[2]
                - eventPlayer.hintSpline[3],
                2 * (eventPlayer.hintSpline[0] - eventPlayer.hintSpline[1])
                + eventPlayer.hintSpline[2]
                + eventPlayer.hintSpline[3],
                eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex - 1],
                eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]
                - eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex - 1]
            ]
        eventPlayer.hintStep = min(
            eventPlayer.hintStep + 0.1,
            eventPlayer.hintKeyframeTimes[eventPlayer.hintIndex]
        )
        eventPlayer.hintS = (
            eventPlayer.hintStep - eventPlayer.hintSpline[4]
        ) / eventPlayer.hintSpline[5]
        chaseOverTime(
            eventPlayer.hintPos,
            eventPlayer.hintSpline[0]
            + eventPlayer.hintS
            * (
                eventPlayer.hintSpline[1]
                + eventPlayer.hintS
                * (
                    eventPlayer.hintSpline[2]
                    + eventPlayer.hintS * eventPlayer.hintSpline[3]
                )
            ),
            eventPlayer.hintStep - eventPlayer.hintTime,
            ChaseTimeReeval.NONE
        )
        wait(eventPlayer.hintStep - eventPlayer.hintTime, Wait.ABORT_WHEN_FALSE)
    stopChasingVariable(eventPlayer.hintTime)
    eventPlayer.hintTime = -1
    eventPlayer.hintIndex = 0
    eventPlayer.hintColor = hintColors[0]
    eventPlayer.hintAnchor = null
    if eventPlayer.hintPlayCp == eventPlayer.viewCp:
        wait(1, Wait.ABORT_WHEN_FALSE)
    if RULE_CONDITION:
        loop()


rule "Stop Playback":
    @Event eachPlayer
    @Condition eventPlayer.isHintPlaying == true
    @Condition (
        not eventPlayer.isHintOn
        or eventPlayer.isInLobby
        or len(hintRoutes[hintCp(eventPlayer.viewCp)]) <= 1
    ) == true

    eventPlayer.isHintPlaying = false
    stopChasingVariable(eventPlayer.hintPos)
    stopChasingVariable(eventPlayer.hintTime)


rule "Trail":
    @Event eachPlayer
    @Condition eventPlayer.isHintPlaying == true
    @Condition eventPlayer.hintIndex > 0

    playEffect(
        eventPlayer,
        DynamicEffect.GOOD_EXPLOSION,
        eventPlayer.hintColor,
        eventPlayer.hintPos + vect(0, 1, 0),
        0.3
    )
    wait(0.1, Wait.ABORT_WHEN_FALSE)
    if RULE_CONDITION:
        loop()
