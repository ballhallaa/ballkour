#!mainFile "../main.opy"
#!rulePrefix "Spectator"


# Controls: Ultimate Input, and the lobby's Spectate button
def toggleSpectator():
    @Name "Toggle"

    if not isEditorOn:
        # spectating[i]: [0]isSpectating [1]whoPlayerIsSpectating [2]isInFreecam [3]isInDisconnectedFreecam [4]disconnectedFreecamCp [5]isFirstPersonSpectating [6]isTransitioningIntoFirstPerson [7]hasSpectatableTargets [8]crosshairTarget [9]crosshairTargetDelay [10]spectatorAmnt [11]queuedCamPos [12]queuedCamLookAt
        if not eventPlayer.spectating[0]:
            enableSpectator()
        else:
            disableSpectator()


rule "Load HUD":
    @Condition isEditorOn == false
    # The HUD page shows these lines even when they're not in use, without a player's name,
    # so they can be turned off ahead of time
    # With the name of who they're watching, if anyone. One text for both, as texts are
    # capped at 128 per server, HUD texts included (Lobby: Load Buttons).
    spectatorHudText[0] = _("\nSpectating")
    spectatorHudText[1] = _("\nSpectating @0")
    spectatorHudText[2] = _("Freecam On")
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: (
                localPlayer.spectating[0]
                and localPlayer.spectating[2]
                or isHudPage(localPlayer)
            )
            and localPlayer.faqPage == 0
            and isHudLineOn(localPlayer, HUD_FREECAM)
        ),
        _(spectatorHudText[2]),
        HudPosition.LEFT,
        2.1,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    spectatorHudText[3] = _("(Disconnected)")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: (
                localPlayer.spectating[0]
                and localPlayer.spectating[3]
                or isHudPage(localPlayer)
            )
            and localPlayer.faqPage == 0
            and isHudLineOn(localPlayer, HUD_DISCONNECTED)
        ),
        _(spectatorHudText[3]),
        HudPosition.LEFT,
        2.2,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Spectated Player's HUD, under Freemode On (0.9) so it moves only when the player
    # toggles freemode, not Freemode On whenever spectators come and go. Only the number is
    # white, like the HUD's other numbers, so the label stays blue.
    # Spectating is under it in the same text, as texts are capped at 128 per server (Lobby:
    # Load Buttons), each left out while it's turned off
    spectatorHudText[4] = _("\nSpectators: @0")
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.faqPage == 0
            and (
                (localPlayer.spectating[10] > 0 or isHudPage(localPlayer))
                and isHudLineOn(localPlayer, HUD_SPECTATORS)
                or (localPlayer.spectating[0] or isHudPage(localPlayer))
                and isHudLineOn(localPlayer, HUD_SPECTATING)
            )
        ),
        "{}{}".format(
            (
                _(spectatorHudText[4]).replace(
                    atMark(0),
                    "<fgFFFFFFFF>{}</fg>".format(
                        HUD_PAGE_SPECTATORS
                        if isHudPage(localPlayer)
                        else localPlayer.spectating[10]
                    )
                )
                if (localPlayer.spectating[10] > 0 or isHudPage(localPlayer))
                and isHudLineOn(localPlayer, HUD_SPECTATORS)
                else ""
            ),
            (
                "{}{}".format(
                    (
                        "\n"
                        if (localPlayer.spectating[10] > 0 or isHudPage(localPlayer))
                        and isHudLineOn(localPlayer, HUD_SPECTATORS)
                        else ""
                    ),
                    (
                        _(spectatorHudText[1]).replace(
                            atMark(0), localPlayer.spectating[1]
                        )
                        if localPlayer.spectating[0]
                        and localPlayer.spectating[1] != null
                        else _(spectatorHudText[0])
                    )
                )
                if (localPlayer.spectating[0] or isHudPage(localPlayer))
                and isHudLineOn(localPlayer, HUD_SPECTATING)
                else ""
            )
        ),
        HudPosition.LEFT,
        1.1,
        rgb(0, 190, 255),
        HudReeval.VISIBILITY_AND_STRING
    )


