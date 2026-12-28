#!mainFile "../main.opy"
#!rulePrefix "Lobby"


# The lobby floats in the sky this far above CP 0, unless the course sets its own spot
# (cpDefaults[9], from the lobby finder). Its players see it through a camera there while
# they're parked on CP 0 (Load), so they look around as usual and their crosshair picks a
# button. Its texts are LOBBY_DISTANCE from the camera, toward the horizontal angle
# lobbyAngle (0 unless the course turns it, cpDefaults[6]), each at its own vertical angle
# (negative is up). In-world text stays about the same size on screen at any distance, so
# the angles alone space the texts out, and every page is high enough above the horizon to
# only have sky behind it, unless the course tilts the lobby down (lobbyTilt).
macro LOBBY_HEIGHT = 500
# How many degrees lower than LOOK_ANGLE players look at the page: the course's (cpDefaults[8],
# from the lobby finder, user, 2026-11-29), 0 unless set (Load Buttons). The whole lobby turns
# down with it, about lobbyRight (placeLobby), so every look at the page, measured from
# lobbyForward and lobbyUp, stays the same. From 0, as the top button is already near
# straight up, to LOBBY_TILT_MAX, where the page's bottom is near straight down (players
# can't look past 89°). Every global is taken, so it's editorPick, which only editor builds
# (no lobby) use: a read of cpDefaults[8] at each of the page's spots cost ~50 elements more.
macro lobbyTilt = editorPick
macro LOBBY_TILT_MAX = 115
# The main page's texts move with lobbyCam and lobbyAngle in the lobby finder, whose page
# follows its player (placeLobby). In every build, as OverPy can't pick a reevaluation by
# build (an if here doesn't compile); elsewhere their spots never change after Load Buttons.
macro REEVAL_STRING = WorldTextReeval.VISIBILITY_POSITION_AND_STRING
macro REEVAL_STRING_AND_COLOR = WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR
macro LOBBY_DISTANCE = 10


# The lobby's view: a camera at lobbyCam that looks wherever the player does. Update Every
# Frame keeps it on the player's own mouse, as smooth as first person (camlab, user,
# 2026-12-13), so the player stays on the ground instead of being held in the sky with no
# gravity, which a low gravity map like Horizon Lunar Colony's lost on the way back (Leave
# set 100 again). Also once the FAQ closes in the lobby (FAQ: Open).
macro startLobbyCamera(player):
    player.startCamera(
        lobbyCam, updateEveryFrame(lobbyCam + 50 * player.getFacingDirection()), 0
    )


# The buttons, with the leaderboard under them. The page is laid out as seen from LOOK_ANGLE,
# the 5th row (the board's 4th), and players arrive looking at START_ANGLE, half a row higher,
# between the board's 3rd and 4th (user, 2026-11-29), from where all of it fits on screen
# between BALLKOUR.COM and their guns. The top button sits about a button's gap under
# BALLKOUR.COM, high enough that looking straight up from anywhere shows some of it (players
# can't look up past 89°), and the 5th is a button's spacing above the leaderboard's title.
macro BUTTON_ANGLE = -84.5
macro BUTTON_SPACING = 2.6
macro TITLE_ANGLE = -71.5
macro ROW_ANGLE = -67.3
macro ROW_SPACING = 3
macro LOOK_ANGLE = ROW_ANGLE + ROW_SPACING * 4
macro MISC_TITLE_ANGLE = ROW_ANGLE * 2 - TITLE_ANGLE + ROW_SPACING * 2
macro MISC_ROW_ANGLE = MISC_TITLE_ANGLE + ROW_ANGLE - TITLE_ANGLE
# How many degrees up the screen from its spot a text shows (aimFacing). START_ANGLE counts
# it: without it, the crosshair was on the board's 4th row instead of between the two (user,
# 2026-12-25)
macro AIM_LIFT = 1
macro START_ANGLE = LOOK_ANGLE - ROW_SPACING / 2 - AIM_LIFT
# The leaderboard's tabs, for its regular and assisted runs, take its first row's spot, and
# its rows start a row lower. Each tab is a text at the page's middle like the rows, so they
# stay lined up wherever a player looks (texts at other spots shift against them), pushed to
# its side by LB_TAB_PAD's spaces, which put its label about 115 px from the middle at 1080p.
# The soft hyphen at the pad's far end keeps its spaces from being dropped.
# A course with a legacy leaderboard (legacyLb) has a third tab for it on the right, and the
# assisted one's moves to the middle. Each tab gets a third of the spot instead of a half, so
# the side ones' middles are a third further out, and so are their labels (LB_TAB_LEGACY_PAD).
macro TAB_ANGLE = ROW_ANGLE
macro LB_ANGLE = ROW_ANGLE + ROW_SPACING
# A row's columns come before its name, which can be any width and in any font, so nothing has
# to line up after it. Every row starts with the same invisible line, wider than any row, as a
# text's lines start at its widest one's left edge (HUD_LEFT_PAD). It's 10 of these 11 parts on
# the regular board, and all of them on the assisted one, whose scores are wider.
# A name in Chinese, Japanese, Korean or Thai switches its whole row to another font, where a
# space is wider and the icons are narrower, so the pads are made of spaces whose widths there
# make up for it, all measured in game at 1080p (normal font / other font): space 4.9 / 5.4,
# U+2004 6.9 / 6.6, U+2005 5.2 / 4.9, U+2007 11.8 / 5.5, U+2009 4.1 / 0, U+200A 1.3 / 0 and
# U+205F 4.6 / 20.4, next to a digit's 11.8 / 11.2 and an icon's 31 / 24.9.
macro LB_ROW_PAD = "\u00ad        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009        \u2009"
# As wide as a digit, for a rank, time or score that has fewer of them
macro LB_DIGIT_PAD = "\u2004\u2005"
# Before an icon: 6.4 wider in the other font, which makes up for its narrower icon
macro LB_ICON_GAP = "\u205f\u2009\u2009\u200a"
# What a -:--.-- placeholder is narrower than a time
macro LB_TIME_PAD = "\u2007\u2007\u200a\u2004\u2005"
macro LB_TAB_PAD = "                                          "
macro LB_TAB_LEGACY_PAD = "              "
# What a legacy time's -- (they were only to the second) is narrower than 2 digits
macro LB_DASH_PAD = "\u2005\u2009\u2005"
# The languages, in a column this many degrees to the right of the leaderboard as seen
# from LOOK_ANGLE, a row every LANGUAGE_SPACING from ROW_ANGLE down
macro LANGUAGE_ACROSS = 30
macro LANGUAGE_SPACING = 2.3
# The Settings page (SETTINGS_PAGE) has the main page's first 3 buttons too (Resume Run,
# Customize HUD, Back), with the ring colors where the leaderboard is: their title where its
# title is, then a row each, CP ring, end ring and its light shaft (Load Ring Colors). Under
# them is Misc, its title and rows as far apart as Colors', a row each for Reset CP and
# Reset Run. The HUD page (HUD_PAGE) has the main page's layout: its 3 buttons where the
# main page's first 3 are, and ballkour.com's row where the leaderboard's title is, with the
# course's credit under it. Under them, the HUD's lines are in boxes like the HUD's own, a
# box's lines HUD_LINE_GAP apart (an in-world text's own line height) and a line's gap
# between boxes, each column from ROW_ANGLE down (Load HUD Page). The right column's rows
# are this many degrees right of the page's middle, and the left column is about as far
# left. They stay inside the HUD's own columns at the screen's edges, which show on the
# page.
macro HUD_ACROSS = 18
macro HUD_LINE_GAP = 1.85
# The left column's boxes are one text each, which line up their lines at their widest one's
# left edge, so each box starts with the same invisible line, wider than any of its lines in
# any language: every box is that wide, and all their lines start at the same spot. A text
# sits on its last line, so the line on top moves nothing. Its middle is this far across, so
# the lines start about where the HUD's left column is, and where the page measures a look at
# them from (HUD_LEFT_AIM).
macro HUD_LEFT_PAD = "­                                                                                                                                            ­"
macro HUD_LEFT_ACROSS = -2
macro HUD_LEFT_AIM = -15
# The right column's boxes that are one text each on the HUD (Runs, the stats and the Top 3s)
# line up the same way, each row its own text with this invisible line on top. It only has to
# clear those rows, so it's narrower, and the rows' spot moves less from where they were.
macro HUD_RIGHT_PAD = (
    "­                                                                ­"
)
macro HUD_RIGHT_ACROSS = 21
# The room the hover arrows and their gaps take, kept on a box's lines that aren't looked at,
# so no line moves: spaces, behind a soft hyphen, as Overwatch drops a line's leading and
# trailing spaces
macro HUD_ARROW_ROOM_L = "­       "
macro HUD_ARROW_ROOM_R = "       ­"
# How far to either side of a button or row a player can look and still pick it, across
# the page as seen from LOOK_ANGLE (pageAcross)
macro BUTTON_WIDTH = 11
macro ROW_WIDTH = 18
macro LANGUAGE_WIDTH = 8
macro HUD_ROW_WIDTH = 12
# How far from LOOK_ANGLE a player can look before an arrow and an eye show them the way
# back to the page (Load Buttons). Past this, its middle is off-screen at the widest field
# of view. The arrow sits MARKER_OFFSET from their crosshair, close enough to stay above
# their guns.
macro MARKER_ANGLE = 55
macro MARKER_OFFSET = 15
# Past PULL_ANGLE from LOOK_ANGLE, a player is turned back toward START_ANGLE at PULL_RATE
# degrees a second until they're within RELEASE_ANGLE, where they can look around again
# (Pull Back). It's just past MARKER_ANGLE, so the page's edge is still on their screen.
# START_ANGLE rather than LOOK_ANGLE, as a pull can start just as they arrive, before their
# turn to START_ANGLE (Load) reaches the server, and it turned them back to the board's 4th
# row (user, 2026-11-29).
macro PULL_ANGLE = 60
macro RELEASE_ANGLE = 45
macro PULL_RATE = 180
# The texts' sizes, which the angles above are spaced for
macro TITLE_SIZE = 1.5
macro BUTTON_SIZE = 1.6
macro ROW_SIZE = 1.15
macro HINT_SIZE = 0.9
macro LANGUAGE_TITLE_SIZE = 1.5
macro LANGUAGE_SIZE = 1
macro HUD_ROW_SIZE = 1
macro MARKER_SIZE = 4


macro canResumeRun(player):
    (player.isRunLoaded and not player.isRunFinished)


# The way to a vertical angle on the page from the eyes, tilted down lobbyTilt: turning the
# lobby about lobbyRight only adds to its vertical angles, which stay within ±90° (LOBBY_TILT_MAX)
macro pageDir(angle):
    directionFromAngles(lobbyAngle, (angle) + lobbyTilt)


macro lobbyAt(angle):
    lobbyCam + pageDir(angle) * LOBBY_DISTANCE


# Left and up on a player's screen, wherever they look
macro screenLeft(player):
    worldVector(Vector.LEFT, player, Transform.ROTATION)


