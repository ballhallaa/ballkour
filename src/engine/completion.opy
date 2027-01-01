#!mainFile "../main.opy"
#!rulePrefix "Completion"


# The CP's goal orbs not all grabbed this attempt (hasAllOrbs holds for a CP without any), or
# its grapple orbs not all grappled (user, 2026-12-20)
macro missingOrbs(player):
    (not hasAllOrbs(player) or hasGrappleOrbsLeft(player))


# What a CP asks for, said when the player gets to it (after Load Data) and on each of its
# mistakes that reset the CP (Mistake: Missed Checkpoint, and below), not in Freemode or
# Spectate:
# - Nothing else says what a Grapple/Fireball or Fireball freewalk CP's ground allows (its
#   sparkles only show it has one), so it's said to the player and everyone spectating them
#   (user, 2026-12-01: was every 3rd landing, to the player only). Not On, whose ground is
#   all safe.
# - Its goal orbs not all grabbed, to the player. None are on getting to it, so every goal
#   orb CP says it then (user, 2026-12-09: was only on a mistake). Its grapple orbs the same
#   way (user, 2026-12-20). One orb or several goes by how many the CP has, not how many are
#   left, as the reset brings them all back (user, 2027-01-01).
# The freewalk tip comes first, as goal orbs often go with Grapple/Fireball freewalk.
# Each only to those who haven't turned Checkpoint Messages off on the HUD page
# (isCpMessagesOn).
def cpTips():
    @Name "CP Tips"

    if isSpectating(eventPlayer) or eventPlayer.isInFreemode:
        return
    # In Assist Mode, where touching the ground isn't a mistake, worded for its ground time
    # (user, 2026-12-11)
    if HAS_FREEWALK and hasCpRule(eventPlayer, CP_FREEWALK):
        smallMessage(
            cpMessageViewers(),
            (
                (
                    _("No ground time at 15+ m/s speed")
                    if eventPlayer.isInAssistMode
                    else _("The ground is safe at 15+ m/s speed")
                )
                if hasCpRule(eventPlayer, CP_WALK)
                else (
                    _("No ground time while grappling or at 15+ m/s speed")
                    if eventPlayer.isInAssistMode
                    else _("The ground is safe while grappling or at 15+ m/s speed")
                )
            )
        )
    if isCpMessagesOn(eventPlayer) and not hasAllOrbs(eventPlayer):
        # cpData[6] has a bit per goal orb, so 1 is a single one
        if eventPlayer.cpData[6] == 1:
            smallMessage(eventPlayer, _("Collect orange orb"))
        else:
            smallMessage(eventPlayer, _("Collect orange orbs"))
    if isCpMessagesOn(eventPlayer) and hasGrappleOrbsLeft(eventPlayer):
        if (
            len(
                eventPlayer.cpData[5].filter(
                    lambda thing: thing[2] == OBJECT_GRAPPLE_ORB
                )
            )
            == 1
        ):
            smallMessage(eventPlayer, _("Grapple blue orb"))
        else:
            smallMessage(eventPlayer, _("Grapple blue orbs"))


