#!mainFile "../main.opy"
#!rulePrefix "Lobby Finder"

# The lobby finder (+lobby-finder builds, tools/course_maker.py): a course's build only for finding
# where its lobby goes (user, 2026-11-29). Players spawn in the sky where the lobby is, as
# Freecam's Jetpack Cat (Course Maker: Freecam), with no run, HUD, or rings. The host's Interact
# shows or hides the lobby's main page, which follows the cat, where its eyes are and the
# way it faces (user, 2026-11-29, after trying it fixed at the set lobby), up and down too
# (lobbyTilt: it was always the usual height up, user, 2026-11-29), Primary Fire sets the
# lobby there and logs it for `tools/course_maker.py lobby` to write into its checkpoints.opy,
# Reload goes back to the usual spot, LOBBY_HEIGHT above CP 0, untilted, logged as the
# lobby too, and Ability 1 previews the lobby as set, whose page stays put. The host starts in that preview (user, 2026-12-13). The lobby the course has is logged
# as the match starts, so the newest line is always where it goes.

# The tilt for the way the host looks (Lobby: lobbyTilt): how far below START_ANGLE, where
# players arrive looking, within what the page can be seen at
macro hostTilt = max(
    0, min(hostPlayer.getVerticalFacingAngle() - START_ANGLE, LOBBY_TILT_MAX)
)


# The way players arrive looking (Lobby: Load), half a row above the page's middle: looking
# at its middle (lobbyForward) put New Run against the course's credit (user, 2026-12-25)
macro lobbyArrival = directionTowards(lobbyCam, lobbyPos[0])


# The host's view while flying: the lobby's kind of camera, at the cat's eyes, not the cat's own
# view, which is a little behind them and about 1% wider, so the page changed size on every
# switch (user's clip, 2026-12-31). What they see is what Set saves, too.
macro startFlyingCamera():
    hostPlayer.startCamera(
        updateEveryFrame(hostPlayer.getEyePosition()),
        updateEveryFrame(
            hostPlayer.getEyePosition() + 50 * hostPlayer.getFacingDirection()
        ),
        0
    )


# Preview: the lobby as set (Set, Reset), as its players see it: the lobby's camera there,
# looking where players arrive looking, the page shown (Lobby: Load), and turned back toward it
# when looking too far away (Lobby: Pull Back). Again, back to flying where the camera was (user,
# 2026-11-29). The host starts in it (Start, user, 2026-12-13).
# Still the cat, parked far below, as it makes noises even when still (user, 2026-12-31), and
# invisible from then on, so it isn't in the way of its camera. It was Wrecking Ball, but
# a hero swap drops the camera and turns the player level for a few frames, even with a camera
# held through it, so the view swung away on every switch (user's clips, 2026-12-31).
def toggleLobbyPreview():
    @Name "Toggle Preview"

    if isLobbyFinderOn:
        if not isInLobbyPreview(hostPlayer):
            # Loading until they face the page, so Pull Back doesn't turn them too, letting go
            # short of it
            hostPlayer.isLoading = true
            hostPlayer.editorFreecamAt[2] = true
            lobbyCam = lobbySetSpot
            lobbyAngle = lobbySetAngle
            lobbyTilt = lobbySetTilt
            placeLobby()
            hostPlayer.lobbyPage = 1
            # Held on the page until they're turned to it, so the turn doesn't show
            hostPlayer.setInvisibility(Invis.ALL)
            hostPlayer.startCamera(lobbyCam, lobbyPos[0], 0)
            # Its flying off, the fires, Reload, and Ability 1 still read
            hostPlayer.disallowButton(Button.SECONDARY_FIRE)
            hostPlayer.disallowButton(Button.JUMP)
            hostPlayer.disallowButton(Button.CROUCH)
            hostPlayer.setMoveSpeed(0)
            hostPlayer.applyImpulse(
                hostPlayer.getVelocity() * -0.001,
                0.001,
                Relativity.TO_WORLD,
                Impulse.CANCEL_CONTRARY_MOTION_XYZ
            )
            # Until they do, as in a real lobby (Player: Joins): turned only once, the host
            # could start the match looking away from the page (user, 2026-12-28)
            hostPlayer.setFacing(lobbyArrival, Relativity.TO_WORLD)
            wait()
            while (
                angleBetweenVectors(hostPlayer.getFacingDirection(), lobbyArrival) > 1
            ):
                hostPlayer.setFacing(lobbyArrival, Relativity.TO_WORLD)
                wait()
            # Theirs to look around with, and the cat on CP 0, or where the host spawned on a
            # blank course (Start)
            startLobbyCamera(hostPlayer)
            hostPlayer.teleport(lobbyFinderSpot - vect(0, LOBBY_HEIGHT, 0))
        else:
            # Flying again, its eyes where the camera was and looking the same way (user,
            # 2026-12-25), no longer turned back toward the page (Lobby: Pull Back). There a
            # moment before the camera's on it, so the way up doesn't show.
            hostPlayer.isLoading = true
            hostPlayer.stopFacing()
            hostPlayer.isPulledToPage = false
            hostPlayer.teleport(
                lobbySetSpot - (hostPlayer.getEyePosition() - hostPlayer.getPosition())
            )
            wait(0.1)
            startFlyingCamera()
            hostPlayer.allowButton(Button.SECONDARY_FIRE)
            hostPlayer.allowButton(Button.JUMP)
            hostPlayer.allowButton(Button.CROUCH)
            # The crawl off, and a key still down isn't a tap (Movement: Freecam Speed)
            hostPlayer.editorFreecamAt = [
                null,
                null,
                false,
                null,
                false,
                hostPlayer.isFiringSecondaryFire()
                + 2 * hostPlayer.isHoldingButton(Button.ABILITY_2)
            ]
            hostPlayer.setMoveSpeed(FREECAM_SPEED)
        hostPlayer.isLoading = false