macro screenUp(player):
    directionFromAngles(
        player.getHorizontalFacingAngle(), player.getVerticalFacingAngle() - 90
    )


# How far the page is to the left of a player's view (negative is right), and above it
# (negative is below)
macro pageLeft(player):
    dotProduct(lobbyForward, screenLeft(player))


macro pageUp(player):
    dotProduct(lobbyForward, screenUp(player))


macro isPageSideways(player):
    abs(pageLeft(player)) > abs(pageUp(player))


# Whether a player is in the lobby looking at its pages, and how many degrees they're
# looking away from LOOK_ANGLE
macro isOnPage(player):
    (player.isInLobby and not player.isLoading and player.faqPage == 0)


macro angleFromPage(player):
    angleBetweenVectors(player.getFacingDirection(), lobbyForward)


# Whether a player in the lobby has looked far enough from the page to be shown the way
# back to it (Load Buttons). In the lobby finder, only while Preview shows the page: its
# players are always in the lobby, the cat and a hidden page included, so the way back showed
# for wherever the page last was (user, 2026-11-29).
macro isPageLost(player):
    (
        (
            isOnPage(player)
            and player.lobbyPage == 1
            and player.getHero() == Hero.WRECKING_BALL
            and angleFromPage(player) > MARKER_ANGLE
        )
        if isLobbyFinderOn
        else (isOnPage(player) and angleFromPage(player) > MARKER_ANGLE)
    )


# Whether a player is being turned back toward the page, or should start or stop being
# turned (Pull Back, Release)
macro isPullStarting(player):
    (
        not player.isPulledToPage
        and isOnPage(player)
        and angleFromPage(player) > PULL_ANGLE
    )


macro isPullEnding(player):
    (
        player.isPulledToPage
        and (not isOnPage(player) or angleFromPage(player) < RELEASE_ANGLE)
    )


# A spot in a column across degrees right of the page's middle (negative is left), like the
# languages'. A column at one horizontal angle would lean outward toward its bottom on
# screen, so its spots share a plane with the eyes instead, which shows as an upright line
# from LOOK_ANGLE.
macro columnAt(angle, across):
    (
        lobbyCam
        + normalize(
            pageDir(angle) + lobbyRight * tanDeg(across) * cosDeg(angle - LOOK_ANGLE)
        )
        * LOBBY_DISTANCE
    )


macro languageAt(angle):
    columnAt(angle, LANGUAGE_ACROSS)