rule "Checkpoint (No Skipping)":
    @Event eachPlayer
    @Condition (
        eventPlayer.hasSpawned()
        and not eventPlayer.isLoading
        and not inLobby(eventPlayer)
        and not eventPlayer.hasStatus(Status.ROOTED)
    ) == true
    @Condition eventPlayer.isRunLoaded == true
    @Condition eventPlayer.isInFreemode == false
    # Practice Mode's run stays paused, but its CP still clears
    @Condition (not eventPlayer.isRunPaused or eventPlayer.isInPracticeMode) == true
    # Only on the ground, or jumping off it this tick (cpData[9]): just above it no longer
    # counts (user, 2026-11-27: was within 0.02 m, unless piledriving). Fly-through CPs, whose
    # end ring cleared in the air too, are gone (user, 2026-11-30).
    @Condition (eventPlayer.isOnGround() or eventPlayer.cpData[9]) == true
    @Condition isSpectating(eventPlayer) == false
    # Not during a landing's bhop grace (Mistake: Missed Checkpoint), or rolling in clears it
    @Condition (eventPlayer.cpData[17] if HAS_FREEWALK else false) == false
    # Not after an anti-orb or a slow freewalk exit, which Missed Checkpoint resets
    @Condition (
        eventPlayer.cpData[26] == 2 if HAS_FREEWALK or HAS_OBJECTS else false
    ) == false
    @Condition isInEndRing(eventPlayer, eventPlayer.getPosition())
    # An end ring on the CP's own start ring (a loop) cleared as the reset's root wore off,
    # so not before the ball has left the start ring (user, 2026-11-25)
    @Condition hasLeftStart(eventPlayer) == true

    # An orb checkpoint only clears with all its orbs, grapple orbs too, so landing here
    # without them is a mistake
    if missingOrbs(eventPlayer):
        eventPlayer.isLoading = true
        addMistake()
        cpTips()
        cpResetPlayer()
        eventPlayer.isLoading = false
        return
    stopChasingVariable(eventPlayer.cpTime)
    recordSplit()
    # Not a route played in Assist Mode, which the CP's own rules might not allow
    if isEditorOn and eventPlayer == editorPlayer and not eventPlayer.isInAssistMode:
        # That they've cleared it as it is now, for ballkour.com (Live Export)
        liveLog("x {}".format(eventPlayer.runCurrentCp))
        if isRecordingHints:
            saveHintRoute()
    resetCpMistakes()
    eventPlayer.isLoading = true
    # A clear ends an attempt too
    eventPlayer.cpAttempts[eventPlayer.runCurrentCp]++
    # Practice Mode starts the same CP again
    if eventPlayer.isInPracticeMode:
        cpResetPlayer()
        playEffect(
            eventPlayer, DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer, 100
        )
        eventPlayer.isLoading = false
        return
    eventPlayer.runCurrentCp++
    eventPlayer.runFurthestCp = max(eventPlayer.runFurthestCp, eventPlayer.runCurrentCp)
    syncSpectatorCps()
    showCpNameplate()
    loadCpData()
    # The new CP's tips, as on every other way onto a CP (#1029 left this one out)
    cpTips()
    setCpAbilities()
    # The new CP starts with its grapple off cooldown, as a reset does (Reset Player):
    # loading it cleared its count, but not the button's own cooldown (user, 2026-11-30)
    eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
    # Onto the finish too, whose ring a course maker course can put away from the last jump's
    # end ring (user, 2026-11-24)
    checkOffCp()
    if eventPlayer.isOffCp:
        eventPlayer.isLoading = true
        eventPlayer.teleport(eventPlayer.cpData[0])
        stopBall()
        eventPlayer.setStatusEffect(null, Status.ROOTED, 0.2)
        eventPlayer.isLoading = false
    # In course maker builds the last CP's clear too, as their finish has no sound or green burst
    # of its own (user, 2026-11-23/24/25)
    if isEditorOn or eventPlayer.runCurrentCp < lastCp:
        playEffect(
            eventPlayer, DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer, 100
        )
    eventPlayer.isLoading = false


# The run completion text's bars: the slowest CP's is SLOWEST_BARS long, and the others
# are shorter by their time, but at least 1
macro SLOWEST_BARS = "||||||||||||||||||||||||"


