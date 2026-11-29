#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# The wheel: its texts (Load Wheel) and effects, its pages and what picking an option does
# (Choose), and the Wheel rule that opens it, runs Grab and repeat mode (grab.opy,
# repeat.opy) and exports the course (export.opy) once it closes


# Whether an ability option is the shield bounce's (else the grapple's): Shield Bounces, or
# Defaults: Checkpoints' Shield Bounce page's Cooldown
macro isShieldItem(ITEM):
    (ITEM == L_SHIELD_BOUNCES or editorPage == EDITOR_SET_SHIELD)


# What an ability option's @0 shows (Load Wheel's texts), from L_GRAPPLES up: on the Refresh
# Orb page what the next refresh orb gives back (SET_REFRESH), on Defaults: Checkpoints'
# Grapple and Shield Bounce pages what new CPs get (SET_GRAPPLE, SET_SHIELD), else the CP's
# grapples or shield bounces, read from
# the editor's viewCpData rather than cps, as every edit would make the texts work out cps
# again. Its abilityCount is a count, held in the ones (base ABILITY_COOLDOWN); a refresh
# orb's shield bounces and a cooldown are in the eights, so it's divided by
# ABILITY_COOLDOWN for those.
macro wheelAbilityCount(ITEM):
    floor(
        (
            editorSettings[SET_REFRESH]
            # Defaults: Objects' Refresh Orb page too (EDITOR_SET_REFRESH)
            if editorPage % 20 == EDITOR_REFRESH
            else (
                editorSettings[SET_GRAPPLE + isShieldItem(ITEM)]
                if editorPage >= EDITOR_SET_GRAPPLE
                else editorPlayer.viewCpData[
                    2 + (isShieldItem(ITEM) or editorPage == EDITOR_SHIELD)
                ]
            )
        )
        / (
            1
            + (ABILITY_COOLDOWN - 1)
            * (
                ITEM == L_COOLDOWN
                or (editorPage % 20 == EDITOR_REFRESH and ITEM == L_SHIELD_BOUNCES)
            )
        )
    )


# The value an ability option's @0 shows, Bhops' from the rules
macro wheelAbilityValue(ITEM):
    (
        # Bhops, from the rules (CP_BHOPS): new CPs' or the CP's
        bhopsOf(
            editorSettings[SET_RULES]
            if editorPage == EDITOR_SET_CPS
            else editorPlayer.viewCpData[18]
        )
        if ITEM == L_BHOPS
        else wheelAbilityCount(ITEM)
    )


# The color (ringColors' index) a Colors page's option shows, by its label: on CP Colors the
# CP's own, read from the editor's viewCpData like wheelAbilityValue, or Course Default
# (RING_COURSE) without one; on Defaults: Colors the course's
macro wheelColor(ITEM):
    (
        # Its own + 1, 0 for Course Default: around by one, 0 lands on RING_COURSE
        (editorPlayer.viewCpData[CP_COLOR_SLOT + ITEM - L_SET_COLOR] + RING_COURSE)
        % (RING_COURSE + 1)
        if editorPage == EDITOR_CP_COLORS
        else cpDefaults[3 + ITEM - L_SET_COLOR]
    )


rule "Load Wheel":
    @Condition isEditorOn == true

    editorPage = -1
    editorPick = -1
    editorUndo = []
    editorRedo = []
    editorNearIdx = []
    editorNearCps = []
    # A refresh orb starts out giving back a grapple, a shield bounce and the piledriver
    editorSettings = [
        REFRESH_START,
        cpDefaults[1],
        cpDefaults[0],
        cpDefaults[2],
        CLOUD_STRENGTH,
        PAD_STRENGTH
    ]
    # And what they start at, after them (SET_DEFAULTS), for Melee's reset (Reset Default),
    # then new CPs' grapples and shield bounces (SET_GRAPPLE, SET_SHIELD): any number of
    # grapples and a shield bounce, as a CP has had. Then the colors as the course had them
    # (SET_COLORS), for the reset too.
    editorSettings = (
        editorSettings.concat(editorSettings.slice(SET_ORB, SET_PAD))
        .concat([ABILITY_ANY, 1])
        .concat(cpDefaults.slice(3, 4))
        # The recorded goal orbs' size (SET_REC_ORB), then the anti-orbs', anti-grapple
        # orbs' and refresh orbs' (SET_ANTI_ORB_SIZE on), the jump clouds' and bounce
        # pads', and what each starts at, five on: the course's orb size (1), CLOUD_SIZE
        # (3) and PAD_SIZE (4), with new CPs' rules (SET_RULES) and the slots between at 0
        .concat(
            [1, 0, 0, 0, 0, 1, 1, 1, 1, 3, 4, 1, 1, 1, 3, 4].map(
                lambda slot: (
                    slot * cpDefaults[1]
                    if slot < 3
                    else [CLOUD_SIZE, PAD_SIZE][slot - 3]
                )
            )
        )
    )

    for index in range(WHEEL_SLOTS):
        createInWorldText(
            (
                editorPlayer
                if editorPage >= 0 and evalOnce(index) < len(editorItems)
                else null
            ),
            # A player's name on the Transfer Control page, past which it's a label. A
            # setting's value in its label (the Settings page); other options have no @0.
            # Plain, as Melee puts one back (Reset Default; user, 2026-11-23: it was colored
            # by how it compared to its default). A color is its name, in that color: the
            # course's (cpDefaults), or on CP Colors the CP's own, Course Default without
            # one (wheelColor). From L_GRAPPLES up, how many grapples or shield bounces, or
            # their cooldown (wheelAbilityValue), any number of them as Unlimited. The
            # option is looked up once, as a one-item map's element (the HUD page's trick,
            # Lobby: Show HUD Page), with its color (wheelColor), which the color's name and
            # its tag both read, as [1]
            [
                [editorItems[evalOnce(index)], wheelColor(editorItems[evalOnce(index)])]
            ].map(
                lambda item: (
                    "{}".format(item[0])
                    if editorPage == EDITOR_SWITCH and item[0] != L_MORE
                    else editorLabel(item[0]).replace(
                        atMark(0),
                        (
                            "{}".format(
                                [0, 1, 2, 3, 4, 5, 6, editorLabel(L_UNLIMITED)][
                                    abilityCount(wheelAbilityValue(item[0]))
                                ]
                            )
                            if item[0] >= L_BHOPS
                            else (
                                "{}{}</fg>".format(
                                    ringColors[2][item[1]], _(ringColors[1][item[1]])
                                )
                                if item[0] >= L_SET_COLOR
                                else "{}".format(
                                    round(slotSetting(item[0]) * 100) / 100
                                )
                            )
                        )
                    )
                )
            )[
                0
            ],
            wheelSlotAt(evalOnce(index)),
            WHEEL_TEXT_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
            # A blank course's Place End is gray until its start is placed (Choose; user,
            # 2026-11-21: hidden, the page looked blank), as is the last CP's, which has
            # no end ring (user, 2026-11-21), Delete with nothing placed yet (deleteCp;
            # user, 2026-11-22), and Transfer Control with nobody else here
            (
                Color.GRAY
                if (
                    editorItems[evalOnce(index)] == L_CP_END
                    and (blankCps == 2 or editorCp >= lastCp)
                )
                or (editorItems[evalOnce(index)] == L_CP_DELETE and blankCps == 2)
                or editorItems[evalOnce(index)] == L_SWITCH_OFF
                else (
                    WHEEL_PICKED_COLOR if editorPick == evalOnce(index) else Color.WHITE
                )
            )
        )
    # The page's title, in the middle
    createInWorldText(
        editorPlayer if editorPage >= 0 else null,
        editorLabel(
            L_SWITCH
            if editorPage == EDITOR_SWITCH
            else L_TITLES + editorPage
            # The Colors pages' past the rest (L_COLOR_TITLES)
            + (L_COLOR_TITLES - L_TITLES - EDITOR_SET_COLORS)
            * (editorPage >= EDITOR_SET_COLORS)
        )
        .replace(atMark(0), editorPlayer.runCurrentCp)
        .replace(atMark(1), placedLastCp),
        editorPlayer.getEyePosition() + editorDir * WHEEL_DISTANCE,
        WHEEL_TEXT_SIZE,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        # Picked like an option while looked at, except on the first page, where the middle
        # does nothing
        (
            WHEEL_PICKED_COLOR
            if editorPick == -1 and editorPage != EDITOR_ROOT
            else EDITOR_VIOLET
        )
    )
    # Undo on the left and Redo on the right, gray with nothing to undo or redo, and looked
    # at red then instead of green (user, 2026-11-19). Copy above Undo and Paste above Redo
    # (user, 2026-11-26), Paste gray with nothing copied.
    for index in range(4):
        createInWorldText(
            editorPlayer if editorPage >= 0 else null,
            editorLabel([L_UNDO, L_REDO, L_COPY, L_PASTE][evalOnce(index)]),
            editorPlayer.getEyePosition()
            + editorDir * WHEEL_DISTANCE
            + editorRight * (WHEEL_ROW_ACROSS * (evalOnce(index) % 2 * 2 - 1))
            + editorUp * (COPY_ROW_UP * (evalOnce(index) > 1)),
            WHEEL_TEXT_SIZE,
            Clip.NONE,
            WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
            # Whether it has something to do, once (the HUD page's one-item map trick)
            [
                [editorCounts[2], editorCounts[3], true, len(editorClip)][
                    evalOnce(index)
                ]
            ].map(
                lambda ready: (
                    (WHEEL_PICKED_COLOR if ready else HUD_RED)
                    if editorPick == evalOnce(PICK_UNDO - index - (index > 1) * 2)
                    else (Color.WHITE if ready else Color.GRAY)
                )
            )[
                0
            ]
        )