def loadLobby():
    @Name "Load"

    # Not in the lobby finder, whose players fly about with the page (Lobby Finder: Start)
    if not isEditorOn and not isLobbyFinderOn:
        # Anyone watching them drops into freecam, as a player in the lobby has nothing to watch
        enableFreecamForSpectators()
        # Back to mech form, so the ball doesn't roll off CP 0 and Leave's press turns them
        # back into it. Lobby/Pause is held with Ultimate, which disallows
        # Ability 1 (Controls: HUD Input), so it's allowed again for the press.
        if eventPlayer.isUsingAbility1():
            eventPlayer.allowButton(Button.ABILITY_1)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
            waitUntil(not eventPlayer.isUsingAbility1(), 1)
        eventPlayer.isInLobby = true
        # The Controls list off, as the lobby's controls are buttons (Controls: HUD Input)
        eventPlayer.isViewingCtrlsHud = false
        # The main page, or the Settings page when Settings set -SETTINGS_PAGE on the way in
        # (Controls: Settings), so the main page doesn't flash up first
        eventPlayer.lobbyPage = max(1, -eventPlayer.lobbyPage)
        eventPlayer.isInFreemode = false
        eventPlayer.isInPracticeMode = false
        # Full size again: a player shrunk for standing still (Player: Turn Inactive Players
        # Tiny) is let go only once isInLobby is set
        if eventPlayer.isTiny:
            eventPlayer.isTiny = false
            eventPlayer.stopScalingSize()
        # The camera first, so CP 0 doesn't flash up. Parked on CP 0 with nothing to move or
        # jump with, a spot every course has that's safe to stand on. Everyone in the lobby is
        # parked there, so they're invisible and nameless.
        startLobbyCamera(eventPlayer)
        eventPlayer.setMoveSpeed(0)
        eventPlayer.setJumpVerticalSpeed(0)
        eventPlayer.teleport(cps[0][0])
        eventPlayer.applyImpulse(
            eventPlayer.getVelocity() * -0.001,
            0.001,
            Relativity.TO_WORLD,
            Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
        eventPlayer.setInvisibility(Invis.ALL)
        eventPlayer.nameplate = _("{}").format("")
        # Looking around is all there is to do. Both fires pick a button and Melee closes a
        # run's info (Select Input), and their presses can still be read with them off, which
        # also keeps Melee from punching the others held here. Everything's disallowed rather
        # than disabled so all the icons look the same, as slam's and ball form's can't show as
        # off together, and a checkpoint's bans are lifted so they don't show here. The hero HUD
        # stays, as hiding it hides the crosshair too.
        eventPlayer.disallowButton(Button.PRIMARY_FIRE)
        eventPlayer.disallowButton(Button.SECONDARY_FIRE)
        eventPlayer.disallowButton(Button.MELEE)
        eventPlayer.disallowButton(Button.ABILITY_1)
        eventPlayer.disallowButton(Button.ABILITY_2)
        eventPlayer.disallowButton(Button.CROUCH)
        eventPlayer.setSecondaryFireEnabled(true)
        eventPlayer.setAbility2Enabled(true)
        eventPlayer.setFacing(
            directionTowards(lobbyCam, lobbyPos[0]), Relativity.TO_WORLD
        )
        wait()
    elif isLobbyFinderOn:
        # A fall off the map in the lobby finder (Mistake: Environment Death): back to the
        # usual spot, as where it happened might kill again
        eventPlayer.teleport(
            lobbyFinderSpot - (eventPlayer.getEyePosition() - eventPlayer.getPosition())
        )


def leaveLobby():
    @Name "Leave"

    if not isEditorOn:
        # Undoes Load. Each checkpoint sets the rest of the abilities (Checkpoint: Set Abilities).
        eventPlayer.isInLobby = false
        eventPlayer.lobbyPage = 0
        # And back on if Ultimate's still held (Controls: HUD Input)
        eventPlayer.isViewingCtrlsHud = ctrlsListShowsNow(eventPlayer)
        # Right away rather than in Release, so the pull can't turn them from their CP
        if eventPlayer.isPulledToPage:
            eventPlayer.stopFacing()
            eventPlayer.isPulledToPage = false
        # The FAQ's own camera is left to it, which closes into the run's view
        if eventPlayer.faqPage == 0:
            eventPlayer.stopCamera()
        eventPlayer.setMoveSpeed(100)
        eventPlayer.setJumpVerticalSpeed(100)
        eventPlayer.setInvisibility(Invis.NONE)
        # Back to ball form, which Load took them out of. Ability 1 is allowed for the press, as
        # it's disallowed here. Spectator has swapped them to Jetpack Cat by now, so it's left out.
        if eventPlayer.getHero() == Hero.WRECKING_BALL:
            eventPlayer.allowButton(Button.ABILITY_1)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
            waitUntil(eventPlayer.isUsingAbility1(), 1)
        # While Ultimate is held, letting go of it gives them back (Controls: HUD Input)
        if not eventPlayer.isHoldingButton(Button.ULTIMATE):
            eventPlayer.allowButton(Button.PRIMARY_FIRE)
            eventPlayer.allowButton(Button.SECONDARY_FIRE)
            eventPlayer.allowButton(Button.ABILITY_1)
            eventPlayer.allowButton(Button.ABILITY_2)
            eventPlayer.allowButton(Button.MELEE)
        else:
            eventPlayer.disallowButton(Button.ABILITY_1)


def resumeRun():
    @Name "Resume Run"

    if not isEditorOn:
        # Back to the paused run's CP: Resume Run on the main page, the HUD page or the Settings
        # page, or Settings (Controls) on the Settings page
        eventPlayer.isLoading = true
        leaveLobby()
        cpResetPlayer()
        setCpAbilities()
        showCpNameplate()
        faceNextCp()
        eventPlayer.isLoading = false


# Where a player is looking on the page, as seen from LOOK_ANGLE, where their eyes are:
# the vertical angle it lines up with (negative is up), and how far right of the page's
# middle it is. Measured from the page, not the horizon, as near straight up a small turn
# is a big horizontal angle. lookUp is the first without LOOK_ANGLE, which each test below
# takes away from its constants instead, so they fold into one number.
# A text shows AIM_LIFT degrees straight up the screen from its spot, at any view angle (it
# sits on its last line), so the look is measured that far down the screen from the
# crosshair, where the spot of the text under the crosshair is: its cos and sin.
macro AIM_COS = 0.99984769515
macro AIM_SIN = 0.01745240644


macro aimFacing(player):
    (player.getFacingDirection() * AIM_COS - screenUp(player) * AIM_SIN)


# Texts are drawn level on the screen, so the row a player looks at is the one whose spot is
# level with the crosshair on screen (AIM_LIFT below it), not the one on the page's row line
# through it, which tilts on screen when looking at the page from an angle. The screen-level
# spots make a plane through the eyes (normal aimNormal), and a column's spots another
# (normal col): where they cross is the spot, and its page angle is the row's. Its up and
# forward parts' ratio is the same either way the cross points, so no sign is needed.
macro aimNormal(player):
    (screenUp(player) * AIM_COS + player.getFacingDirection() * AIM_SIN)


macro lookUpOn(player, col):
    atan2Deg(
        dotProduct(crossProduct(aimNormal(player), col), lobbyUp)
        / dotProduct(crossProduct(aimNormal(player), col), lobbyForward),
        1
    )


macro lookUp(player):
    lookUpOn(player, lobbyRight)


# A column across degrees right of the page's middle (columnAt) shares a plane with the eyes
macro langUp(player):
    lookUpOn(player, (lobbyRight - lobbyForward * tanDeg(LANGUAGE_ACROSS)))


macro statsUp(player):
    lookUpOn(player, (lobbyRight + lobbyForward * tanDeg(LANGUAGE_ACROSS)))


macro pageAcross(player):
    atan2Deg(
        dotProduct(aimFacing(player), lobbyRight),
        dotProduct(aimFacing(player), lobbyForward)
    )


# The look each test below takes, up (lookUp) and acr (pageAcross): the viewer's own, live,
# in a text, and in Select Input the one it saved for the click (lobbyLook), as working it
# out for each test cost ~25 elements a time
macro LP_UP = lookUp(localPlayer)
macro LP_ACR = pageAcross(localPlayer)
macro EP_UP = eventPlayer.lobbyLook.x
macro EP_ACR = eventPlayer.lobbyLook.y
macro EP_LANG_UP = eventPlayer.lobbyLook.z


# The row of a column of texts a player is looking at: 1 for its top one at the vertical
# angle top, counting down a row every spacing degrees, or 0 if they aren't looking across
# the column, which is across degrees right of the page's middle. Rows past the last wrap
# to 0.
macro lobbyAimRow(up, acr, top, spacing, rows, across, width):
    (
        max(
            0, min(round((LOOK_ANGLE - (top) + (spacing) - (up)) / (spacing)), rows + 1)
        )
        % (rows + 1)
        if abs((acr) - (across)) <= width
        else 0
    )


# The button a player is looking at (lobbyPos[1] to [5]), or 0
macro buttonAimRow(up, acr):
    lobbyAimRow(up, acr, BUTTON_ANGLE, BUTTON_SPACING, 5, 0, BUTTON_WIDTH)


macro isAimingAtBack(up, acr):
    (
        lobbyAimRow(
            up, acr, ROW_ANGLE + ROW_SPACING * 9, BUTTON_SPACING, 1, 0, BUTTON_WIDTH
        )
        == 1
    )


# How many runs the leaderboard a player picked (lbBoard) has to click on. The legacy one's
# have no date or link to show (lbRunInfo), so it has none.
macro lbClickableRuns(player):
    (
        (assistedRunCount if player.lbBoard == 10 else 0)
        if player.lbBoard
        else lbRunCount
    )


# The leaderboard's row a player is looking at, on the leaderboard they picked (lbBoard),
# which has no rows to pick without runs to click on
macro lbAimRow(player, up, acr):
    lobbyAimRow(
        up, acr, LB_ANGLE, ROW_SPACING, max(0, lbClickableRuns(player)), 0, ROW_WIDTH
    )


# The leaderboard's tabs: the regular one's and the assisted one's, and the legacy one's in
# courses with one
macro lbTabCount = 2 + (legacyLb > 0)


# The leaderboard tab a player is looking at, from 0 on the left, while they look at the
# tabs' row: its spot is split into one part per tab. Anything else (-1, or past the last
# tab) isn't a tab.
macro lbAimTab(up, acr):
    (
        floor(((acr) + ROW_WIDTH) * lbTabCount / (ROW_WIDTH * 2))
        if abs(LOOK_ANGLE - TAB_ANGLE - (up)) <= ROW_SPACING / 2
        else -1
    )


# The languages' column, which is upright as seen from LOOK_ANGLE (languageAt)
macro langAimRow(up, acr):
    lobbyAimRow(
        up, acr, ROW_ANGLE, LANGUAGE_SPACING, LANGUAGES, LANGUAGE_ACROSS, LANGUAGE_WIDTH
    )


# The Settings page's ring colors: 1 for the CP ring, 2 for the end ring, 3 for its light
# shaft
macro ringAimRow(up, acr):
    lobbyAimRow(up, acr, ROW_ANGLE, ROW_SPACING, 3, 0, ROW_WIDTH)


# Its Misc rows: 1 for Reset CP, 2 for Reset Run (resetPress)
macro miscAimRow(up, acr):
    lobbyAimRow(up, acr, MISC_ROW_ANGLE, ROW_SPACING, 2, 0, ROW_WIDTH)


# The main page's Lobby Stats button, across from the languages' title
macro isAimingAtLobbyStats(up, acr):
    (
        lobbyAimRow(
            up, acr, TITLE_ANGLE, BUTTON_SPACING, 1, -LANGUAGE_ACROSS, LANGUAGE_WIDTH
        )
        == 1
    )


# How many degrees a HUD page text's anchor (its last line, hudBoxPos) is above a player's
# crosshair on their screen. A text is a flat block facing the screen, its lines stacked
# straight down the screen from the anchor, so a line's spot is measured on the screen, not
# on the page: looking up at the page and to a side tilts the screen against the page's
# rows, which moves a word far to the side of its anchor (the left column's, the right
# column's lined-up rows) a line or more off its row.
macro textAbove(player, pos):
    (
        atan2Deg(
            dotProduct((pos) - lobbyCam, screenUp(player)),
            dotProduct((pos) - lobbyCam, player.getFacingDirection())
        )
        + AIM_LIFT
    )


# Whether the HUD line a player looks at (hudAim, Lobby Aim) is the k-th line (from 0) of a
# box, from its index in the box's lines (v[0]), which a text maps over a one-item array
# holding it and its lines' texts, so its lines share it
macro isLookAtBoxLine(v, k):
    (v[0] == k)


# A HUD page line's text with its white values and keys back in its row's color
macro hudStrip(text):
    text.replace("<fgFFFFFFFF>", "").replace("</fg>", "")


# A line of a HUD page box: onText while it's on (its text, in its own color if it isn't the
# box's), all gray while it's off, with the buttons' arrows around it while it's looked at,
# or their room while it isn't (lobbyArrows[1] and [2])
macro hudBoxLine(line, text, onText, isAimedAt):
    lobbyArrows[2 - (isAimedAt)].replace(
        "@",
        (
            "<fg808080FF>{}</fg>".format(hudStrip(text))
            if localPlayer.hudHidden[line]
            else onText
        )
    )


# A button's text: its label, with arrows on either side while it's looked at, like the
# leaderboard's row. Only its text changes, so nothing moves. The label goes into one of two
# stored templates (lobbyArrows) instead of being written out with and without the arrows, as
# every copy of it costs elements.
macro lobbyButton(label, isAimedAt):
    lobbyArrows[isAimedAt].replace("@", label)


macro BUTTON_LABELS = [
    (_(lobbyHudText[2]) if isLobbySubPage(localPlayer) else _(lobbyHudText[0])),
    (
        (
            (
                _(lobbyHudText[12])
                if areHudLinesAllOff(localPlayer)
                else _(lobbyHudText[11])
            )
            if isHudPage(localPlayer)
            else _(lobbyHudText[18])
        )
        if isLobbySubPage(localPlayer)
        else _(lobbyHudText[2])
    ),
    (_(lobbyHudText[4]) if isLobbySubPage(localPlayer) else _(lobbyHudText[7])),
    _(lobbyHudText[8]),
    _(lobbyHudText[9])
]


# The page's spots from lobbyCam, lobbyAngle and lobbyTilt (Load Buttons; the lobby finder's
# Follow, Set, Reset and Preview, as its page moves)
def placeLobby():
    @Name "Place"

    # Not in editor builds, which have no lobby
    if not isEditorOn:
        # The view from LOOK_ANGLE, tilted down lobbyTilt: ahead, up and to the right.
        # Every look at the page and every spot on it measures from them, so they're
        # worked out once here instead of in each text.
        lobbyForward = directionFromAngles(lobbyAngle, LOOK_ANGLE + lobbyTilt)
        lobbyUp = directionFromAngles(lobbyAngle, LOOK_ANGLE + lobbyTilt - 90)
        lobbyRight = directionFromAngles(lobbyAngle - 90, 0)
        # lobbyPos[i]: [0]startAt [1]newRun [2]resumeRun [3]spectate [4]faq [5]hud [6]back
        lobbyPos = [lobbyAt(START_ANGLE)]
        for index in range(1, 6):
            lobbyPos[index] = lobbyAt(BUTTON_ANGLE + BUTTON_SPACING * (index - 1))
        # Lobby Stats' Back, where the 10th row is
        lobbyPos[6] = lobbyAt(ROW_ANGLE + ROW_SPACING * 9)
        # lbPos[i]: [0] where the rows' arrows wait (below), [1] to [10] the rows, [11] the
        # tabs
        lbPos = []
        for index in range(1, 11):
            lbPos[index] = lobbyAt(LB_ANGLE + ROW_SPACING * (index - 1))
        lbPos[11] = lobbyAt(TAB_ANGLE)
        langPos = []
        for index in range(1, LANGUAGES + 1):
            langPos[index] = languageAt(ROW_ANGLE + LANGUAGE_SPACING * (index - 1))
        # Arrows around the language being looked at, like the leaderboard's, parked far
        # below the lobby at langPos[0] otherwise
        langPos[0] = langPos[1] + vect(0, -1000, 0)


rule "Load Buttons":
    @Condition isEditorOn == false
    # The course's own lobby spot and angle (cpDefaults[9] and [6], from the lobby
    # finder), else LOBBY_HEIGHT above CP 0, facing angle 0, tilted by lobbyTilt. Checkpoint: Expand Data has
    # unpacked cps by now, as its file is included first.
    lobbyCam = cpDefaults[9] if cpDefaults[9] else cps[0][0] + vect(0, LOBBY_HEIGHT, 0)
    lobbyAngle = cpDefaults[6]
    lobbyTilt = cpDefaults[8]
    # lobbyArrows[i]: [0]notAimedAt [1]aimedAt, for lobbyButton
    lobbyArrows = [
        "@",
        "{}  @  {}".format(iconString(Icon.ARROW_RIGHT), iconString(Icon.ARROW_LEFT)),
        # [2] the HUD page's box lines' while they aren't looked at, which keep the arrows'
        # room, so no line moves (hudBoxLine). [3] and [4] its right column's rows that line
        # up with their box (HUD_RIGHT_PAD), not looked at and looked at.
        "{}@{}".format(HUD_ARROW_ROOM_L, HUD_ARROW_ROOM_R),
        "{}\n{}@{}".format(HUD_RIGHT_PAD, HUD_ARROW_ROOM_L, HUD_ARROW_ROOM_R),
        "{}\n{}  @  {}".format(
            HUD_RIGHT_PAD, iconString(Icon.ARROW_RIGHT), iconString(Icon.ARROW_LEFT)
        ),
        # [5] a button that can't be clicked, grayed out with no arrows
        "<fg808080FF>@</fg>"
    ]
    placeLobby()
    # An arrow by the crosshair pointing back to the page, for players who looked away and
    # only see sky. It shows once the page's middle is off their screen, so it never covers
    # the page, and points left, right, up or down, whichever way the page is furthest.
    # Icons can't be resized, so it's text.
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isPageLost(localPlayer)),
        (
            (
                iconString(Icon.ARROW_LEFT)
                if pageLeft(localPlayer) > 0
                else iconString(Icon.ARROW_RIGHT)
            )
            if isPageSideways(localPlayer)
            else (
                iconString(Icon.ARROW_UP)
                if pageUp(localPlayer) > 0
                else iconString(Icon.ARROW_DOWN)
            )
        ),
        updateEveryFrame(
            lobbyCam
            + normalize(
                localPlayer.getFacingDirection()
                + normalize(
                    screenLeft(localPlayer) * pageLeft(localPlayer)
                    if isPageSideways(localPlayer)
                    else screenUp(localPlayer) * pageUp(localPlayer)
                )
                * tanDeg(MARKER_OFFSET)
            )
            * LOBBY_DISTANCE
        ),
        MARKER_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_AND_STRING,
        HUD_ORANGE
    )
    # The first 3 buttons are also the HUD page's (Resume Run, Hide All, Back), which sit in
    # the same spots, so the page needs no texts of its own for them: texts are capped at 128
    # per server, HUD texts included, and a full lobby nearly fills that.
    # Grayed out, with no arrows, without a run to resume: on the main page the 2nd, and on
    # the other pages the 1st. On the HUD page the 2nd is Hide All, which turns to Show All
    # once every line is off, and on the Settings page Customize HUD, which opens the HUD
    # page. The 3rd is the same as the Spectate control, which the lobby's HUD leaves out, and
    # Back on the other pages (Load Leaderboard). The 4th is the FAQ's, and the 5th opens the
    # Settings page, with Customize HUD and the ring colors. All are made in one loop, each
    # picking its label from all 5.
    lobbyHudText[0] = _("New Run")
    lobbyHudText[2] = _("Resume Run")
    lobbyHudText[11] = _("Hide All")
    lobbyHudText[12] = _("Show All")
    lobbyHudText[18] = _("Customize HUD")
    lobbyHudText[7] = _("Spectate")
    lobbyHudText[8] = _("FAQ")
    lobbyHudText[9] = _("Settings")
    for index in range(1, 6):
        createInWorldText(
            getAllPlayers().filter(
                lambda localPlayer: isButtonPageShown(localPlayer)
                and (evalOnce(index) <= 3 or isMainPageShown(localPlayer))
            ),
            lobbyArrows[
                (
                    5
                    if not canResumeRun(localPlayer)
                    and evalOnce(index) == 2 - isLobbySubPage(localPlayer)
                    else localPlayer.buttonAim == evalOnce(index)
                )
            ].replace("@", BUTTON_LABELS[evalOnce(index - 1)]),
            lobbyPos[evalOnce(index)],
            BUTTON_SIZE,
            Clip.NONE,
            REEVAL_STRING,
            HUD_GREEN
        )
    # The column of buttons is full, so the host's Lobby Stats is on the page's empty left
    # side, across from the languages' title
    if isLobbyStatsOn:
        createInWorldText(
            getAllPlayers().filter(
                lambda localPlayer: isMainPageShown(localPlayer)
                and "{}".format(localPlayer) == hostPlayerName
            ),
            lobbyButton(
                "Lobby Stats", isAimingAtLobbyStats(statsUp(localPlayer), LP_ACR)
            ),
            columnAt(TITLE_ANGLE, -LANGUAGE_ACROSS),
            BUTTON_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_AND_STRING,
            HUD_GREEN
        )