def enableSpectator():
    @Name "Enable"

    if not isEditorOn:
        eventPlayer.isViewingRunCompletionText = false
        stopChasingVariable(eventPlayer.runTime)
        eventPlayer.isRunPaused = true
        # Loading keeps mistakes from counting while the swap finishes
        eventPlayer.isLoading = true
        swapToJetpackCat()
        # Like Disable, the rest is spread over ticks instead of landing on one, as a server closed
        # going in too: first the run and the flags, as starting spectating switches off the
        # per-player rules (timers, mistakes, movement, orbs) before the player moves, then the
        # lobby, then freecam, then the players watching them.
        # Being away from the checkpoint is no mistake in the lobby. Disable drops the player at a
        # checkpoint, so without a run to resume they get a new one.
        if not eventPlayer.isInLobby:
            if (
                distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
                > eventPlayer.cpData[1]
            ):
                addMistake()
        elif not eventPlayer.isRunLoaded or eventPlayer.isRunFinished:
            resetRun()
        eventPlayer.spectating[0] = true
        eventPlayer.spectating[1] = null
        eventPlayer.spectating[3] = true
        eventPlayer.spectating[4] = eventPlayer.runCurrentCp
        wait()
        # Freecam starts at the checkpoint, instead of up in the lobby's sky, facing the next
        # checkpoint rather than the lobby's pages
        if eventPlayer.isInLobby:
            leaveLobby()
            eventPlayer.teleport(cps[eventPlayer.runCurrentCp][0])
            eventPlayer.setFacing(
                directionTowards(
                    eventPlayer.getEyePosition(), cps[eventPlayer.runCurrentCp][7]
                ),
                Relativity.TO_WORLD
            )
            wait()
        enableFreecam()
        wait()
        enableFreecamForSpectators()
        eventPlayer.isLoading = false


macro spectatorCamPos(target):
    (
        target.getEyePosition()
        + (
            raycast(
                target.getEyePosition(),
                target.getEyePosition()
                + (vect(0, 1, 0) - target.getFacingDirection() * 5) * 1.1,
                null,
                getAllPlayers(),
                false
            ).getHitPosition()
            - target.getEyePosition()
        )
        / 1.1
    )


# The camera reevaluates its positions, so it keeps following the target without being restarted.
# A subroutine, as its raycast costs many elements and it starts from several places.
def startSpectatorCamera():
    @Name "Start Spectator Camera"

    if not isEditorOn:
        eventPlayer.startCamera(
            spectatorCamPos(eventPlayer.spectating[1]),
            eventPlayer.spectating[1].getEyePosition()
            + eventPlayer.spectating[1].getFacingDirection(),
            250
        )


rule "Hold Queued Camera":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer in freecamQueue
    @Condition eventPlayer.spectating[2] == false
    @Condition eventPlayer.faqPage == 0

    # While waiting in Freecam Queue, the camera stays where it was watching from
    eventPlayer.startCamera(eventPlayer.spectating[11], eventPlayer.spectating[12], 0)