# The run's 5 slowest CPs, slowest first, for the run completion text (Run Text): each CP's
# split, from reaching it to clearing it, so its resets count too, with a bar against the
# slowest one's and its mistakes this run, or for an assisted run its ground time, with
# GROUND_MARK like the scorecard's (user, 2026-12-11). Built into rows once here, so the
# text only reads them. A CP skipped with Next CP wasn't cleared, so it isn't listed.
def loadSlowestCps():
    @Name "Load Slowest CPs"

    if hasSettingsPage:
        # Each CP's number carried along, as unset slots (skipped CPs) are left out
        topRunsScratch = sorted(
            eventPlayer.slowestCps.map(
                lambda entry, cpIndex: [entry[0], entry[1], cpIndex, entry[2]]
            ).filter(lambda entry: entry[0] > 0),
            lambda entry: -entry[0]
        ).slice(0, 5)
        eventPlayer.slowestCps = ""
        for eventPlayer.index in range(len(topRunsScratch)):
            eventPlayer.timeToFormat = topRunsScratch[eventPlayer.index][0]
            formatTime()
            # The CP in the text's orange, like the screen's other labels, and the bar, time
            # and mistakes or ground time in white, like its values
            eventPlayer.slowestCps = "{}\nCP {}  <fgFFFFFFFF>{}  {}  ".format(
                eventPlayer.slowestCps,
                topRunsScratch[eventPlayer.index][2],
                SLOWEST_BARS.substring(
                    0,
                    max(
                        1,
                        round(
                            strLen(SLOWEST_BARS)
                            * topRunsScratch[eventPlayer.index][0]
                            / topRunsScratch[0][0]
                        )
                    )
                ),
                eventPlayer.timeFormatted
            )
            if eventPlayer.isRunAssisted:
                eventPlayer.timeToFormat = topRunsScratch[eventPlayer.index][3]
                formatTime()
                eventPlayer.slowestCps = "{}{}{}</fg>".format(
                    eventPlayer.slowestCps, eventPlayer.timeFormatted, GROUND_MARK
                )
            else:
                eventPlayer.slowestCps = "{}{}×</fg>".format(
                    eventPlayer.slowestCps, topRunsScratch[eventPlayer.index][1]
                )


rule "Final Checkpoint Reached":
    @Event eachPlayer
    @Condition eventPlayer.runCurrentCp == lastCp

    # Normal builds only, course maker builds finish with the clear sound (user, 2026-11-25)
    if hasSettingsPage:
        playEffect(
            eventPlayer, DynamicEffect.BAD_PICKUP_EFFECT, Color.GREEN, eventPlayer, 200
        )
        playEffect(eventPlayer, DynamicEffect.BUFF_IMPACT_SOUND, null, eventPlayer, 100)
    if isSpectating(eventPlayer):
        return
    if not eventPlayer.isRunPaused:
        stopChasingVariable(eventPlayer.runTime)
        eventPlayer.isRunPaused = true
        # Lobby Stats are for the regular leaderboard's runs. Assisted runs go in the Lobby
        # Top 3 with the rest, marked (Record Top Run).
        if eventPlayer.isRunLegit and not eventPlayer.isRunAssisted:
            if isLobbyStatsOn:
                updateStats()
    if not eventPlayer.isRunFinished:
        eventPlayer.runCount++
        eventPlayer.isRunFinished = true
        # The course maker has no completion text or Top 3s
        if hasSettingsPage:
            # From the stopped time itself: runTimeFormatted is the timer's last pass (Timer:
            # Update Run Format), a few hundredths behind it (user, 2026-12-27: 9:26.88 here,
            # 9:26.91 there)
            eventPlayer.timeToFormat = eventPlayer.runTime
            formatTime()
            eventPlayer.runFinalTimeFormatted = eventPlayer.timeFormatted
            # An assisted run's score is its ground time (Mistake: Ground Time), formatted like
            # its time, which the completion text and the Lobby Top 3 show instead of mistakes
            if eventPlayer.isRunAssisted:
                eventPlayer.timeToFormat = eventPlayer.runGroundTime
                formatTime()
                eventPlayer.runFinalMistakes = eventPlayer.timeFormatted
            else:
                eventPlayer.runFinalMistakes = eventPlayer.runMistakes
            loadSlowestCps()
            eventPlayer.isViewingRunCompletionText = true
            if eventPlayer.isRunLegit:
                recordTopRun()
    eventPlayer.isInFreemode = true
    # Practice Mode ends here (Next CP onto the last one), which is Freemode now
    eventPlayer.isInPracticeMode = false
    showCpNameplate()


