#!mainFile "../main.opy"
#!rulePrefix "Run"


# The player whose run a player's HUD follows: the one they're spectating, or themselves.
# Disconnected freecam (spectating[3]) doesn't follow anyone's run.
macro viewedRunner(player):
    (player.spectating[1] if player.spectating[0] else player)


# Every player in the game, bots aside
macro isOnScorecard(player):
    (not player.isDummy())


# Whether the player is on a CP skipped to, past the furthest one cleared. A skip only
# disqualifies the run once the player leaves that CP, so it can be looked at and skipped
# back from (Timer: Start/Resume Run, Mistake: Missed Checkpoint). A skip onto the last CP
# disqualifies it at once, as reaching it finishes the run.
macro isOnSkippedCp(player):
    (player.runCurrentCp > player.runFurthestCp)


# The scorecard's sections, top to bottom: runners, disqualified runners, players in Assist
# Mode, players in freemode, which finishing turns on, or Practice Mode, players spectating,
# and players in the lobby, along with new players on their way there, who have no run yet
macro SCORECARD_SECTIONS = 6


# Marks a ground time on the scorecard and the Top 3s, as × marks mistakes: a line like the
# ground, after a space. It's ASCII, so it keeps the base font: ▼, ↓ and most other symbols
# switch a whole text to the fallback font, as a CJK character does (tested 2026-11-13).
# With its space, about 3 spaces wide.
macro GROUND_MARK = " _"


macro scorecardSectionOf(player):
    (
        5
        if player.isInLobby or not player.isRunLoaded
        else (
            4
            if player.spectating[0]
            else (
                3
                if player.isInFreemode or player.isInPracticeMode
                else (2 if player.isInAssistMode else (0 if player.isRunLegit else 1))
            )
        )
    )


# The scorecard's order within each section: furthest, then fastest. A spectator's CP is the
# one they're watching, as on their HUD (viewCp).
macro scorecardOrder(player):
    (player.runTime - player.viewCp * 100000)


# Everything a player's scorecard row shows but the times, and its section, so a change to
# them can refresh the scorecard at once. The CP stays under 1000, and the flags fit below 1:
# the section in 16ths, the finish in 32nds.
# Not an assisted run's ground time: it's chased, which a rule condition can miss (OverPy
# w_ow2_rule_condition_chase), and it only counts while the run does, when Update Run Format
# rebuilds the scorecard each second and once more as the run pauses.
macro scorecardKey(player):
    (
        player.viewCp
        + player.runMistakes * 1000
        + player.isRunLegit * 0.5
        + scorecardSectionOf(player) * 0.0625
        + player.isRunFinished * 0.03125
    )


# A Top 3 row (Lobby: Load Leaderboard, Completion: Record Top Run) added to topText: rank,
# time, score and name, in the rank's color, with a pink • after it if topMarked. The score
# is mistakes with a ×, or with topGround an assisted run's ground time, formatted like the
# time, with GROUND_MARK. Padded like the scorecard's columns, but for times of 7+
# characters, and the score's column by its length, as a digit is about 2 spaces and a × too:
# 9 spaces wide, or 14 while topWide, for ground times, which take up to 13 (1:05.20), as :
# is about 2 spaces and . 1. GROUND_MARK takes 3 of them. The All-Time Top 3 (Assisted)'s
# -:--.-- placeholder, much narrower than its length says, as a - is about 1 space, gets the
# 5-space gap the other columns have instead.
macro topRunRow(
    topText, topRank, topName, topScore, topGround, topTime, topMarked, topWide
):
    "{}\n{}{}   {}{}{}{}{}</fg>{}".format(
        topText,
        ["<fgFFFF00FF>", "<fgB0C4DEFF>", "<fgC46A30FF>"][topRank],
        topRank + 1,
        topTime,
        "     " if strLen(topTime) < 8 else "   ",
        "{}{}".format(topScore, GROUND_MARK) if topGround else topScore,
        "              ".substring(
            0,
            (
                5
                if topScore == "-:--.--"
                else max(
                    1,
                    (14 if topWide else 9)
                    - [0, 2, 4, 6, 7, 9, 0, 13, 15][
                        min(strLen("{}".format(topScore)), 8)
                    ]
                    - (3 if topGround else 0)
                )
            )
        ),
        topName,
        "<fgFF80C0FF>•</fg>" if topMarked else ""
    )