def disableSpectator():
    @Name "Disable"

    if not isEditorOn:
        eventPlayer.isLoading = true
        if not eventPlayer.spectating[3] and eventPlayer.spectating[1] != null:
            eventPlayer.spectating[4] = eventPlayer.spectating[1].runCurrentCp
        # Going in, Jetpack Cat spawns where the ball was, on the course, but Wrecking Ball spawned
        # wherever the freecam was, which can be inside a wall, under the floor or up in the sky.
        # So the player is first held on the checkpoint they land on, and Wrecking Ball spawns
        # there. The camera already shows it, and they're invisible (the swap keeps it, and it
        # hides them from their own camera too) and nameless, so nobody sees them move. Freemode
        # leaves them where they are instead, unless the nearest walkable spot can't see their feet
        # or head, which means they're inside the map, so they're dropped on that spot.
        if not eventPlayer.isInFreemode:
            if eventPlayer.faqPage == 0:
                eventPlayer.startCamera(
                    cps[eventPlayer.spectating[4]][0] + vect(0, 1.7, 0),
                    cps[eventPlayer.spectating[4]][0]
                    + vect(0, 1.7, 0)
                    + eventPlayer.getFacingDirection(),
                    0
                )
            eventPlayer.setInvisibility(Invis.ALL)
            eventPlayer.nameplate = _("{}").format("")
            eventPlayer.startForcingPosition(cps[eventPlayer.spectating[4]][0], false)
            # The camera gets its own tick too, so the swap still happens alone
            wait()
        elif not (
            isInLoS(
                nearestWalkablePosition(eventPlayer.getPosition()) + vect(0, 1.5, 0),
                eventPlayer.getPosition() + vect(0, 0.2, 0)
            )
            and isInLoS(
                nearestWalkablePosition(eventPlayer.getPosition()) + vect(0, 1.5, 0),
                eventPlayer.getPosition() + vect(0, 1.5, 0)
            )
        ):
            eventPlayer.teleport(nearestWalkablePosition(eventPlayer.getPosition()))
            wait()
        swapToWreckingBall()
        # The rest is spread over two ticks instead of landing on one: the player first, then the
        # run, where ending spectating switches back on the per-player rules it kept off (timers,
        # mistakes, movement, orbs). The hold on the checkpoint lasts until the run's teleport.
        eventPlayer.enableEnvironmentCollision()
        eventPlayer.setMoveSpeed(100)
        if eventPlayer.faqPage == 0:
            eventPlayer.stopCamera()
        eventPlayer.setInvisibility(Invis.NONE)
        eventPlayer.allowButton(Button.PRIMARY_FIRE)
        eventPlayer.allowButton(Button.SECONDARY_FIRE)
        eventPlayer.setSecondaryFireEnabled(true)
        eventPlayer.allowButton(Button.CROUCH)
        eventPlayer.allowButton(Button.ABILITY_1)
        eventPlayer.setAbility1Enabled(true)
        eventPlayer.allowButton(Button.ABILITY_2)
        # Adaptive Shield stays off, as on every CP (Checkpoint: Set Abilities)
        eventPlayer.setAbility2Enabled(false)
        wait()
        eventPlayer.stopForcingPosition()
        eventPlayer.spectating[0] = false
        # Like Next CP, coming back past the furthest CP cleared only disqualifies the run once the
        # player leaves the CP (Run: isOnSkippedCp), or at once on the last CP
        if eventPlayer.spectating[4] == lastCp and eventPlayer.runFurthestCp < lastCp:
            eventPlayer.isRunLegit = false
        # Landing back on the CP they left keeps its mistake count
        if eventPlayer.spectating[4] != eventPlayer.runCurrentCp:
            resetCpMistakes()
        eventPlayer.runCurrentCp = eventPlayer.spectating[4]
        eventPlayer.spectating[1].spectating[10]--
        eventPlayer.spectating[1] = null
        eventPlayer.spectating[2] = false
        eventPlayer.spectating[3] = false
        loadCpData()
        if not eventPlayer.isInFreemode:
            setCpAbilities()
            cpResetPlayer()
            cpTips()
        else:
            # Freemode has no cooldowns, but Wrecking Ball can come back with one from
            # before spectating (Editor: Freecam), which the reset above clears otherwise
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
        showCpNameplate()
        eventPlayer.isLoading = false


# Nobody in the lobby, as they're held invisible up in its sky
macro spectatablePlayers(player):
    getAllPlayers().filter(
        lambda p: p != player
        and p.hasSpawned()
        and not p.spectating[0]
        and not p.isInLobby
    )


rule "Track If Anyone Is Spectatable":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.spectating[0] == true
    @Condition eventPlayer.spectating[7] != (len(spectatablePlayers(eventPlayer)) > 0)

    eventPlayer.spectating[7] = not eventPlayer.spectating[7]


