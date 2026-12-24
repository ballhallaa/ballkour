#!mainFile "../main.opy"
#!rulePrefix "Controls"


# Editor builds have no lobby, so no language list: there, Ultimate + Jump + either fire held
# this long (s) turns the language back or forward (Prev./Next Language), and again each time
# it passes while they stay held. A press did it in every build until too many players switched
# by accident (user, 2026-12-24).
macro LANGUAGE_HOLD = 1


macro isHoldingLanguageKeys(player):
    (
        player.isHoldingButton(Button.ULTIMATE)
        and player.isHoldingButton(Button.JUMP)
        and (
            player.isHoldingButton(Button.PRIMARY_FIRE)
            or player.isHoldingButton(Button.SECONDARY_FIRE)
        )
    )


rule "HUD Input":
    @Event eachPlayer
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == true
    @Condition eventPlayer.spectating[5] == false
    # The lobby finder has its own controls (Lobby Finder: Load HUD), and its fires stay held
    # back for its input
    @Condition isLobbyFinderOn == false

    # Not in the lobby, where its controls are buttons, or the FAQ. Opening either hides it
    # (Lobby: Load, the FAQ's Melee below), and closing either shows it again if Ultimate's
    # still held.
    eventPlayer.isViewingCtrlsHud = ctrlsListShowsNow(eventPlayer)
    eventPlayer.disallowButton(Button.PRIMARY_FIRE)
    eventPlayer.disallowButton(Button.SECONDARY_FIRE)
    eventPlayer.disallowButton(Button.ABILITY_1)
    eventPlayer.disallowButton(Button.ABILITY_2)
    eventPlayer.disallowButton(Button.MELEE)
    # Grab sends its keys again (grabButtonsSent)
    if isEditorOn:
        forgetGrabButtons()
    # Stays open through Lobby/Pause, since the lobby has controls too. Checked again after
    # the wait, as a hero swap can let go of Ultimate for a moment, which ends it (seen
    # entering spectator).
    while eventPlayer.isHoldingButton(Button.ULTIMATE):
        if isEditorOn:
            waitUntil(
                not eventPlayer.isHoldingButton(Button.ULTIMATE)
                or isHoldingLanguageKeys(eventPlayer),
                Math.INFINITY
            )
            waitUntil(not isHoldingLanguageKeys(eventPlayer), LANGUAGE_HOLD)
            if isHoldingLanguageKeys(eventPlayer):
                eventPlayer.__languageIndex__ = (
                    eventPlayer.__languageIndex__
                    + (
                        1
                        if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                        else LANGUAGES - 1
                    )
                ) % LANGUAGES
        else:
            waitUntil(not eventPlayer.isHoldingButton(Button.ULTIMATE), Math.INFINITY)
    eventPlayer.isViewingCtrlsHud = false
    # And again for what's given back below, in this same tick, so Grab sends its keys
    # after it
    if isEditorOn:
        forgetGrabButtons()
    # The FAQ keeps them until it closes (FAQ: Open), and the lobby until it's left
    # (Lobby: Leave), Melee too as it's their close key
    if eventPlayer.faqPage > 0 or eventPlayer.isInLobby:
        return
    # Not the ones the editor holds back meanwhile, which it gives back itself as it's
    # done (Editor: Wheel): either fire while its wheel is open, or Grab or repeat mode is on.
    # Ultimate + Interact toggling Freemode mid-Grab let the fires shoot and grapple again
    # (user, 2026-11-19). Those modes hold Ability 2 back again themselves while it's part of
    # a chord.
    # Melee too while the wheel's open or Grab or repeat mode is on, which hold it back
    # (user, 2026-11-23: an Ultimate press mid-mode let it punch again)
    if not (isEditorOn and eventPlayer == editorPlayer and editorPage != -1):
        eventPlayer.allowButton(Button.MELEE)
    if not eventPlayer.spectating[0] or eventPlayer.spectating[2]:
        if not (isEditorOn and eventPlayer == editorPlayer and editorPage != -1):
            # Nor while Record Goal Orbs holds Primary Fire back (isPrimaryHeldBack)
            if not isPrimaryHeldBack(eventPlayer):
                eventPlayer.allowButton(Button.PRIMARY_FIRE)
            eventPlayer.allowButton(Button.SECONDARY_FIRE)
    if not eventPlayer.spectating[0]:
        allowAbility(Button.ABILITY_1)
        allowAbility(Button.ABILITY_2)


# Whether Freemode and Practice Mode work: on the course, before the last CP (as
# placed, so not on a blank course). Their lines are grayed out otherwise. Assist Mode only needs the course, as it's for the
# next run too.
macro canUseCpControls(player):
    (not player.spectating[0] and player.runCurrentCp < placedLastCp)


# Whether Freemode works: as the controls above, but on the last CP too in editor builds
# (freemodeCpEnd)
macro canToggleFreemode(player):
    (not player.spectating[0] and player.runCurrentCp < freemodeCpEnd)


# Whether Reset CP works: as the controls above, but on the last CP too in editor builds
# (resetCpEnd)
macro canResetCp(player):
    (not player.spectating[0] and player.runCurrentCp < resetCpEnd)


# Whether the hint toggle works: before the last CP, on a course with hints. Its lines are
# grayed out otherwise. The editor counts its hints (Hints: Count Hints), so the texts don't
# read the hint arrays, which its edits change.
macro canToggleHints(player):
    (
        player.viewCp < lastCp
        and (
            editorCounts[1] > 0
            if isEditorOn
            else len(hintRoutes) > 0 or len(hintTexts[0]) > 0
        )
    )


# A reset control's line on the controls list: its Press line (ctrlsHudText[PRESS_LINE])
# once the player set it to Press (isResetPress), else its Hold one. KIND 0 for Reset CP, 1
# for New Run. Builds without the picks only have the Hold line, and ALL_CONTROLS ones
# always show it, with the Press line in a text of its own under it (Load HUD).
macro resetLine(player, KIND, PRESS_LINE, HOLD_LINE):
    (
        _(ctrlsHudText[PRESS_LINE])
        if not ALL_CONTROLS and isResetPress(player, KIND)
        else _(ctrlsHudText[HOLD_LINE])
    )


# The editor (editorPlayer) has their wheel open, when some Ultimate combos do nothing
# (Controls: Ultimate Input), and Reload cancels or stops (Editor: Wheel). Their lines gray
# out meanwhile (user, 2026-11-19).
macro isWheelOpenFor(player):
    (player == wheelEditor)


# COND, and the editor's wheel not open, in editor builds: Freemode, Practice Mode, Assist
# Mode, Hints, Prev./Next CP and the Steps work while Grab moves something placed too (user,
# 2026-11-24)
macro unlessWheelOpen(COND):
    (((COND) and not isWheelOpenFor(localPlayer)) if isEditorOn else (COND))