# Whether anyone's in the lobby (Lobby Eye)
macro isLobbyInUse():
    getAllPlayers().any(lambda p: p.isInLobby)


# The lobby's eye, only while someone's in the lobby (onDemandFx): icons that show nothing
# still take frames. Once the host is in, as effects made while they load never show.
rule "Lobby Eye":
    @Condition isLobbyInUse()

    waitUntil(hostPlayer.hasSpawned(), Math.INFINITY)
    wait()
    # Not again when kept (below)
    if not onDemandFx[2]:
        # With an eye on the page's middle, which clings to the edge of their screen on the
        # page's side, as close to the page as the screen goes
        # Its position too for the lobby finder's page, which moves (REEVAL_STRING)
        createIcon(
            getAllPlayers().filter(lambda localPlayer: isPageLost(localPlayer)),
            lobbyPos[0],
            Icon.EYE,
            IconReeval.VISIBILITY_AND_POSITION,
            HUD_ORANGE,
            true
        )
        onDemandFx[2] = getLastCreatedEntity()
    # Kept while the rule's condition holds, checked every FX_KEEP s (its condition once,
    # not again in a Wait Until)
    wait(FX_KEEP)
    if RULE_CONDITION:
        loop()
    destroyIcon(onDemandFx[2])
    onDemandFx[2] = null
    wait()
    if RULE_CONDITION:
        loop()


rule "Load Leaderboard":
    @Condition isEditorOn == false
    lobbyHudText[3] = _("Leaderboard")
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isMainPageShown(localPlayer)),
        _(lobbyHudText[3]),
        lobbyAt(TITLE_ANGLE),
        TITLE_SIZE,
        Clip.NONE,
        REEVAL_STRING,
        HUD_ORANGE
    )
    # lb[0] and assistedLb[0] are unused, so these are -1 without runs
    lbRunCount = len(lb) - 1
    assistedRunCount = len(assistedLb) - 1
    # The assisted leaderboard's runs follow the regular one's, from lb[11], and the legacy
    # one's follow those, from lb[21], so they're all laid out in one go, and lbRowText and
    # lbRunText keep them the same way
    for index in range(1, 11):
        lb[10 + index] = assistedLb[index]
        lb[20 + index] = legacyLb[index]
    # From here on, legacyLb is its run count: -1 or 0 in a course without one, as it's unset
    legacyLb = len(legacyLb) - 1
    lbRowText = []
    lbRunText = []
    allTimeRunsText = ""
    allTimeAssistedText = ""
    for index in range(1, 31 if legacyLb > 0 else 21):
        # The row's place on its own leaderboard
        lbRank = (index - 1) % 10 + 1
        # Rows without a run say Open Spot (@0, as it's translated)
        if lb[index] == null:
            lbObj = "@0, -:--.--, -"
        else:
            lbObj = lb[index]
        # lbObj[i]: [0]name [1]time [2]mistakes, or an assisted run's ground time [3]rankColor
        # [4]Top 3 row [5]isAssisted
        lbObj = lbObj.split(",")
        lbObj[5] = index > 10 and index <= 20
        # The assisted board's empty rows get a ground time placeholder like the time's
        if lbObj[5] and lb[index] == null:
            lbObj[2] = "-:--.--"
        lbObj[1] = lbObj[1].replace(" ", "")
        lbObj[2] = lbObj[2].replace(" ", "")
        # Gold, silver and bronze, then the rest, and gray without a run
        lbObj[3] = (
            "<fg808080FF>"
            if lb[index] == null
            else ["<fgFFFF00FF>", "<fgB0C4DEFF>", "<fgC46A30FF>", "<fgFFFFFFFF>"][
                min(lbRank, 4) - 1
            ]
        )
        # The columns are padded to the same width: the rank's to 2 digits, the time's to 8
        # characters (a legacy time's -- to 2 digits too), and the score's to 3 digits, or to a
        # ground time (1:05.20), whose pad is 3 spaces, a 4th for its colon, and then 2
        # characters per missing digit
        lbRowText[index] = "{}\u00ad\n\u00ad{}{}.{}{}{} {}{}{}{} {}{}{}</fg>".format(
            LB_ROW_PAD.substring(0, 100 if lbObj[5] else 91),
            LB_DIGIT_PAD if lbRank <= 9 else "",
            lbRank,
            LB_ICON_GAP,
            iconString(Icon.BOLT),
            lbObj[3],
            lbObj[1],
            (
                LB_TIME_PAD
                if lb[index] == null
                else "{}{}".format(
                    LB_DIGIT_PAD if strLen(lbObj[1]) < 8 else "",
                    LB_DASH_PAD if index > 20 else ""
                )
            ),
            LB_ICON_GAP,
            (
                abilityIconString(Hero.WRECKING_BALL, Button.CROUCH)
                if lbObj[5]
                else iconString(Icon.SKULL)
            ),
            lbObj[2],
            (
                (
                    "   \u2007\u2007\u200a\u2004\u2005"
                    if lbObj[5]
                    else "    \u2005\u200a\u200a\u2004\u2005\u2004\u2005"
                )
                if lb[index] == null
                else "    \u2004\u2005\u2004\u2005\u2004\u2005".substring(
                    0, max(3, (16 if lbObj[5] else 10) - 2 * strLen(lbObj[2]))
                )
            ),
            lbObj[0]
        )
        # The row without its alignment, for the run info (lbRunInfo)
        lbRunText[index] = "{}.   {}{} {}   {} {}   {}</fg>".format(
            lbRank,
            iconString(Icon.BOLT),
            lbObj[3],
            lbObj[1],
            (
                abilityIconString(Hero.WRECKING_BALL, Button.CROUCH)
                if lbObj[5]
                else iconString(Icon.SKULL)
            ),
            lbObj[2],
            lbObj[0]
        )
        # The regular and assisted leaderboards' first 3 rows, placeholders and all, are their
        # All-Time Top 3 on the HUD (Run: Load HUD), laid out like the Lobby Top 3
        # (Completion: Record Top Run). The legacy one has none.
        if lbRank <= 3 and index <= 20:
            if lb[index] == null:
                lbObj[0] = "---"
            # The assisted one's scores are ground times, with a " _" instead of the ×. One row
            # is laid out for either, so topRunRow is only spelled out once, and the score is
            # worked out before it, as topRunRow spells it out 4 times.
            if index <= 10:
                lbObj[2] = "{}×".format(lbObj[2])
            lbObj[4] = topRunRow(
                "",
                lbRank - 1,
                lbObj[0],
                lbObj[2],
                index > 10,
                lbObj[1],
                false,
                index > 10
            )
            if index <= 10:
                allTimeRunsText = "{}{}".format(allTimeRunsText, lbObj[4])
            else:
                allTimeAssistedText = "{}{}".format(allTimeAssistedText, lbObj[4])
    lobbyHudText[20] = _("Open Spot")
    # The rows, which show the runs of the leaderboard each player picked (lbBoard)
    for index in range(1, 11):
        createInWorldText(
            getAllPlayers().filter(lambda localPlayer: isMainPageShown(localPlayer)),
            lbRowText[evalOnce(index) + localPlayer.lbBoard].replace(
                atMark(0), _(lobbyHudText[20])
            ),
            # Its own row's, as the position is reevaluated (REEVAL_STRING)
            lbPos[evalOnce(index)],
            ROW_SIZE,
            Clip.NONE,
            REEVAL_STRING,
            HUD_ORANGE
        )
    # The tabs that pick it (Select Input). The picked one is green, like the language a
    # player is reading, and the other orange, like the other languages, and either gets the
    # buttons' arrows while it's looked at. The arrows don't move its label, as they sit on
    # both sides of it, inside its pad.
    # On the HUD page, the first is its ballkour.com row, at the top like on the HUD: texts are
    # capped at 128 per server (Load Buttons).
    # With a legacy tab (lbTabCount), the side tabs' labels are further out, and the assisted
    # one's is in the middle, with no pad.
    lobbyHudText[13] = _("Unassisted")
    lobbyHudText[14] = _("Assisted")
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isLobbyPageShown(localPlayer)),
        (
            # ballkour.com with the course's credit under it, one line each
            [
                [
                    hudBoxLines[0].index(localPlayer.hudAim),
                    _(creditHudText)
                    .replace(atMark(0), COURSE_AUTHOR)
                    .replace(atMark(1), "{}".format(COURSE_ID))
                ]
            ].map(
                lambda v: (
                    "{}"
                    "\n{}"
                ).format(
                    hudBoxLine(
                        HUD_SITE, "ballkour.com", "ballkour.com", isLookAtBoxLine(v, 0)
                    ),
                    hudBoxLine(
                        HUD_CREDIT,
                        v[1],
                        "<fgB4B4B4FF>{}</fg>".format(v[1]),
                        isLookAtBoxLine(v, 1)
                    )
                )
            )[
                0
            ]
            if isHudPage(localPlayer)
            else "{}{}{}­".format(
                lobbyButton(_(lobbyHudText[13]), lbAimTab(LP_UP, LP_ACR) == 0),
                LB_TAB_PAD,
                evalOnce(LB_TAB_LEGACY_PAD if legacyLb > 0 else "")
            )
        ),
        hudBoxPos[0] if isHudPage(localPlayer) else lbPos[11],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        (
            HUD_ORANGE
            if localPlayer.lbBoard and not isHudPage(localPlayer)
            else HUD_GREEN
        )
    )
    # The assisted tab (1) and, in a course with a legacy leaderboard, the legacy one (2)
    # share a definition, as every text costs elements, and a legacy tab is only made where
    # there's one, as every text counts toward the cap (Load Buttons). Their labels are
    # lobbyHudText[14] and [21].
    lobbyHudText[21] = _("Legacy")
    for index in range(1, lbTabCount):
        createInWorldText(
            getAllPlayers().filter(lambda localPlayer: isMainPageShown(localPlayer)),
            "­{}{}".format(
                evalOnce(
                    "{}{}".format(LB_TAB_PAD, LB_TAB_LEGACY_PAD)
                    if index == 2
                    else ("" if legacyLb > 0 else LB_TAB_PAD)
                ),
                lobbyButton(
                    _(lobbyHudText[evalOnce(7 + 7 * index)]),
                    lbAimTab(LP_UP, LP_ACR) == evalOnce(index)
                )
            ),
            lbPos[11],
            ROW_SIZE,
            Clip.NONE,
            REEVAL_STRING_AND_COLOR,
            HUD_GREEN if localPlayer.lbBoard == evalOnce(10 * index) else HUD_ORANGE
        )
    # Lobby Stats' way back to the buttons and leaderboard, only made where Lobby Stats is,
    # as every text counts toward the cap (Load Buttons). The HUD page's Back uses its label.
    lobbyHudText[4] = _("Back")
    if isLobbyStatsOn:
        createInWorldText(
            getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
            lobbyButton(_(lobbyHudText[4]), isAimingAtBack(LP_UP, LP_ACR)),
            lobbyPos[6],
            BUTTON_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_AND_STRING,
            HUD_GREEN
        )
    # The rows are made, and lbRowText and lbRunText keep what they need
    lb = null
    assistedLb = null
    lbObj = null
    # Courses without runs on either leaderboard have no run info
    if lbRunCount <= 0 and assistedRunCount <= 0:
        return
    # Each run's date and link, as the strings Show Run Info's texts pick from. A course
    # without a loadRunInfo calls nothing.
    lbRunInfoText = []
    loadRunInfo()
    # Arrows on either side of the row the player is looking at, so they can see which run
    # Interact opens. The 102 spaces between them clear the widest row. Only its position
    # changes (changing its text too flickered): looking at no run moves it to lbPos[0],
    # far below the lobby.
    lbPos[0] = lbPos[1] + vect(0, -1000, 0)
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isMainPageShown(localPlayer)),
        (
            "{}                                                   "
            "                                                   {}"
        ).format(iconString(Icon.ARROW_RIGHT), iconString(Icon.ARROW_LEFT)),
        lbPos[lbAimRow(localPlayer, LP_UP, LP_ACR)],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_POSITION,
        HUD_ORANGE
    )
    # The blank lines around a run's info (lbRunInfo): [0] above its row and [1] below its
    # link, and [2] above the close line, which is its 14th of 21 lines, and [3] below the
    # [4] line under it. Each is a soft hyphen, as Overwatch drops empty lines. [4] is as
    # wide as the longest link: a text's lines start at the left edge of its widest line, so
    # with this in them the overlaid texts, the row and the close line all start at the same
    # spot, whatever their link.
    lbRunPad = [
        "­\n­\n­\n­\n­\n­\n­\n­\n­\n",
        "\n­\n­\n­\n­\n­\n­\n­\n­\n­",
        "­\n­\n­\n­\n­\n­\n­\n­\n­\n­\n­\n­\n­\n",
        "\n­\n­\n­\n­\n­\n­",
        "                                                                                                              ­"
    ]
    # Shown under an open run's info (lbRunInfo)
    lobbyHudText[1] = _("Close: <fgFFFFFFFF>@0</fg>")
    # Under the rows, while the picked leaderboard has runs to click on
    lobbyHudText[5] = _("Click on a Run to View More Info")
    createInWorldText(
        getAllPlayers().filter(
            lambda localPlayer: isMainPageShown(localPlayer)
            and lbClickableRuns(localPlayer) > 0
        ),
        _(lobbyHudText[5]),
        # A little closer than a row, to stay clear of the ultimate's circle from START_ANGLE
        lobbyAt(LB_ANGLE + ROW_SPACING * 9.85),
        HINT_SIZE,
        Clip.NONE,
        REEVAL_STRING,
        HUD_ORANGE
    )