# Ability 1 + each one, alone, without Ultimate, which is a bit above them (256) in
# watchInputKey, like Melee (512), which they don't mind
macro WATCH_PREV_PLAYER = 65
macro WATCH_NEXT_PLAYER = 66
# Ability 1 + Ability 2, as Jump flies up in Freecam (user, 2026-11-21; was Ability 1 + Jump)
macro WATCH_CROSSHAIR_PLAYER = 192
macro WATCH_REATTACH = 72


macro watchInputKeyNow():
    (
        heldButtons(eventPlayer)
        + eventPlayer.isHoldingButton(Button.ULTIMATE) * 256
        + eventPlayer.isHoldingButton(Button.MELEE) * 512
    )


# Like ultInputReady (Controls).
macro watchInputReady():
    (
        not eventPlayer.watchInputDone
        and eventPlayer.faqPage == 0
        and not eventPlayer.spectating[5]
        and (
            (
                (
                    eventPlayer.watchInputKey % 512 == WATCH_PREV_PLAYER
                    or eventPlayer.watchInputKey % 512 == WATCH_NEXT_PLAYER
                )
                and eventPlayer.spectating[7]
            )
            or (
                eventPlayer.watchInputKey % 512 == WATCH_CROSSHAIR_PLAYER
                and eventPlayer.spectating[2]
                and eventPlayer.spectating[7]
            )
            or (
                eventPlayer.watchInputKey % 512 == WATCH_REATTACH
                and eventPlayer.spectating[1] != null
                and eventPlayer.spectating[2]
            )
        )
    )


rule "Watch Input":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_1) == true
    @Condition eventPlayer.spectating[0] == true

    # Prev./Next Player, X-Hair Player and Reattach, in one rule like Controls: Ultimate Input
    eventPlayer.watchInputKey = -1
    while eventPlayer.isHoldingButton(Button.ABILITY_1) and eventPlayer.spectating[0]:
        waitUntil(
            not eventPlayer.isHoldingButton(Button.ABILITY_1)
            or not eventPlayer.spectating[0]
            or watchInputKeyNow() != eventPlayer.watchInputKey
            or watchInputReady(),
            Math.INFINITY
        )
        eventPlayer.watchInputLastKey = eventPlayer.watchInputKey
        eventPlayer.watchInputKey = watchInputKeyNow()
        if eventPlayer.watchInputKey != eventPlayer.watchInputLastKey:
            eventPlayer.watchInputDone = false
        elif (
            eventPlayer.isHoldingButton(Button.ABILITY_1) and eventPlayer.spectating[0]
        ):
            # Like Ultimate Input, the input can run
            eventPlayer.watchInputDone = true
            if eventPlayer.watchInputKey % 512 == WATCH_PREV_PLAYER:
                prevPlayerInput()
            elif eventPlayer.watchInputKey % 512 == WATCH_NEXT_PLAYER:
                nextPlayerInput()
            elif eventPlayer.watchInputKey % 512 == WATCH_CROSSHAIR_PLAYER:
                crosshairPlayerInput()
            elif eventPlayer.watchInputKey % 512 == WATCH_REATTACH:
                reattachToSpectatingTarget()


def prevPlayerInput():
    @Name "Prev. Player"

    if not isEditorOn:
        if not (eventPlayer.spectating[2] and eventPlayer.spectating[3]):
            eventPlayer.spectating[1].spectating[10]--
        eventPlayer.spectateTargets = spectatablePlayers(eventPlayer)
        # index() is -1 if they aren't spectatable, which starts from the first player
        eventPlayer.spectating[1] = eventPlayer.spectateTargets[
            (eventPlayer.spectateTargets.index(eventPlayer.spectating[1]) + 1)
            % len(eventPlayer.spectateTargets)
        ]
        reattachToSpectatingTarget()
        eventPlayer.spectating[1].spectating[10]++
        eventPlayer.spectating[4] = eventPlayer.spectating[1].runCurrentCp