def recordTopRun():
    @Name "Record Top Run"

    if hasSettingsPage:
        # topRuns lists runs as [0]name [1]time, formatted [2]mistakes with a ×, or an assisted
        # run's ground time [3]assisted [4]time
        # By name, so a run stays listed after its player leaves, and one player can only hold one
        # spot, with their best run, assisted or not
        if topRuns.any(
            lambda run: run[0] == "{}".format(eventPlayer)
            and run[4] <= eventPlayer.runTime
        ):
            return
        topRuns = topRuns.filter(lambda run: run[0] != "{}".format(eventPlayer))
        topRuns[len(topRuns)] = [
            "{}".format(eventPlayer),
            eventPlayer.runFinalTimeFormatted,
            (
                eventPlayer.runFinalMistakes
                if eventPlayer.isRunAssisted
                else "{}×".format(eventPlayer.runFinalMistakes)
            ),
            eventPlayer.isRunAssisted,
            eventPlayer.runTime
        ]
        topRuns = sorted(topRuns, lambda run: run[4]).slice(0, 3)
        topRunsText = ""
        # The mistakes get a × in the row's color, as a red one marks a disqualified run there,
        # and assisted runs show their ground time instead, with a " _" (GROUND_MARK), which
        # widens the column for every row while one's listed. Assisted runs get a pink • after the
        # name, like Assist Mode's pink, outside the row's color, as the scorecard's red × is.
        # Ranks no run holds yet get placeholders, like the leaderboard's.
        for lbRank in range(1, 4):
            lbObj = (
                topRuns[lbRank - 1]
                if lbRank <= len(topRuns)
                else ["---", "-:--.--", "-×"]
            )
            lbScore = lbObj[2]
            isLbAssisted = lbObj[3]
            loadTopRow()
            topRunsText = "{}{}{}".format(
                topRunsText, topRow, "<fgFF80C0FF>•</fg>" if isLbAssisted else ""
            )


rule "Load Run Text":
    @Event eachPlayer
    @Condition hasSettingsPage == true
    @Condition eventPlayer.isViewingRunCompletionText == true

    # Stays open until Interact closes it. Interact alone does nothing else on the last CP, and
    # the FAQ hides the text, so it can't close it unseen there.
    waitUntil(
        eventPlayer.isHoldingButton(Button.INTERACT) and not isFaqOpen(eventPlayer),
        Math.INFINITY
    )
    eventPlayer.isViewingRunCompletionText = false