# The white of a HUD page row's values and keys, as the HUD has them, gray with the rest of
# the row while its line is off, as a row's color can't reach the colors inside its text
macro hudPageWhite(hudLine):
    ("<fg808080FF>" if localPlayer.hudHidden[hudLine] else "<fgFFFFFFFF>")


# A line's own text, its white values and keys gray while the line is off
macro hudPageText(text, hudLine):
    text.replace("<fgFFFFFFFF>", hudPageWhite(hudLine))


rule "Load Languages":
    @Condition isEditorOn == false
    lobbyHudText[6] = _("Language")
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isMainPageShown(localPlayer)),
        _(lobbyHudText[6]),
        languageAt(TITLE_ANGLE),
        LANGUAGE_TITLE_SIZE,
        Clip.NONE,
        REEVAL_STRING,
        HUD_ORANGE
    )
    # Each in its own language, in the order of #!translations (ballkour.opy). The one a
    # player is reading is green.
    langNames = [
        "English",
        "Deutsch",
        "Español",
        "Français",
        "Italiano",
        "日本語",
        "한국어",
        "Polski",
        "Português",
        "Русский",
        "ไทย",
        "Türkçe",
        "简体中文",
        "繁體中文"
    ]
    # A language's row is also the HUD page's right column's row at the same place in its
    # column (hudRightPos), showing the HUD line it turns on and off: one text for both, as
    # texts are capped at 128 per server (Load Buttons). The one language a player is reading
    # is green. A HUD row gets the buttons' arrows while it's looked at, as its width differs
    # by language, so no one gap clears it everywhere. Rows 1 to 6 and the Top 3s line up
    # with the rest of their box at one left edge (lobbyArrows[3] and [4]), with the arrows'
    # room kept while they aren't looked at.
    # All 14 are made in one loop, as each written out cost ~200 elements: what differs by row
    # is looked up by its number, and only its value is read live. Its line's text is taken
    # as it's made (evalOnce), so this waits a tick for the HUD's to be set (splits.opy comes
    # later). The rows' gaps are how many box gaps are above each (Load HUD Page).
    wait()
    for index in range(1, LANGUAGES + 1):
        createInWorldText(
            getAllPlayers().filter(lambda localPlayer: isLobbyPageShown(localPlayer)),
            (
                lobbyArrows[
                    (localPlayer.hudAim == evalOnce(HUD_RUNS - 1 + index))
                    + evalOnce(3 * (index < 7 or index > 12))
                ].replace(
                    "@",
                    localPlayer.hudRows[evalOnce(index)].replace(
                        "<fgFFFFFFFF>", hudPageWhite(evalOnce(HUD_RUNS - 1 + index))
                    )
                )
                if isHudPage(localPlayer)
                else langNames[evalOnce(index - 1)]
            ),
            (
                hudRightPos[evalOnce(index)]
                if isHudPage(localPlayer)
                else langPos[evalOnce(index)]
            ),
            LANGUAGE_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
            (
                (
                    rgb(128, 128, 128)
                    if localPlayer.hudHidden[evalOnce(HUD_RUNS - 1 + index)]
                    else HUD_ORANGE
                )
                if isHudPage(localPlayer)
                else (
                    HUD_GREEN
                    if localPlayer.__languageIndex__ == evalOnce(index - 1)
                    else HUD_ORANGE
                )
            )
        )
    # The languages' arrows, one text that moves to the language looked at. The names are
    # short, so one width clears them all. The HUD page's rows are wider and differ by
    # language, so they carry their own arrows, like the buttons (Load Languages).
    createInWorldText(
        getAllPlayers().filter(
            lambda localPlayer: isLobbyPageShown(localPlayer)
            and not isHudPage(localPlayer)
        ),
        "{}                          {}".format(
            iconString(Icon.ARROW_RIGHT), iconString(Icon.ARROW_LEFT)
        ),
        langPos[langAimRow(langUp(localPlayer), LP_ACR)],
        LANGUAGE_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_POSITION,
        HUD_ORANGE
    )


# The colors of the CP rings and end rings, and of the end rings' light shafts, this player
# sees, on the Settings page, each a row like the leaderboard's: its label, then the color's
# name in that color, with the buttons' arrows while it's looked at. Either fire or Interact
# picks the next color, Secondary Fire the one before (Select Input). Each player starts on
# Course Default, the course's own colors (Player: Joins), and only sees their own.
rule "Load Ring Colors":
    @Condition hasSettingsPage == true
    lobbyHudText[15] = _("Colors")
    createInWorldText(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.lobbyPage == SETTINGS_PAGE
        ),
        _(lobbyHudText[15]),
        lobbyAt(TITLE_ANGLE),
        TITLE_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    # The editor's Defaults page's labels too
    lobbyHudText[16] = _("CP Ring: @0")
    lobbyHudText[17] = _("End Ring: @0")
    # The end ring's light shaft (user, 2026-11-30: was only on fly-through CPs), past [18],
    # the HUD page's
    lobbyHudText[19] = _("Light Shaft: @0")
    for index in range(3):
        createInWorldText(
            getAllPlayers().filter(
                lambda localPlayer: localPlayer.lobbyPage == SETTINGS_PAGE
            ),
            lobbyButton(
                _(lobbyHudText[evalOnce(16 + index + (index == 2))]).replace(
                    atMark(0),
                    "{}{}</fg>".format(
                        ringColors[2][localPlayer.ringColor[evalOnce(index)]],
                        _(
                            ringColors[1][
                                colorNameIndex(
                                    localPlayer.ringColor[evalOnce(index)],
                                    evalOnce(index)
                                )
                            ]
                        )
                    )
                ),
                ringAimRow(LP_UP, LP_ACR) == evalOnce(index) + 1
            ),
            lobbyAt(ROW_ANGLE + ROW_SPACING * index),
            ROW_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_AND_STRING,
            HUD_ORANGE
        )
    # Misc, under Colors: how Reset CP and Reset Run (New Run) go, Hold (as before) or Press
    # (at once), from resetPress.
    lobbyHudText[22] = _("Misc.")
    createInWorldText(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.lobbyPage == SETTINGS_PAGE
        ),
        _(lobbyHudText[22]),
        lobbyAt(MISC_TITLE_ANGLE),
        TITLE_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    lobbyHudText[23] = _("Reset CP: @0")
    lobbyHudText[24] = _("Reset Run: @0")
    lobbyHudText[25] = _("Press")
    lobbyHudText[26] = _("Hold")
    for index in range(2):
        createInWorldText(
            getAllPlayers().filter(
                lambda localPlayer: localPlayer.lobbyPage == SETTINGS_PAGE
            ),
            lobbyButton(
                _(lobbyHudText[evalOnce(23 + index)]).replace(
                    atMark(0),
                    "<fgFFFFFFFF>{}</fg>".format(
                        _(lobbyHudText[25])
                        if isResetPress(localPlayer, evalOnce(index))
                        else _(lobbyHudText[26])
                    )
                ),
                miscAimRow(LP_UP, LP_ACR) == evalOnce(index) + 1
            ),
            lobbyAt(MISC_ROW_ANGLE + ROW_SPACING * index),
            ROW_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_AND_STRING,
            HUD_ORANGE
        )