def nextPlayerInput():
    @Name "Next Player"

    if not isEditorOn:
        if not (eventPlayer.spectating[2] and eventPlayer.spectating[3]):
            eventPlayer.spectating[1].spectating[10]--
        eventPlayer.spectateTargets = spectatablePlayers(eventPlayer)
        if eventPlayer.spectating[1] in eventPlayer.spectateTargets:
            eventPlayer.spectating[1] = eventPlayer.spectateTargets[
                (
                    eventPlayer.spectateTargets.index(eventPlayer.spectating[1])
                    + len(eventPlayer.spectateTargets)
                    - 1
                )
                % len(eventPlayer.spectateTargets)
            ]
        else:
            eventPlayer.spectating[1] = eventPlayer.spectateTargets[0]
        reattachToSpectatingTarget()
        eventPlayer.spectating[1].spectating[10]++
        eventPlayer.spectating[4] = eventPlayer.spectating[1].runCurrentCp


def crosshairPlayerInput():
    @Name "Crosshair Player"

    if not isEditorOn:
        # The one closest to the crosshair, not the first in slot order
        eventPlayer.spectating[8] = sorted(
            getAllPlayers().filter(
                lambda p: p != eventPlayer
                and p.hasSpawned()
                and not p.spectating[0]
                and not p.isInLobby
                and angleBetweenVectors(
                    eventPlayer.getFacingDirection(),
                    directionTowards(eventPlayer.getEyePosition(), p.getEyePosition())
                )
                < 20
            ),
            lambda p: angleBetweenVectors(
                eventPlayer.getFacingDirection(),
                directionTowards(eventPlayer.getEyePosition(), p.getEyePosition())
            )
        )[0]
        if eventPlayer.spectating[8] == null:
            return
        eventPlayer.isLoading = true
        eventPlayer.spectating[1].spectating[10]--
        eventPlayer.spectating[1] = eventPlayer.spectating[8]
        eventPlayer.spectating[2] = false
        eventPlayer.spectating[3] = false
        eventPlayer.spectating[4] = eventPlayer.spectating[1].runCurrentCp
        reattachToSpectatingTarget()
        eventPlayer.spectating[1].spectating[10]++
        eventPlayer.isLoading = false
        eventPlayer.spectating[9] = true
        wait(0.2)
        eventPlayer.spectating[9] = false


rule "Enable Freecam Input":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.spectating[0] == true
    @Condition eventPlayer.spectating[2] == false
    @Condition magnitude(eventPlayer.getThrottle()) > 0 or (
        eventPlayer.isHoldingButton(Button.JUMP) and not eventPlayer.spectating[9]
    )
    @Condition (
        not eventPlayer.isHoldingButton(Button.ULTIMATE)
        and not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    ) == true
    @Condition eventPlayer.spectating[5] == false
    @Condition eventPlayer.isLoading == false
    @Condition eventPlayer.faqPage == 0
    # Disconnected without freecam means waiting in Freecam Queue
    @Condition eventPlayer.spectating[3] == false

    swapToJetpackCat()
    enableFreecam()