# A Lobby Top 3 row for a rank no run holds yet, with the leaderboard's placeholders,
# laid out like topRunRow
macro topRunPlaceholderRow(topText, topRank, topWide):
    topRunRow(topText, topRank, "---", "-×", false, "-:--.--", false, topWide)


# Whether the scorecard lists its rows: not when the only player listed is the viewer
macro scorecardHasRows(player):
    len(scorecardPlayers.exclude(player)) > 0


# Whether the scorecard and the Top 3s list rows: with players or runs to list, or on the
# HUD page, which lists made-up ones (Lobby: Load HUD Page), unless they're turned off. In the
# lobby finder, the made-up scorecard and Lobby Top 3 show with the lobby's page (Lobby
# Finder: Load HUD).
macro isScorecardShown(player):
    (
        player.lobbyPage == 1
        if isLobbyFinderOn
        else (
            (scorecardHasRows(player) or isHudPage(player))
            and isHudLineOn(player, HUD_SCORECARD)
        )
    )


macro isLobbyTopShown(player):
    (
        player.lobbyPage == 1
        if isLobbyFinderOn
        else (
            (len(topRuns) > 0 or isHudPage(player))
            and isHudLineOn(player, HUD_LOBBY_TOP)
        )
    )


# Whether the viewed run is for the assisted leaderboard: in Assist Mode now, or left it
# mid-run (Assisted Run instead of Assist Mode On, Load HUD)
macro isViewedRunAssisted(player):
    (player.viewRunner.isInAssistMode or player.viewRunner.isRunAssisted)


# Whether Disqualified's spot shows: while the viewed run doesn't count, or the viewed run is
# assisted (see isAssistModeShown), outside disconnected freecam
macro isDisqualifiedShown(player):
    (
        isCourseHudShown(player)
        and not player.spectating[3]
        and (
            isHudPage(player)
            or not player.viewRunner.isRunLegit
            or isViewedRunAssisted(player)
        )
    )


# Whether Disqualified says Assist Mode instead: while the viewed run is assisted, unless the
# run is disqualified, which counts for neither leaderboard then (Disqualified shows Assist
# Mode On under it then), and apart from on the HUD page, which shows both that way
macro isAssistModeShown(player):
    (
        not isHudPage(player)
        and isViewedRunAssisted(player)
        and player.viewRunner.isRunLegit
    )


# Whether Disqualified's line shows. It can't be turned off, as it says the run won't count,
# and the HUD page strikes its line through, so it's clear it stays.
macro isDisqualifiedLineShown(player):
    (isDisqualifiedShown(player) and not isAssistModeShown(player))


# Whether Assist Mode On's line shows: in Disqualified's place, or under it for a disqualified
# run, unless it's turned off. It can be, as the ground time's icon on the right says so too.
# Assisted Run, after leaving Assist Mode mid-run, can't be turned off, like Disqualified, as
# nothing else says the run is for the assisted leaderboard then (user, 2026-11-28).
macro isAssistLineShown(player):
    (
        isDisqualifiedShown(player)
        and (
            isHudLineOn(player, HUD_ASSIST)
            and (isHudPage(player) or player.viewRunner.isInAssistMode)
            or not isHudPage(player)
            and not player.viewRunner.isInAssistMode
            and player.viewRunner.isRunAssisted
        )
    )


# Whether the All-Time Top 3 lists rows: with runs to list, or on the HUD page, unless it's
# turned off. It stays off in the lobby, where the leaderboard already lists those runs.
macro isAllTimeTopShown(player):
    (
        (
            (lbRunCount > 0 or assistedRunCount > 0)
            and not player.isInLobby
            or isHudPage(player)
        )
        and isHudLineOn(player, HUD_ALL_TIME_TOP)
    )


# Whether the splits show any line: before the last CP or during a delta, unless they're
# all turned off
macro areSplitsShown(player):
    (
        (player.viewCp < lastCp or player.viewRunner.isShowingSplitDelta)
        and not areHudLinesOff(player, HUD_SPLIT_CP, 6)
    )