rule "Load Stats Page":
    @Condition isEditorOn == false
    @Condition isLobbyStatsOn == true

    # Only the host can open it. Its rows line up with the leaderboard's.
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Lobby Stats",
        lobbyAt(TITLE_ANGLE),
        TITLE_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Elapsed Time: <fgFFFFFFFF>{}</fg>".format(
            elapsedTimeFormatted if not isDebugOn else elapsedTime
        ),
        lbPos[1],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "New Players: <fgFFFFFFFF>{}</fg>".format(lobbyStats[0]),
        lbPos[2],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Rejoins: <fgFFFFFFFF>{}</fg>".format(lobbyStats[1]),
        lbPos[3],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Legit Runs: <fgFFFFFFFF>{}</fg>".format(lobbyStats[2]),
        lbPos[4],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Total Run Time: <fgFFFFFFFF>{}</fg>".format(lobbyStats[4]),
        lbPos[5],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Total Mistakes: <fgFFFFFFFF>{}</fg>".format(lobbyStats[5]),
        lbPos[6],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Avg Run Time: <fgFFFFFFFF>{}</fg>".format(lobbyStats[7]),
        lbPos[7],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: localPlayer.lobbyPage == 2),
        "Avg Mistakes: <fgFFFFFFFF>{}</fg>".format(lobbyStats[8]),
        lbPos[8],
        ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        HUD_ORANGE
    )


# A strike over a text: a line of em dashes, dashes[language] long (en, de, es, fr, it, ja, ko,
# pl, pt, ru, th, tr, zh_cn, zh_tw), as the Workshop has no strikethrough. Up to 50 fit.
macro strikeDashes(dashes):
    "——————————————————————————————————————————————————".substring(
        0, dashes[localPlayer.__languageIndex__]
    )


# A box's text, on its last line (Load HUD Page)
macro hudBoxText(box, text, color):
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isHudPage(localPlayer)),
        text,
        hudBoxPos[box],
        HUD_ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_AND_STRING,
        color
    )
    hudPageTexts.append(getLastCreatedText())


# The scorecard with made-up players, for the HUD page (Load HUD Page) and the lobby finder,
# whose host is usually alone (Lobby Finder: Load HUD): 12 players, each section of it
# (disqualified, Assist Mode, freemode, spectating, lobby) and mark (skipped CP, assisted
# run). Laid out like the real one (Run: Update Scorecard).
macro madeUpScorecard = "{}    {}       {}{}".format(
    iconString(Icon.FLAG),
    iconString(Icon.BOLT),
    iconString(Icon.SKULL),
    (
        "\n87     6:41       12     GrappleGod <fgFF4646FF>»</fg>"
        "\n64     5:02       8       HammondFan<fgFF80C0FF>•</fg>"
        "\n41     3:57       6       Minefield"
        "\n30     2:48       21     RollOut"
        "\n22     2:05       3       SpinnyBoi"
        "\n9       58           30     BallPit"
        "\n<fgFF4646FF>52     4:20       15     PileDriver</fg> <fgFF4646FF>×</fg>"
        "\n<fgFF80C0FF>46     4:48       2       WreckingCrew</fg>"
        "\n<fgCB87FFFF>70     9:15       40     ShieldSurfer</fg> <fgFF4646FF>×</fg>"
        "\n<fgCB87FFFF>15     1:30       2       Hamsterdam</fg>"
        "\n<fg00BEFFFF>33     3:10       9       MechaMouse</fg>"
        "\n<fg808080FF>0       0             0       QuickSilver</fg>"
    )
)


# And the Lobby Top 3's rows, for the same two (Completion: Record Top Run)
macro madeUpTopRuns = (
    "\n<fgFFFF00FF>1   4:15.66     7×     DizzyDrifter</fg>"
    "\n<fgB0C4DEFF>2   4:31.40     13×   SlamJam</fg><fgFF80C0FF>•</fg>"
    "\n<fgC46A30FF>3   5:07.93     18×   LooseCannon</fg>"
)


rule "Load HUD Page":
    @Condition hasSettingsPage == true
    # hudBoxLines[i]: the HUD_ numbers of box i's lines. [0] ballkour.com and the credit,
    # [1] to [5] the left column's, [6] Checkpoint Messages, [7] to [10] the right column's.
    hudBoxLines = [
        [HUD_SITE, HUD_CREDIT],
        [HUD_CONTROLS, HUD_FAQ, HUD_HINTS],
        [HUD_DISQUALIFIED, HUD_ASSIST, HUD_FREEMODE],
        [HUD_SPECTATORS, HUD_SPECTATING],
        [HUD_FREECAM, HUD_DISCONNECTED],
        [HUD_SCORECARD],
        [HUD_CP_MESSAGES],
        [HUD_RUNS, HUD_ATTEMPTS, HUD_CP_MISTAKES],
        [HUD_CP, HUD_TIME, HUD_MISTAKES],
        [
            HUD_SPLIT_CP,
            HUD_ATTEMPT,
            HUD_ATTEMPT_STATS,
            HUD_SPLIT,
            HUD_SPLIT_STATS,
            HUD_PACE,
            HUD_SPEED
        ],
        [HUD_ALL_TIME_TOP, HUD_LOBBY_TOP]
    ]
    # Where a look at each box is measured from (Select Input)
    hudBoxAcross = [
        0,
        HUD_LEFT_AIM,
        HUD_LEFT_AIM,
        HUD_LEFT_AIM,
        HUD_LEFT_AIM,
        HUD_LEFT_AIM,
        0,
        HUD_ACROSS,
        HUD_ACROSS,
        HUD_ACROSS,
        HUD_ACROSS
    ]
    # hudBoxTop[i]: the page angle of box i's first line. ballkour.com stays at TITLE_ANGLE,
    # with the credit under it. The left column's boxes start on its 1st, 4th, 7th, 9th and
    # 11th lines, and the right column's on its 1st, 4th, 7th and 13th, each a line's gap
    # further down than the one above. Checkpoint Messages is in the middle at the bottom,
    # about where the game shows them (user, 2026-12-22), a line's gap under the right
    # column's last line, so a long translation doesn't run into it.
    hudBoxTop = [
        TITLE_ANGLE,
        ROW_ANGLE,
        ROW_ANGLE + HUD_LINE_GAP * 4,
        ROW_ANGLE + HUD_LINE_GAP * 8,
        ROW_ANGLE + HUD_LINE_GAP * 11,
        ROW_ANGLE + HUD_LINE_GAP * 14,
        ROW_ANGLE + HUD_LINE_GAP * 19,
        ROW_ANGLE,
        ROW_ANGLE + HUD_LINE_GAP * 4,
        ROW_ANGLE + HUD_LINE_GAP * 8,
        ROW_ANGLE + HUD_LINE_GAP * 16
    ]
    # Each box's text sits on its last line: ballkour.com's in the page's middle and the
    # left column's at HUD_LEFT_ACROSS. The right column's rows are a text each (Load
    # Languages).
    hudBoxPos = [lobbyAt(TITLE_ANGLE + HUD_LINE_GAP)]
    for index in range(1, 6):
        hudBoxPos[index] = columnAt(
            hudBoxTop[index] + HUD_LINE_GAP * (len(hudBoxLines[index]) - 1),
            HUD_LEFT_ACROSS
        )
    hudBoxPos[6] = lobbyAt(hudBoxTop[6])
    # The right column's rows, by language row: Speed is under the 12th, its own text (Show
    # HUD Page), so the Top 3s are a line lower. Its 3 boxes that are one text on the HUD sit
    # at HUD_RIGHT_ACROSS, so they line up (Load Languages).
    hudRightPos = []
    for index in range(1, 16):
        hudRightPos[index] = columnAt(
            ROW_ANGLE
            + HUD_LINE_GAP
            * (index - 1 + [0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 2, 2, 4, 4, 0][index]),
            [0, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0][index]
            * (HUD_RIGHT_ACROSS - HUD_ACROSS)
            + HUD_ACROSS
        )
    # The scorecard and the Top 3s show full on the page, with made-up players, so turning
    # them off shows the room they can take, and runs that aren't anyone's real ones. Laid out
    # like the real ones (Load Leaderboard, Record Top Run).
    hudPageScorecard = madeUpScorecard
    hudPageAllTimeText = (
        "\n<fgFFFF00FF>1   3:41.07     4×     TurboHamster</fg>"
        "\n<fgB0C4DEFF>2   3:48.52     9×     OrbWeaver</fg>"
        "\n<fgC46A30FF>3   4:02.19     11×   BoopMachine</fg>"
    )
    hudPageTopRunsText = madeUpTopRuns