def startLobbyFinder():
    @Name "Start"

    if isLobbyFinderOn:
        # The usual spot and its angle, worked out once: LOBBY_HEIGHT above CP 0, or above
        # where the host spawned on a blank course (CP 0 at 0), facing the course's own angle
        # if it has no spot of its own (Paraíso's sun, cpDefaults[6]), else 0
        if not lobbyFinderSpot:
            lobbyFinderSpot = (
                eventPlayer.getEyePosition()
                if cps[0][0] == vect(0, 0, 0)
                else cps[0][0]
            ) + vect(0, LOBBY_HEIGHT, 0)
            lobbyFinderAngle = 0 if cpDefaults[9] else cpDefaults[6]
            if not cpDefaults[9]:
                lobbyCam = lobbyFinderSpot
            # The course's own lobby is the one set until Set or Reset, its page there (Load
            # Buttons placed it before a blank course's spot was known)
            lobbySetSpot = lobbyCam
            lobbySetAngle = lobbyAngle
            lobbySetTilt = lobbyTilt
            placeLobby()
            # Logged too, as Set and Reset log theirs, so the log has the lobby from the start
            # (user, 2026-12-28), with 0 for the usual spot (cpDefaults[9], as Live Export)
            liveLog(
                "l {} {} {}".format(
                    COURSE_ID,
                    "{} {} {}".format(cpDefaults[9], cpDefaults[6], cpDefaults[8]),
                    COURSE_NAME
                )
            )
        # In the lobby, which hides the run's HUD, rings, and hints and stops its rules, with
        # the page hidden until Interact
        eventPlayer.isInLobby = true
        eventPlayer.lobbyPage = 0
        # Freecam's cat, as the course maker's (Course Maker: Freecam): through walls and floors,
        # Jump flies up, Ability 2 shows as there but only reads as held, Ability 1 shows as off,
        # the crawl's off, and a key still down isn't a tap (Movement: Freecam Speed). The
        # fires, Reload, and Ability 1 only read as held, for the inputs below.
        eventPlayer.startForcingHero(Hero.JETPACK_CAT)
        waitUntil(eventPlayer.getHero() == Hero.JETPACK_CAT, 1)
        eventPlayer.disableEnvironmentCollision(true)
        eventPlayer.allowButton(Button.JUMP)
        eventPlayer.setAbility1Enabled(false)
        eventPlayer.setAbility2Enabled(true)
        eventPlayer.disallowButton(Button.ABILITY_1)
        eventPlayer.disallowButton(Button.ABILITY_2)
        eventPlayer.disallowButton(Button.PRIMARY_FIRE)
        eventPlayer.disallowButton(Button.RELOAD)
        eventPlayer.disallowButton(Button.MELEE)
        eventPlayer.editorFreecamAt = [null, null, false, null, false, freecamKeys]
        eventPlayer.setMoveSpeed(FREECAM_SPEED)
        # Eyes at the lobby, looking where its players arrive looking (Lobby: Load)
        eventPlayer.teleport(
            lobbyCam - (eventPlayer.getEyePosition() - eventPlayer.getPosition())
        )
        eventPlayer.setFacing(lobbyArrival, Relativity.TO_WORLD)
        eventPlayer.isLoading = false
        # The host starts in Preview, the cat a press of Ability 1 away (user, 2026-12-13)
        if eventPlayer == hostPlayer:
            toggleLobbyPreview()