# Fills out a scorecard column of 3 digits and its 3-space gap, as a digit is about as wide as 2 spaces
macro scorecardPad(value):
    "       ".substring(0, 3 + 2 * max(3 - strLen("{}".format(value)), 0))


rule "Sync Viewed Runner":
    @Event eachPlayer
    @Condition eventPlayer.viewRunner != viewedRunner(eventPlayer)

    eventPlayer.viewRunner = viewedRunner(eventPlayer)
    # Rechecks a tick later, like Sync Viewed Checkpoint
    wait()
    if RULE_CONDITION:
        loop()


rule "Load HUD":
    # A header, the biggest HUD text. The FAQ keeps the smaller one, as its own header goes
    # under it. Every line of the HUD can be turned off on the HUD page (hudHidden).
    hudHeader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.faqPage == 0
            and isHudLineOn(localPlayer, HUD_SITE)
        ),
        "ballkour.com",
        HudPosition.TOP,
        0,
        HUD_GREEN,
        HudReeval.VISIBILITY
    )
    # The course's credit under it, in the smallest text. Its own text: as one text's
    # subheader it sat beside the header (lab video). Who made the course is COURSE_AUTHOR,
    # set in the course's file, after its number; a course made in the editor has none
    # (COURSE_ID -1), so it says only who made it.
    creditHudText = _("Course @1 by @0") if COURSE_ID >= 0 else _("Course by @0")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.faqPage == 0
            and isHudLineOn(localPlayer, HUD_CREDIT)
        ),
        _(creditHudText)
        .replace(atMark(0), COURSE_AUTHOR)
        .replace(atMark(1), "{}".format(COURSE_ID)),
        HudPosition.TOP,
        0.5,
        rgb(180, 180, 180),
        HudReeval.VISIBILITY_AND_STRING
    )
    # Under it, the CP's text hint while hints are on (cpHint): one text for everyone, each
    # seeing their own CP's. It stays up, as a Big Message went before it could be read, in
    # the middle size, broken at 70 characters (user's pick, 2026-12-18 labs). Not in editor
    # builds, whose courses have no text hints.
    if not isEditorOn:
        hudSubtext(
            getAllPlayers().filter(
                lambda localPlayer: localPlayer.isHintOn
                and localPlayer.viewHasHint >= 2
                and not localPlayer.isInLobby
                and localPlayer.faqPage == 0
            ),
            hintTexts[1][localPlayer.viewHasHint - 2],
            HudPosition.TOP,
            0.7,
            Color.WHITE,
            HudReeval.VISIBILITY_AND_STRING
        )
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.faqPage > 0
            and isHudLineOn(localPlayer, HUD_SITE)
        ),
        "ballkour.com",
        HudPosition.TOP,
        0,
        HUD_GREEN,
        HudReeval.VISIBILITY
    )
    # At the top left, with FAQ and Hints under it, in the smallest text. The lobby leaves it
    # out, as its controls are buttons there. Turned off, the lines under it move up, and Hints
    # ends in a blank line in its place, so the 3 lines keep their height and the lines under
    # them stay clear of the player's name tag on the 4th line (Controls: Load Hints HUD).
    runHudText = _("Controls: <fgFFFFFFFF>@0 (Hold)</fg>")
    # Runs counts the runs finished or restarted (see Initialize New Run). Attempts counts the
    # CP's mistakes and clears, and Mistakes only its mistakes, over all the player's runs, like
    # its Best and Avg.
    # Subheaders, the smallest HUD text, so they stay quieter than the run's own numbers.
    # Only the numbers are white, so the labels stay the HUD's orange.
    # Attempts and Mistakes follow the runner's own CP, not viewCp, which syncs a tick later: a
    # clear would show the cleared CP's new count for that tick.
    # The CP keeps 2 blank lines under them, like the 2 above the splits, so the 3 sections read
    # apart. Hiding them gives it 5, about their height, so the CP barely moves.
    counterHudText[0] = _("Runs: @0")
    counterHudText[1] = _("Attempts: @0")
    # In Assist Mode, where landing isn't a mistake, they're Redos: the falls and resets. The
    # HUD page says both, like its row (Lobby: Load Languages), as the line shows in both.
    counterHudText[2] = _("Mistakes: @0")
    counterHudText[5] = _("Redos: @0")
    counterHudText[6] = _("Mistakes/Redos: @0")
    # One text for the 3, as texts are capped at 128 per server (Lobby: Load Buttons). A
    # line turned off is left out, and the ones under it move up.
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: isCourseHudShown(localPlayer)
            and not localPlayer.spectating[3]
            and localPlayer.faqPage == 0
            and not (
                localPlayer.hudHidden[HUD_RUNS]
                and localPlayer.hudHidden[HUD_ATTEMPTS]
                and localPlayer.hudHidden[HUD_CP_MISTAKES]
            )
        ),
        "{}{}{}".format(
            (
                _(counterHudText[0]).replace(
                    atMark(0),
                    ("<fgFFFFFFFF>{}</fg>").format(localPlayer.viewRunner.runCount)
                )
                if isHudLineOn(localPlayer, HUD_RUNS)
                else ""
            ),
            (
                "{}{}".format(
                    "\n" if isHudLineOn(localPlayer, HUD_RUNS) else "",
                    _(counterHudText[1]).replace(
                        atMark(0),
                        ("<fgFFFFFFFF>{}</fg>").format(
                            localPlayer.viewRunner.cpAttempts[
                                localPlayer.viewRunner.runCurrentCp
                            ]
                        )
                    )
                )
                if isHudLineOn(localPlayer, HUD_ATTEMPTS)
                else ""
            ),
            (
                "{}{}".format(
                    (
                        "\n"
                        if isHudLineOn(localPlayer, HUD_RUNS)
                        or isHudLineOn(localPlayer, HUD_ATTEMPTS)
                        else ""
                    ),
                    (
                        _(counterHudText[6])
                        if isHudPage(localPlayer)
                        else (
                            _(counterHudText[5])
                            if localPlayer.viewRunner.isInAssistMode
                            else _(counterHudText[2])
                        )
                    ).replace(
                        atMark(0),
                        ("<fgFFFFFFFF>{}</fg>").format(
                            localPlayer.viewRunner.cpMistakes[
                                localPlayer.viewRunner.runCurrentCp
                            ]
                        )
                    )
                )
                if isHudLineOn(localPlayer, HUD_CP_MISTAKES)
                else ""
            )
        ),
        HudPosition.RIGHT,
        0,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Each of these 3 ends in a blank line, and Mistakes in 2, which keep the splits apart.
    # A line turned off hands its blank lines to the one above, and the ones above it to the
    # one below. With all 3 off under a counter, the CP stays as just its blank lines, so the
    # counters stay apart from the splits.
    # One text for the 3, as texts are capped at 128 per server (Lobby: Load Buttons). The
    # CP's part shows while it's on, or as the blank lines under the counters when Time and
    # Mistakes are both off, and each part after the first starts on a new line. Above the CP
    # (or Time and Mistakes, taking its place), 2 blank lines under the counters, 5 standing
    # in for them in disconnected freecam, which hides them, or none with them all off.
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: isCourseHudShown(localPlayer)
            and localPlayer.faqPage == 0
            and (
                isHudLineOn(localPlayer, HUD_CP)
                or localPlayer.hudHidden[HUD_TIME]
                and localPlayer.hudHidden[HUD_MISTAKES]
                and not (
                    localPlayer.hudHidden[HUD_RUNS]
                    and localPlayer.hudHidden[HUD_ATTEMPTS]
                    and localPlayer.hudHidden[HUD_CP_MISTAKES]
                )
                and not localPlayer.spectating[3]
                or not localPlayer.spectating[3]
                and not (
                    localPlayer.hudHidden[HUD_TIME]
                    and localPlayer.hudHidden[HUD_MISTAKES]
                )
            )
        ),
        # Its tests worked out once, as one item mapped (each copy cost ~45 elements,
        # 2026-11-25 trim), with plain ands: all() inside the map would nest array lambdas
        [
            [
                # The counters above all off (areHudLinesOff(HUD_RUNS, 3))
                localPlayer.hudHidden[HUD_RUNS]
                and localPlayer.hudHidden[HUD_ATTEMPTS]
                and localPlayer.hudHidden[HUD_CP_MISTAKES],
                # Time and Mistakes both off
                localPlayer.hudHidden[HUD_TIME] and localPlayer.hudHidden[HUD_MISTAKES],
                localPlayer.hudHidden[HUD_CP],
                localPlayer.spectating[3]
            ]
        ].map(
            lambda hud: "{}{}{}".format(
                (
                    "{}{}".format(
                        "" if hud[0] else ("\n\n\n\n\n" if hud[3] else "\n\n"),
                        (
                            ("{} {}/{}\n{}").format(
                                iconString(Icon.FLAG),
                                localPlayer.viewCp,
                                placedLastCp,
                                "\n" if hud[1] and not hud[3] else ""
                            )
                            if not hud[2]
                            else ""
                        )
                    )
                    if (not hud[2] or hud[1] and not hud[0] and not hud[3])
                    else ""
                ),
                (
                    # Debug mode turns off Update Run Format, so it shows the raw time
                    ("{}{}{} {}\n{}").format(
                        (
                            "\n"
                            if (not hud[2] or hud[1] and not hud[0] and not hud[3])
                            else ""
                        ),
                        ("" if hud[0] else "\n\n") if hud[2] else "",
                        iconString(Icon.BOLT),
                        (
                            localPlayer.viewRunner.runTime
                            if isDebugOn
                            else localPlayer.viewRunner.runTimeFormatted
                        ),
                        "\n" if localPlayer.hudHidden[HUD_MISTAKES] else ""
                    )
                    if not hud[3] and isHudLineOn(localPlayer, HUD_TIME)
                    else ""
                ),
                (
                    ("{}{}{} {}\n\n").format(
                        (
                            "\n"
                            if (not hud[2] or hud[1] and not hud[0] and not hud[3])
                            or isHudLineOn(localPlayer, HUD_TIME)
                            else ""
                        ),
                        (
                            ("" if hud[0] else "\n\n")
                            if hud[2] and localPlayer.hudHidden[HUD_TIME]
                            else ""
                        ),
                        (
                            abilityIconString(Hero.WRECKING_BALL, Button.CROUCH)
                            if localPlayer.viewRunner.isInAssistMode
                            else iconString(Icon.SKULL)
                        ),
                        (
                            (
                                localPlayer.viewRunner.runGroundTime
                                if isDebugOn
                                else localPlayer.viewRunner.runGroundTimeFormatted
                            )
                            if localPlayer.viewRunner.isInAssistMode
                            else localPlayer.viewRunner.runMistakes
                        )
                    )
                    if not hud[3] and isHudLineOn(localPlayer, HUD_MISTAKES)
                    else ""
                )
            )
        )[
            0
        ],
        HudPosition.RIGHT,
        1,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # At the top left, under Hints and above Freemode On, with a blank line above it like
    # Freemode On. Freemode On drops its own blank line while it shows, so the two sit together.
    # The HUD page shows it either way, as it's one of the lines it turns off.
    # In Assist Mode it says Assist Mode On instead, in pink, as the run is for the assisted
    # leaderboard. A disqualified run in Assist Mode shows both, Disqualified with Assist Mode
    # On under it, so the mode still shows. The HUD page shows both. They're in Freemode On's
    # text (Controls: Load Freemode HUD).
    counterHudText[3] = _("\nDisqualified")
    counterHudText[4] = _("\nAssist Mode On")
    # Once the player leaves Assist Mode mid-run, the run is still an assisted one, so the
    # line says so instead (user, 2026-11-28)
    counterHudText[7] = _("\nAssisted Run")
    # The All-Time Top 3, then the Lobby Top 3, at the bottom of the right column, under the
    # speedometer, in one HUD text so they left-align. Hiding the scorecard leaves them up.
    # The speedometer is always above them on the course and ends without blank lines, so
    # they bring 2.
    # In the lobby, with nothing above it, the Lobby Top 3 starts at the top.
    # The All-Time Top 3 lists the leaderboard's runs, with (Unassisted) after its title, or
    # in Assist Mode the assisted one's, with a pink (Assisted). The Lobby Top 3 lists the
    # lobby's assisted runs with the rest, marked with a pink •.
    # The editor has no Top 3s or scorecard
    if not isEditorOn:
        allTimeRunsHudText = _("All-Time Top 3")
        topRunsHudText = _("Lobby Top 3")
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: (
                    isAllTimeTopShown(localPlayer) or isLobbyTopShown(localPlayer)
                )
                and localPlayer.faqPage == 0
            ),
            "{}{}{}".format(
                ("\n\n" if isCourseHudShown(localPlayer) else ""),
                (
                    "{}{}{}".format(
                        _(allTimeRunsHudText),
                        (
                            " <fgFF80C0FF>({})</fg>".format(_(lobbyHudText[14]))
                            if isAssistModeShown(localPlayer)
                            else " ({})".format(_(lobbyHudText[13]))
                        ),
                        (
                            hudPageAllTimeText
                            if isHudPage(localPlayer)
                            else (
                                allTimeAssistedText
                                if isAssistModeShown(localPlayer)
                                else allTimeRunsText
                            )
                        )
                    )
                    if isAllTimeTopShown(localPlayer)
                    else ""
                ),
                # A blank line between it and the All-Time Top 3
                (
                    "{}{}{}".format(
                        "\n\n" if isAllTimeTopShown(localPlayer) else "",
                        _(topRunsHudText),
                        (
                            hudPageTopRunsText
                            if isLobbyFinderOn or isHudPage(localPlayer)
                            else topRunsText
                        )
                    )
                    if isLobbyTopShown(localPlayer)
                    else ""
                )
            ),
            HudPosition.RIGHT,
            3,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )
        # Under Hints, the scorecard, which only shows while someone other than the viewer is on
        # it, as their own run is on the right. Its icons stand taller than a line, so two blank
        # lines keep it off the player's name tag on the 4th line, and it starts on the 6th.
        hudSubheader(
            getAllPlayers().filter(
                lambda localPlayer: controlsVisible(
                    localPlayer.faqPage == 0 and isScorecardShown(localPlayer)
                )
            ),
            (
                # On the 6th line in the lobby finder too, with only its Controls line above it
                "\n\n\n\n{}".format(hudPageScorecard)
                if isLobbyFinderOn
                else "{}\n\n{}".format(
                    # The lobby hides Controls, FAQ and Hints, so 3 blank lines stand in for them
                    # and it starts on the 6th line there too, without moving when the player
                    # leaves
                    ("" if isCourseHudShown(localPlayer) else "\n\n\n"),
                    hudPageScorecard if isHudPage(localPlayer) else scorecard
                )
            ),
            HudPosition.LEFT,
            3,
            HUD_ORANGE,
            HudReeval.VISIBILITY_AND_STRING
        )


