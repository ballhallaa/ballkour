#!mainFile "../main.opy"
#!rulePrefix "Player"


rule "Joins":
    @Event playerJoined
    @Condition eventPlayer.isDummy() == false

    eventPlayer.isLoading = true
    # The first host's course log is the one at the start (Editor: Log For New Host)
    if isEditorOn and eventPlayer == hostPlayer:
        eventPlayer.lbInfoRow = 1
    # They're on the scorecard before their first run (Update Scorecard), with a 0 time and
    # no ×, like a new run's
    eventPlayer.runTimeFormatted = "0.00"
    eventPlayer.runGroundTimeFormatted = "0.00"
    eventPlayer.isRunLegit = true
    # In the lobby's section, not the runners', until Refresh Scorecard On Change works theirs
    # out, which waits for them to pick a hero and load
    eventPlayer.scorecardSection = 5
    # Every HUD line on, filled out to HUD_LINES, as an index past an array's end fills the
    # rest with zeros
    eventPlayer.hudHidden[HUD_LINES - 1] = false
    if isLobbyStatsOn:
        if not "{}".format(eventPlayer) in players:
            if eventPlayer == hostPlayer:
                hostPlayerName = "{}".format(eventPlayer)
            lobbyStats[0]++
            players[len(players)] = "{}".format(eventPlayer)
        else:
            lobbyStats[1]++
    waitUntil(eventPlayer.hasSpawned(), Math.INFINITY)
    # The host's colors, HUD, hints, Assist Mode, and resets from ballkour.com
    # (host-settings.opy), as if picked in the lobby or turned on by hand. Hints turned on
    # by hand stay on from CP to CP (isHintAutoOn), and a run in Assist Mode is an assisted
    # one once its CP is left (Start Checkpoint Timer). Only once they've spawned: OverPy's
    # Initialize player variables rule gives ringColor its default as they join, and ran
    # after this, putting the colors back to the course's (user, 2026-11-29).
    if HOST_SETTINGS and eventPlayer == hostPlayer:
        eventPlayer.ringColor = HOST_RING_COLORS.concat(
            eventPlayer.ringColor.slice(CP_SHOWN_AT, 3)
        )
        resolveCpColors()
        eventPlayer.hudHidden = eventPlayer.hudHidden.map(
            lambda line, i: i in HOST_HUD_HIDDEN and i != HUD_DISQUALIFIED
        )
        eventPlayer.isHintOn = HOST_HINTS
        eventPlayer.isInAssistMode = HOST_ASSIST
        # Not where they can't be picked
        if hasSettingsPage:
            eventPlayer.resetPress = HOST_RESET_PRESS
    # The game's own HUD and the rest off as they spawn, not after finding their language,
    # which takes from a tick to seconds: meanwhile Skirmish's bar showed at the top (user's
    # video, 2026-11-21)
    eventPlayer.disableGamemodeHud()
    eventPlayer.disableKillFeed()
    eventPlayer.disableGamemodeInWorldUi()
    eventPlayer.disablePlayerCollision()
    eventPlayer.setDamageDealt(false)
    eventPlayer.disableNameplatesFor(getAllPlayers())
    getAllPlayers().disableNameplatesFor(eventPlayer)
    # The editor has no lobby, so it starts straight on CP 0, in ball form like Leave Lobby
    # puts players. Before finding their language, which takes from a tick to seconds: after
    # it, a blank course's Freemode On came well after the rest of the HUD (user, 2026-11-21).
    if isEditorOn:
        startBlankCourse()
        newRun()
        # A blank course's new run is in Freemode (Run: Reset)
        eventPlayer.forceButtonPress(Button.ABILITY_1)
        # Still loading while their language is found, which the new run had ended
        eventPlayer.isLoading = true
    # Their game's language, for the translations (#!translateWithPlayerVar): their client
    # turns them 10° per language, by its name for Ilios Ruins, and the server reads it back
    eventPlayer.startFacing(
        directionFromAngles(
            10
            * __overpyTranslationHelper__.index(
                updateEveryFrame(Map.ILIOS_RUINS).split([])
            ),
            5
        ),
        Math.INFINITY,
        Relativity.TO_WORLD,
        FacingReeval.DIRECTION_AND_TURN_RATE
    )
    # To within 1/100 of a degree, for precision errors
    waitUntil(
        not (round(eventPlayer.getHorizontalFacingAngle() * 100) % 1000)
        and abs(eventPlayer.getVerticalFacingAngle() - 5) < 0.01,
        15
    )
    # 0 is English, which a language it can't tell gets too
    eventPlayer.__languageIndex__ = (
        max(
            1,
            (abs(eventPlayer.getVerticalFacingAngle() - 5) < 0.01)
            * round(eventPlayer.getHorizontalFacingAngle() / 10)
        )
        - 1
    )
    eventPlayer.stopFacing()
    # The host's language from ballkour.com, as if picked in the lobby (Select Input)
    if HOST_SETTINGS and HOST_LANGUAGE >= 0 and eventPlayer == hostPlayer:
        eventPlayer.__languageIndex__ = HOST_LANGUAGE
    if nameplateObjs[eventPlayer.getSlot()] != null:
        destroyInWorldText(nameplateObjs[eventPlayer.getSlot()])
    # A second, smaller one while they're tiny, which nobody turns in the editor (Turn Inactive
    # Players Tiny)
    if hasSettingsPage:
        if tinyNameplateObjs[eventPlayer.getSlot()] != null:
            destroyInWorldText(tinyNameplateObjs[eventPlayer.getSlot()])
    createInWorldText(
        getAllPlayers().filter(
            lambda localPlayer: (not hasSettingsPage or not eventPlayer.isTiny)
            and localPlayer != eventPlayer
        ),
        _(eventPlayer.nameplate),
        eventPlayer,
        1,
        Clip.SURFACES,
        WorldTextReeval.VISIBILITY_POSITION_AND_STRING
    )
    nameplateObjs[eventPlayer.getSlot()] = getLastCreatedText()
    if hasSettingsPage:
        createInWorldText(
            getAllPlayers().filter(
                lambda localPlayer: localPlayer != eventPlayer and eventPlayer.isTiny
            ),
            _(eventPlayer.nameplate),
            eventPlayer,
            0.5,
            Clip.SURFACES,
            WorldTextReeval.VISIBILITY_POSITION_AND_STRING
        )
        tinyNameplateObjs[eventPlayer.getSlot()] = getLastCreatedText()
    wait()
    # Facing the next CP as a new run does, as finding the language turned them
    if isEditorOn:
        faceNextCp()
        eventPlayer.isLoading = false
    # The lobby finder's own start instead (Lobby Finder: Start)
    elif isLobbyFinderOn:
        startLobbyFinder()
    else:
        loadLobby()
        # Where the host starts from ballkour.com, as if they'd pressed Start or Spectate
        # (Select Input), then turned on Freemode or Practice Mode
        if HOST_SETTINGS and HOST_START and eventPlayer == hostPlayer:
            if HOST_START == 4:
                toggleSpectator()
            else:
                newRun()
                if HOST_START == 2:
                    freemodeInput()
                elif HOST_START == 3:
                    practiceModeInput()
            eventPlayer.isLoading = false
            return
        while (
            angleBetweenVectors(
                eventPlayer.getFacingDirection(),
                directionTowards(lobbyCam, lobbyPos[0])
            )
            > 1
        ):
            eventPlayer.setFacing(
                directionTowards(lobbyCam, lobbyPos[0]), Relativity.TO_WORLD
            )
            wait()
        eventPlayer.isLoading = false