# What goes before a line's keys, white or grayed out. Editor builds pad every line 12 spaces
# more than its own padding, as wide as Prev./Next Language with their (Hold), which only
# they have (user, 2026-12-24).
macro KEYS_WHITE = "            <fgFFFFFFFF>" if isEditorOn else "<fgFFFFFFFF>"
macro KEYS_GRAY = "            " if isEditorOn else ""


# A line without gray arguments (New Run, the editor's) in gray when GRAY: its white keys
# go the label's gray
macro grayLineIf(TEXT, GRAY):
    (
        (
            "<fg808080FF>{}".format(TEXT.replace("<fgFFFFFFFF>", KEYS_GRAY))
            if GRAY
            else TEXT.replace("<fgFFFFFFFF>", KEYS_WHITE)
        )
        if isEditorOn
        else TEXT
    )


# A line with gray arguments (@0 the label's, @1 the keys'): as it is when OK, else grayed
# out, keys and all. OK is worked out once, as a one-item map's element (the HUD page's
# trick, Lobby: Show HUD Page), rather than once for each argument.
macro grayUnless(TEXT, OK):
    [OK].map(
        lambda ok: TEXT.replace(atMark(0), "" if ok else "<fg808080FF>").replace(
            atMark(1), KEYS_WHITE if ok else KEYS_GRAY
        )
    )[0]