def enableFreecam():
    @Name "Enable Freecam"

    if not isEditorOn:
        if playerToEnableFreecam == null:
            playerToEnableFreecam = eventPlayer
        # The player is already Jetpack Cat: callers swap first, so the swap gets its own moment
        playerToEnableFreecam.disableEnvironmentCollision(true)
        if playerToEnableFreecam.faqPage == 0:
            playerToEnableFreecam.stopCamera()
        playerToEnableFreecam.stopForcingPosition()
        if entityExists(playerToEnableFreecam.spectating[1]):
            # Starts the freecam where the spectator camera was
            freecamStartPos = spectatorCamPos(playerToEnableFreecam.spectating[1])
            playerToEnableFreecam.teleport(
                freecamStartPos
                - (
                    playerToEnableFreecam.getEyePosition()
                    - playerToEnableFreecam.getPosition()
                )
            )
            playerToEnableFreecam.setFacing(
                directionTowards(
                    freecamStartPos,
                    playerToEnableFreecam.spectating[1].getEyePosition()
                    + playerToEnableFreecam.spectating[1].getFacingDirection()
                ),
                Relativity.TO_WORLD
            )
        playerToEnableFreecam.setStatusEffect(null, Status.ROOTED, 0.1)
        playerToEnableFreecam.setInvisibility(Invis.NONE)
        playerToEnableFreecam.allowButton(Button.PRIMARY_FIRE)
        playerToEnableFreecam.setPrimaryFireEnabled(true)
        playerToEnableFreecam.allowButton(Button.SECONDARY_FIRE)
        playerToEnableFreecam.setSecondaryFireEnabled(true)
        playerToEnableFreecam.allowButton(Button.CROUCH)
        # Ability 2's icon shows as there (Freecam Start)
        playerToEnableFreecam.disallowButton(Button.ABILITY_1)
        playerToEnableFreecam.disallowButton(Button.ABILITY_2)
        playerToEnableFreecam.nameplate = _("{} | FREECAM").format(
            playerToEnableFreecam
        )
        playerToEnableFreecam.spectating[2] = true
        playerToEnableFreecam = null


def swapToJetpackCat():
    @Name "Swap To Jetpack Cat"

    if not isEditorOn:
        if eventPlayer.getHero() != Hero.JETPACK_CAT:
            eventPlayer.startForcingHero(Hero.JETPACK_CAT)


def swapToWreckingBall():
    @Name "Swap To Wrecking Ball"

    if not isEditorOn:
        # Like Swap To Jetpack Cat
        if eventPlayer.getHero() != Hero.WRECKING_BALL:
            eventPlayer.startForcingHero(Hero.WRECKING_BALL)


rule "Freecam Start":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.spectating[2] == true
    @Condition eventPlayer.spectating[0] == true
    @Condition eventPlayer.getHero() == Hero.JETPACK_CAT

    # As the editor's cat (Editor: Freecam): Ability 2 shows as there, but only reads as
    # held, Ability 1 shows as off, the crawl's off, and a key still down from the way in
    # isn't a tap (Movement: Freecam Speed)
    eventPlayer.setAbility1Enabled(false)
    eventPlayer.setAbility2Enabled(true)
    eventPlayer.editorFreecamAt = [null, null, null, null, false, freecamKeys]
    eventPlayer.setMoveSpeed(FREECAM_SPEED)


rule "Environment Death":
    @Event playerDied
    @Condition isEditorOn == false
    @Condition eventPlayer.spectating[0] == true
    @Condition eventPlayer.spectating[6] == false

    eventPlayer.resurrect()
    eventPlayer.teleport(nearestWalkablePosition(eventPlayer.getPosition()))
    if not eventPlayer.spectating[3]:
        reattachToSpectatingTarget()


def enableFreecamForSpectators():
    @Name "Enable Freecam For Spectators"

    if not isEditorOn:
        # For players spectating someone who enables spectator mode, goes to the lobby or leaves
        for index in range(len(getAllPlayers())):
            if getAllPlayers()[index].spectating[0] == true:
                if getAllPlayers()[index].spectating[1] == eventPlayer:
                    if getAllPlayers()[index].spectating[5] == true:
                        getAllPlayers()[index].resurrect()
                        getAllPlayers()[index].spectating[5] = false
                    if getAllPlayers()[index].spectating[2] == false:
                        # Its swap to Jetpack Cat waits its turn in Freecam Queue, with the camera held where it was
                        if entityExists(eventPlayer):
                            getAllPlayers()[index].spectating[11] = spectatorCamPos(
                                eventPlayer
                            )
                            getAllPlayers()[index].spectating[12] = (
                                eventPlayer.getEyePosition()
                                + eventPlayer.getFacingDirection()
                            )
                        else:
                            getAllPlayers()[index].spectating[11] = getAllPlayers()[
                                index
                            ].getEyePosition()
                            getAllPlayers()[index].spectating[12] = (
                                getAllPlayers()[index].getEyePosition()
                                + getAllPlayers()[index].getFacingDirection()
                            )
                        getAllPlayers()[index].stopForcingPosition()
                        freecamQueue.append(getAllPlayers()[index])
                    getAllPlayers()[index].spectating[1] = null
                    getAllPlayers()[index].spectating[3] = true
                    eventPlayer.spectating[10]--