# The page where the cat's eyes are, toward the way it faces, up and down too, each tick while it shows
# (Lobby: Place), its texts following (REEVAL_STRING). Server-side, so it trails a moving or
# turning cat a little. Not in Preview, whose page stays where the lobby is set.
rule "Follow":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.lobbyPage == 1
    @Condition hostPlayer.getHero() == Hero.JETPACK_CAT
    @Condition not isInLobbyPreview(hostPlayer)
    # Not while Preview is still on its way (Toggle Preview)
    @Condition hostPlayer.isLoading == false

    lobbyCam = hostPlayer.getEyePosition()
    lobbyAngle = hostPlayer.getHorizontalFacingAngle()
    lobbyTilt = hostTilt
    placeLobby()
    wait()
    if RULE_CONDITION:
        loop()


# Interact: the page on or off, 0 and 1 as numbers: a true there showed the HUD and Settings
# pages too, as the Workshop's true equals any number but 0 (lobbyPage == 3 held, user's
# screenshot, 2026-11-29)
rule "Show Input":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.isInLobby == true
    @Condition hostPlayer.isHoldingButton(Button.INTERACT) == true

    hostPlayer.lobbyPage = 1 - hostPlayer.lobbyPage


# Primary Fire: the course's lobby where the host's eyes are, facing their horizontal
# angle and tilted to their vertical one (hostTilt), in the Inspector log for
# tools/course_maker.py lobby: "l <course> <spot> <angle> <tilt> <name>". The page moves
# there and shows (Lobby: Place, REEVAL_STRING).
rule "Set Input":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.isInLobby == true
    @Condition hostPlayer.isHoldingButton(Button.PRIMARY_FIRE) == true

    # Not in Preview: clicking New Run there set the lobby, which looked like a new run (user,
    # 2026-12-25). Checked here, not as a condition, so leaving Preview with the fire held
    # doesn't set it either. Nor before the host is the cat (Start).
    if isInLobbyPreview(hostPlayer) or hostPlayer.getHero() != Hero.JETPACK_CAT:
        return
    lobbySetSpot = hostPlayer.getEyePosition()
    lobbySetAngle = hostPlayer.getHorizontalFacingAngle()
    lobbySetTilt = hostTilt
    lobbyCam = lobbySetSpot
    lobbyAngle = lobbySetAngle
    lobbyTilt = lobbySetTilt
    placeLobby()
    hostPlayer.lobbyPage = 1
    enableInspector()
    logToInspector(
        "l {} {} {}".format(
            COURSE_ID,
            "{} {} {}".format(lobbySetSpot, lobbySetAngle, lobbySetTilt),
            COURSE_NAME
        )
    )
    if not isDebugOn:
        disableInspector()
    playEffect(hostPlayer, SOUND_DONE, null, hostPlayer, SOUND_VOLUME)
    smallMessage(hostPlayer, _("Lobby Set"))


# Whether the host is flying, not in Preview, for the Set line's color and the Preview line's
# words (Load HUD): with the hero Preview had then read in the text itself, the Set line stayed
# orange in Preview (user, 2026-12-25)
rule "Sync Cat":
    @Condition isLobbyFinderOn == true
    @Condition (not isInLobbyPreview(hostPlayer)) != isHostLobbyCat

    isHostLobbyCat = not isInLobbyPreview(hostPlayer)
    wait()
    if RULE_CONDITION:
        loop()


# Reload: back to the usual spot and angle (Start), untilted, logged as the lobby with 0 for
# its spot and tilt
rule "Reset Input":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.isInLobby == true
    @Condition hostPlayer.isHoldingButton(Button.RELOAD) == true

    lobbySetSpot = lobbyFinderSpot
    lobbySetAngle = lobbyFinderAngle
    lobbySetTilt = 0
    lobbyCam = lobbyFinderSpot
    lobbyAngle = lobbyFinderAngle
    lobbyTilt = 0
    placeLobby()
    # Eyes there, looking at the page. In Preview, only the camera, which follows lobbyCam.
    if not isInLobbyPreview(hostPlayer):
        hostPlayer.teleport(
            lobbyFinderSpot - (hostPlayer.getEyePosition() - hostPlayer.getPosition())
        )
    hostPlayer.setFacing(lobbyArrival, Relativity.TO_WORLD)
    enableInspector()
    logToInspector("l {} 0 {} 0 {}".format(COURSE_ID, lobbyFinderAngle, COURSE_NAME))
    if not isDebugOn:
        disableInspector()
    playEffect(hostPlayer, SOUND_DONE, null, hostPlayer, SOUND_VOLUME)
    smallMessage(hostPlayer, _("Lobby Reset"))