rule "Load HUD":
    # At the top, under a blank line of its own. Each line is its own HUD text, centered on
    # its own, which the padding keeps lined up.
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        "\n",
        HudPosition.TOP,
        4,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # The editor's wheel (Editor: Wheel) at the very top, padded like New Run (same key
    # count), as in the hints HUD's line
    if isEditorOn:
        ctrlsHudText[21] = _("Editor:         <fgFFFFFFFF>@0 (Hold) + @1</fg>")
        # And Freecam under it, in the same text (Editor: Freecam)
        ctrlsHudText[22] = _(
            "Freecam:                          <fgFFFFFFFF>@0 + @1</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            "{}\n{}".format(
                # Only the editor's, and not again while it's open, but in repeat mode
                # (Select and the rest) and Grab, which it opens from (Repeat Mode, Grab
                # Mode; user, 2026-11-23/24). The host's too while it's closed, as opening
                # it takes it back (Editor: Wheel).
                grayLineIf(
                    _(ctrlsHudText[21]),
                    (
                        localPlayer != editorPlayer
                        and (localPlayer != hostPlayer or editorPage != -1)
                    )
                    or isWheelOpenFor(localPlayer)
                )
                .replace(atMark(0), inputBindingString(Button.INTERACT))
                .replace(atMark(1), inputBindingString(Button.CROUCH)),
                # Not while the wheel's open
                grayLineIf(
                    _(ctrlsHudText[22]), localPlayer == editorPlayer and editorPage >= 0
                )
                .replace(atMark(0), inputBindingString(Button.ULTIMATE))
                .replace(atMark(1), inputBindingString(Button.ABILITY_1))
            ),
            HudPosition.TOP,
            4.005,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    # Each line is one translated string with its padding inside, so a translation can
    # pad its own label. Grayed-out lines take their colors as arguments for the same reason.
    ctrlsHudText[0] = _("@0Prev. CP:                                  @1@2 + @3</fg>")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        grayUnless(_(ctrlsHudText[0]), unlessWheelOpen(localPlayer.viewCp > 0))
        .replace(atMark(2), inputBindingString(Button.ULTIMATE))
        .replace(atMark(3), inputBindingString(Button.PRIMARY_FIRE)),
        HudPosition.TOP,
        4.01,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    ctrlsHudText[1] = _("@0Next CP:                                   @1@2 + @3</fg>")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        grayUnless(
            _(ctrlsHudText[1]), unlessWheelOpen(localPlayer.viewCp < placedLastCp)
        )
        .replace(atMark(2), inputBindingString(Button.ULTIMATE))
        .replace(atMark(3), inputBindingString(Button.SECONDARY_FIRE)),
        HudPosition.TOP,
        4.02,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # The editor's Step Route back and on (Editor: Step Route), under Prev./Next CP. Back is
    # gray on CP 0 and Next on the last CP; back from CP 0's own end still works. Both work
    # while Grab moves something placed too (unlessWheelOpen).
    if isEditorOn:
        ctrlsHudText[20] = _(
            "@0Prev. Step:                        @1@2 + @3 + @4</fg>"
            "\n@5Next Step:                        @6@2 + @3 + @7</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            # Back's line (@0, @1), then Next's (@5, @6), each test worked out once
            [
                [
                    unlessWheelOpen(
                        localPlayer.runCurrentCp > 0 or isAtOwnEnd(localPlayer)
                    ),
                    unlessWheelOpen(localPlayer.runCurrentCp < placedLastCp)
                ]
            ]
            .map(
                lambda ok: _(ctrlsHudText[20])
                .replace(atMark(0), "" if ok[0] else "<fg808080FF>")
                .replace(atMark(1), KEYS_WHITE if ok[0] else KEYS_GRAY)
                .replace(atMark(5), "" if ok[1] else "<fg808080FF>")
                .replace(atMark(6), KEYS_WHITE if ok[1] else KEYS_GRAY)
            )[0]
            .replace(atMark(2), inputBindingString(Button.ULTIMATE))
            .replace(atMark(3), inputBindingString(Button.INTERACT))
            .replace(atMark(4), inputBindingString(Button.PRIMARY_FIRE))
            .replace(atMark(7), inputBindingString(Button.SECONDARY_FIRE)),
            HudPosition.TOP,
            4.025,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    ctrlsHudText[2] = _("@0Reset CP:                               @1@2 (Hold)</fg>")
    ctrlsHudText[3] = _("New Run:                     <fgFFFFFFFF>@0 + @1 (Hold)</fg>")
    # Their lines for players who set them to Press on the lobby's Settings page
    # (resetLine), without (Hold). The lines are centered, so the label's padding grows by
    # the (Hold) it drops: the line keeps its width and stays put, with its keys at the
    # column's right edge like the other lines' (user, 2026-12-01: dropping it moved the
    # whole line half its width, and see-through text still draws its outline). Each
    # language pads its own.
    if hasSettingsPage:
        ctrlsHudText[27] = _(
            "@0Reset CP:                                             @1@2</fg>"
        )
        ctrlsHudText[28] = _(
            "New Run:                                   <fgFFFFFFFF>@0 + @1</fg>"
        )
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        # The editor's Grab and repeat mode too, whose chords are Melee's (Reset Checkpoint
        # Input)
        grayUnless(resetLine(localPlayer, 0, 27, 2), canResetCp(localPlayer)).replace(
            atMark(2), inputBindingString(Button.RELOAD)
        ),
        HudPosition.TOP,
        4.03,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # ALL_CONTROLS shows each line a text can switch to as well, in a text of its own under
    # it, for checking their padding: here the Press lines (resetLine)
    if ALL_CONTROLS and hasSettingsPage:
        hudSubheader(
            getAllPlayers().filter(lambda localPlayer: controlsVisible(false)),
            grayUnless(_(ctrlsHudText[27]), canResetCp(localPlayer)).replace(
                atMark(2), inputBindingString(Button.RELOAD)
            ),
            HudPosition.TOP,
            4.035,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        # Gray while the editor's wheel is open, not in Grab (user, 2026-11-24)
        grayLineIf(resetLine(localPlayer, 1, 28, 3), isWheelOpenFor(localPlayer))
        .replace(atMark(0), inputBindingString(Button.ULTIMATE))
        .replace(atMark(1), inputBindingString(Button.RELOAD)),
        HudPosition.TOP,
        4.04,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    if ALL_CONTROLS and hasSettingsPage:
        hudSubheader(
            getAllPlayers().filter(lambda localPlayer: controlsVisible(false)),
            grayLineIf(_(ctrlsHudText[28]), isWheelOpenFor(localPlayer))
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.RELOAD)),
            HudPosition.TOP,
            4.045,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    ctrlsHudText[4] = _("@0Freemode:                                @1@2 + @3</fg>")
    # Practice Mode and Assist Mode are Freemode's keys and one more, so they're under it,
    # in the same text, which saves two of the 128 texts per server (Lobby: Load Buttons)
    ctrlsHudText[19] = _("@0Practice Mode:                @1@2 + @3 + @4</fg>")
    ctrlsHudText[18] = _("@0Assist Mode:               @1@2 + @3 + @4</fg>")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        "{}\n{}\n{}".format(
            grayUnless(
                _(ctrlsHudText[4]),
                (
                    unlessWheelOpen(canToggleFreemode(localPlayer))
                    if isEditorOn
                    else canUseCpControls(localPlayer)
                )
            )
            .replace(atMark(2), inputBindingString(Button.ULTIMATE))
            .replace(atMark(3), inputBindingString(Button.INTERACT)),
            grayUnless(
                _(ctrlsHudText[19]), unlessWheelOpen(canUseCpControls(localPlayer))
            )
            .replace(atMark(2), inputBindingString(Button.ULTIMATE))
            .replace(atMark(3), inputBindingString(Button.INTERACT))
            .replace(atMark(4), inputBindingString(Button.RELOAD)),
            grayUnless(
                _(ctrlsHudText[18]), unlessWheelOpen(not localPlayer.spectating[0])
            )
            .replace(atMark(2), inputBindingString(Button.ULTIMATE))
            .replace(atMark(3), inputBindingString(Button.INTERACT))
            .replace(atMark(4), inputBindingString(Button.MELEE))
        ),
        HudPosition.TOP,
        4.05,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Toggles them either way, so it's one line whether they're on or off
    ctrlsHudText[5] = _(
        "@0Hints:                                         @1@2 + @3</fg>"
    )
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
        ),
        grayUnless(_(ctrlsHudText[5]), unlessWheelOpen(canToggleHints(localPlayer)))
        .replace(atMark(2), inputBindingString(Button.ULTIMATE))
        .replace(atMark(3), inputBindingString(Button.ABILITY_2)),
        HudPosition.TOP,
        4.06,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # The editor has no spectating, lobby, FAQ or HUD page
    if not isEditorOn:
        ctrlsHudText[7] = _(
            "Spectate:                           <fgFFFFFFFF>@0 + @1</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and not localPlayer.spectating[0]
                )
            ),
            _(ctrlsHudText[7])
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.ABILITY_1)),
            HudPosition.TOP,
            4.08,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        # Lobby/Pause, or just Lobby while spectating. One text for both, as texts are capped at
        # 128 per server, HUD texts included (Lobby: Load Buttons).
        ctrlsHudText[8] = _("Lobby/Pause:             <fgFFFFFFFF>@0 + @1 (Hold)</fg>")
        ctrlsHudText[9] = _(
            "Lobby:                          <fgFFFFFFFF>@0 + @1 (Hold)</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            (
                _(ctrlsHudText[9])
                if not ALL_CONTROLS and localPlayer.spectating[0]
                else _(ctrlsHudText[8])
            )
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.ABILITY_2)),
            HudPosition.TOP,
            4.09,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        # ALL_CONTROLS: Lobby too, the spectators' line, under Lobby/Pause
        if ALL_CONTROLS:
            hudSubheader(
                getAllPlayers().filter(lambda localPlayer: controlsVisible(false)),
                _(ctrlsHudText[9])
                .replace(atMark(0), inputBindingString(Button.ULTIMATE))
                .replace(atMark(1), inputBindingString(Button.ABILITY_2)),
                HudPosition.TOP,
                4.095,
                HUD_ORANGE,
                HudReeval.VISIBILITY_AND_STRING
            )
        # Under Lobby/Pause (or Lobby), for everyone, as it works anywhere but first person,
        # where the list doesn't show (HUD Input)
        ctrlsHudText[6] = _(
            "FAQ:                                     <fgFFFFFFFF>@0 + @1</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            _(ctrlsHudText[6])
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.MELEE)),
            HudPosition.TOP,
            4.11,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        # Under FAQ, for everyone, as it works wherever FAQ does (Controls: Settings)
        ctrlsHudText[17] = _("Settings:                   <fgFFFFFFFF>@0 + @1</fg>")
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            _(ctrlsHudText[17])
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.CROUCH)),
            HudPosition.TOP,
            4.115,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    # Last in the editor's list, for everyone in it (HUD Input)
    if isEditorOn:
        ctrlsHudText[16] = _(
            "Prev. Language:  <fgFFFFFFFF>@0 + @1 + @2 (Hold)</fg>"
            "\nNext Language:  <fgFFFFFFFF>@0 + @1 + @3 (Hold)</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(isViewingCtrlsList(localPlayer))
            ),
            _(ctrlsHudText[16])
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.JUMP))
            .replace(atMark(2), inputBindingString(Button.PRIMARY_FIRE))
            .replace(atMark(3), inputBindingString(Button.SECONDARY_FIRE)),
            HudPosition.TOP,
            4.12,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
    # The editor has no spectating
    if not isEditorOn:
        ctrlsHudText[10] = _(
            "<fg808080FF>- - - - - - - - - - - - - - - - - - - - - - - - - - - - - -</fg>\n"
            "<fgEC9900FF>        Spectator Controls</fg>\n"
            "Disable:                             <fgFFFFFFFF>@0 + @1</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and localPlayer.spectating[0]
                )
            ),
            _(ctrlsHudText[10])
            .replace(atMark(0), inputBindingString(Button.ULTIMATE))
            .replace(atMark(1), inputBindingString(Button.ABILITY_1)),
            HudPosition.TOP,
            4.13,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        ctrlsHudText[11] = _("@0Reattach:                          @1@2 + @3</fg>")
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and localPlayer.spectating[0]
                )
            ),
            _(ctrlsHudText[11])
            .replace(
                atMark(0),
                (
                    ""
                    if localPlayer.spectating[1] != null and localPlayer.spectating[2]
                    else "<fg808080FF>"
                )
            )
            .replace(
                atMark(1),
                (
                    "<fgFFFFFFFF>"
                    if localPlayer.spectating[1] != null and localPlayer.spectating[2]
                    else ""
                )
            )
            .replace(atMark(2), inputBindingString(Button.ABILITY_1))
            .replace(atMark(3), inputBindingString(Button.RELOAD)),
            HudPosition.TOP,
            4.14,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        ctrlsHudText[12] = _("@0First Person:                   @1@2 + @3</fg>")
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and localPlayer.spectating[0]
                )
            ),
            _(ctrlsHudText[12])
            .replace(
                atMark(0), "" if localPlayer.spectating[1] != null else "<fg808080FF>"
            )
            .replace(
                atMark(1), "<fgFFFFFFFF>" if localPlayer.spectating[1] != null else ""
            )
            .replace(atMark(2), inputBindingString(Button.ABILITY_1))
            .replace(atMark(3), inputBindingString(Button.INTERACT)),
            HudPosition.TOP,
            4.15,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        ctrlsHudText[13] = _(
            "@0Prev. Player:                  @1@2 + @3</fg>"
            "\n@0Next Player:                   @1@2 + @4</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and localPlayer.spectating[0]
                )
            ),
            _(ctrlsHudText[13])
            .replace(atMark(0), "" if localPlayer.spectating[7] else "<fg808080FF>")
            .replace(atMark(1), "<fgFFFFFFFF>" if localPlayer.spectating[7] else "")
            .replace(atMark(2), inputBindingString(Button.ABILITY_1))
            .replace(atMark(3), inputBindingString(Button.PRIMARY_FIRE))
            .replace(atMark(4), inputBindingString(Button.SECONDARY_FIRE)),
            HudPosition.TOP,
            4.16,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        ctrlsHudText[14] = _("@0X-Hair Player:                 @1@2 + @3</fg>@4")
        ctrlsHudText[15] = _(
            "\nFreecam:                                  <fgFFFFFFFF>Move</fg>"
        )
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    isViewingCtrlsList(localPlayer) and localPlayer.spectating[0]
                )
            ),
            # Freecam shares X-Hair Player's text
            _(ctrlsHudText[14])
            .replace(
                atMark(0),
                (
                    ""
                    if localPlayer.spectating[2] and localPlayer.spectating[7]
                    else "<fg808080FF>"
                )
            )
            .replace(
                atMark(1),
                (
                    "<fgFFFFFFFF>"
                    if localPlayer.spectating[2] and localPlayer.spectating[7]
                    else ""
                )
            )
            .replace(atMark(2), inputBindingString(Button.ABILITY_1))
            .replace(atMark(3), inputBindingString(Button.ABILITY_2))
            .replace(
                atMark(4),
                (
                    _(ctrlsHudText[15])
                    if allControlsOr(not localPlayer.spectating[2])
                    else ""
                )
            ),
            HudPosition.TOP,
            4.17,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )


# The buttons held besides Ultimate, one bit each, so each input's combination of buttons is
# one number
macro heldButtons(player):
    (
        player.isHoldingButton(Button.PRIMARY_FIRE)
        + player.isHoldingButton(Button.SECONDARY_FIRE) * 2
        + player.isHoldingButton(Button.JUMP) * 4
        + player.isHoldingButton(Button.RELOAD) * 8
        + player.isHoldingButton(Button.INTERACT) * 16
        + player.isHoldingButton(Button.CROUCH) * 32
        + player.isHoldingButton(Button.ABILITY_1) * 64
        + player.isHoldingButton(Button.ABILITY_2) * 128
    )


# Ultimate + each one, alone. Melee gets its own bit (256) above them in ultInputKey, as
# only the FAQ and Assist Mode need it, while the others don't mind it being held.
macro ULT_PREV_CP = 1
macro ULT_NEXT_CP = 2
macro ULT_NEW_RUN = 8
macro ULT_FREEMODE = 16
macro ULT_HUD = 32
macro ULT_SPECTATE = 64
macro ULT_LOBBY = 128
macro ULT_FAQ = 256
# The modes are all Ultimate + Interact: alone for Freemode, with Reload for Practice Mode
# (16 + 8) and with Melee for Assist Mode (16 + 256). They match ultInputKey exactly, so
# holding one more button picks another mode instead.
macro ULT_PRACTICE = 24
macro ULT_ASSIST = 272


macro ultInputKeyNow():
    (heldButtons(eventPlayer) + eventPlayer.isHoldingButton(Button.MELEE) * 256)


# Whether ultInputKey is Ultimate + this button alone, with or without Melee: the key
# without Melee's bit, worked out once a tick in ultInputCombo (−~28, 2026-11-24)
macro ultInputIs(ultCombo):
    (eventPlayer.ultInputCombo == ultCombo)


# Prev./Next CP: not already on the first or last CP, theirs on the course or the one being
# spectated
macro canGoToPrevCp(player):
    (
        (player.runCurrentCp > 0 and not player.spectating[0])
        or (player.spectating[4] > 0 and player.spectating[0])
    )


macro canGoToNextCp(player):
    (
        (player.runCurrentCp < placedLastCp and not player.spectating[0])
        or (player.spectating[4] < lastCp and player.spectating[0])
    )


# The inputs that need the player out of the lobby: the modes, Prev. and Next CP. Freemode
# and Practice Mode only work before the last CP, which Freemode checks once its tap is
# over. Assist Mode works on the last CP too, as it's for the next run then.
macro ultCourseInputReady():
    (
        not eventPlayer.isInLobby
        and (
            (
                (
                    eventPlayer.ultInputKey == ULT_FREEMODE
                    or eventPlayer.ultInputKey == ULT_ASSIST
                )
                and not eventPlayer.spectating[0]
            )
            or (
                eventPlayer.hasSpawned()
                and not eventPlayer.isLoading
                and (
                    (ultInputIs(ULT_PREV_CP) and canGoToPrevCp(eventPlayer))
                    # Next CP on the course, Route Step and Practice Mode all need the
                    # player before the last CP, checked once for the 3 (2026-11-26 trim);
                    # the editor's checks first, so they fold away in other builds
                    or (
                        eventPlayer.runCurrentCp < placedLastCp
                        and (
                            (isEditorOn and eventPlayer.ultInputKey == ULT_ROUTE_STEP)
                            or not eventPlayer.spectating[0]
                            and (
                                ultInputIs(ULT_NEXT_CP)
                                or eventPlayer.ultInputKey == ULT_PRACTICE
                            )
                        )
                    )
                    or (
                        ultInputIs(ULT_NEXT_CP)
                        and eventPlayer.spectating[4] < lastCp
                        and eventPlayer.spectating[0]
                    )
                    or (
                        isEditorOn
                        and eventPlayer.ultInputKey == ULT_ROUTE_BACK
                        and (eventPlayer.runCurrentCp > 0 or isAtOwnEnd(eventPlayer))
                    )
                )
            )
        )
    )