def showCpNameplate():
    @Name "Show Checkpoint On Nameplate"

    # Freemode keeps its tag through anything that moves the player between CPs
    if eventPlayer.isInFreemode:
        eventPlayer.nameplate = _("{} | FREEMODE").format(eventPlayer)
    else:
        eventPlayer.nameplate = _("{} | {}").format(
            eventPlayer, eventPlayer.runCurrentCp
        )


# For someone held out of sight, in the lobby or spectating: nobody sees them or their name
def hidePlayer():
    @Name "Hide"

    if hasSettingsPage:
        eventPlayer.setInvisibility(Invis.ALL)
        # Nameplates are shown with _(), so a blank one has to be a translated string too
        eventPlayer.nameplate = _("{}").format("")


rule "Leaves":
    @Event playerLeft

    if hasSettingsPage:
        enableFreecamForSpectators()
        for index in range(len(getAllPlayers())):
            getAllPlayers()[index].spectating[10] = len(
                getAllPlayers().filter(
                    lambda p: isSpectating(p)
                    and p.spectating[1] == getAllPlayers()[index]
                )
            )
    # Their nameplates go with them: Joins only replaces a slot's when someone new takes it,
    # so they'd hold 2 of the server's 128 texts until then. The player who left can't be
    # read anymore, so it's every slot left empty.
    for index in range(getNumberOfSlots(PLAYER_TEAM)):
        if (
            nameplateObjs[index] != null
            and getPlayersInSlot(index, PLAYER_TEAM) == null
        ):
            destroyInWorldText(nameplateObjs[index])
            nameplateObjs[index] = null
            if hasSettingsPage:
                destroyInWorldText(tinyNameplateObjs[index])
                tinyNameplateObjs[index] = null
    if hasSettingsPage:
        # Drops the run info they had open
        showRunInfo()
        # Their row comes off the scorecard
        scorecardDirty = true


rule "Turn Inactive Players Tiny":
    @Event eachPlayer
    # Their input rather than their speed, which an idle ball rarely holds at exactly 0: it
    # drifts on slopes, and drifting off its checkpoint resets it there (Mistake: Missed
    # Checkpoint), which started the 60 seconds over each time
    @Condition eventPlayer.getThrottle() == vect(0, 0, 0)
    @Condition inLobby(eventPlayer) == false
    @Condition isSpectating(eventPlayer) == false
    @Condition eventPlayer.isDummy() == false
    # The editor's host stands still a lot, placing things
    @Condition hasSettingsPage == true

    wait(60, Wait.ABORT_WHEN_FALSE)
    eventPlayer.isTiny = true
    eventPlayer.startScalingSize(0.1, false)
    waitUntil(
        eventPlayer.getThrottle() != vect(0, 0, 0)
        or eventPlayer.isHoldingButton(Button.JUMP)
        or eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
        or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
        or eventPlayer.isHoldingButton(Button.ABILITY_1)
        or eventPlayer.isHoldingButton(Button.ABILITY_2)
        or isSpectating(eventPlayer)
        or inLobby(eventPlayer),
        Math.INFINITY
    )
    eventPlayer.isTiny = false
    eventPlayer.stopScalingSize()
    if RULE_CONDITION:
        loop()