rule "Update Scorecard":
    @Condition isEditorOn == false
    scorecardDirty = false
    # One sort split into its sections in order, instead of a sort with an offset per section
    # that would cost the times' precision
    scorecardSorted = sorted(
        getAllPlayers().filter(lambda p: isOnScorecard(p)), lambda p: scorecardOrder(p)
    )
    scorecardPlayers = []
    for index in range(SCORECARD_SECTIONS):
        scorecardPlayers = scorecardPlayers.concat(
            scorecardSorted.filter(lambda p: p.scorecardSection == index)
        )
    # One string rebuilt on each change and each runner's second, instead of a HUD text per runner:
    # Overwatch reprocesses every HUD text's definition every 5s (see Translated HUD Text).
    # A string only shows its first 4 icons, so they head the columns instead of filling each row.
    # Assisted runs show their ground time instead of mistakes, like the time, so while one's
    # listed their column is 4 spaces wider and headed Skull/Piledriver, the 4th icon, or just
    # Piledriver while every run listed is assisted. A single icon sits 7 spaces after the
    # bolt, and Skull/Piledriver 5, so the pair sits over the column instead of past it.
    scorecardHasGround = len(scorecardPlayers.filter(lambda p: p.isRunAssisted)) > 0
    scorecard = "{}    {}     {}".format(
        iconString(Icon.FLAG),
        iconString(Icon.BOLT),
        (
            (
                "{}/{}".format(
                    iconString(Icon.SKULL),
                    abilityIconString(Hero.WRECKING_BALL, Button.CROUCH)
                )
                if len(scorecardPlayers.filter(lambda p: not p.isRunAssisted)) > 0
                else "  {}".format(abilityIconString(Hero.WRECKING_BALL, Button.CROUCH))
            )
            if scorecardHasGround
            else "  {}".format(iconString(Icon.SKULL))
        )
    )
    scorecardRows = len(scorecardPlayers)
    for index in range(len(scorecardPlayers)):
        scorecardTime = scorecardPlayers[index].runTimeFormatted.split(".")[0]
        # The time's column fits h:mm:ss. Its padding is by length, since colons are narrower than digits.
        scorecardRow = "{}{}{}{}".format(
            scorecardPlayers[index].viewCp,
            scorecardPad(scorecardPlayers[index].viewCp),
            scorecardTime,
            "             ".substring(
                0, [0, 13, 11, 0, 7, 5, 0, 2][strLen(scorecardTime)]
            )
        )
        # An assisted run's ground time with GROUND_MARK: under a minute in hundredths
        # (18.13), from a minute in whole seconds, like the time (1:05). Padded to the
        # column's 13 spaces (a digit is about 2, a colon 2, a . 1, the mark 3), by length,
        # and for 4 characters by format, as 5.20 is narrower than 1:05. Mistakes sit 4
        # spaces further out, so the columns line up.
        if scorecardPlayers[index].isRunAssisted:
            scorecardTime = scorecardPlayers[index].runGroundTimeFormatted
            if strContains(scorecardTime, ":"):
                scorecardTime = scorecardTime.split(".")[0]
            scorecardRow = "{}{}{}{}{}".format(
                scorecardRow,
                scorecardTime,
                GROUND_MARK,
                "   ".substring(
                    0,
                    [0, 0, 0, 0, 3, 1, 0, 0, 2, 1, 0, 1][
                        strLen(scorecardTime) + 4 * strContains(scorecardTime, ":")
                    ]
                ),
                scorecardPlayers[index]
            )
        else:
            scorecardRow = "{}{}{}{}{}".format(
                scorecardRow,
                scorecardPlayers[index].runMistakes,
                scorecardPad(scorecardPlayers[index].runMistakes),
                "    " if scorecardHasGround else "",
                scorecardPlayers[index]
            )
        # Each section in its own color, disqualified or not: runners in the HUD's orange,
        # disqualified runners red, like Disqualified at the top left, Assist Mode pink, like
        # its own line there, freemode violet, like Freemode On, spectating blue, like
        # Spectating, and the lobby gray, like the lobby's grayed-out buttons. Disqualified
        # runs also get a red × after the name, outside the row's color so it's red on every
        # row, and for anyone who can't tell red from orange.
        # Runs still assisted after their player left Assist Mode get a pink • after the
        # name, like the Lobby Top 3's assisted runs. Runs that still count on a CP skipped
        # to (isOnSkippedCp) get a red », as their CP wasn't reached by clearing, until
        # leaving it turns it into the ×, also in the lobby, which keeps the run paused on
        # that CP. Spectators' rows show the CP they watch, not theirs, so they don't get it.
        # It's a » rather than a •, so it can't be mistaken for the pink one by color alone,
        # after a space, like the ×, as it ran into the name.
        # A finished run (isRunFinished, until New Run) gets a green √ last, after a space,
        # disqualified or not, so a disqualified finish shows × √. Green like ballkour.com
        # and a faster split.
        # (✓ and ✔ draw as a box and switch the whole scorecard to the fallback font: √ does neither.)
        # A change to any mark changes the CP or the section too, which refreshes the
        # scorecard (scorecardKey), but finishing may not, so the key holds isRunFinished.
        scorecard = "{}\n{}{}{}{}{}{}{}".format(
            scorecard,
            [
                "",
                "<fgFF4646FF>",
                "<fgFF80C0FF>",
                "<fgCB87FFFF>",
                "<fg00BEFFFF>",
                "<fg808080FF>"
            ][scorecardPlayers[index].scorecardSection],
            scorecardRow,
            "</fg>" if scorecardPlayers[index].scorecardSection else "",
            (
                "<fgFF80C0FF>•</fg>"
                if scorecardPlayers[index].isRunAssisted
                and not scorecardPlayers[index].isInAssistMode
                else ""
            ),
            (
                " <fgFF4646FF>»</fg>"
                if scorecardPlayers[index].isRunLegit
                and isOnSkippedCp(scorecardPlayers[index])
                and scorecardPlayers[index].scorecardSection != 4
                else ""
            ),
            "" if scorecardPlayers[index].isRunLegit else " <fgFF4646FF>×</fg>",
            " <fg00DFB0FF>√</fg>" if scorecardPlayers[index].isRunFinished else ""
        )
    # A change or a runner's next second (see Update Run Format) rebuilds it within 0.1s. Rebuilding
    # on the next tick added ~20% to peak server load while Next CP was held with 12 rows.
    wait(0.1)
    waitUntil(scorecardDirty == true, Math.INFINITY)
    loop()