# Whether the input for the buttons in ultInputKey can run now, and hasn't yet for this
# press. Each input's checks are the ones its own rule had, with the shared ones pulled out:
# New Run works anywhere but the FAQ, Lobby/Pause anywhere but first person, and the rest
# need the FAQ closed too, and HUD waits for loading to finish.
macro ultInputReady():
    (
        not eventPlayer.ultInputDone
        and (
            (ultInputIs(ULT_NEW_RUN) and eventPlayer.faqPage == 0)
            or (
                not eventPlayer.spectating[5]
                and (
                    ultInputIs(ULT_LOBBY)
                    or (
                        eventPlayer.faqPage == 0
                        and (
                            # The editor has no FAQ, spectating or HUD page
                            not isEditorOn
                            and (
                                eventPlayer.ultInputKey == ULT_FAQ
                                or ultInputIs(ULT_SPECTATE)
                                or ultInputIs(ULT_HUD)
                                and not eventPlayer.isLoading
                            )
                            # Its Freecam instead of spectating (Editor: Freecam)
                            or isEditorOn
                            and ultInputIs(ULT_SPECTATE)
                            and eventPlayer.hasSpawned()
                            and not eventPlayer.isLoading
                            or ultCourseInputReady()
                        )
                    )
                )
            )
        )
    )


rule "Ultimate Input":
    @Event eachPlayer
    # None of the run's shortcuts in the lobby finder
    @Condition isLobbyFinderOn == false
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == true

    # Every Ultimate + button input, in one rule instead of one each, since every eachPlayer
    # rule and condition adds to the per-player load that closes the server. An input runs
    # once per press, like a rule of its own would: when its buttons are held, or later
    # while they still are, once it can (say, after loading). Each tick while Ultimate is
    # held, the buttons are read once (ultInputKeyNow cost ~60 elements, and a wait for them
    # to change read them a second time).
    eventPlayer.ultInputKey = -1
    while eventPlayer.isHoldingButton(Button.ULTIMATE):
        eventPlayer.ultInputLastKey = eventPlayer.ultInputKey
        eventPlayer.ultInputKey = ultInputKeyNow()
        eventPlayer.ultInputCombo = eventPlayer.ultInputKey % 256
        if eventPlayer.ultInputKey != eventPlayer.ultInputLastKey:
            # A new press, so its input can run, at once if it's ready (below).
            # Letting go of one button of a combo isn't one: letting go of Reload or Melee
            # after Practice Mode or Assist Mode left Freemode's keys held, and letting go
            # of Interact first left New Run's. Buttons change one at a time, so fewer
            # buttons is a lower key.
            eventPlayer.ultInputDone = (
                eventPlayer.ultInputKey < eventPlayer.ultInputLastKey
            )
        if eventPlayer.isHoldingButton(Button.ULTIMATE) and ultInputReady():
            eventPlayer.ultInputDone = true
            if (
                isEditorOn
                and eventPlayer == editorPlayer
                and isEditorBusy()
                and (
                    editorPage >= -1
                    or ultInputIs(ULT_HUD)
                    or eventPlayer.ultInputKey == ULT_FAQ
                )
            ):
                # For the editor in control, not everyone (user, 2026-11-22: another
                # player's Prev. CP and New Run did nothing while it added a CP): nothing
                # while the editor's wheel is open, and all but the HUD page and the FAQ
                # (user, 2026-11-24: Freemode, Practice Mode, Assist Mode, Hints, Freecam,
                # Prev./Next CP, the Steps and New Run) while Grab moves something already
                # placed, whose drop still goes to its CP (editorCp). Every combo
                # in repeat mode and while adding (isEditorBusy; user, 2026-11-24), which
                # ignore their own keys while Ultimate is held.
                pass
            elif eventPlayer.ultInputKey == ULT_FAQ:
                # Opens the FAQ, where either fire turns its pages, once Melee is let go, so
                # the same press doesn't close it again at once. Interact joining in first
                # makes it Assist Mode instead, which the next pass runs.
                waitUntil(
                    not eventPlayer.isHoldingButton(Button.MELEE)
                    or eventPlayer.isHoldingButton(Button.INTERACT),
                    Math.INFINITY
                )
                if not eventPlayer.isHoldingButton(Button.MELEE):
                    eventPlayer.faqPage = 1
                    eventPlayer.isViewingCtrlsHud = false
            elif ultInputIs(ULT_PREV_CP):
                prevCpInput()
            elif ultInputIs(ULT_NEXT_CP):
                nextCpInput()
            elif isEditorOn and (
                eventPlayer.ultInputKey == ULT_ROUTE_STEP
                or eventPlayer.ultInputKey == ULT_ROUTE_BACK
            ):
                stepRoute()
            elif ultInputIs(ULT_NEW_RUN):
                newRunInput()
            elif eventPlayer.ultInputKey == ULT_FREEMODE:
                # Toggles Freemode once it's let go, unless Reload or Melee joined in first,
                # which picks Practice Mode or Assist Mode instead, run by the next pass, or
                # in the editor either fire, its Step Route (Editor: Step Route)
                waitUntil(
                    not eventPlayer.isHoldingButton(Button.ULTIMATE)
                    or not eventPlayer.isHoldingButton(Button.INTERACT)
                    or eventPlayer.isHoldingButton(Button.RELOAD)
                    or eventPlayer.isHoldingButton(Button.MELEE)
                    or (
                        isEditorOn
                        and (
                            eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                            or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
                        )
                    ),
                    Math.INFINITY
                )
                if (
                    not (
                        eventPlayer.isHoldingButton(Button.ULTIMATE)
                        and eventPlayer.isHoldingButton(Button.INTERACT)
                    )
                    and eventPlayer.runCurrentCp < freemodeCpEnd
                ):
                    freemodeInput()
            elif eventPlayer.ultInputKey == ULT_PRACTICE:
                practiceModeInput()
            elif eventPlayer.ultInputKey == ULT_ASSIST:
                assistModeInput()
            elif ultInputIs(ULT_HUD):
                hudInput()
            elif ultInputIs(ULT_SPECTATE):
                if isEditorOn:
                    eventPlayer.isLoading = true
                    editorFreecam()
                    eventPlayer.isLoading = false
                    # Ultimate reads as up in the tick the hero changes, which ended this
                    # loop while it was held (and the rule can't start again until it's let
                    # go of), so toggling again needed a fresh press (user, 2026-11-21)
                    if not eventPlayer.isHoldingButton(Button.ULTIMATE):
                        waitUntil(eventPlayer.isHoldingButton(Button.ULTIMATE), 0.25)
                else:
                    toggleSpectator()
            elif ultInputIs(ULT_LOBBY):
                lobbyInput()
        wait()