rule "Run Text":
    @Condition hasSettingsPage == true
    # A size up from the lines under it, with the name in the Top-10 Time! gold. The blank
    # lines and icons stay out of the translation, so its msgid is unchanged.
    completionHudText[0] = _("Congrats, @0!")
    hudSubtext(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        "\n\n{0} {1} {0}\n".format(
            iconString(Icon.ASTERISK),
            _(completionHudText[0]).replace(
                atMark(0), ("<fgFFD200FF>{}</fg>").format(localPlayer)
            )
        ),
        HudPosition.TOP,
        1,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Bolt and Skull, like the time and mistakes counters on the right, and Fire for the
    # time to beat
    completionHudText[1] = _("Time: @0")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        "{} {}".format(
            iconString(Icon.BOLT),
            _(completionHudText[1]).replace(
                atMark(0),
                ("<fgFFFFFFFF>{}</fg>").format(localPlayer.runFinalTimeFormatted)
            )
        ),
        HudPosition.TOP,
        1.1,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    completionHudText[2] = _("Time to Beat: @0")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        "{} {}".format(
            iconString(Icon.FIRE),
            _(completionHudText[2]).replace(
                atMark(0),
                ("<fgFFFFFFFF>{}</fg>").format(
                    timeToBeatFormatted[localPlayer.isRunAssisted]
                )
            )
        ),
        HudPosition.TOP,
        1.2,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # An assisted run's ground time instead, with Piledriver's icon, like its HUD line
    completionHudText[3] = _("Mistakes: @0\n")
    completionHudText[8] = _("Ground Time: @0\n")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        "{} {}".format(
            (
                abilityIconString(Hero.WRECKING_BALL, Button.CROUCH)
                if localPlayer.isRunAssisted
                else iconString(Icon.SKULL)
            ),
            (
                _(completionHudText[8])
                if localPlayer.isRunAssisted
                else _(completionHudText[3])
            ).replace(
                atMark(0), ("<fgFFFFFFFF>{}</fg>").format(localPlayer.runFinalMistakes)
            )
        ),
        HudPosition.TOP,
        1.3,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # The run's 5 slowest CPs as a bar chart (Load Slowest CPs), its rows built at the finish.
    # One text, as texts are capped at 128 per server (Lobby: Load Buttons). Ends in a blank
    # line, like Mistakes above it.
    completionHudText[10] = _("Slowest Checkpoints")
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
            and localPlayer.slowestCps != ""
        ),
        "{}{}\n".format(_(completionHudText[10]), localPlayer.slowestCps),
        HudPosition.TOP,
        1.35,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Lines start with a color tag and then their centering spaces: OverPy adds a line's
    # leading spaces to every translation, but spaces after the tag are the translation's own
    completionHudText[4] = _(
        "<fgFFFFFFFF>Submit a Video of Your Run</fg>\n"
        "<fgFFFFFFFF>                          @</fg>\n"
        "<fg00DFB0FF>             ballkour.com</fg>\n\n"
        "<fgFFFFFFFF>       Thanks for Playing!</fg>"
    )
    # Goes above completionHudText[4], so the shared lines are only stored once
    completionHudText[5] = _("<fgFFD200FF>                Top-10 Time!</fg>")
    completionHudText[6] = _(
        "<fgFF4646FF>   Run Not Counted</fg>\n"
        "<fgFF4646FF>          Skipped CPs</fg>\n\n"
        "<fgFFFFFFFF>Thanks for Playing!</fg>"
    )
    # Goes above completionHudText[4] too, for a run Assist Mode was on for, which goes on the
    # assisted leaderboard, so its video says which board it's for. In Assist Mode's pink.
    completionHudText[7] = _("<fgFF80C0FF>               Assisted Run</fg>")
    # In its place for an assisted run that makes the assisted leaderboard's top 10, with
    # Assisted in Assist Mode's pink
    completionHudText[9] = _(
        "<fgFFD200FF>       Top-10 </fg><fgFF80C0FF>Assisted</fg><fgFFD200FF> Time!</fg>"
    )
    # One text for the five endings, as texts are capped at 128 per server, HUD texts
    # included (Lobby: Load Buttons). Every line has its own color, so the text's is unseen.
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        (
            _(completionHudText[6])
            if not localPlayer.isRunLegit
            else "{}{}".format(
                # The line above, by whether the run makes its leaderboard's top 10
                [
                    not timeToBeat[localPlayer.isRunAssisted]
                    or localPlayer.runTime <= timeToBeat[localPlayer.isRunAssisted]
                ].map(
                    lambda isTopTen: (
                        "{}\n".format(
                            _(
                                completionHudText[
                                    (
                                        (9 if localPlayer.isRunAssisted else 5)
                                        if isTopTen
                                        else 7
                                    )
                                ]
                            )
                        )
                        if isTopTen or localPlayer.isRunAssisted
                        else ""
                    )
                )[
                    0
                ],
                _(completionHudText[4])
            )
        ),
        HudPosition.TOP,
        1.4,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Reuses the FAQ's close line, so its translations are only stored once
    hudSubheader(
        getAllPlayers().filter(
            lambda localPlayer: localPlayer.isViewingRunCompletionText
            and not isFaqOpen(localPlayer)
        ),
        "\n\n{}".format(
            _(faqHudText[26]).replace(atMark(0), inputBindingString(Button.INTERACT))
        ),
        HudPosition.TOP,
        1.5,
        HUD_ORANGE,
        HudReeval.VISIBILITY_AND_STRING
    )


def updateStats():
    @Name "Update Lobby Stats"

    if hasSettingsPage:
        # Wrapped so builds without +stats leave the subroutine out entirely
        if isLobbyStatsOn:
            lobbyStats[2]++
            lobbyStats[3] += eventPlayer.runTime
            eventPlayer.timeToFormat = lobbyStats[3]
            formatTime()
            lobbyStats[4] = eventPlayer.timeFormatted
            lobbyStats[5] += eventPlayer.runMistakes
            lobbyStats[6] = lobbyStats[3] / lobbyStats[2]
            eventPlayer.timeToFormat = lobbyStats[6]
            formatTime()
            lobbyStats[7] = eventPlayer.timeFormatted
            lobbyStats[8] = lobbyStats[5] / lobbyStats[2]