rule "Refresh Scorecard On Change":
    @Event eachPlayer
    @Condition isEditorOn == false
    @Condition eventPlayer.scorecardKey != scorecardKey(eventPlayer)
    # Not during a Prev./Next CP hold, which changes viewCp every tick (2026-11-27 lab R)
    @Condition not eventPlayer.isLoading

    eventPlayer.scorecardKey = scorecardKey(eventPlayer)
    # Kept for Update Scorecard, so its rebuilds read each player's section instead of
    # working it out again
    eventPlayer.scorecardSection = scorecardSectionOf(eventPlayer)
    scorecardDirty = true
    # Rechecks a tick later, like Sync Viewed Checkpoint
    wait()
    if RULE_CONDITION:
        loop()


def newRun():
    @Name "Initialize New Run"

    eventPlayer.isLoading = true
    if eventPlayer.spectating[0]:
        disableSpectator()
    if eventPlayer.isInLobby:
        leaveLobby()
    # A run counts once it ends: here if it's restarted after leaving the first CP, or when it's finished
    if (
        eventPlayer.isRunLoaded
        and not eventPlayer.isRunFinished
        and eventPlayer.runTime > 0
    ):
        eventPlayer.runCount++
    resetRun()
    syncSpectatorCps()
    loadCpData()
    cpTips()
    setCpAbilities()
    cpResetPlayer()
    faceNextCp()
    showCpNameplate()
    eventPlayer.isLoading = false