def prevCpInput():
    @Name "Prev. Checkpoint"

    eventPlayer.isLoading = true
    # Watching someone, this switches to freecam, whose swap to Jetpack Cat finishes first
    if eventPlayer.spectating[0] and not eventPlayer.spectating[2]:
        swapToJetpackCat()
    eventPlayer.setPrimaryFireEnabled(false)
    pauseRun()
    if not eventPlayer.spectating[0]:
        eventPlayer.runCurrentCp--
        syncSpectatorCps()
        showCpNameplate()
        resetCpMistakes()
    else:
        if not eventPlayer.spectating[2]:
            enableFreecam()
        eventPlayer.spectating[3] = true
        eventPlayer.spectating[4]--
    loadCpData()
    cpResetPlayer()
    setCpAbilities()
    faceNextCp()
    waitUntil(
        not eventPlayer.isHoldingButton(Button.ULTIMATE)
        or not eventPlayer.isHoldingButton(Button.PRIMARY_FIRE),
        0.25
    )
    # The hold's CP goes in cpHold[2] once its loop runs, which then loads where it stopped
    # (one copy of the hold's keys and limits: an if around it had a second, 2026-11-25 trim)
    eventPlayer.cpHold = [
        getTotalTimeElapsed(),
        (
            eventPlayer.spectating[4]
            if eventPlayer.spectating[0]
            else eventPlayer.runCurrentCp
        )
    ]
    while (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        and eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
        and (
            (eventPlayer.runCurrentCp > 0 and not eventPlayer.spectating[0])
            or (eventPlayer.spectating[4] > 0 and eventPlayer.spectating[0])
        )
    ):
        eventPlayer.cpHold[2] = max(eventPlayer.cpHold[1] - cpHoldMoved(), 0)
        if not eventPlayer.spectating[0]:
            if eventPlayer.runCurrentCp != eventPlayer.cpHold[2]:
                eventPlayer.runCurrentCp = eventPlayer.cpHold[2]
                eventPlayer.teleport(cps[eventPlayer.runCurrentCp][0])
        elif eventPlayer.spectating[4] != eventPlayer.cpHold[2]:
            eventPlayer.spectating[4] = eventPlayer.cpHold[2]
            eventPlayer.teleport(cps[eventPlayer.spectating[4]][0])
        wait()
    if len(eventPlayer.cpHold) > 2:
        # The nameplate and spectators once the hold ends, not at each CP (2026-11-27 lab R)
        if not eventPlayer.spectating[0]:
            syncSpectatorCps()
            showCpNameplate()
        loadCpData()
        cpResetPlayer()
        setCpAbilities()
        faceNextCp()
    # The CP the press ends on, a hold's too
    cpTips()
    eventPlayer.setPrimaryFireEnabled(true)
    eventPlayer.isLoading = false


def nextCpInput():
    @Name "Next Checkpoint"

    eventPlayer.isLoading = true
    # Like Prev. Checkpoint
    if eventPlayer.spectating[0] and not eventPlayer.spectating[2]:
        swapToJetpackCat()
    eventPlayer.setSecondaryFireEnabled(false)
    pauseRun()
    if not eventPlayer.spectating[0]:
        # Skipping past the furthest CP cleared only disqualifies the run once the player
        # leaves the CP (Run: isOnSkippedCp), or at once onto the last CP, which finishes it
        if (
            eventPlayer.runCurrentCp + 1 == lastCp
            and eventPlayer.runFurthestCp < lastCp
        ):
            eventPlayer.isRunLegit = false
        eventPlayer.runCurrentCp++
        syncSpectatorCps()
        showCpNameplate()
        resetCpMistakes()
    else:
        if not eventPlayer.spectating[2]:
            enableFreecam()
        eventPlayer.spectating[3] = true
        eventPlayer.spectating[4]++
    loadCpData()
    cpResetPlayer()
    setCpAbilities()
    faceNextCp()
    waitUntil(
        not eventPlayer.isHoldingButton(Button.ULTIMATE)
        or not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE),
        0.25
    )
    # The hold's CP goes in cpHold[2] once its loop runs, which then loads where it stopped
    # (one copy of the hold's keys and limits: an if around it had a second, 2026-11-25 trim)
    eventPlayer.cpHold = [
        getTotalTimeElapsed(),
        (
            eventPlayer.spectating[4]
            if eventPlayer.spectating[0]
            else eventPlayer.runCurrentCp
        )
    ]
    while (
        eventPlayer.isHoldingButton(Button.ULTIMATE)
        and eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
        and (
            (eventPlayer.runCurrentCp < lastCp and not eventPlayer.spectating[0])
            or (eventPlayer.spectating[4] < lastCp and eventPlayer.spectating[0])
        )
    ):
        eventPlayer.cpHold[2] = min(eventPlayer.cpHold[1] + cpHoldMoved(), lastCp)
        if not eventPlayer.spectating[0]:
            if eventPlayer.runCurrentCp != eventPlayer.cpHold[2]:
                # Reaching the last CP stops there, and disqualifies the run first, as a
                # single skip onto it does
                if (
                    eventPlayer.cpHold[2] == lastCp
                    and eventPlayer.runFurthestCp < lastCp
                ):
                    eventPlayer.isRunLegit = false
                eventPlayer.runCurrentCp = eventPlayer.cpHold[2]
                eventPlayer.teleport(cps[eventPlayer.runCurrentCp][0])
        elif eventPlayer.spectating[4] != eventPlayer.cpHold[2]:
            eventPlayer.spectating[4] = eventPlayer.cpHold[2]
            eventPlayer.teleport(cps[eventPlayer.spectating[4]][0])
            syncSpectatorCps()
        wait()
    if len(eventPlayer.cpHold) > 2:
        # The nameplate and spectators once the hold ends, not at each CP (2026-11-27 lab R)
        if not eventPlayer.spectating[0]:
            syncSpectatorCps()
            showCpNameplate()
        loadCpData()
        cpResetPlayer()
        setCpAbilities()
        faceNextCp()
    # The CP the press ends on, a hold's too
    cpTips()
    if eventPlayer.spectating[0]:
        eventPlayer.setSecondaryFireEnabled(true)
    eventPlayer.isLoading = false


# The editor in control holding Melee or Interact: Melee + Reload is Grab's Discard/Done,
# and Interact holds the wheel open (Reset Checkpoint Input)
macro editorChordHeld():
    (
        isEditorOn
        and eventPlayer == editorPlayer
        and (
            eventPlayer.isHoldingButton(Button.MELEE)
            or eventPlayer.isHoldingButton(Button.INTERACT)
        )
    )