# Ability 1: Preview on or off
rule "Preview Input":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.isInLobby == true
    @Condition hostPlayer.isHoldingButton(Button.ABILITY_1) == true

    # Not while Start or Preview is still turning them to the page. Checked here, not as a
    # condition, so a key still held as that ends doesn't switch it back.
    if hostPlayer.isLoading:
        return
    toggleLobbyPreview()


# Its controls' list while Ultimate's held, as on a course (Controls: HUD Input). The page's
# texts hide meanwhile (isMainPageShown). The controls themselves still work.
rule "Controls Input":
    @Condition isLobbyFinderOn == true
    @Condition hostPlayer.isInLobby == true
    @Condition hostPlayer.isHoldingButton(Button.ULTIMATE) == true

    hostPlayer.isViewingCtrlsHud = true
    waitUntil(not hostPlayer.isHoldingButton(Button.ULTIMATE), Math.INFINITY)
    hostPlayer.isViewingCtrlsHud = false


# A line of the list for the cat only, grayed out in Preview, where it does nothing (Set Input,
# Sync Cat)
macro catLine(TEXT):
    (
        _(TEXT)
        if isHostLobbyCat
        else "<fg808080FF>{}".format(_(TEXT).replace("<fgFFFFFFFF>", ""))
    )


# The Controls line at the top left, as on a course, and the finder's controls in its list
# (user, 2026-12-28: they were at the top left, right above the scorecard)
rule "Load HUD":
    @Condition isLobbyFinderOn == true

    # The scorecard, on the line it's on in a real lobby, and the Lobby Top 3 at the top
    # right, while the page shows (Run: isScorecardShown, isLobbyTopShown): a real lobby only
    # has them with others or finished runs in it, so a host alone couldn't see what they
    # cover (user, 2026-12-28)
    hudPageScorecard = madeUpScorecard
    hudPageTopRunsText = madeUpTopRuns
    hudSubheader(
        hostPlayer,
        _(runHudText).replace(atMark(0), inputBindingString(Button.ULTIMATE)),
        HudPosition.LEFT,
        0,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    ctrlsHudText[23] = _("Show/Hide Lobby: <fgFFFFFFFF>@0</fg>")
    ctrlsHudText[24] = _("Set Lobby Here: <fgFFFFFFFF>@0</fg>")
    ctrlsHudText[25] = _("Reset Lobby: <fgFFFFFFFF>@0</fg>")
    ctrlsHudText[26] = _("Preview Lobby: <fgFFFFFFFF>@0</fg>")
    # In Preview, what the same key goes back to (user, 2026-12-25)
    ctrlsHudText[29] = _("Edit Location: <fgFFFFFFFF>@0</fg>")
    # The crawl, on or off (Movement: Freecam Speed, user, 2026-12-31)
    ctrlsHudText[34] = _("Slow Freecam: <fgFFFFFFFF>@0</fg>")
    # One text, so its lines line up on the left in every language, under a blank line
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer == hostPlayer
            and isViewingCtrlsList(localPlayer)
        ),
        (
            "\n{}"
            "\n{}"
            "\n{}"
            "\n{}"
            "\n{}"
        ).format(
            _(ctrlsHudText[23]).replace(atMark(0), inputBindingString(Button.INTERACT)),
            catLine(ctrlsHudText[24]).replace(
                atMark(0), inputBindingString(Button.PRIMARY_FIRE)
            ),
            _(ctrlsHudText[25]).replace(atMark(0), inputBindingString(Button.RELOAD)),
            _(ctrlsHudText[26] if isHostLobbyCat else ctrlsHudText[29]).replace(
                atMark(0), inputBindingString(Button.ABILITY_1)
            ),
            catLine(ctrlsHudText[34]).replace(
                atMark(0), inputBindingString(Button.ABILITY_2)
            )
        ),
        HudPosition.TOP,
        4,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