rule "Show HUD Page":
    @Condition hasSettingsPage == true
    @Condition getAllPlayers().any(lambda p: isHudPage(p)) == true

    # Its texts only exist while someone's on it, as every text's definition adds to the
    # server's load, like an open run's info (lbRunInfo). The HUD itself shows around the
    # page (isCourseHudShown), lines that only show sometimes too, so turning a row off shows
    # what goes and what moves up. Its own texts are all made in one tick (8 of them), as
    # the main page's texts it borrows wait for them (isLobbyPageShown). Its ballkour.com row
    # is the leaderboard's first tab (Load Leaderboard).
    hudPageTexts = []
    # The left column, a text per box, each line's color in the text. Each starts with
    # HUD_LEFT_PAD, so they all line up.
    hudBoxText(
        1,
        [
            [
                hudBoxLines[1].index(localPlayer.hudAim),
                _(runHudText).replace(atMark(0), inputBindingString(Button.ULTIMATE)),
                _(faqHudText[0])
                .replace(atMark(0), inputBindingString(Button.ULTIMATE))
                .replace(atMark(1), inputBindingString(Button.MELEE)),
                _(hintsHudText[0])
                .replace(atMark(0), "")
                .replace(atMark(1), "<fgFFFFFFFF>")
                .replace(atMark(2), inputBindingString(Button.ULTIMATE))
                .replace(atMark(3), inputBindingString(Button.ABILITY_2))
            ]
        ].map(
            lambda v: (
                "{}"
                "\n{}"
                "\n{}"
                "\n{}"
            ).format(
                HUD_LEFT_PAD,
                hudBoxLine(HUD_CONTROLS, v[1], v[1], isLookAtBoxLine(v, 0)),
                hudBoxLine(HUD_FAQ, v[2], v[2], isLookAtBoxLine(v, 1)),
                hudBoxLine(HUD_HINTS, v[3], v[3], isLookAtBoxLine(v, 2))
            )
        )[
            0
        ],
        HUD_ORANGE
    )
    # Disqualified and Assisted Run can't be turned off (Run: isDisqualifiedLineShown,
    # isAssistLineShown), so they share a line that never grays out or gets arrows, and a
    # second text strikes it through (below). The box's color is Freemode On's, so its
    # arrows are too.
    hudBoxText(
        2,
        [
            [
                hudBoxLines[2].index(localPlayer.hudAim),
                _(counterHudText[4]).replace("\n", ""),
                "{} / {}".format(_(freemodeHudText), _(practiceModeHudText))
            ]
        ].map(
            lambda v: (
                "{}"
                "\n{}<fgFF4646FF>{} /</fg> <fgFF80C0FF>{}</fg>{}"
                "\n{}"
                "\n{}"
            ).format(
                HUD_LEFT_PAD,
                HUD_ARROW_ROOM_L,
                _(counterHudText[3]).replace("\n", ""),
                _(counterHudText[7]).replace("\n", ""),
                HUD_ARROW_ROOM_R,
                hudBoxLine(
                    HUD_ASSIST,
                    v[1],
                    "<fgFF80C0FF>{}</fg>".format(v[1]),
                    isLookAtBoxLine(v, 1)
                ),
                hudBoxLine(HUD_FREEMODE, v[2], v[2], isLookAtBoxLine(v, 2))
            )
        )[
            0
        ],
        rgb(203, 135, 255)
    )
    # The strike: the box's lines, so it lines up with it, Disqualified / Assisted Run's an em
    # dash line (strikeDashes) and the others soft hyphens, which show nothing. The dashes are
    # counted per language to cover each translation (an em dash is about 12 px wide at 1080p),
    # scaled from Disqualified's measured counts by length, so not measured yet (2026-11-28).
    hudBoxText(
        2,
        (
            "{}"
            "\n{}{}"
            "\n­"
            "\n­"
        ).format(
            HUD_LEFT_PAD,
            HUD_ARROW_ROOM_L,
            strikeDashes([19, 23, 23, 19, 22, 11, 12, 33, 25, 30, 17, 21, 16, 16])
        ),
        HUD_RED
    )
    hudBoxText(
        3,
        [
            [
                hudBoxLines[3].index(localPlayer.hudAim),
                _(spectatorHudText[4])
                .replace("\n", "")
                .replace(atMark(0), "<fgFFFFFFFF>{}</fg>".format(HUD_PAGE_SPECTATORS)),
                _(spectatorHudText[0]).replace("\n", "")
            ]
        ].map(
            lambda v: (
                "{}"
                "\n{}"
                "\n{}"
            ).format(
                HUD_LEFT_PAD,
                hudBoxLine(HUD_SPECTATORS, v[1], v[1], isLookAtBoxLine(v, 0)),
                hudBoxLine(HUD_SPECTATING, v[2], v[2], isLookAtBoxLine(v, 1))
            )
        )[
            0
        ],
        rgb(0, 190, 255)
    )
    hudBoxText(
        4,
        [
            [
                hudBoxLines[4].index(localPlayer.hudAim),
                _(spectatorHudText[2]),
                _(spectatorHudText[3])
            ]
        ].map(
            lambda v: (
                "{}"
                "\n{}"
                "\n{}"
            ).format(
                HUD_LEFT_PAD,
                hudBoxLine(HUD_FREECAM, v[1], v[1], isLookAtBoxLine(v, 0)),
                hudBoxLine(
                    HUD_DISCONNECTED,
                    v[2],
                    "<fgFFFFFFFF>{}</fg>".format(v[2]),
                    isLookAtBoxLine(v, 1)
                )
            )
        )[
            0
        ],
        HUD_ORANGE
    )
    # The scorecard's rows are other players, so it gets a name
    lobbyHudText[10] = _("Scorecard")
    hudBoxText(
        5,
        [[hudBoxLines[5].index(localPlayer.hudAim), _(lobbyHudText[10])]].map(
            lambda v: (
                "{}"
                "\n{}"
            ).format(
                HUD_LEFT_PAD,
                hudBoxLine(HUD_SCORECARD, v[1], v[1], isLookAtBoxLine(v, 0))
            )
        )[0],
        HUD_ORANGE
    )
    # The small messages about the CP, which only show for a moment, so they get a name too
    lobbyHudText[27] = _("Checkpoint Messages")
    hudBoxText(
        6,
        hudBoxLine(
            HUD_CP_MESSAGES,
            _(lobbyHudText[27]),
            _(lobbyHudText[27]),
            localPlayer.hudAim == HUD_CP_MESSAGES
        ),
        HUD_ORANGE
    )
    # Speed, under Pace, the one right column row that isn't a language's
    createInWorldText(
        getAllPlayers().filter(lambda localPlayer: isHudPage(localPlayer)),
        lobbyButton(
            hudPageText(_(splitsHudText[5]).replace(atMark(0), "0.0"), HUD_SPEED),
            localPlayer.hudAim == HUD_SPEED
        ),
        hudRightPos[15],
        HUD_ROW_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_STRING_AND_COLOR,
        rgb(128, 128, 128) if localPlayer.hudHidden[HUD_SPEED] else HUD_ORANGE
    )
    hudPageTexts.append(getLastCreatedText())
    # The borrowed texts show in the same tick, so both sides show up together
    isHudPageReady = true
    waitUntil(not getAllPlayers().any(lambda p: isHudPage(p)), Math.INFINITY)
    isHudPageReady = false
    for index in range(len(hudPageTexts)):
        destroyInWorldText(hudPageTexts[index])
    # Rechecks a tick later, like the sync rules, in case someone opened it in the same tick
    wait()
    if RULE_CONDITION:
        loop()


# Players who look too far from the page are turned back toward it, so it never leaves
# their screen. These are global rules rather than eachPlayer ones, as every eachPlayer rule
# adds to the server's load, and everyone in the lobby turns toward the same direction, as
# their cameras are all at lobbyCam. The turn runs on the server, so it starts a round trip after
# they look past PULL_ANGLE.
# In the lobby finder, only Preview's Wrecking Ball, which shows the lobby as its players see
# it (user, 2026-11-29): the cat's page follows its look (Lobby Finder: Follow)
macro isPulled(p):
    (
        (isPullStarting(p) and p.getHero() == Hero.WRECKING_BALL)
        if isLobbyFinderOn
        else isPullStarting(p)
    )


rule "Pull Back":
    @Condition isEditorOn == false
    @Condition getAllPlayers().any(lambda p: isPulled(p)) == true

    lobbyPulled = getAllPlayers().filter(lambda p: isPulled(p))
    lobbyPulled.startFacing(
        pageDir(START_ANGLE), PULL_RATE, Relativity.TO_WORLD, FacingReeval.NONE
    )
    lobbyPulled.isPulledToPage = true
    # Rechecks a tick later, like the sync rules, in case someone else looked away in the
    # same tick
    wait()
    if RULE_CONDITION:
        loop()


rule "Release":
    @Condition isEditorOn == false
    @Condition getAllPlayers().any(lambda p: isPullEnding(p)) == true

    lobbyPulled = getAllPlayers().filter(lambda p: isPullEnding(p))
    lobbyPulled.stopFacing()
    lobbyPulled.isPulledToPage = false
    wait()
    if RULE_CONDITION:
        loop()


# Interact picks a button, and so does either fire, which don't shoot in the lobby (Load).
# Melee closes an open run's info, like the FAQ.
rule "Select Input":
    @Event eachPlayer
    @Condition isEditorOn == false
    # The lobby finder's page is only to look at, and its fires are its own (Lobby Finder:
    # Input)
    @Condition isLobbyFinderOn == false
    @Condition (
        eventPlayer.isHoldingButton(Button.INTERACT)
        or eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
        or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
        or eventPlayer.isHoldingButton(Button.MELEE)
    ) == true
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition eventPlayer.isInLobby == true
    @Condition eventPlayer.isLoading == false
    # Either fire turns the FAQ's pages
    @Condition eventPlayer.faqPage == 0

    # Where they're looking as they click, worked out once for every test below (EP_UP)
    eventPlayer.lobbyLook = vect(
        lookUp(eventPlayer), pageAcross(eventPlayer), langUp(eventPlayer)
    )
    # The button they're looking at, which every page but the stats page has
    eventPlayer.lobbyAim = buttonAimRow(EP_UP, EP_ACR)
    if eventPlayer.isHoldingButton(Button.MELEE):
        # Wherever they're looking
        if eventPlayer.lbInfoRow != 0:
            eventPlayer.lbInfoRow = 0
            showRunInfo()
    elif eventPlayer.lobbyPage == 1:
        if eventPlayer.lobbyAim == 1:
            newRun()
        elif eventPlayer.lobbyAim == 2:
            if canResumeRun(eventPlayer):
                resumeRun()
        elif eventPlayer.lobbyAim == 3:
            toggleSpectator()
        elif eventPlayer.lobbyAim == 4:
            # Once a fire is let go, as either fire turns the FAQ's pages (FAQ: Open)
            waitUntil(
                not eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                and not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE),
                Math.INFINITY
            )
            eventPlayer.faqPage = 1
        elif eventPlayer.lobbyAim == 5:
            eventPlayer.lobbyPage = SETTINGS_PAGE
        elif (
            isLobbyStatsOn
            and isAimingAtLobbyStats(statsUp(eventPlayer), EP_ACR)
            and "{}".format(eventPlayer) == hostPlayerName
        ):
            eventPlayer.lobbyPage = 2
        else:
            eventPlayer.lobbyAim = langAimRow(EP_LANG_UP, EP_ACR)
            if eventPlayer.lobbyAim > 0:
                eventPlayer.__languageIndex__ = eventPlayer.lobbyAim - 1
            else:
                # A tab picks its leaderboard (lbBoard): 0 for the regular one's on the left,
                # 10 for the assisted one's next to it, and 20 for the legacy one's on the
                # right, in courses with one. Picking another closes its open run.
                eventPlayer.lobbyAim = lbAimTab(EP_UP, EP_ACR)
                if eventPlayer.lobbyAim < 0 or eventPlayer.lobbyAim >= lbTabCount:
                    eventPlayer.lobbyAim = -1
                else:
                    eventPlayer.lobbyAim *= 10
                if eventPlayer.lobbyAim >= 0:
                    if eventPlayer.lobbyAim != eventPlayer.lbBoard:
                        eventPlayer.lbBoard = eventPlayer.lobbyAim
                        if eventPlayer.lbInfoRow != 0:
                            eventPlayer.lbInfoRow = 0
                            showRunInfo()
                elif lbRunCount > 0 or assistedRunCount > 0:
                    # A row's run, on the picked leaderboard: lbInfoRow 1 to 10 for the
                    # regular one's, 11 to 20 for the assisted one's (lbRunText). The legacy
                    # one's can't be picked (lbClickableRuns).
                    eventPlayer.lobbyAim = lbAimRow(eventPlayer, EP_UP, EP_ACR)
                    if eventPlayer.lobbyAim > 0:
                        eventPlayer.lobbyAim += eventPlayer.lbBoard
                    # Looking at the open run again hides it, like looking away from the runs
                    if eventPlayer.lobbyAim == eventPlayer.lbInfoRow:
                        eventPlayer.lobbyAim = 0
                    if eventPlayer.lobbyAim != eventPlayer.lbInfoRow:
                        eventPlayer.lbInfoRow = eventPlayer.lobbyAim
                        showRunInfo()
    elif isHudPage(eventPlayer):
        if eventPlayer.lobbyAim == 1:
            if canResumeRun(eventPlayer):
                resumeRun()
        elif eventPlayer.lobbyAim == 2:
            # Hide All, which leaves Disqualified on, or Show All once every other line is off
            if areHudLinesAllOff(eventPlayer):
                eventPlayer.hudHidden = eventPlayer.hudHidden.map(lambda line: false)
            else:
                eventPlayer.hudHidden = eventPlayer.hudHidden.map(
                    lambda line, i: i != HUD_DISQUALIFIED
                )
        elif eventPlayer.lobbyAim == 3:
            # Back to the Settings page, which opened it
            eventPlayer.lobbyPage = SETTINGS_PAGE
        else:
            # The line the arrows are on (Lobby Aim). Disqualified can't be turned off (Run:
            # isDisqualifiedLineShown), so it never gets them.
            if eventPlayer.hudAim >= 0:
                eventPlayer.hudHidden[eventPlayer.hudAim] = not eventPlayer.hudHidden[
                    eventPlayer.hudAim
                ]
    elif eventPlayer.lobbyPage == SETTINGS_PAGE:
        if eventPlayer.lobbyAim == 1:
            if canResumeRun(eventPlayer):
                resumeRun()
        elif eventPlayer.lobbyAim == 2:
            loadHudRows()
            eventPlayer.lobbyPage = HUD_PAGE
        elif eventPlayer.lobbyAim == 3:
            eventPlayer.lobbyPage = 1
        else:
            # A color's row picks the next color, or with Secondary Fire the one before,
            # Course Default (RING_COURSE) among them (Load Ring Colors)
            eventPlayer.lobbyAim = ringAimRow(EP_UP, EP_ACR) - 1
            if eventPlayer.lobbyAim >= 0:
                eventPlayer.ringColor[eventPlayer.lobbyAim] = (
                    eventPlayer.ringColor[eventPlayer.lobbyAim]
                    + (
                        RING_COLORS
                        if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                        else 1
                    )
                ) % (RING_COLORS + 1)
                resolveCpColors()
            else:
                # A Misc row switches between Hold and Press (Load Ring Colors)
                eventPlayer.lobbyAim = miscAimRow(EP_UP, EP_ACR) - 1
                if eventPlayer.lobbyAim >= 0:
                    eventPlayer.resetPress[eventPlayer.lobbyAim] = (
                        not eventPlayer.resetPress[eventPlayer.lobbyAim]
                    )
    elif isAimingAtBack(EP_UP, EP_ACR):
        eventPlayer.lobbyPage = 1