rule "Freecam Queue":
    @Condition isEditorOn == false
    # Enable Freecam only falls back to the event player when playerToEnableFreecam isn't set, which it always is here
    @SuppressWarnings w_mismatched_subroutine_event
    @Condition len(freecamQueue) > 0

    # One hero swap at a time, since a hero swap spikes the server's load and several watchers can lose their
    # target at once. Skips anyone who left, left spectator mode or started watching someone else meanwhile.
    if (
        entityExists(freecamQueue[0])
        and freecamQueue[0].spectating[0]
        and freecamQueue[0].spectating[3]
        and not freecamQueue[0].spectating[2]
        and freecamQueue[0].getHero() != Hero.JETPACK_CAT
    ):
        freecamQueue[0].startForcingHero(Hero.JETPACK_CAT)
    if (
        entityExists(freecamQueue[0])
        and freecamQueue[0].spectating[0]
        and freecamQueue[0].spectating[3]
        and not freecamQueue[0].spectating[2]
    ):
        playerToEnableFreecam = freecamQueue[0]
        enableFreecam()
        # Starts the freecam where its camera was held
        freecamQueue[0].teleport(
            freecamQueue[0].spectating[11]
            - (freecamQueue[0].getEyePosition() - freecamQueue[0].getPosition())
        )
        freecamQueue[0].setFacing(
            directionTowards(
                freecamQueue[0].spectating[11], freecamQueue[0].spectating[12]
            ),
            Relativity.TO_WORLD
        )
    freecamQueue = freecamQueue.slice(1, len(freecamQueue))
    wait(0.1)
    if RULE_CONDITION:
        loop()


def syncSpectatorCps():
    @Name "Sync Spectators' Checkpoint"

    if not isEditorOn:
        # For players spectating someone whose checkpoint changed
        getAllPlayers().filter(
            lambda p: p.spectating[1] == eventPlayer and not p.spectating[3]
        ).spectating[4] = eventPlayer.runCurrentCp


def reattachToSpectatingTarget():
    @Name "Reattach"

    if not isEditorOn:
        # Watching someone as Jetpack Cat would play its sounds at their position. Out of freecam,
        # the camera goes to the target first, and Wrecking Ball spawns on the checkpoint being
        # viewed rather than wherever the freecam is (see Disable), with the player hidden and nameless.
        if eventPlayer.getHero() != Hero.WRECKING_BALL:
            if eventPlayer.faqPage == 0:
                startSpectatorCamera()
            eventPlayer.setInvisibility(Invis.ALL)
            eventPlayer.nameplate = _("{}").format("")
            eventPlayer.startForcingPosition(cps[eventPlayer.spectating[4]][0], false)
            wait()
        swapToWreckingBall()
        eventPlayer.applyImpulse(
            eventPlayer.getVelocity() * -0.001,
            0.001,
            Relativity.TO_WORLD,
            Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
        eventPlayer.setInvisibility(Invis.ALL)
        eventPlayer.startForcingPosition(eventPlayer.spectating[1].getPosition())
        if eventPlayer.faqPage == 0:
            startSpectatorCamera()
        eventPlayer.disallowButton(Button.PRIMARY_FIRE)
        eventPlayer.disallowButton(Button.SECONDARY_FIRE)
        eventPlayer.disallowButton(Button.CROUCH)
        eventPlayer.disallowButton(Button.ABILITY_1)
        eventPlayer.setAbility1Enabled(false)
        eventPlayer.disallowButton(Button.ABILITY_2)
        eventPlayer.setAbility2Enabled(false)
        # Nameplates are shown with _(), so a blank one has to be a translated string too
        eventPlayer.nameplate = _("{}").format("")
        eventPlayer.spectating[2] = false
        eventPlayer.spectating[3] = false


rule "Enable First Person Input":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition eventPlayer.isHoldingButton(Button.PRIMARY_FIRE) == false
    @Condition eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) == false
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == false
    @Condition eventPlayer.isHoldingButton(Button.RELOAD) == false
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == false
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_1) == true
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_2) == false
    @Condition eventPlayer.spectating[0] == true
    @Condition eventPlayer.spectating[1] != null
    @Condition eventPlayer.faqPage == 0
    @Condition eventPlayer.spectating[5] == false

    waitUntil(
        not eventPlayer.isHoldingButton(Button.INTERACT)
        and not eventPlayer.isHoldingButton(Button.ABILITY_1),
        Math.INFINITY
    )
    enableFirstPersonSpectator()