def resetRun():
    @Name "Reset"

    leaveEditorFreecam()
    eventPlayer.isRunLoaded = false
    eventPlayer.isRunLoaded = true
    eventPlayer.isRunPaused = true
    # A blank course stays in Freemode, as there's no course to run until its finish is
    # placed: New Run there started a run on the placeholder CP, and rolling off it counted
    # mistakes and landing back finished it (user, 2026-11-21)
    eventPlayer.isInFreemode = blankCps > 0 if isEditorOn else false
    eventPlayer.isInPracticeMode = false
    eventPlayer.isRunFinished = false
    eventPlayer.isRunLegit = true
    # Assist Mode stays on through New Run, and the new run is an assisted one once the
    # player leaves CP 0 with it on (Start Checkpoint Timer)
    eventPlayer.isRunAssisted = false
    eventPlayer.runCurrentCp = 0
    eventPlayer.runFurthestCp = 0
    eventPlayer.runTime = 0
    eventPlayer.runTimeFormatted = "0.00"
    # A restart that leaves the row's CP and mistakes as they were still clears its time
    eventPlayer.scorecardSecond = 0
    scorecardDirty = true
    eventPlayer.runMistakes = 0
    stopChasingVariable(eventPlayer.runGroundTime)
    eventPlayer.runGroundTime = 0
    eventPlayer.runGroundTimeFormatted = "0.00"
    # A delta still showing from the last run's clear would hide the new run's live times
    eventPlayer.isShowingSplitDelta = false
    # Pace projects each run from its own splits, unlike the per-CP Best and Avg
    eventPlayer.paceSplitTotal = 0
    eventPlayer.paceSplitClears = 0
    # The run completion text's slowest CPs are this run's (Completion: Load Slowest CPs)
    if not isEditorOn:
        eventPlayer.slowestCps = []
    resetCpMistakes()


def pauseRun():
    @Name "Pause"

    # Pausing mid-attempt (outside the checkpoint ring) counts as a mistake
    if not eventPlayer.isRunPaused:
        stopChasingVariable(eventPlayer.runTime)
        eventPlayer.isRunPaused = true
        mistakeOffCp()