# The HUD page's right column's rows (Load Languages), with their values, which don't change
# in the lobby, built once when the page opens rather than by every row every frame
def loadHudRows():
    @Name "Load HUD Rows"

    # Only for the HUD page, which editor builds leave out
    if not isEditorOn:
        for eventPlayer.index in range(1, 16):
            eventPlayer.hudRows[eventPlayer.index] = (
                [
                    0,
                    counterHudText[0],
                    counterHudText[1],
                    counterHudText[6],
                    ["{} @0/{}".format(iconString(Icon.FLAG), lastCp)],
                    ["{} @0".format(iconString(Icon.BOLT))],
                    [atMark(0)],
                    ["{} @0".format(iconString(Icon.FLAG))],
                    splitsHudText[0],
                    splitsHudText[1],
                    splitsHudText[2],
                    # The split's Best/Avg, the same text as the attempt's (Splits: Load HUD)
                    splitsHudText[1],
                    splitsHudText[4],
                    allTimeRunsHudText,
                    topRunsHudText,
                    splitsHudText[5]
                ][eventPlayer.index][
                    eventPlayer.__languageIndex__
                    * (eventPlayer.index < 4 or eventPlayer.index > 7)
                ]
                .replace("\n", "   " if (eventPlayer.index - 10) ** 2 == 1 else "")
                .replace(
                    atMark(0),
                    (
                        "<fgFFFFFFFF>@0</fg>"
                        if floor(5390 / 2**eventPlayer.index) % 2 == 1
                        else atMark(0)
                    )
                )
                .replace(
                    atMark(0),
                    [
                        "",
                        "{}".format(eventPlayer.runCount),
                        "{}".format(eventPlayer.cpAttempts[eventPlayer.runCurrentCp]),
                        "{}".format(eventPlayer.cpMistakes[eventPlayer.runCurrentCp]),
                        "{}".format(eventPlayer.viewCp),
                        eventPlayer.runTimeFormatted,
                        (
                            "{} {}".format(
                                abilityIconString(Hero.WRECKING_BALL, Button.CROUCH),
                                eventPlayer.runGroundTimeFormatted
                            )
                            if eventPlayer.isInAssistMode
                            else "{} {}".format(
                                iconString(Icon.SKULL), eventPlayer.runMistakes
                            )
                        ),
                        "{}".format(eventPlayer.viewCp),
                        eventPlayer.cpTimeFormatted,
                        "--",
                        eventPlayer.splitTimeFormatted,
                        "--",
                        eventPlayer.paceEtaFormatted,
                        "",
                        "",
                        "0.0"
                    ][eventPlayer.index]
                )
                .replace(atMark(1), "--")
            )


rule "Lobby Aim":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition isButtonPageShown(eventPlayer)
    # The button a player is looking at (Load Buttons), worked out here each tick, so the
    # buttons show their arrows from it instead of each working out the look every frame,
    # which cost ~100 FPS on the HUD page
    eventPlayer.hudAimNext = buttonAimRow(lookUp(eventPlayer), pageAcross(eventPlayer))
    if eventPlayer.buttonAim != eventPlayer.hudAimNext:
        eventPlayer.buttonAim = eventPlayer.hudAimNext
    if isHudPage(eventPlayer):
        # The HUD line a player on the HUD page is looking at (HUD_ number, -1 if none),
        # worked out here each tick, so the page's texts show its arrows from this one value
        # instead of each working out the look every frame. A box's line nearest the look if
        # it's within half a line, or a right column row's.
        eventPlayer.hudAimNext = -1
        for eventPlayer.index in range(7):
            eventPlayer.hudAimLine = (
                len(hudBoxLines[eventPlayer.index])
                - 1
                + round(
                    textAbove(eventPlayer, hudBoxPos[eventPlayer.index]) / HUD_LINE_GAP
                )
            )
            if (
                eventPlayer.hudAimLine >= 0
                and eventPlayer.hudAimLine < len(hudBoxLines[eventPlayer.index])
                and abs(pageAcross(eventPlayer) - hudBoxAcross[eventPlayer.index])
                <= HUD_ROW_WIDTH
            ):
                eventPlayer.hudAimNext = hudBoxLines[eventPlayer.index][
                    eventPlayer.hudAimLine
                ]
        if abs(pageAcross(eventPlayer) - HUD_ACROSS) <= HUD_ROW_WIDTH:
            for eventPlayer.index in range(1, 16):
                if (
                    abs(textAbove(eventPlayer, hudRightPos[eventPlayer.index]))
                    <= HUD_LINE_GAP / 2
                ):
                    eventPlayer.hudAimNext = (
                        HUD_SPEED
                        if eventPlayer.index == 15
                        else HUD_RUNS - 1 + eventPlayer.index
                    )
        if eventPlayer.hudAimNext == HUD_DISQUALIFIED:
            eventPlayer.hudAimNext = -1
        if eventPlayer.hudAim != eventPlayer.hudAimNext:
            eventPlayer.hudAim = eventPlayer.hudAimNext
    wait()
    if RULE_CONDITION:
        loop()


rule "Hide Run Info":
    @Event eachPlayer
    @Condition isEditorOn == false
    # Opening Lobby Stats, or leaving the lobby
    @Condition eventPlayer.lobbyPage != 1
    @Condition eventPlayer.lbInfoRow != 0

    eventPlayer.lbInfoRow = 0
    showRunInfo()


def showRunInfo():
    @Name "Show Run Info"

    if not isEditorOn:
        # The texts only exist while a run is open, 5 for everyone who has one open, and they're
        # remade whenever that changes. These are the only progress bar texts, and they count
        # toward the server's 128 texts (Load Buttons).
        destroyAllProgressBarInWorldTexts()
        if not getAllPlayers().any(lambda p: p.lbInfoRow != 0):
            return
        # The row and close line of every open run's info. They're the same kind of text with
        # the same number of lines, with only their own line filled in, so they land above and
        # below the date and link. Each viewer's row and key name need the text reevaluated, and
        # so does who sees it: the row would show "0" for a frame on closing before going.
        createProgressBarInWorldText(
            getAllPlayers().filter(lambda localPlayer: localPlayer.lbInfoRow != 0),
            0,
            "{}{}\n{}\n­{}".format(
                lbRunPad[0], lbRunText[localPlayer.lbInfoRow], lbRunPad[4], lbRunPad[1]
            ),
            updateEveryFrame(lobbyCam + localPlayer.getFacingDirection() * 10),
            1,
            Clip.NONE,
            Color.WHITE,
            HUD_ORANGE,
            ProgressWorldTextReeval.VISIBILITY_POSITION_AND_VALUES
        )
        createProgressBarInWorldText(
            getAllPlayers().filter(lambda localPlayer: localPlayer.lbInfoRow != 0),
            0,
            "{}{}\n{}{}".format(
                lbRunPad[2],
                _(lobbyHudText[1]).replace(atMark(0), inputBindingString(Button.MELEE)),
                lbRunPad[4],
                lbRunPad[3]
            ),
            updateEveryFrame(lobbyCam + localPlayer.getFacingDirection() * 10),
            1,
            Clip.NONE,
            Color.WHITE,
            HUD_ORANGE,
            ProgressWorldTextReeval.VISIBILITY_POSITION_AND_VALUES
        )
        # The open run's date and link, its 3 lowercased layers (lbRunInfo), which overlay each
        # other, each viewer's from their open run
        for index in range(3):
            createProgressBarInWorldText(
                getAllPlayers().filter(
                    lambda localPlayer: len(lbRunInfoText[localPlayer.lbInfoRow]) > 0
                ),
                0,
                "{}{}{}{}­".format(
                    lbRunPad[0],
                    lbRunPad[4],
                    lbRunInfoText[localPlayer.lbInfoRow][evalOnce(index)],
                    lbRunPad[1]
                ),
                updateEveryFrame(lobbyCam + localPlayer.getFacingDirection() * 10),
                1,
                Clip.NONE,
                Color.WHITE,
                HUD_ORANGE,
                ProgressWorldTextReeval.VISIBILITY_POSITION_AND_VALUES
            )