def enableFirstPersonSpectator():
    @Name "Enable First Person"
    @SuppressWarnings w_chase_9999

    if not isEditorOn:
        eventPlayer.setRespawnTime(Math.INFINITY)
        eventPlayer.spectating[6] = true
        kill(eventPlayer)
        eventPlayer.firstPersonSpectatingTime = 0
        chaseAtRate(eventPlayer.firstPersonSpectatingTime, 9999, 1)
        wait()
        eventPlayer.spectating[6] = false
        eventPlayer.spectating[5] = true
        eventPlayer.enableDeathSpectateTargetHud()
        eventPlayer.startCamera(
            spectatorCamPos(eventPlayer.spectating[1]),
            eventPlayer.spectating[1].getEyePosition()
            + eventPlayer.spectating[1].getFacingDirection(),
            500
        )
        eventPlayer.spectating[2] = false
        eventPlayer.spectating[3] = false
        waitUntil(
            not eventPlayer.isHoldingButton(Button.INTERACT)
            and not eventPlayer.isHoldingButton(Button.ABILITY_1),
            1
        )
        for eventPlayer.index in range(1, 4):
            bigMessage(
                eventPlayer,
                _(
                    "{0}<fgE62400FF>HEADS UP</fg>{0}\n"
                    "<fgFFD700FF>Hold {1} to exit!</fg>\n"
                    "<fgFFFFFFFF>- - - - - - - - - - - - - - - - -</fg>\n"
                    "<fgE69700FF>Press {2} to change perspective</fg>"
                ).format(
                    iconString(Icon.WARNING),
                    inputBindingString(Button.ULTIMATE),
                    inputBindingString(Button.JUMP)
                )
            )
            wait(3, Wait.RESTART_WHEN_TRUE)
            if eventPlayer.spectating[5] == false:
                return


rule "First Person Expires":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.firstPersonSpectatingTime == 9999
    @Condition eventPlayer.spectating[5] == true
    @SuppressWarnings w_ow2_rule_condition_chase

    eventPlayer.resurrect()
    reattachToSpectatingTarget()
    enableFirstPersonSpectator()


rule "Disable First Person Input":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        or eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
        or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
        or eventPlayer.isHoldingButton(Button.RELOAD)
        or eventPlayer.isHoldingButton(Button.INTERACT)
        or eventPlayer.isHoldingButton(Button.CROUCH)
        or eventPlayer.isHoldingButton(Button.ABILITY_1)
        or eventPlayer.isHoldingButton(Button.ABILITY_2)
        or eventPlayer.isCommunicatingAnything()
    ) == true
    @Condition eventPlayer.spectating[5] == true
    @Condition eventPlayer.spectating[0] == true

    # Exits once something has been held for 0.25s
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    eventPlayer.disableDeathSpectateTargetHud()
    eventPlayer.resurrect()
    reattachToSpectatingTarget()
    eventPlayer.spectating[5] = false
