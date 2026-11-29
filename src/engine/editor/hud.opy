#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# The editor's HUD lines (Load HUD), at the top of the screen


# A value in an editor HUD line, white against its violet, as the rest of the HUD has them
# (user, 2026-11-19: all violet was hard to read)
macro white(VALUE):
    "<fgFFFFFFFF>{}</fg>".format(VALUE)


# Who sees an editor HUD line: the editor, while COND holds. Cheaper than filtering every
# player down to the editor (5 elements a text fewer, 2026-11-25 trim).
macro editorSees(COND):
    (editorPlayer if COND else null)


rule "Load HUD":
    @Condition isEditorOn == true

    # Above the course's HUD for the host: the hints and the hint recorder's state (user,
    # 2026-11-26: the CP went, as it shows on the right), or while the wheel is open or
    # Grab holds something, how it works
    hudSubtext(
        editorPlayer,
        (
            # The Defaults pages' line has Melee's reset too (Reset Default)
            editorLabel(
                L_HUD_WHEEL_ROOT
                if editorPage == EDITOR_ROOT
                else (
                    L_HUD_WHEEL_RESET
                    if editorPage >= EDITOR_SET_OBJECTS
                    else L_HUD_WHEEL
                )
            )
            .replace(atMark(1), white(inputBindingString(Button.MELEE)))
            .replace(
                atMark(0),
                # Secondary Fire only on the pages it picks on (a step more, isStepPage):
                # elsewhere it does nothing (user, 2026-11-19)
                white(
                    "{}{}".format(
                        inputBindingString(Button.PRIMARY_FIRE),
                        (
                            " / {}".format(inputBindingString(Button.SECONDARY_FIRE))
                            if isStepPage()
                            else ""
                        )
                    )
                )
            )
            if editorPage >= 0
            else (
                # Interact edits, the lines under it the rest. Once moved, Reset puts it
                # back where Select took it, so it goes with the move: a label with its
                # chord in it, cheaper than adding the chord to one without (user,
                # 2026-11-22)
                editorLabel(
                    (L_HUD_GRAB_RESET if editorPlayer.editorHud[8] else L_HUD_GRAB)
                )
                .replace(atMark(0), white(inputBindingString(Button.PRIMARY_FIRE)))
                .replace(atMark(1), white(inputBindingString(Button.SECONDARY_FIRE)))
                .replace(atMark(2), white(inputBindingString(Button.INTERACT)))
                .replace(atMark(3), white(inputBindingString(Button.MELEE)))
                if editorPage == EDITOR_GRABBING
                else editorLabel(L_HUD)
                .replace(atMark(0), white(editorCounts[1]))
                .replace(atMark(1), white(placedLastCp))
                .replace(
                    atMark(2),
                    (
                        (
                            editorLabel(L_HUD_HINTS_RECORDING)
                            if len(localPlayer.hintRecording) > 1
                            else white(editorLabel(L_HUD_HINTS_READY))
                        )
                        if isRecordingHints
                        else white(editorLabel(L_HUD_HINTS_OFF))
                    )
                )
            )
        ),
        HudPosition.TOP,
        2,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Under it while Record Goal Orbs is on and the wheel's closed: Primary Fire, which
    # turns placing goal orbs on and off (Place Goal Orbs), and whether it's on (user,
    # 2026-11-26)
    hudSubtext(
        editorSees(isRecordingOrbs and editorPage == -1),
        "{}: {}".format(
            white(inputBindingString(Button.PRIMARY_FIRE)),
            editorLabel(L_ORB_PLACE_OFF + isPlacingOrbs)
        ),
        HudPosition.TOP,
        2.005,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Under it while Grab holds something, its size, with Reset (Melee + Jump) once it
    # would change something (grabNeedsReset), again by label. Not for the bot, which
    # can't be resized (user, 2026-11-23): added (Spawn Bot) or selected (editorHud[6]).
    hudSubtext(
        editorSees(
            editorPage == EDITOR_GRABBING
            and editorPlayer.editorHud[3] != L_BOT_SPAWN
            and editorPlayer.editorHud[6] != 4
        ),
        editorLabel(
            (L_HUD_GRAB_SIZE_RESET if editorPlayer.editorHud[4] else L_HUD_GRAB_SIZE)
        )
        .replace(atMark(0), white(inputBindingString(Button.PRIMARY_FIRE)))
        .replace(atMark(1), white(inputBindingString(Button.SECONDARY_FIRE)))
        .replace(atMark(2), white(inputBindingString(Button.INTERACT)))
        .replace(atMark(3), white(grabSizeShown))
        .replace(atMark(4), white(inputBindingString(Button.JUMP)))
        .replace(atMark(5), white(inputBindingString(Button.MELEE))),
        HudPosition.TOP,
        2.01,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Then while it's a jump cloud or bounce pad: its strength (user, 2026-11-19: Jump goes
    # with how high)
    hudSubtext(
        editorSees(editorPage == EDITOR_GRABBING and editorPlayer.editorHud[5]),
        editorLabel(L_HUD_GRAB_STRENGTH)
        .replace(atMark(0), white(inputBindingString(Button.PRIMARY_FIRE)))
        .replace(atMark(1), white(inputBindingString(Button.SECONDARY_FIRE)))
        .replace(atMark(2), white(inputBindingString(Button.INTERACT)))
        .replace(atMark(7), white(inputBindingString(Button.ABILITY_2)))
        .replace(atMark(8), white(grabStrengthShown)),
        HudPosition.TOP,
        2.015,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Then the closed wheel's chords: Melee's (Lock where there's something to lock, and
    # Done), each its own text, as a text shows at most 4 key icons. Grab's Lock is alone,
    # as its Discard goes with Place (user, 2026-11-22). Lock is Melee + Secondary Fire
    # (user, 2026-11-25: swapped with the deletes' Melee + Ability 2).
    hudSubtext(
        editorSees(editorPage < -1),
        editorLabel(L_HUD_KEY_ONE)
        .replace(atMark(0), white(inputBindingString(Button.MELEE)))
        .replace(
            atMark(1),
            white(
                inputBindingString(Button.SECONDARY_FIRE)
                if editorPage == EDITOR_GRABBING
                else inputBindingString(Button.RELOAD)
            )
        )
        .replace(
            atMark(2),
            (
                (
                    editorLabel(L_UNLOCK)
                    if editorPlayer.editorHud[2]
                    else editorLabel(L_LOCK)
                )
                if editorPage == EDITOR_GRABBING
                # Copy's Done is Copy, its picks being Select (user, 2026-11-26)
                else editorLabel(L_COPY if repeatPage == EDITOR_COPY else L_DONE)
            )
        ),
        HudPosition.TOP,
        # Grab's Lock among its other chords; Select's Done and Copy's Copy last, under
        # what they do (user, 2026-11-27: the keys that leave a mode go at the bottom)
        2.02 if editorPage == EDITOR_GRABBING else 2.045,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_SORT_ORDER_AND_STRING
    )
    # Copy's Discard, under its Copy at the bottom (user, 2026-11-27)
    hudSubtext(
        editorSees(editorPage == EDITOR_REPEAT and repeatPage == EDITOR_COPY),
        editorLabel(L_HUD_KEY_ONE)
        .replace(atMark(0), white(inputBindingString(Button.MELEE)))
        .replace(atMark(1), white(inputBindingString(Button.SECONDARY_FIRE)))
        .replace(atMark(2), editorLabel(L_DISCARD)),
        HudPosition.TOP,
        2.046,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # And what it does: Grab's Place and Discard, or what Interact + a fire does again
    hudSubtext(
        editorSees(editorPage < -1),
        (
            editorLabel(L_HUD_GRAB_PLACE)
            .replace(atMark(0), white(inputBindingString(Button.MELEE)))
            .replace(atMark(1), white(inputBindingString(Button.RELOAD)))
            # Holding something, it throws away only that: after an add the next copy, so
            # it's Done; otherwise it goes back where it was (user, 2026-11-19: Cancel
            # sounded like it undid what was placed)
            .replace(
                atMark(2),
                (
                    # A CP ring being placed has no spot to go back to, so it cancels
                    editorLabel(L_CANCEL)
                    if isAiming
                    else (
                        editorLabel(L_DONE)
                        if editorPlayer.editorHud[3]
                        else editorLabel(L_DISCARD)
                    )
                )
            )
            if editorPage == EDITOR_GRABBING
            else (
                editorLabel(L_HUD_KEY_ONE)
                .replace(atMark(0), white(inputBindingString(Button.INTERACT)))
                .replace(atMark(1), white(inputBindingString(Button.PRIMARY_FIRE)))
                .replace(
                    atMark(2),
                    editorLabel(
                        (
                            # Copy's too, which then copies with Melee + Reload
                            L_GRAB
                            if repeatPage <= EDITOR_ROOT
                            else editorItems[editorPick]
                        )
                    )
                )
            )
        ),
        HudPosition.TOP,
        2.03,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # In Select mode, its cycle's keys
    hudSubtext(
        editorSees(editorPage == EDITOR_REPEAT and repeatPage == EDITOR_ROOT),
        editorLabel(L_HUD_KEY_SPLIT)
        .replace(atMark(0), white(inputBindingString(Button.MELEE)))
        .replace(atMark(1), white(inputBindingString(Button.PRIMARY_FIRE)))
        .replace(atMark(2), white(inputBindingString(Button.SECONDARY_FIRE)))
        .replace(atMark(3), editorLabel(L_PREVIOUS))
        .replace(atMark(4), editorLabel(L_NEXT)),
        HudPosition.TOP,
        2.035,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Adding, Remove Object's chord on its own line (user, 2026-11-20), and holding a CP's
    # ring, Delete or Delete Endpoint (Delete, as the line is about the CP's ring already,
    # user, 2026-11-22), or Select mode's pick, deleted without selecting it (user,
    # 2026-11-25). In Grab above Place and Discard, under This Ring Only, and in Select
    # mode under its cycle (user, 2026-11-25).
    hudSubtext(
        editorSees(
            (
                (
                    editorPage == EDITOR_GRABBING
                    and editorPlayer.editorHud[3]
                    and editorPlayer.editorHud[3] != L_BOT_SPAWN
                )
                or (
                    (
                        editorPage == EDITOR_GRABBING
                        or (editorPage == EDITOR_REPEAT and repeatPage == EDITOR_ROOT)
                    )
                    and editorPlayer.editorHud[6]
                )
            )
        ),
        # Melee + Ability 2, Melee + Primary Fire being Reset's and Melee + Secondary
        # Fire Lock's (user, 2026-11-25: swapped with Lock)
        editorLabel(L_HUD_KEY_ONE)
        .replace(atMark(0), white(inputBindingString(Button.MELEE)))
        .replace(atMark(1), white(inputBindingString(Button.ABILITY_2)))
        .replace(
            atMark(2),
            editorLabel(
                [
                    L_OBJECT_REMOVE,
                    L_CP_DELETE,
                    L_END_DELETE_NAME,
                    L_OBJECT_REMOVE,
                    L_BOT_REMOVE
                ][editorPlayer.editorHud[6]]
            )
        ),
        HudPosition.TOP,
        2.04 if editorPage == EDITOR_REPEAT else 2.028,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_SORT_ORDER_AND_STRING
    )
    # Holding a ring that shares its spot: Melee + Interact, and what it switches to
    # (grabShared; user, 2026-11-23), under Lock (user, 2026-11-25: was at the bottom)
    hudSubtext(
        editorSees(editorPage == EDITOR_GRABBING and editorPlayer.editorHud[9]),
        editorLabel(L_HUD_KEY_ONE)
        .replace(atMark(0), white(inputBindingString(Button.MELEE)))
        .replace(atMark(1), white(inputBindingString(Button.INTERACT)))
        .replace(atMark(2), editorLabel(L_RING_ONLY - 1 + editorPlayer.editorHud[9])),
        HudPosition.TOP,
        2.025,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # A blank course's next step: where its start, then its finish, come from (Blank Course),
    # in the editor's purple with the options to pick in white, as the editor line shows its
    # values (user, 2026-11-21: white, it read as the course's)
    hudSubtext(
        editorSees(blankCps > 0),
        editorLabel(L_BLANK_START if blankCps == 2 else L_BLANK_FINISH),
        HudPosition.TOP,
        2.05,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Export Reminder's, near the middle of the screen: past the editor's lines (and before
    # the controls list, at 4), under blank lines, as a HUD text can't sit lower than its
    # stack (user, 2026-11-25: at the very top it was too far up). The header in the HUD's
    # red, then why in white, each its own text so they stack and center.
    hudSubtext(
        editorSees(isExportReminderOn),
        "\n\n\n\n\n\n\n\n\n\n\n",
        HudPosition.TOP,
        3,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )
    hudHeader(
        editorSees(isExportReminderOn),
        editorLabel(L_EXPORT_REMINDER),
        HudPosition.TOP,
        3.01,
        HUD_RED,
        HudReeval.VISIBILITY_AND_STRING
    )
    hudSubheader(
        editorSees(isExportReminderOn),
        editorLabel(L_EXPORT_REMINDER + 1),
        HudPosition.TOP,
        3.02,
        Color.WHITE,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Then the match's elapsed time (Format Elapsed Time), in the HUD's colors as the key's
    # line below (user, 2026-11-26)
    hudSubheader(
        editorSees(isExportReminderOn),
        editorLabel(L_EXPORT_ELAPSED).replace(atMark(0), white(elapsedTimeFormatted)),
        HudPosition.TOP,
        3.025,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
    # Then the key that closes it early (Close Export Reminder), as the editor lines show
    # theirs (user, 2026-11-25)
    hudSubheader(
        editorSees(isExportReminderOn),
        editorLabel(L_EXPORT_REMINDER + 2).replace(
            atMark(0), white(inputBindingString(Button.INTERACT))
        ),
        HudPosition.TOP,
        3.03,
        EDITOR_VIOLET,
        HudReeval.VISIBILITY_AND_STRING
    )