rule "Reset Checkpoint Input":
    @Event eachPlayer
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false
    @Condition eventPlayer.isHoldingButton(Button.RELOAD) == true
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_1) == false
    @Condition eventPlayer.spectating[5] == false
    @Condition eventPlayer.runCurrentCp < resetCpEnd
    @Condition eventPlayer.isInLobby == false
    @Condition (eventPlayer.hasSpawned() and not eventPlayer.isLoading) == true
    @Condition eventPlayer.faqPage == 0

    # The editor's Grab and repeat mode chord with Melee and Interact, so Reload resets in
    # both (user, 2026-11-23: Grab's edits were Reload's). With Melee it's Grab's
    # Discard/Done and Select's Done (user, 2026-11-24), which can end either the same
    # tick, before this checks, so Melee held, or
    # joining in during the hold, skips it, and Interact, which holds the wheel open (user,
    # 2026-11-21: cancelling Place Start reset them). Only for the
    # editor in control: the others' resets still work meanwhile (user, 2026-11-22).
    # At once for players who set Reset CP to Press (resetPress, Lobby: Select Input).
    if not isResetPress(eventPlayer, 0):
        waitUntil(
            not eventPlayer.isHoldingButton(Button.RELOAD) or editorChordHeld(), 0.15
        )
    if not eventPlayer.isHoldingButton(Button.RELOAD) or editorChordHeld():
        return
    eventPlayer.isLoading = true
    # Practice Mode's run is paused, but its resets still end an attempt
    if not eventPlayer.isRunPaused or eventPlayer.isInPracticeMode:
        if (
            distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            addMistake()
    cpResetPlayer()
    eventPlayer.isLoading = false


def newRunInput():
    @Name "New Run"

    # Held, or tapped on the last CP. Interact joining in makes it Practice Mode, so the run
    # isn't lost to holding Reload a moment before the rest of that combo. At once for
    # players who set Reset Run to Press (resetPress, Lobby: Select Input), who can lose a
    # run that way.
    if not isResetPress(eventPlayer, 1):
        waitUntil(
            not (
                eventPlayer.isHoldingButton(Button.ULTIMATE)
                and eventPlayer.isHoldingButton(Button.RELOAD)
            )
            or eventPlayer.isHoldingButton(Button.INTERACT),
            0.35
        )
        if eventPlayer.isHoldingButton(Button.INTERACT):
            return
        if (
            not (
                eventPlayer.isHoldingButton(Button.ULTIMATE)
                and eventPlayer.isHoldingButton(Button.RELOAD)
            )
            and eventPlayer.runCurrentCp < lastCp
        ):
            return
    eventPlayer.isLoading = true
    stopChasingVariable(eventPlayer.runTime)
    eventPlayer.isViewingRunCompletionText = false
    newRun()
    eventPlayer.isLoading = false


def freemodeInput():
    @Name "Freemode"

    eventPlayer.disallowButton(Button.MELEE)
    if not eventPlayer.isInFreemode:
        # Straight from Practice Mode, whose run is already paused, so it's no mistake
        pauseRun()
        eventPlayer.isInPracticeMode = false
        eventPlayer.setSecondaryFireEnabled(true)
        eventPlayer.allowButton(Button.CROUCH)
        eventPlayer.isInFreemode = true
        showCpNameplate()
    else:
        eventPlayer.isLoading = true
        leaveEditorFreecam()
        # A freewalk cloud's safe ground from Freemode (Orb Checkpoint: Touch Object)
        # doesn't carry into the attempt
        if HAS_OBJECTS:
            eventPlayer.cpData[26] = 0
        # Freemode can't clear CPs, and turning it off away from the CP puts the player back
        # on it, so it doesn't disqualify the run
        if (
            distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            cpResetPlayer()
        eventPlayer.isInFreemode = false
        setCpAbilities()
        showCpNameplate()
        eventPlayer.isLoading = false
    # Not with the wheel open or mid-Grab or repeat mode, which hold it back until they end
    # (Editor: Wheel)
    if not (isEditorOn and eventPlayer == editorPlayer and editorPage != -1):
        eventPlayer.allowButton(Button.MELEE)


def practiceModeInput():
    @Name "Practice Mode"

    # Plays the current CP over and over, each clear starting it again (Completion:
    # Checkpoint). The run waits, paused like in Freemode, which it switches straight from.
    # Turning it off puts the player back on the CP, which resumes the run once they leave it.
    eventPlayer.isLoading = true
    if not eventPlayer.isInPracticeMode:
        leaveEditorFreecam()
        pauseRun()
        eventPlayer.isInFreemode = false
        eventPlayer.isInPracticeMode = true
        setCpAbilities()
        cpResetPlayer()
    else:
        eventPlayer.isInPracticeMode = false
        if (
            distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            cpResetPlayer()
    showCpNameplate()
    eventPlayer.isLoading = false


def assistModeInput():
    @Name "Assist Mode"

    if not eventPlayer.isInAssistMode:
        eventPlayer.isInAssistMode = true
        # The run goes on, for the assisted leaderboard once the player leaves the CP with
        # it on (Start Checkpoint Timer), so turning it on and off in the start ring or in
        # Freemode leaves the run as it was (user, 2026-11-28). Away from the CP, outside
        # Freemode, it's in use right away. A finished run stays as it was, as Assist Mode
        # is for the next one then.
        if (
            not eventPlayer.isRunFinished
            and not eventPlayer.isInFreemode
            and distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            eventPlayer.isRunAssisted = true
        setCpAbilities()
    else:
        eventPlayer.isLoading = true
        eventPlayer.isInAssistMode = false
        # Its attempt played without the CP's rules, so turning it off away from the CP puts
        # the player back on it, which counts as a mistake, like Reset CP. Freemode does that
        # itself once it's turned off.
        if (
            not eventPlayer.isInFreemode
            and eventPlayer.runCurrentCp < lastCp
            and distance(eventPlayer.getPosition(), eventPlayer.cpData[0])
            > eventPlayer.cpData[1]
        ):
            if not eventPlayer.isRunPaused:
                addMistake()
            cpResetPlayer()
        setCpAbilities()
        eventPlayer.isLoading = false


# Whether Freemode On's line shows
macro isFreemodeLineShown(player):
    (
        (
            isHudPage(player)
            or (player.isInFreemode or player.isInPracticeMode)
            and not player.spectating[0]
        )
        and isHudLineOn(player, HUD_FREEMODE)
    )


rule "Load Freemode HUD":
    # Under Disqualified and Assist Mode On (Run: Load HUD), in one text with them, as texts
    # are capped at 128 per server (Lobby: Load Buttons), each line in its own color, under
    # one blank line. A line that doesn't show is left out, and the ones under it move up. The
    # HUD page shows it either way, so it can be turned off ahead of time.
    # Practice Mode On takes its place, as the two never show together
    freemodeHudText = _("Freemode On")
    practiceModeHudText = _("Practice Mode On")
    # Which of the 3 lines show is worked out once, mapping over a one-item array of
    # them, as each check is long and they'd each be written out again where they're used
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.faqPage == 0
            and (
                isDisqualifiedShown(localPlayer)
                and (
                    not isAssistModeShown(localPlayer)
                    or isHudLineOn(localPlayer, HUD_ASSIST)
                    or not localPlayer.viewRunner.isInAssistMode
                )
                or isFreemodeLineShown(localPlayer)
            )
        ),
        [
            [
                isDisqualifiedLineShown(localPlayer),
                isAssistLineShown(localPlayer),
                isFreemodeLineShown(localPlayer)
            ]
        ].map(
            lambda f: "\n{}{}{}".format(
                (
                    "<fgFF4646FF>{}</fg>".format(_(counterHudText[3]).replace("\n", ""))
                    if f[0]
                    else ""
                ),
                (
                    "{}<fgFF80C0FF>{}</fg>".format(
                        "\n" if f[0] else "",
                        (
                            _(counterHudText[4])
                            if isHudPage(localPlayer)
                            or localPlayer.viewRunner.isInAssistMode
                            else _(counterHudText[7])
                        ).replace("\n", "")
                    )
                    if f[1]
                    else ""
                ),
                (
                    "{}<fgCB87FFFF>{}</fg>".format(
                        "\n" if f[0] or f[1] else "",
                        (
                            _(practiceModeHudText)
                            if not isHudPage(localPlayer)
                            and localPlayer.isInPracticeMode
                            else _(freemodeHudText)
                        )
                    )
                    if f[2]
                    else ""
                )
            )
        )[
            0
        ],
        HudPosition.LEFT,
        0.9,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )


# Spectator controls have their own file. It's included here, not at the end,
# because the Workshop runs rules in file order.
#!include "spectator.opy"


def lobbyInput():
    @Name "Lobby"

    # A tap turns hints on or off, sharing Ultimate + Ability 2 with Lobby/Pause
    waitUntil(not eventPlayer.isHoldingButton(Button.ABILITY_2), 0.35)
    if not eventPlayer.isHoldingButton(Button.ABILITY_2):
        if (
            not eventPlayer.isInLobby
            and eventPlayer.viewCp < lastCp
            and eventPlayer.faqPage == 0
        ):
            eventPlayer.isHintOn = not eventPlayer.isHintOn
            # Toggled by hand, so moving to another CP doesn't turn them off, and turning them
            # off stops mistakes from turning them on again
            eventPlayer.isHintAutoOn = false
            if not eventPlayer.isHintOn:
                eventPlayer.isHintAutoOff = true
        return
    # Holding goes to Lobby/Pause, unless another button joined in or the FAQ is open
    if (
        eventPlayer.isInLobby
        or eventPlayer.faqPage > 0
        or not (
            eventPlayer.isHoldingButton(Button.ULTIMATE)
            and heldButtons(eventPlayer) == ULT_LOBBY
            and not eventPlayer.spectating[5]
        )
    ):
        return
    goToLobby()


def goToLobby():
    @Name "Go To Lobby"

    if not isEditorOn:
        # Lobby/Pause, and HUD from the course, which sets lobbyPage to open the HUD page
        eventPlayer.isLoading = true
        if eventPlayer.spectating[0]:
            disableSpectator()
        eventPlayer.setAbility2Enabled(false)
        pauseRun()
        eventPlayer.isViewingRunCompletionText = false
        loadLobby()
        eventPlayer.isLoading = false


def hudInput():
    @Name "Settings"

    if hasSettingsPage:
        # Opens the Settings page, pausing the run to go to the lobby like Lobby/Pause. In the
        # lobby it turns to it from the other pages, and on it goes back the way its buttons do:
        # to the course if the run can be resumed, otherwise to the main page.
        if eventPlayer.isInLobby:
            if eventPlayer.lobbyPage != SETTINGS_PAGE:
                eventPlayer.lobbyPage = SETTINGS_PAGE
            elif canResumeRun(eventPlayer):
                resumeRun()
            else:
                eventPlayer.lobbyPage = 1
            return
        eventPlayer.lobbyPage = -SETTINGS_PAGE
        goToLobby()


rule "Load Hints HUD":
    # Under FAQ at the top left, grayed out when hints can't be turned on or off. While hints
    # are on at a CP without one, the same spot says so instead
    hintsHudText[0] = _("@0Hints: @1@2 + @3</fg>")
    hintsHudText[1] = _("No Hint For This CP")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: controlsVisible(
                isCourseHudShown(localPlayer) and localPlayer.faqPage == 0
            )
        ),
        # The 3 lines at the top left keep their height, so the lines under them stay clear of
        # the player's name tag on the 4th line: a blank line for itself while it's turned
        # off, and one at the end for each of Controls and FAQ turned off, which move up
        # Controls and FAQ above it, in the same text, as texts are capped at 128 per server
        # (Lobby: Load Buttons), each left out while it's turned off
        "{}{}{}{}{}".format(
            (
                "{}\n".format(
                    _(runHudText).replace(
                        atMark(0), inputBindingString(Button.ULTIMATE)
                    )
                )
                if isCourseHudShown(localPlayer)
                and isHudLineOn(localPlayer, HUD_CONTROLS)
                else ""
            ),
            # The editor has no FAQ, so its line shows the editor's wheel keys instead
            (
                "{}\n".format(
                    editorLabelFor(localPlayer, L_MENU_KEYS)
                    .replace(atMark(0), inputBindingString(Button.INTERACT))
                    .replace(atMark(1), inputBindingString(Button.CROUCH))
                    if isEditorOn
                    else _(faqHudText[0])
                    .replace(atMark(0), inputBindingString(Button.ULTIMATE))
                    .replace(atMark(1), inputBindingString(Button.MELEE))
                )
                if isCourseHudShown(localPlayer) and isHudLineOn(localPlayer, HUD_FAQ)
                else ""
            ),
            (
                " "
                if localPlayer.hudHidden[HUD_HINTS]
                # canToggleHints worked out once, mapping over a one-item array of it, as
                # it's read 3 times (2026-11-26 trim)
                else [canToggleHints(localPlayer)].map(
                    lambda canToggle: (
                        _(hintsHudText[0])
                        .replace(atMark(0), "" if canToggle else "<fg808080FF>")
                        .replace(atMark(1), "<fgFFFFFFFF>" if canToggle else "")
                        .replace(atMark(2), inputBindingString(Button.ULTIMATE))
                        .replace(atMark(3), inputBindingString(Button.ABILITY_2))
                        if allControlsOr(
                            not localPlayer.isHintOn
                            or not canToggle
                            or localPlayer.viewHasHint
                        )
                        else _(hintsHudText[1])
                    )
                )[0]
            ),
            "\n" if localPlayer.hudHidden[HUD_CONTROLS] else "",
            "\n" if localPlayer.hudHidden[HUD_FAQ] else ""
        ),
        HudPosition.LEFT,
        0,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