# What Grab holds, in turquoise, but a CP's ring and its end ring in their own colors (the
# CP's, else the course's: white and Color Cycle unless the Colors pages changed them), so
# which one moves shows (user, 2026-11-19). Color Cycle cycles as the ring does, and only
# Rainbow shows red (user, 2026-11-23).
macro grabColor():
    (
        cpColorOf(editorPlayer, editorGrab[0] == GRAB_END)
        if editorGrab[0] <= GRAB_END
        else Color.TURQUOISE
    )


# The wheel's preview effects, made as it opens and destroyed as it closes (Wheel): unseen
# effects still cost frames, and with these the editor ran ~35 FPS slower while the wheel
# was shut (2026-11-19 lab: 360 -> 395). Its texts stay (Load Wheel): made on opening, they
# showed up late.
def showWheel():
    @Name "Show Wheel"

    if isEditorOn:
        eventPlayer.editorWheelIds = []
        # Where an add would put what it adds, looking as it will (Checkpoint: Load Objects): on
        # the Objects page the goal orb, anti-orb, anti-grapple orb, jump cloud or refresh orb
        # looked at (a bounce pad has its own, below), on the
        # Refresh Orb page a refresh orb, and on the Goal Orb and Record Goal Orbs pages a goal
        # orb wherever the crosshair is, so it stays up from Add Goal Orb on, at the recorded
        # orbs' own size on Record Goal Orbs (user, 2026-11-24)
        createEffect(
            (
                editorPlayer
                if editorPage in [EDITOR_REFRESH, EDITOR_GOAL_ORBS, EDITOR_ORB_REC]
                or editorPage == EDITOR_OBJECTS
                and editorItems[editorPick]
                in [L_ORB_ADD, L_ANTI_ORB, L_CLOUD, L_REFRESH, L_ANTI_GRAPPLE]
                else null
            ),
            Effect.SPHERE,
            (
                Color.ORANGE
                if editorPage == EDITOR_OBJECTS
                and editorItems[editorPick] == L_ORB_ADD
                or editorPage in [EDITOR_GOAL_ORBS, EDITOR_ORB_REC]
                else (
                    Color.WHITE
                    if editorPage == EDITOR_OBJECTS
                    and editorItems[editorPick] == L_CLOUD
                    else (
                        Color.RED
                        if editorPage == EDITOR_OBJECTS
                        and editorItems[editorPick] == L_ANTI_ORB
                        else (
                            # Only the Objects page has its label
                            Color.PURPLE
                            if editorItems[editorPick] == L_ANTI_GRAPPLE
                            else Color.BLUE
                        )
                    )
                )
            ),
            editorOrbAt,
            # Each at the size the next of its kind gets (Defaults: Objects). Only the
            # Objects page has the jump clouds', anti-orbs' and refresh orbs' labels.
            editorSettings[
                (
                    SET_REC_ORB
                    if editorPage == EDITOR_ORB_REC
                    else (
                        SET_CLOUD_SIZE
                        if editorItems[editorPick] == L_CLOUD
                        else (
                            SET_ANTI_ORB_SIZE
                            if editorItems[editorPick] == L_ANTI_ORB
                            else (
                                SET_ANTI_GRAPPLE_SIZE
                                if editorItems[editorPick] == L_ANTI_GRAPPLE
                                else (
                                    SET_REFRESH_SIZE
                                    if editorPage == EDITOR_REFRESH
                                    or editorItems[editorPick] == L_REFRESH
                                    else SET_ORB
                                )
                            )
                        )
                    )
                )
            ]
            * 0.6,
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        # A freewalk cloud, a white cloud as it looks once placed (user, 2026-11-26), at a
        # jump cloud's size like it gets (grabDefaultSize)
        createEffect(
            (
                editorPlayer
                if editorPage == EDITOR_OBJECTS
                and editorItems[editorPick] == L_WALK_CLOUD
                else null
            ),
            Effect.CLOUD,
            Color.WHITE,
            editorOrbAt,
            editorSettings[SET_CLOUD_SIZE] * 0.6,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        # A bounce pad, green, at the same spot as every other object. Its own effect, as its size would grow and shrink from the orbs'
        # (workshop-effect-radius-animates).
        createEffect(
            (
                editorPlayer
                if editorPage == EDITOR_OBJECTS and editorItems[editorPick] == L_PAD
                else null
            ),
            Effect.SPHERE,
            Color.GREEN,
            editorOrbAt,
            editorSettings[SET_PAD_SIZE] * 0.6,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        # What Remove Object would take (Find Remove Pick), in a red sphere a little bigger
        # than it: while adding with Melee held, as Melee + Ability 2 removes it (Wheel)
        createEffect(
            (
                editorPlayer
                if editorPage == EDITOR_GRABBING
                and editorGrab[6]
                and editorPlayer.isHoldingButton(Button.MELEE)
                and editorGrab[11] >= 0
                else null
            ),
            Effect.SPHERE,
            Color.RED,
            editorGrab[16],
            editorGrab[17] * 0.6 + 0.1,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        # What Grab holds, where it'd be dropped: an orb or object a little bigger than
        # itself, a ring a dot and a ring at its size (grabColor). The dot's turquoise like
        # an orb's (user, 2026-11-26: −40 elements, the ring alone in the ring's color).
        # Everyone sees it, so they see what the editor places or moves (user, 2026-11-22).
        # What it would take is Show Pick's.
        createEffect(
            getAllPlayers() if editorPage == EDITOR_GRABBING else null,
            Effect.SPHERE,
            Color.TURQUOISE,
            editorGrab[4],
            (editorGrab[3] * 0.6 + 0.1 if grabFloats() else 0.3),
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        createEffect(
            (
                getAllPlayers()
                if editorPage == EDITOR_GRABBING and not grabFloats()
                else null
            ),
            Effect.RING,
            grabColor(),
            editorGrab[4],
            editorGrab[3],
            EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        # A dot on the floor right under a held orb or object's middle, so where it floats
        # reads in 3D (user, 2026-11-24). The editor's own, at a fixed size, as a radius
        # change would animate (workshop-effect-radius-animates).
        createEffect(
            (editorPlayer if editorPage == EDITOR_GRABBING and grabFloats() else null),
            Effect.SPHERE,
            Color.TURQUOISE,
            raycast(
                editorGrab[4],
                editorGrab[4] - vect(0, GRAB_DROP, 0),
                null,
                getAllPlayers(),
                false
            ).getHitPosition(),
            0.15,
            EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        eventPlayer.editorWheelIds.append(getLastCreatedEntity())
        showPick()


# What Grab would take (Find Grab), the editor's own: while the first page's Grab
# (ROOT_GRAB) is looked at, and Select's pick, but not a blank course's hidden ring
# (isGrabHidden). The wheel's green, a little bigger than an orb or object, a dot and a
# ring a little bigger than a ring, so the two don't draw over each other. Made where the pick
# is, and made again where Select's pick moves to (Repeat Mode): one effect moved there slid
# over about a second, so it looked off the orb it picked (user's video, 2026-11-24).
# editorWheelIds[7] and [8], after Show Wheel's 7, and pickShown where they are.
def showPick():
    @Name "Show Pick"

    if isEditorOn:
        destroyEffect(eventPlayer.editorWheelIds[7])
        destroyEffect(eventPlayer.editorWheelIds[8])
        pickShown = pickKey
        createEffect(
            (
                editorPlayer
                if (
                    (editorPage == EDITOR_ROOT and editorPick == ROOT_GRAB)
                    # Copy's Select mode too (EDITOR_COPY)
                    or (editorPage == EDITOR_REPEAT and repeatPage <= EDITOR_ROOT)
                )
                and not isGrabHidden
                else null
            ),
            Effect.SPHERE,
            WHEEL_PICKED_COLOR,
            evalOnce(editorGrab[4]),
            evalOnce(editorGrab[3] * 0.6 + 0.1 if grabFloats() else 0.3),
            EffectReeval.VISIBILITY
        )
        eventPlayer.editorWheelIds[7] = getLastCreatedEntity()
        createEffect(
            (
                editorPlayer
                if (
                    (editorPage == EDITOR_ROOT and editorPick == ROOT_GRAB)
                    or (editorPage == EDITOR_REPEAT and repeatPage <= EDITOR_ROOT)
                )
                and not isGrabHidden
                and evalOnce(not grabFloats())
                else null
            ),
            Effect.RING,
            WHEEL_PICKED_COLOR,
            evalOnce(editorGrab[4]),
            evalOnce(editorGrab[3] + 0.15),
            EffectReeval.VISIBILITY
        )
        eventPlayer.editorWheelIds[8] = getLastCreatedEntity()


def hideWheel():
    @Name "Hide Wheel"

    if isEditorOn:
        for index in range(len(eventPlayer.editorWheelIds)):
            destroyEffect(eventPlayer.editorWheelIds[index])
        eventPlayer.editorWheelIds = []


def loadWheelPage():
    @Name "Load Wheel Page"

    # The page's options. The wheel stays where it opened, so pages swap in place.
    if isEditorOn:
        editorCp = eventPlayer.runCurrentCp
        if editorPage == EDITOR_ROOT:
            # Clockwise from the top: Transfer Control (ROOT_SWITCH), gray with nobody else
            # here (user, 2026-11-21: always there, so it's found), Export Course
            # (ROOT_EXPORT), Objects, Record Hints (ROOT_HINTS), Select at the bottom
            # (ROOT_GRAB), Defaults, Checkpoints, Misc
            editorItems = [
                L_SWITCH if len(otherPlayers()) else L_SWITCH_OFF,
                L_EXPORT,
                L_OBJECTS,
                L_HINTS_ON if isRecordingHints else L_HINTS_OFF,
                L_GRAB,
                L_SETTINGS,
                L_CPS,
                L_MISC
            ]
        elif editorPage == EDITOR_MISC:
            # Clockwise from the top: Show Nearby CPs and Spawn Bot (user, 2026-11-22;
            # Disruptive Environment Destructors went with the DEDs, 2026-11-23, Server Load
            # and Location to fit 250 CPs, 2026-11-27, and Out of Bounds, now always on, for
            # more CPs, 2026-11-27). Picks go by label.
            editorItems = [L_NEAR_OFF + isShowingNearCps, L_BOT_SPAWN]
        elif editorPage == EDITOR_GOAL_ORBS:
            # Place on the left, Record Goal Orbs on the right (wheelTurn; user's screenshot,
            # 2026-11-24)
            editorItems = [L_REFRESH_ADD, L_ORB_REC_OFF + isRecordingOrbs]
        elif editorPage == EDITOR_ORB_REC:
            # Its On/Off on the left, the recorded goal orbs' size on the right (wheelTurn)
            editorItems = [L_ORB_REC_OFF + isRecordingOrbs, L_REC_ORB_SIZE]
        elif editorPage == EDITOR_SWITCH:
            # The other players, each by name (Wheel's texts). A lobby holds 12, more than
            # the wheel's WHEEL_SLOTS, so past that the last slot is More (Choose).
            editorItems = otherPlayers()
            if len(editorItems) > WHEEL_SLOTS:
                editorItems = editorItems.slice(0, WHEEL_SLOTS - 1)
                editorItems.append(L_MORE)
        elif editorPage == EDITOR_CPS:
            # Clockwise from the top: Abilities, Place End, Delete, Colors, Place Start, End
            # on the right and Start on the left (user, 2026-11-19), Delete and Colors below
            # them (user, 2026-11-21, 2026-11-23). Place Start and Place End place their
            # ring, and Delete deletes the CP, again and again while held (Choose).
            editorItems = [L_ABILITIES, L_CP_END, L_CP_DELETE, L_COLORS, L_CP_START]
        elif editorPage == EDITOR_ABILITIES:
            editorItems = abilityItems()
        elif editorPage == EDITOR_SET_OBJECTS:
            # Clockwise from the top, where the Objects page has each (user, 2026-11-26):
            # Goal Orb, Refresh Orb, Jump Cloud, Bounce Pad, Anti-Orb, Anti-Grapple Orb. Each
            # orb's label stands for its size (setOf), not its place; Refresh Orb, Jump Cloud
            # and Bounce Pad open their pages (L_SET_OPENERS).
            editorItems = [
                L_SET_ORB,
                L_SET_OPENERS,
                L_SET_OPENERS + 1,
                L_SET_OPENERS + 2,
                L_SET_ANTI_ORB,
                L_SET_ANTI_ORB + 1
            ]
        elif editorPage >= EDITOR_SET_GRAPPLE:
            # Defaults: Checkpoints' pages (user, 2026-11-26): how many grapples or shield
            # bounces new CPs get on the left and the cooldown between them on the right, as
            # a CP's own Grapple and Shield Bounce pages have them, or the CP ring's and end
            # ring's sizes (wheelTurn, or at the top and bottom in a long language)
            editorItems = (
                [L_GRAPPLES + editorPage - EDITOR_SET_GRAPPLE, L_COOLDOWN]
                if editorPage < EDITOR_SET_RINGS
                else [L_SET_ORB + 1, L_SET_ORB + 2]
            )
        elif editorPage >= EDITOR_SET_REFRESH:
            # The refresh orb's like the Refresh Orb page, its size in Add Refresh Orb's
            # place, or the jump cloud's or bounce pad's size on the left and strength on the
            # right (wheelTurn; user, 2026-11-26)
            editorItems = (
                refreshItems(L_SET_ANTI_ORB + 2)
                if editorPage == EDITOR_SET_REFRESH
                else [
                    L_SET_CLOUD_SIZE + editorPage - EDITOR_SET_CLOUD,
                    L_SET_ORB + 3 + editorPage - EDITOR_SET_CLOUD
                ]
            )
        elif editorPage == EDITOR_SET_CPS:
            # Shield Bounce on top and Bhops at the bottom, Grapple upper left and Fly-Through
            # upper right, Ring Size lower right (L_SET_CP_OPENERS) and Freewalk lower left,
            # stepped there (user, 2026-11-26: was its own page, with Fastball Freewalk).
            # Clockwise from the top.
            editorItems = [
                L_SET_CP_OPENERS + 1,
                L_FLY_OFF + editorSettings[SET_RULES] % 2,
                L_SET_CP_OPENERS + 2,
                L_BHOPS,
                L_WALK_OFF + freewalkOf(editorSettings[SET_RULES]),
                L_SET_CP_OPENERS
            ]
        elif editorPage >= EDITOR_SET_COLORS:
            # The CP's ring on the left, the end ring on the right (wheelTurn; user,
            # 2026-11-23). The last CP has no end, so only its own, on top.
            editorItems = (
                [L_SET_COLOR]
                if editorPage == EDITOR_CP_COLORS and editorCp >= lastCp
                else [L_SET_COLOR, L_SET_COLOR + 1]
            )
        elif editorPage >= EDITOR_GRAPPLE:
            # How many the CP gives on the left, and the cooldown between them on the right
            # (wheelTurn), or at the top and bottom in a long language
            editorItems = [L_GRAPPLES + (editorPage == EDITOR_SHIELD), L_COOLDOWN]
        elif editorPage == EDITOR_OBJECTS:
            # Clockwise from the top: Goal Orb, Refresh Orb (a page), Jump Cloud, Bounce Pad,
            # Freewalk Cloud, Anti-Orb, Anti-Grapple Orb (user, 2026-11-25: Remove Object off
            # the page, as Select's Melee + Ability 2 removes; 2026-11-26: Goal Orb on top,
            # Freewalk Cloud; 2026-11-27: Directional Bounce Pad went). Picks go by label
            # (Object Option), not by place.
            editorItems = [
                L_ORB_ADD,
                L_REFRESH,
                L_CLOUD,
                L_PAD,
                L_WALK_CLOUD,
                L_ANTI_ORB,
                L_ANTI_GRAPPLE
            ]
        elif editorPage == EDITOR_REFRESH:
            editorItems = refreshItems(L_REFRESH_ADD)
        elif editorPage == EDITOR_SETTINGS:
            # Clockwise from the top: Colors, Objects, Checkpoints, each its own page (user,
            # 2026-11-23)
            editorItems = [L_COLORS, L_OBJECTS, L_CPS]
        else:
            # Export Course's: Cancel left, Confirm right (wheelTurn), on the side Export
            # Course is on the first page, so it's where the crosshair already is (user,
            # 2026-11-21)
            editorItems = [L_CANCEL, L_CONFIRM]
        wheelTurn = wheelTurnFor()


def chooseOption():
    @Name "Choose"

    # The option looked at as either fire was let go
    if isEditorOn:
        editorCp = eventPlayer.runCurrentCp
        editorChoice = editorItems[editorPick]
        eventPlayer.lobbyAim = WHEEL_STEP_NOW
        if editorPick == PICK_COPY:
            # Copy: a clipboard of its own, then Select's pick, whose Interact + Primary
            # Fire puts what it marks on it (Repeat Mode; user, 2026-11-26). The old one is
            # kept for Discard.
            clipBefore = editorClip
            editorClip = []
            repeatPage = EDITOR_COPY
            editorPage = EDITOR_REPEAT
            doneSound()
        elif editorPick == PICK_PASTE:
            # The CP's goal orbs and objects with the clipboard's, not its bot spots or CPs
            # (OBJECT_BOT, OBJECT_CP), read before Save Undo, which leaves editorScratch be
            # here
            editorScratch = (cps[editorCp][5] if cps[editorCp][5] else []).concat(
                editorClip.filter(lambda thing: thing[2] >= 0)
            )
            if len(editorClip) == 0:
                refusedSound()
            elif len(editorScratch) > EDITOR_OBJECT_SLOTS:
                smallMessage(eventPlayer, editorLabel(L_TOO_MANY_OBJECTS))
                refusedSound()
            else:
                # The clipboard onto this CP, each where it was copied from (user,
                # 2026-11-26: no moving it first), as one Undo step labeled Paste, as if
                # picked on the first page (editLabel). Goal orbs first, as ever
                # (cps[i][5]). Not with only CPs copied, which would save a step that
                # changes nothing. The CPs' steps join it (pasteJoin), so Undo takes the
                # whole paste back at once (user, 2026-11-27).
                editorPage = EDITOR_ROOT
                editorItems = [L_PASTE]
                editorPick = 0
                pasteJoin = len(editorClip.filter(lambda thing: thing[2] != OBJECT_CP))
                if pasteJoin:
                    saveUndo()
                    # A bot spot copied is the CP's now, the first if several (a CP has
                    # one)
                    if OBJECT_BOT in editorClip.map(lambda thing: thing[2]):
                        setCpSlot(
                            BOT_SPOT,
                            editorClip.filter(lambda thing: thing[2] == OBJECT_BOT)[0][
                                0
                            ]
                        )
                    setCpSlot(
                        5,
                        editorScratch.filter(
                            lambda thing: thing[2] == OBJECT_ORB
                        ).concat(
                            editorScratch.filter(lambda thing: thing[2] != OBJECT_ORB)
                        )
                    )
                # Then each CP copied, as a new CP after the one before it (user,
                # 2026-11-26), by Add Checkpoint as if picked (its own Undo step), with
                # its row as copied (editorChoice L_PASTE). A throttled edit apart, as each
                # rewrites cps, with the wheel closed meanwhile (editorPage -1), as it is
                # once any is added.
                editorChoice = L_PASTE
                editorItems = [L_CP_ADD]
                pasteAt = 0
                while pasteAt < len(editorClip):
                    if editorClip[pasteAt][2] == OBJECT_CP:
                        editorCp = eventPlayer.runCurrentCp
                        editorAim = editorClip[pasteAt][0]
                        editorGrab[3] = editorClip[pasteAt][1]
                        editorPage = EDITOR_START
                        addCp()
                        pasteJoin = true
                        editorPage = -1
                        throttleCpEdit()
                    pasteAt++
                pasteJoin = false
                # The host plays the CP as it is now, and an orb or object more than any
                # CP had gets its effect, as Drop Grab does. On a CP added, on its ring.
                loadCpData()
                addEffectSlots()
                if editorPage == -1:
                    setCpAbilities()
                    cpResetPlayer()
                else:
                    loadWheelPage()
        elif editorPick <= PICK_UNDO:
            stepEdits()
        elif editorPick < 0:
            # The middle goes back a page. On the first page it does nothing. Letting go of
            # Interact closes the wheel.
            if editorPage != EDITOR_ROOT:
                # By page, Defaults: Objects' and Checkpoints' own pages back to them
                editorPage = (
                    EDITOR_SET_OBJECTS + (editorPage >= EDITOR_SET_GRAPPLE)
                    if editorPage >= EDITOR_SET_REFRESH
                    else [
                        EDITOR_ROOT,
                        EDITOR_OBJECTS,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_CPS,
                        EDITOR_ROOT,
                        EDITOR_OBJECTS,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_ROOT,
                        EDITOR_ABILITIES,
                        EDITOR_ABILITIES,
                        EDITOR_SETTINGS,
                        EDITOR_SETTINGS,
                        EDITOR_SETTINGS,
                        EDITOR_CPS,
                        EDITOR_GOAL_ORBS
                    ][editorPage]
                )
                loadWheelPage()
        elif editorPage == EDITOR_ROOT:
            if editorPick == ROOT_HINTS:
                isRecordingHints = not isRecordingHints
                editorItems[ROOT_HINTS] = (
                    L_HINTS_ON if isRecordingHints else L_HINTS_OFF
                )
                # A fixed label each way: a message reading the variable just set showed the
                # old state
                if isRecordingHints:
                    smallMessage(eventPlayer, editorSays(L_HINTS_ON))
                else:
                    smallMessage(eventPlayer, editorSays(L_HINTS_OFF))
                doneSound()
            elif editorPick == ROOT_EXPORT:
                # Confirm or Cancel first (EDITOR_EXPORT). Not a blank course's hidden CPs,
                # though (Blank Course).
                if blankCps:
                    smallMessage(eventPlayer, editorSays(L_BLANK_EXPORT))
                    refusedSound()
                else:
                    editorPage = EDITOR_EXPORT
                    loadWheelPage()
            elif editorPick == ROOT_SWITCH:
                # Gray, with nobody else here: nothing to pick
                if editorChoice == L_SWITCH_OFF:
                    smallMessage(eventPlayer, editorSays(L_NO_OTHERS))
                    refusedSound()
                else:
                    editorPage = EDITOR_SWITCH
                    loadWheelPage()
            elif editorPick == ROOT_GRAB:
                # Closes the wheel into select mode (EDITOR_REPEAT), where what's nearest the
                # crosshair is marked and Primary Fire selects it: picking Select took what
                # was aimed at as the wheel opened, which could be the wrong thing (user,
                # 2026-11-19)
                repeatPage = EDITOR_ROOT
                editorPage = EDITOR_REPEAT
                doneSound()
            else:
                editorPage = [
                    0,
                    0,
                    EDITOR_OBJECTS,
                    0,
                    0,
                    EDITOR_SETTINGS,
                    EDITOR_CPS,
                    EDITOR_MISC
                ][editorPick]
                loadWheelPage()
        elif editorPage == EDITOR_GOAL_ORBS:
            # Place: Add Goal Orb's add (Object Option), which goes by the option's label,
            # so it's Add Goal Orb's for the call
            if editorChoice == L_REFRESH_ADD:
                editorItems[editorPick] = L_ORB_ADD
                objectOption()
                editorItems[editorPick] = L_REFRESH_ADD
            # Record Goal Orbs, its own page (user, 2026-11-24)
            else:
                editorPage = EDITOR_ORB_REC
                loadWheelPage()
        elif (
            editorPage == EDITOR_ORB_REC
            and editorChoice < L_SET_ORB
            # On a click only: held, the page's fires step again and again (Wheel)
            and not (
                eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
            )
        ):
            # A fixed label each way, like Record Hints
            isRecordingOrbs = not isRecordingOrbs
            editorItems[editorPick] = L_ORB_REC_OFF + isRecordingOrbs
            if isRecordingOrbs:
                # Placing them until Primary Fire turns it off (Editor: Place Goal Orbs;
                # user, 2026-11-25)
                isPlacingOrbs = true
                smallMessage(eventPlayer, editorSays(L_ORB_REC_OFF + 1))
            else:
                smallMessage(eventPlayer, editorSays(L_ORB_REC_OFF))
            doneSound()
        elif editorPage == EDITOR_MISC:
            # Spawn Bot: Grab holds the CP's bot spot to place (one a CP, so placing moves
            # it), as an add, so canceling leaves the CP be. The last CP too, like objects,
            # for the next CP's jump (user, 2026-11-23; its Bots page went with bot goal
            # orbs, 2026-11-26). Before the toggle, whose labels it'd pass for.
            if editorChoice == L_BOT_SPAWN:
                startAddGrab(GRAB_BOT, [editorAim, BOT_RING, -1, 0], L_BOT_SPAWN)
            else:
                isShowingNearCps = not isShowingNearCps
                editorItems[editorPick] = L_NEAR_OFF + isShowingNearCps
                # Sync Nearby CPs draws them, or takes them down, a few at a time
                if isShowingNearCps:
                    smallMessage(eventPlayer, editorSays(L_NEAR_OFF + 1))
                else:
                    smallMessage(eventPlayer, editorSays(L_NEAR_OFF))
                doneSound()
        elif editorPage == EDITOR_SWITCH:
            if editorChoice == L_MORE:
                # The rest, which fit (a lobby holds 12)
                editorItems = otherPlayers().slice(WHEEL_SLOTS - 1, WHEEL_SLOTS)
            elif entityExists(editorChoice):
                # A moment later, so the messages read editorChoice (set this tick, Choose)
                # as it is: right away they said "15 is now editing", Transfer Control's
                # label from before (user, 2026-11-25)
                doneSound()
                wait(0.1)
                handEditor(eventPlayer, editorChoice)
                # Closes the wheel (Wheel). The new editor opens their own.
                editorPage = -1
            else:
                refusedSound()
        elif editorPage == EDITOR_OBJECTS and (
            editorChoice == L_REFRESH or editorChoice == L_ORB_ADD
        ):
            # Refresh Orb and Add Goal Orb, each its own page (user, 2026-11-24)
            editorPage = (
                EDITOR_REFRESH if editorChoice == L_REFRESH else EDITOR_GOAL_ORBS
            )
            loadWheelPage()
        elif (
            editorPage % 20 == EDITOR_REFRESH
            and editorChoice != L_REFRESH_ADD
            and editorChoice != L_SET_ANTI_ORB + 2
        ):
            # What the next refresh orb gives back, not an edit, like the Defaults page: its
            # grapples and shield bounces a step less with Primary Fire, more with Secondary
            # Fire, 0 to ABILITY_MAX, wrapping around at either end (user, 2026-11-23), its
            # piledriver on or off with either. editorScratch: the option's place in
            # SET_REFRESH (refreshKind), cpOrbScratch what it holds there now, then how
            # much that changes. Here or on Defaults: Objects' Refresh Orb page (EDITOR_REFRESH
            # % 20), whose holds repeat: the piledriver's toggle is a click only.
            if editorChoice < L_GRAPPLES and wheelFireHeld():
                return
            editorScratch = (
                1
                if editorChoice == L_GRAPPLES
                else (
                    ABILITY_COOLDOWN
                    if editorChoice == L_SHIELD_BOUNCES
                    else REFRESH_PILEDRIVER_ON
                )
            )
            cpOrbScratch = floor(editorSettings[SET_REFRESH] / editorScratch) % (
                ABILITY_COOLDOWN
            )
            cpOrbScratch = (
                1 - cpOrbScratch
                if editorChoice < L_GRAPPLES
                else (cpOrbScratch + wheelStep() + ABILITY_MAX + 1) % (ABILITY_MAX + 1)
            ) - cpOrbScratch
            # The piledriver's toggle says what it turns to, from the option as it was,
            # which the game already has (Save Undo)
            if editorChoice < L_GRAPPLES:
                smallMessage(
                    eventPlayer, editorSays(editorChoice + 1 - (editorChoice % 2) * 2)
                )
            doneSound()
            editorSettings[SET_REFRESH] += cpOrbScratch * editorScratch
            # The piledriver's On or Off (refreshItems)
            editorItems[1] = L_PILEDRIVER_OFF + floor(
                editorSettings[SET_REFRESH] / REFRESH_PILEDRIVER_ON
            )
        elif editorPage == EDITOR_OBJECTS or editorPage == EDITOR_REFRESH:
            objectOption()
        elif editorPage == EDITOR_SETTINGS:
            # Colors, Objects or Checkpoints, each its own page: one place on from
            # EDITOR_SET_OBJECTS' order (Objects, Checkpoints, Colors)
            editorPage = EDITOR_SET_OBJECTS + (editorPick + 2) % 3
            loadWheelPage()
        elif editorPage == EDITOR_CP_COLORS:
            # This CP's own color, an edit: Primary Fire's click the color before, Secondary
            # Fire's the next, Course Default (0) among them (CP_COLOR_SLOT)
            saveUndo()
            setCpSlot(
                CP_COLOR_SLOT + editorChoice - L_SET_COLOR,
                (
                    cps[editorCp][CP_COLOR_SLOT + editorChoice - L_SET_COLOR]
                    + wheelStep()
                    + RING_COLORS
                    + 1
                )
                % (RING_COLORS + 1)
            )
            loadCpData()
            resyncCpColors()
        elif (
            editorPage == EDITOR_SET_CPS
            and editorChoice < L_SET_ORB
            # On a click only, like Record Goal Orbs
            and not (
                eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
                or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
            )
        ):
            # New CPs' fly-through On or Off, or their freewalk a step on its cycle
            # (withWalkStep), as a CP's own (Checkpoint Option), not an edit
            if editorChoice >= L_FLY_OFF:
                editorSettings[SET_RULES] += 1 - (editorSettings[SET_RULES] % 2) * 2
                editorItems[editorPick] = L_FLY_OFF + editorSettings[SET_RULES] % 2
            else:
                editorSettings[SET_RULES] = withWalkStep(editorSettings[SET_RULES])
                editorItems[editorPick] = L_WALK_OFF + freewalkOf(
                    editorSettings[SET_RULES]
                )
            doneSound()
        elif editorPage == EDITOR_SET_CPS and editorChoice == L_BHOPS:
            # New CPs' bhops, a step like a CP's own (Checkpoint Option), not an edit
            editorScratch = bhopsOf(editorSettings[SET_RULES])
            stepAbility()
            editorSettings[SET_RULES] = withBhops(editorSettings[SET_RULES])
            doneSound()
        elif editorPage >= EDITOR_SET_GRAPPLE and editorPage < EDITOR_SET_RINGS:
            # New CPs' grapples or shield bounces, how many or their cooldown, a step at a
            # time like a CP's own (Step Ability), not an edit
            editorScratch = editorSettings[
                SET_GRAPPLE + editorPage - EDITOR_SET_GRAPPLE
            ]
            stepAbility()
            editorSettings[SET_GRAPPLE + editorPage - EDITOR_SET_GRAPPLE] = (
                editorScratch
            )
            doneSound()
        elif editorChoice >= L_SET_OPENERS and editorPage >= EDITOR_SET_OBJECTS:
            # Defaults: Objects' Refresh Orb, Jump Cloud and Bounce Pad, and Checkpoints'
            # Grapple, Shield Bounce, Ring Size and Freewalk, each its own page (user,
            # 2026-11-26), on a click only, or holding on would go on to repeat what's there
            if not wheelFireHeld():
                editorPage = EDITOR_SET_REFRESH + editorChoice - L_SET_OPENERS
                loadWheelPage()
        elif editorPage >= EDITOR_SET_OBJECTS and editorChoice >= L_SET_COLOR:
            # The course's color, which every CP without its own shows at once and Export
            # Course saves: Primary Fire's click the color before, Secondary Fire's the next,
            # around the wheel (Checkpoint: Load Objects). Not an edit, like the rest of the
            # page.
            cpDefaults[3 + editorChoice - L_SET_COLOR] = (
                cpDefaults[3 + editorChoice - L_SET_COLOR] + wheelStep() + RING_COLORS
            ) % RING_COLORS
            resyncCpColors()
            doneSound()
        elif editorPage >= EDITOR_SET_OBJECTS:
            # What the next of each gets, not an edit: Primary Fire's click a step less,
            # Secondary Fire's a step more (which fire picked it, Wheel). cpOrbScratch: its
            # least and most; editorScratch: the value stepped, stopping at them.
            cpOrbScratch = [
                [ORB_SIZE_MIN, SIZE_MIN, SIZE_MIN, STRENGTH_MIN, STRENGTH_MIN][
                    setKind(editorChoice)
                ],
                [
                    OBJECT_SIZE_MAX,
                    GRAB_SIZE_MAX,
                    GRAB_SIZE_MAX,
                    STRENGTH_MAX,
                    STRENGTH_MAX
                ][setKind(editorChoice)]
            ]
            editorScratch = min(
                max(
                    round(
                        (
                            editorSettings[setOf(editorChoice) + 1]
                            + [SET_ORB_STEP, SIZE_STEP, SIZE_STEP, 1, 1][
                                setKind(editorChoice)
                            ]
                            * (1 + floor(editorGrab[7] / SET_SPEED_UP))
                            * wheelStep()
                        )
                        * GRAB_ROUND
                    )
                    / GRAB_ROUND,
                    cpOrbScratch[0]
                ),
                cpOrbScratch[1]
            )
            # Already at its most, a step more goes round to its least, and at its least a
            # step less to its most (user, 2026-11-23)
            if editorScratch == editorSettings[setOf(editorChoice) + 1]:
                editorScratch = cpOrbScratch[wheelStep() < 0]
            editorSettings[setOf(editorChoice) + 1] = editorScratch
            doneSound()
        elif editorPage == EDITOR_CPS and editorPick == 0:
            editorPage = EDITOR_ABILITIES
            loadWheelPage()
        elif editorPage == EDITOR_CPS and editorChoice == L_COLORS:
            editorPage = EDITOR_CP_COLORS
            loadWheelPage()
        elif editorPage == EDITOR_ABILITIES and editorChoice >= L_GRAPPLES:
            # Grapples and Shield Bounces each open their own page, of how many and their
            # cooldown (Checkpoint Option)
            editorPage = EDITOR_GRAPPLE + (editorChoice == L_SHIELD_BOUNCES)
            loadWheelPage()
        elif editorPage == EDITOR_CPS and editorChoice == L_CP_DELETE:
            # The current CP, as Select's Delete CP (Checkpoint Option) with its message and
            # Undo, which need CP Start's page. The wheel stays open on this page, and held,
            # deletes the next one too (Wheel), which is this one's place now.
            editorItems = [L_CP_DELETE]
            editorPick = 0
            editorPage = EDITOR_START
            deleteCp()
            editorPage = EDITOR_CPS
            loadWheelPage()
            throttleCpEdit()
        elif editorPage == EDITOR_CPS:
            # Not a blank course's grayed-out Place End (Wheel's texts)
            if editorChoice == L_CP_END and blankCps == 2:
                return
            # Nor the last CP's, which has no end ring: Place Start adds the next CP
            # (user, 2026-11-21)
            if editorChoice == L_CP_END and editorCp >= lastCp:
                smallMessage(eventPlayer, editorSays(L_LAST_CP_END))
                refusedSound()
                return
            # Straight to placing its ring (Checkpoint Option; user, 2026-11-21): Place
            # Start a new CP after this one, Place End where this CP's jump lands. On a
            # blank course, its start, then its finish (Place End's, as the first CP's end
            # is the finish).
            editorItems = [
                L_CP_ADD if editorChoice == L_CP_START or blankCps else L_END_HERE
            ]
            editorPage = EDITOR_START if editorItems[0] == L_CP_ADD else EDITOR_END
            editorPick = 0
            cpOption()
            # Refused, back to the page
            if editorPage != EDITOR_GRABBING:
                editorPage = EDITOR_CPS
                loadWheelPage()
        elif editorPage == EDITOR_EXPORT:
            if editorChoice == L_CONFIRM:
                # Closes the wheel, which exports once shut (Wheel)
                eventPlayer.editorExporting = true
                editorPage = -1
            else:
                editorPage = EDITOR_ROOT
                loadWheelPage()
        else:
            cpOption()


# How long before Interact Crouch can go down and still count as the wheel's, not a
# fly down (Wheel)
macro WHEEL_CROUCH_SNAP = 0.5


rule "Wheel":
    @Event eachPlayer
    @Condition isEditorOn == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true
    # Not part of an Ultimate input
    @Condition eventPlayer.isHoldingButton(Button.ULTIMATE) == false

    # Everyone sees its keys (Controls). The host takes the editor back while it's closed
    # and not exporting; anyone else is told who has it.
    if eventPlayer != editorPlayer:
        if (
            eventPlayer == hostPlayer
            and editorPage == -1
            and not editorPlayer.editorExporting
        ):
            handEditor(editorPlayer, eventPlayer)
        else:
            smallMessage(
                eventPlayer,
                editorLabelFor(eventPlayer, L_IS_EDITOR).replace(
                    atMark(0), "{}".format(editorPlayer)
                )
            )
            refusedSound()
            return
    # Crouch, pressed first, flew Freecam's cat down until this turned it off (user,
    # 2026-11-21: ~0.3 s), so it goes back to the height it had as Crouch went down
    # (Freecam Crouch), its fall stopped, if that was for the wheel (WHEEL_CROUCH_SNAP)
    if (
        eventPlayer.getHero() == Hero.JETPACK_CAT
        and getTotalTimeElapsed() - eventPlayer.editorFreecamAt[3] < WHEEL_CROUCH_SNAP
        and eventPlayer.editorFreecamAt[2] > eventPlayer.getPosition().y
    ):
        eventPlayer.disallowButton(Button.CROUCH)
        eventPlayer.teleport(
            vect(
                eventPlayer.getPosition().x,
                eventPlayer.editorFreecamAt[2],
                eventPlayer.getPosition().z
            )
        )
        eventPlayer.applyImpulse(
            Vector.UP, 0.001, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
    # Orbs and objects go where the host aimed as they opened it, before turning to an option,
    # and the wheel's middle where the host looks, for every page until it closes
    setEditorView()
    editorPage = EDITOR_ROOT
    repeatPage = -1
    grabCycle = -1
    loadWheelPage()
    # Mech (crab) form, first person, so picks land where the host looks (user,
    # 2026-11-19): keepCrab, every tick it's open. The ball comes back once it all closes
    # (below). editorWasBall isn't cleared here: reopened before the ball came back, the
    # host is a crab only because of the wheel, and cleared, it stayed one (crab lab,
    # 2026-11-19).
    # As long as the wheel's radius
    editorRight = (
        directionFromAngles(eventPlayer.getHorizontalFacingAngle() - 90, 0)
        * WHEEL_RADIUS
    )
    editorUp = directionFromAngles(
        eventPlayer.getHorizontalFacingAngle(),
        eventPlayer.getVerticalFacingAngle() - 90
    ) * magnitude(editorRight)
    findGrab()
    showWheel()
    # Either fire picks an option too, so they don't grapple or shoot while it's open. They
    # still read as held while disallowed.
    eventPlayer.disallowButton(Button.PRIMARY_FIRE)
    eventPlayer.disallowButton(Button.SECONDARY_FIRE)
    # Melee too, the Defaults pages' reset and repeat mode's modifier, so it doesn't punch
    # (mech form, the cat) on the wheel, in Grab or in repeat mode (user, 2026-11-22)
    eventPlayer.disallowButton(Button.MELEE)
    # Holding Crouch for the wheel flew Freecam's cat down (user, 2026-11-19), so it's off
    # until it's let go of, for the wheel and for what Grab or repeat mode take up after
    if eventPlayer.getHero() == Hero.JETPACK_CAT:
        eventPlayer.disallowButton(Button.CROUCH)
    # Each fire on its own: -1 held since before (as the wheel opened, or through a pick),
    # which doesn't pick when let go of, 0 up, 1 pressed, 2 repeating while held
    editorInteract = wheelHeld().map(lambda held: -1 if held else 0)
    # Open while Interact is held, so Crouch is only a press: held, it flew Freecam's cat
    # down and Piledrove the ball off a ledge (user, 2026-11-19)
    while eventPlayer.isHoldingButton(Button.INTERACT) and editorPage >= 0:
        keepCrab()
        editorPick = wheelLookedAt()
        # On the Defaults pages, Melee puts the option looked at back to its default (Reset
        # Default; user, 2026-11-23), once a press
        if (
            editorPage >= EDITOR_SET_OBJECTS
            and editorPick >= 0
            and eventPlayer.isHoldingButton(Button.MELEE)
        ):
            resetDefault()
            waitUntil(
                not eventPlayer.isHoldingButton(Button.MELEE)
                or not eventPlayer.isHoldingButton(Button.INTERACT),
                Math.INFINITY
            )
        # A click: picked once let go of, by Secondary Fire too on a page of steps
        # (isStepPage)
        elif len(
            editorInteract.filter(
                lambda state, i: state == 1
                and not wheelHeld()[i]
                and (i == 0 or (isStepPage() and editorPick >= 0))
            )
        ):
            chooseOption()
            editorInteract = wheelHeld().map(lambda held: -1 if held else 0)
        # Held on an option that repeats: picked as it's pressed, then again HOLD_DELAY later
        # and every HOLD_REPEAT after (nextHeldPick), like Prev./Next CP (user, 2026-11-28:
        # it waited HOLD_DELAY before the first); letting go doesn't pick again. The
        # Checkpoints page's Delete repeats too (user, 2026-11-21).
        elif (
            (
                # Undo and Redo, not Copy or Paste above them, which held pasted again
                (editorPick <= PICK_UNDO and editorPick >= PICK_REDO)
                or (
                    editorPick >= 0
                    and editorPage >= EDITOR_SET_OBJECTS
                    # Not the click-only ones, which pick as they're let go of: the
                    # openers, and the Refresh Orb page's piledriver (Choose)
                    and editorItems[editorPick] < L_SET_OPENERS
                    and not (
                        editorPage == EDITOR_SET_REFRESH
                        and editorItems[editorPick] < L_GRAPPLES
                        and editorItems[editorPick] != L_SET_ANTI_ORB + 2
                    )
                )
                or (
                    editorPick >= 0
                    and editorPage == EDITOR_CPS
                    and editorItems[editorPick] == L_CP_DELETE
                )
            )
            and len(
                editorInteract.filter(
                    lambda state, i: state >= 1
                    and (
                        i == 0 or (editorPage >= EDITOR_SET_OBJECTS and editorPick >= 0)
                    )
                )
            )
            and getTotalTimeElapsed() >= nextHeldPick
        ):
            chooseOption()
            editorGrab[7] += 1
            editorInteract = editorInteract.map(
                lambda state: 2 if state >= 1 else state
            )
            nextHeldPick = getTotalTimeElapsed() + (
                HOLD_DELAY if editorGrab[7] == 1 else HOLD_REPEAT
            )
        else:
            # A press: the hold's first pick comes next tick, with the fire's state at 1
            if len(
                editorInteract.filter(lambda state, i: state == 0 and wheelHeld()[i])
            ):
                nextHeldPick = getTotalTimeElapsed()
                editorGrab[7] = 0
            editorInteract = editorInteract.map(
                lambda state, i: (state if state else 1) if wheelHeld()[i] else 0
            )
        wait()
    # Then Grab (Grab Mode) and repeat mode (Repeat Mode), as long as either holds
    while editorPage == EDITOR_GRABBING or editorPage == EDITOR_REPEAT:
        if editorPage == EDITOR_GRABBING:
            grabMode()
        else:
            repeatMode()
    eventPlayer.allowButton(Button.MELEE)
    # Not while Record Goal Orbs holds it back, turned on just now included
    if not isPrimaryHeldBack(eventPlayer):
        eventPlayer.allowButton(Button.PRIMARY_FIRE)
    eventPlayer.allowButton(Button.SECONDARY_FIRE)
    if eventPlayer.getHero() == Hero.JETPACK_CAT:
        eventPlayer.allowButton(Button.CROUCH)
    editorPage = -1
    editorPick = -1
    # After it's hidden, so nothing shows a stale value as it goes (workshop-text-close-flicker)
    hideWheel()
    # Back to the ball if the wheel took it out of it (keepCrab). Pressed again if a press
    # didn't take: closed mid-roll into crab form, it stayed a crab (user, 2026-11-19).
    # Each press gets CRAB_RETRY to show, the one keepCrab made too, so a roll still under
    # way isn't read as done; it's done once it reads as the ball after that. It gives up
    # after CRAB_RETURN, and stops at Crouch + Interact, as the wheel can't open again until
    # this rule ends (not Interact alone, which Select and Grab chord with).
    if eventPlayer.editorWasBall:
        editorGrab[15] = getTotalTimeElapsed() + CRAB_RETURN
        while (
            eventPlayer.getHero() == Hero.WRECKING_BALL
            and not (
                eventPlayer.isHoldingButton(Button.CROUCH)
                and eventPlayer.isHoldingButton(Button.INTERACT)
            )
            and getTotalTimeElapsed() < editorGrab[15]
            and not (
                eventPlayer.isUsingAbility1()
                and getTotalTimeElapsed() >= eventPlayer.editorWasBall + CRAB_RETRY
            )
        ):
            if (
                not eventPlayer.isUsingAbility1()
                and getTotalTimeElapsed() >= eventPlayer.editorWasBall + CRAB_RETRY
            ):
                eventPlayer.editorWasBall = getTotalTimeElapsed()
                eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            wait()
        # Back in the ball, the wheel owes nothing more. Stopped short (Interact, or out of
        # time), it still does, which the next close pays.
        if eventPlayer.isUsingAbility1():
            eventPlayer.editorWasBall = 0
    # Ability 2 still held from a chord as the mode ended stays the chord's until let go of,
    # as nothing else clears it (holdModeKeys)
    if eventPlayer.grabHeld[0]:
        waitUntil(not eventPlayer.isHoldingButton(Button.ABILITY_2), Math.INFINITY)
        eventPlayer.grabHeld[0] = false
    if eventPlayer.editorExporting:
        exportCourse()
    # Opened again while the ball came back (Interact stopped it): a rule only starts as its
    # keys go down, and these went down while it still ran, so it starts over itself. Pressed
    # twice at once, the second press was lost and left a crab (user, 2026-11-19). Only
    # for whoever still has the editor: the host handing it on with Transfer Control still
    # held Crouch + Interact, so it started over and took it straight back (user,
    # 2026-11-22). They press again to take it back.
    if RULE_CONDITION and eventPlayer == editorPlayer:
        loop()
