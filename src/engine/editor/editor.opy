#!mainFile "../../main.opy"
#!rulePrefix "Editor"


# The course editor (+editor): hold Interact and press Crouch for a wheel of options around
# the crosshair, turn toward one and click either fire to pick it. A group opens its own
# wheel, the middle goes back a page, and letting go of Interact closes it. Grab
# takes what's nearest the aim and moves it with the crosshair until it's dropped.
# The course goes into the Inspector log as it's edited (export.opy), for tools/editor.py
# import and ballkour.com.

# The editor's files call each other's subroutines both ways (Repeat Mode runs Choose, which
# the Wheel rule runs, as it does Repeat Mode), so they're declared here, before any file
# calls one. Save Undo, Freecam, and Blank Course are in declarations.opy, as rules before
# the editor's call them.
subroutine showWheel
subroutine showPick
subroutine hideWheel
subroutine loadWheelPage
subroutine chooseOption
subroutine syncGrabHud
subroutine findGrab
subroutine dropGrab
subroutine grabMode
subroutine repeatMode
subroutine switchToNearbyCp
subroutine deletePick
subroutine findRemovePick
subroutine addCp
subroutine deleteCp
subroutine cpOption
subroutine objectOption
subroutine stepAbility
subroutine resetDefault
subroutine stepRoute
subroutine stepEdits
subroutine sayStep
subroutine readCpRow
subroutine writeCpRow
subroutine throttleCpEdit

# The live export's own values, in lobby, leaderboard, spectator, and run completion globals
# editor builds never use (not the scorecard's, which they have too):
# the CPs to log again, from liveFrom to liveTo (liveTo -1 for none), and whether their hints
# go too (liveHints); the CP being logged (liveCp), a copy of its row (liveRow), the item it's
# at (liveItem), and its hint's place in the hint arrays (liveHintAt)
macro liveFrom = legacyLb
macro liveTo = timeToBeat
macro liveHints = timeToBeatFormatted
macro liveCp = topRunsScratch
macro liveRow = spectatorHudText
macro liveItem = completionHudText
macro liveHintAt = allTimeRunsHudText
# Whether Live Edits is logging, as Live Export waits for it: the two share liveCp and the
# others above, so a whole course logged while an edit's hint lines waited mixed them
macro liveBusy = assistedLb


# Each edit's CPs, FROM to TO, after it (Live Edits), their hints too if HINTS. Marked before
# or after an edit's writes, all in one tick, so FROM and TO are CP numbers as they are after
# it: Live Edits waits a tick before reading them.
macro liveMark(FROM, TO, HINTS):
    liveFrom = min(liveFrom, FROM)
    liveTo = max(liveTo, TO)
    if HINTS:
        liveHints = true


# Pages, as editorPage. 1 was the DEDs page, gone with the DEDs (2026-11-23: Match: Fence
# Breaker breaks every course's props).
macro EDITOR_ROOT = 0
# The Objects page's Add Goal Orb: Record Goal Orbs and Place (user, 2026-11-24)
macro EDITOR_GOAL_ORBS = 1
macro EDITOR_CPS = 2
macro EDITOR_ABILITIES = 4
# Goal orbs, anti-orbs, and the rest (user, 2026-11-20: goal orbs were on the
# Checkpoints page). 6 was the Refresh Orb page's, gone (user, 2026-11-29).
macro EDITOR_OBJECTS = 5
macro EDITOR_SETTINGS = 8
# Place Start's and Place End's edits (Checkpoint Option), pages no more (user,
# 2026-11-21: they go straight to placing, Select does the rest), but what their edits run
# as, for Undo's labels: a new CP or a blank course's start or finish, this CP's end,
# Delete CP, and Delete Endpoint (Select's). isAiming relies on them being 3 and 9.
macro EDITOR_START = 3
macro EDITOR_END = 9
# 10 was Export Course's Confirm and Cancel, gone with it (user, 2026-12-19: the course is
# logged as it's edited, export.opy)
# Transfer Control: the other players, to pass the editor to (user, 2026-11-20)
macro EDITOR_SWITCH = 11
# Misc., the first page's top right (user, 2026-12-21: back, with Transfer Control and
# Location). Its Show Nearby CPs stays on the first page (user, 2026-12-19), and its Spawn
# Bot went with boop-practice bots (user, 2026-12-20). Its Server Load and old Location
# went to fit 250 CPs, Out of Bounds (Freecam's exit, now always out of bounds) for more CPs
# (user, 2026-11-27), and Go Out of Bounds (user, 2026-11-21): a CP placed out there from
# Freecam, then Reset CP and Freemode, reaches any area. So did Clear Course: a new course is
# tools/editor.py new's build, pasted.
macro EDITOR_MISC = 12
# The Abilities page's Grapples: how many the CP gives each attempt and the cooldown between
# them (user, 2026-11-23). 14 was the Shield Bounces page, gone with the shield bounce
# (user, 2026-12-20).
macro EDITOR_GRAPPLE = 13
# The Defaults page's Objects and Checkpoints, what new ones of each get (user, 2026-11-23:
# the page split in two, with new CPs' grapples). Past EDITOR_GRAPPLE, so they're steps too
# (isStepPage), but editorPage >= EDITOR_SET_OBJECTS is one of them.
macro EDITOR_SET_OBJECTS = 15
macro EDITOR_SET_CPS = 16
# The colors' pages (user, 2026-11-23): Defaults: Colors, the course's (cpDefaults), and the
# Checkpoints page's Colors, this CP's own (CP_COLOR_SLOT), from EDITOR_SET_COLORS on. Past
# EDITOR_SET_OBJECTS, so steps with Melee's reset too, but CP Colors' are edits (Choose).
macro EDITOR_SET_COLORS = 17
macro EDITOR_CP_COLORS = 18
# The Goal Orb page's Record Goal Orbs (user, 2026-11-24): its On/Off and the size recorded
# goal orbs get (SET_REC_ORB). Past EDITOR_SET_COLORS, so its size steps and resets as the
# Defaults pages' do, and its title is L_COLOR_TITLES + 2.
macro EDITOR_ORB_REC = 19
# Openers' pages from here, each L_SET_OPENERS + (page - EDITOR_SET_OPENED), so their titles
# are their openers' labels. Defaults: Objects' (26 to 28) are gone: the Refresh Orb and
# Jump Cloud pages (user, 2026-11-29), then Bounce Pad's (user, 2026-12-20).
macro EDITOR_SET_OPENED = 26
# Defaults: Checkpoints' Grapple and Ring Size (user, 2026-11-26): each pair on its own
# page. Numbered the same way, twelve past those (L_SET_CP_OPENERS is L_SET_OPENERS + 12),
# so their titles are their openers' labels too, and the last pages, so editorPage >=
# EDITOR_SET_GRAPPLE is one of them. 39 was Shield Bounce's (gone, user, 2026-12-20).
macro EDITOR_SET_GRAPPLE = 38
macro EDITOR_SET_RINGS = 40
# While Grab holds something, with the wheel closed
macro EDITOR_GRABBING = -2
# Repeat mode, with the wheel closed: Primary Fire does again what was picked (repeatPage's
# option) where you aim, until Reload (user, 2026-11-19: remove, place, and grab
# many without reopening the wheel)
macro EDITOR_REPEAT = -3


# The page repeat mode repeats an option of: EDITOR_ROOT for Grab (grab mode), or -1 for
# none. Place Start and Place End keep their page here while Grab holds the ring
# (isAiming). Every global was taken, so it's lbRunCount, which editor builds never use (as
# blankCps).
macro repeatPage = lbRunCount
# grabCycle and grabCycleStep (declarations.opy), Select's cycle (Melee + Primary /
# Secondary Fire), for things close together: the spot (Find Grab's index) it's on, -1 while
# the pick follows the crosshair, and the step a press asked for, which Find Grab takes from
# the pick in the crosshair's order. The pick then stays put as the aim moves on (user,
# 2026-11-21), until Select starts again.
# The first page's Show Nearby CPs, on or off: lbObj, which editor builds never use (as blankCps)
macro isShowingNearCps = lbObj
# Misc.'s Location, on or off (user, 2026-12-21): the editor's position on a HUD
# line (Load HUD). hudPageAllTimeText, which only the lobby's HUD page uses (not in editor
# builds).
macro isShowingLocation = hudPageAllTimeText
# The option picked (editorItems[editorPick]), read once as Choose, Checkpoint Option, Object
# Option, and Reset Default start (Step Ability reads its callers'): each read of it cost 5
# elements, and they read it ~90 times (−270, 2026-11-24). hudBoxAcross, which only the
# lobby uses, and editor builds have none. Reads after an option rewrites its own label stay
# on editorItems.
macro editorChoice = hudBoxAcross
# An end ring this close to the next CP is that CP's start, not its own (Step Route, Show
# Nearby CPs)
macro ROUTE_SAME_SPOT = 0.1
# How many of the nearest CPs Show Nearby CPs draws, 2 effects each and a third for an
# own end ring, and an in-world text with its number (NEAR_TEXT_SIZE)
macro NEAR_CPS = 50
macro NEAR_TEXT_SIZE = 2
# How often Show Nearby CPs works out what to change (Editor: Sync Nearby CPs)
macro NEAR_REFRESH = 0.25
# How far the editor moves before Show Nearby CPs sorts the CPs again
macro NEAR_MOVE = 2
# Save Undo and Undo/Redo mark an edit for Show Nearby CPs in editorNearIds[1]
macro NEAR_EDITED = -2


# Whether a closed wheel's mode reads Ability 2 now, as part of a chord with Interact or
# Melee (Wheel), so it doesn't change the Freecam cat's speed (Editor: Freecam Speed).
# Ability 2 held from a chord stays the chord's until it's let go of, whichever key goes up
# first: letting go of the modifier a moment before Ability 2 shield bounced, back when
# it did (user, 2026-11-20).
macro isEditorChord(player):
    (
        isEditorOn
        and player == editorPlayer
        and (
            editorPage < -1
            and (
                player.isHoldingButton(Button.INTERACT)
                or player.isHoldingButton(Button.MELEE)
            )
            or player.grabHeld[0]
        )
    )


# Where Grab is on the first page, at the bottom (Load Wheel Page; user, 2026-11-21)
macro ROOT_GRAB = 4
# Record Hints, lower right (Choose; user, 2026-11-21: swapped with DEDs), and Misc., top
# right, where Transfer Control was (user, 2026-12-21: Transfer Control and Location in
# it), and before that Export Course (user, 2026-12-19: the course is logged as it's
# edited, export.opy). Show Nearby CPs on top (user, 2026-12-19: Misc.'s options moved
# onto the first page). Spawn Bot, top left where Misc. was, went with boop-practice bots
# (user, 2026-12-20), so the 7 left turn half a slot (wheelTurnFor) to keep Select at the
# bottom, Show Nearby CPs and Misc. either side of the top.
macro ROOT_HINTS = 3
macro ROOT_MISC = 1
macro ROOT_NEAR = 0

# How long Melee can be held and still place what Grab holds as it's let go (a tap)
macro PLACE_TAP = 0.3

# What Grab holds, as editorGrab[0]. editorGrab: [0]kind [1]index [2]distance [3]size
# [4]position [5]objectKind [6]addLabel, after an add (startAddGrab) [7]ticks held (grabMoveStep)
# [8]unused (a bounce pad's strength, gone) [9]when Melee went down, to place it if
# tapped (PLACE_TAP), false once disarmed [10]isLocked (Melee + Secondary Fire, where it is while you look around) [11]what Remove
# Object takes (findRemovePick) [12]step, each fire's this tick (Wheel) [13]Freecam's cat
# held in place while editing [14]Jump held while editing, off until let go of [15]when the
# wheel, closed, stops trying to roll the ball back (CRAB_RETURN) [16]Remove Object's
# location [17]its size [18]Reset's size (grabNeedsReset) [19]unused [20]the
# way a locked ring slides this tick (slideDir) [21]Ability 2 held since it went
# down in a chord (holdModeKeys)
macro GRAB_CP = 0
macro GRAB_END = 1
# 2 was a DED's (gone, 2026-11-23), then the CP's boop-practice bot spot's (gone, user,
# 2026-12-20)
# A goal orb or object, one of the CP's things (cps[i][5]), which float (grabFloats)
macro GRAB_OBJECT = 3
# Another CP's ring drawn by Show Nearby CPs, which Select switches to rather than grabs
# (Repeat Mode; user, 2026-11-21)
macro GRAB_NEARBY_CP = 4


# What Grab holds, by its noun (L_NOUNS + it): CP ring, end ring, or goal orb by its
# kind (2, the bot spot's, unused), then an anti-orb, (refresh orbs and jump cloud, gone)
# bounce pad (gone), grapple orb, or anti-grapple orb, 11 for a freewalk cloud (kind 13).
# Only a drop's label (L_CP_MOVE...) says it, so for any other edit it's whatever was held
# last.
macro grabNoun():
    (
        editorGrab[0]
        + (editorGrab[0] == GRAB_OBJECT and editorGrab[5] != OBJECT_ORB)
        * (1 + min(editorGrab[5], 1) + max(editorGrab[5] - 7, 0))
    )


# Whether a fire's edit started with Jump (size), kept in editorGrab[27] (Grab Mode):
# changing it mid-press stops it until the fire is let go of. Ability 2 was a bounce pad's
# strength (gone, user, 2026-12-20).
macro grabFireMode = eventPlayer.isHoldingButton(Button.JUMP)


# Orbs and objects float, held at their distance along the aim; the rest go on the ground
macro grabFloats():
    (editorGrab[0] == GRAB_OBJECT)


# The wheel's options sit this far ahead of the eye, on a circle this wide. The view has to
# turn this far off its middle to look at one: less is the middle. Sized for mech (crab)
# form, which is first person and which the wheel switches the ball to (Wheel): at 2.2
# its options spread across the whole screen (videos, 2026-11-18). The ball's camera sat a
# few metres behind the eye, which shrank the wheel and made picks less exact (2.9 there).
macro WHEEL_DISTANCE = 4
macro WHEEL_RADIUS = 1.6
macro WHEEL_DEADZONE = 8
# How far short of a wall a locked ring stops, and how high a step it slides up (Wheel)
macro SURFACE_GAP = 0.1
# How far a CP ring being placed (Checkpoint Option) looks for where the crosshair hits
macro AIM_DISTANCE = 100
macro SLIDE_LIFT = 0.5
# Undo and Redo sit out past the wheel's left and right, at its middle's height, this far
# to either side in the wheel's radii. Under the wheel, opening it looking down tilted the
# row back toward the player, next to Grab at the bottom (user's video, 2026-11-19); left and
# right never tilt. Looking further off the middle than WHEEL_ROW_ANGLE, and at least twice
# as far to a side as up or down, picks them: the options sit about 22° off, the row about
# 39°, and the 6-option pages' side options only 30° from level.
macro WHEEL_ROW_ACROSS = 2
macro WHEEL_ROW_ANGLE = 30
# editorPick while the row's Undo or Redo is looked at
macro PICK_UNDO = -3
macro PICK_REDO = -4
# Copy above Undo and Paste above Redo (user, 2026-11-26), this far up in the wheel's radii.
# Looked at in the row, a look more than COPY_ROW_SPLIT up (along editorUp, a radius long)
# picks the upper one, halfway. Their picks are Undo's and Redo's 4 on, past the hint
# recorder's PICK_HINT and PICK_ORBS.
macro COPY_ROW_UP = 0.6
macro COPY_ROW_SPLIT = 0.15
macro PICK_COPY = -7
macro PICK_PASTE = -8
# Copy's Select mode (repeatPage): Interact + Primary Fire puts the goal orb or object
# picked on the clipboard, or takes it off again (user, 2026-11-26). Below EDITOR_ROOT, so
# Select's pick and its mark work in it too (repeatPage <= EDITOR_ROOT), and not -1 (none).
macro EDITOR_COPY = -4
# The clipboard: the goal orbs and objects Copy took, as in cps[i][5] ([location, size,
# kind, size]), from any CP, which Paste adds to the current CP where they were.
# lobbyArrows, which editor builds never use (as blankCps).
macro editorClip = lobbyArrows
# A CP's ring on the clipboard (user, 2026-11-26): its kind, under the objects', with the CP's
# whole row (cps[i]) in place of a size, which Paste adds after the CP you're on as a new
# CP (Add Checkpoint), in the order copied
macro OBJECT_CP = -2
# Paste's place in the clipboard while it adds the CPs copied, a throttled edit apart:
# hudBoxLines, which only the lobby uses
macro pasteAt = hudBoxLines
# The clipboard as it was before Copy opened, which Copy's Discard (Melee + Secondary Fire)
# puts back (user, 2026-11-27): freecamQueue, which only spectating uses (not in editor
# builds)
macro clipBefore = freecamQueue
# While Paste adds its CPs, true once it has saved an Undo step: each later step is marked
# joined to the one before it ([8] of an Add Checkpoint step), so Undo and Redo take the
# whole paste back or do it again at once (user, 2026-11-27). playerToEnableFreecam, as above.
macro pasteJoin = playerToEnableFreecam
# How many edits Undo keeps
macro UNDO_STEPS = 100
# Holding Primary Fire on Delete CP, Undo, Redo, or a size or setting step repeats it: once on
# the press, again after HOLD_DELAY (Prev./Next CP's 0.25s), then every HOLD_REPEAT and the
# edit's own wait (throttleCpEdit)
macro HOLD_DELAY = 0.25
macro HOLD_REPEAT = 0.12
# What the host hears as an edit is done, and as one is refused
macro SOUND_DONE = DynamicEffect.BUFF_IMPACT_SOUND
macro SOUND_REFUSED = DynamicEffect.DEBUFF_IMPACT_SOUND
macro SOUND_VOLUME = 60


# Each a subroutine, as nearly every edit plays one (a call costs less than the action)
def doneSound():
    @Name "Done Sound"

    if isEditorOn:
        playEffect(eventPlayer, SOUND_DONE, null, eventPlayer, SOUND_VOLUME)


def refusedSound():
    @Name "Refused Sound"

    if isEditorOn:
        playEffect(eventPlayer, SOUND_REFUSED, null, eventPlayer, SOUND_VOLUME)


macro WHEEL_TEXT_SIZE = 1.2
# The most options a page has: the first page's 8, and Transfer Control's players (user,
# 2026-11-26: Defaults: Checkpoints had 10, Grapples with no text past 9, then got its own
# pages)
macro WHEEL_SLOTS = 9
macro WHEEL_PICKED_COLOR = HUD_GREEN
# How much Sizes changes a ring each time, and the smallest ring
macro SIZE_STEP = 0.25
macro SIZE_MIN = 0.5
# An orb goes where the host aimed, this far short of what the aim hit, so it floats off it,
# and at most this far from the eye, for orbs out in the air
macro ORB_GAP = 1
macro ORB_REACH = 8
# Grab: how near and far a held orb can be; its sizes in steps of 1 / GRAB_ROUND, and the
# smallest orb and biggest anything. Rings go on the surface aimed at, as far
# as GRAB_REACH, or on what's under it, as far down as GRAB_DROP.
# Held past GRAB_HOLD, moving starts at GRAB_MOVE_START a tick and gains GRAB_MOVE_RAMP each
# tick, so it reaches 0.25 a tick (15 m/s) a second later (user, 2026-11-21: 0.1, then 0.05
# started too quickly, while the ramp up was fine)
macro GRAB_MOVE_START = 0.01
macro GRAB_MOVE_RAMP = 0.004
macro GRAB_NEAR = 1
macro GRAB_REACH = 30
macro GRAB_ROUND = 20
macro ORB_SIZE_MIN = 0.2
# 100 m since objects' codes changed (OBJECT_CODE_KINDS; user, 2026-11-27: 24 m was too
# small), and rings too (user, 2026-12-27: were 8 m), which only reach RING_HEIGHT up or down
macro GRAB_SIZE_MAX = 100
macro GRAB_DROP = 50
# A tap moves or sizes by GRAB_TAP, then nothing until HOLD_DELAY held, so fine steps are a
# tap each (user, 2026-11-21: sizes had none, then closer and farther too). Sizes ramp like
# moving, times GRAB_FINE_SCALE (user, 2026-11-21: they went too fast). Grab works out each tick's step once, in editorGrab[12].
# Every tap 0.05 (user, 2026-11-22: was 0.1)
macro GRAB_TAP = 0.05
# Where the ramp's count starts once the hold's HOLD_DELAY is up (Grab Mode), so its first
# step is GRAB_MOVE_START (was 18 ticks of wait, counted, until 2026-11-28)
macro GRAB_HOLD = 18
macro GRAB_FINE_SCALE = 0.4
# Settings' held steps speed up, times 1 + every SET_SPEED_UP repeats (editorGrab[7] counts
# Grab's ticks and these).


# How far a held thing moves this tick once past the tap's pause, unsigned, which sizes ramp
# by too
macro grabMoveStep():
    (GRAB_MOVE_START + GRAB_MOVE_RAMP * (editorGrab[7] - GRAB_HOLD))


macro SET_SPEED_UP = 3
# editorSettings: what the next of each gets (the Settings page): [1]orb size [2]CP ring
# size [3]end ring size ([0] and [4] were the refresh orb's and jump cloud's, gone, user,
# 2026-11-29, and [5] the bounce pad's strength, gone, user, 2026-12-20)
macro SET_ORB = 1
macro SET_RING = 2
macro SET_END = 3
# Where editorSettings keeps what each starts at, from Orb Size's (Load Wheel)
macro SET_DEFAULTS = 6
# Then what new CPs' grapples get (Defaults: Checkpoints), a count + ABILITY_COOLDOWN * its
# cooldown like a CP's, which Place Start gives the CP it adds. 12 was the shield bounces'
# (gone, user, 2026-12-20).
macro SET_GRAPPLE = 11
# How many of them new CPs start at, and the seconds between them, for Melee's reset too
# (user, 2026-12-25: 1 and 5 s, were Unlimited and 0)
macro NEW_CP_GRAPPLES = 1
macro NEW_CP_COOLDOWN = 5
# And the course's colors as it started (cpDefaults[3] and [4], then 2 slots the light shafts'
# had), for Melee's reset (Reset Default)
macro SET_COLORS = 13
# Then the size recorded goal orbs get (Record Goal Orbs), where its label's setOf puts it,
# and SET_DEFAULTS - 1 on what it starts at (Load Wheel)
macro SET_REC_ORB = 17
# New CPs' rules (cpRules; Defaults: Checkpoints), none to start,
# in one of the slots before SET_REC_ORB's start
macro SET_RULES = 18
# Then the sizes new anti-orbs and anti-grapple orbs get (Defaults: Objects; user,
# 2026-11-26: SET_ORB was every orb's), where their labels' setOf puts them, and
# SET_DEFAULTS - 1 on what they start at (Load Wheel)
macro SET_ANTI_ORB_SIZE = 23
macro SET_ANTI_GRAPPLE_SIZE = 24
# The grapple orbs' (user, 2026-12-20), which starts at the course's orb size like them
macro SET_GRAPPLE_ORB_SIZE = 25
# The freewalk cloud's (Defaults: Objects, user, 2026-12-21), which starts at CLOUD_SIZE (it
# was the jump cloud's, gone, user, 2026-11-29). 27 was the bounce pad's (gone, user,
# 2026-12-20).
macro SET_WALK_CLOUD_SIZE = 26


# Which of the 5 a Defaults label is, from Orb Size (0), in the order above less one
macro setOf(SET_LABEL):
    (SET_LABEL - L_SET_ORB)


# Which of them its least, most, and step go by: the recorded goal orbs' size (past
# L_TITLES) as Orb Size's
macro setKind(SET_LABEL):
    (setOf(SET_LABEL) * (SET_LABEL < L_TITLES))


# How much a Settings click changes an orb's size; rings change by SIZE_STEP
macro SET_ORB_STEP = 0.1
# Grab: aimed inside a CP's or end ring, but outside this far from its middle, takes the ring
# over anything a little further off the view, as if it were RING_BAND_ANGLE off. Its middle
# is left to what's on it.
macro RING_INNER = 1
macro RING_BAND_ANGLE = 2


# After an edit that numbers the CPs again (Add CP, Delete CP, and Undo or Redo): a
# quarter second, then until the Server Load is under 120%, for at most 0.75 s more. The
# wheel's loop waits here too, so held or quick picks can't pile up, which closed the server
# (2026-11-19 labs). A subroutine, as it's done 6 times (2026-11-27 trim).
def throttleCpEdit():
    @Name "Throttle CP Edit"

    if isEditorOn:
        wait(0.25)
        waitUntil(getServerLoad() < 120, 0.75)


# cps[editorCp][SLOT] = VALUE for a slot past [8]: OverPy writes into a nested array by
# slicing around the slot, so on a CP that stops at [8] (no rules or objects yet) the value
# landed at [9] instead (bounce pads never showed, 2026-11-19). A plain
# variable's index write fills the gap with zeros, as Expand Data's does.
# Cheaper than the nested write, too: half its ~30 elements, so every slot write uses it.
macro setCpSlotAt(WHICH, SLOT, VALUE):
    cpOrbScratch = cps[WHICH]
    cpOrbScratch[SLOT] = VALUE
    cps[WHICH] = cpOrbScratch


macro setCpSlot(SLOT, VALUE):
    readCpRow()
    cpOrbScratch[SLOT] = VALUE
    writeCpRow()


# The current CP's row into cpOrbScratch and back, as subroutines: each read cost 5
# elements and each write 3, a call 1, and the editor does each ~20 times (−~90,
# 2026-11-27)
def readCpRow():
    @Name "Read CP Row"

    if isEditorOn:
        cpOrbScratch = cps[editorCp]


def writeCpRow():
    @Name "Write CP Row"

    if isEditorOn:
        cps[editorCp] = cpOrbScratch


# After a color edit, everyone sees it, not just the editor (user, 2026-11-23): an unset
# viewCp makes each player's Sync Viewed Checkpoint read their CP again and work out its
# colors (Resolve Colors), a tick later. A hint playing starts over (Hints: Playback).
macro resyncCpColors():
    getAllPlayers().viewCp = -1


# What picks the option looked at, once let go of (Wheel): Primary Fire, and on the
# Settings page Secondary Fire too, which steps a value up. Not Interact, which opened the
# wheel: letting go of it, or of Crouch, picked whatever the view was on.
macro wheelHeld():
    [
        eventPlayer.isHoldingButton(Button.PRIMARY_FIRE),
        eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    ]


# Either still held as Choose runs: a hold repeating it, not a click (Wheel)
macro wheelFireHeld():
    (
        eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
        or eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    )


# How long the wheel waits for a press of Ability 1 to take before pressing it again, and
# how long after closing it keeps trying to roll the ball back (Wheel). A press that takes
# reads as taken the same tick (crab lab, 2026-11-19), so the wait is only for one that
# doesn't, such as one mid-roll.
macro CRAB_RETRY = 0.25
macro CRAB_RETURN = 2.5


# Into mech (crab) form while the wheel is open, pressing Ability 1 again if a press
# didn't take: checked once as it opened, a quick close and open caught the ball still
# rolling up from the close, and it opened in ball form (user, 2026-11-19: spamming it).
# editorWasBall holds when it last pressed, so it's true until the ball is back (Wheel).
macro keepCrab():
    if (
        eventPlayer.isUsingAbility1()
        and getTotalTimeElapsed() >= eventPlayer.editorWasBall + CRAB_RETRY
    ):
        eventPlayer.editorWasBall = getTotalTimeElapsed()
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        eventPlayer.forceButtonPress(Button.ABILITY_1)


# English's longest such label (Record Goal Orbs: Off) fits; Off and On the same way in
# every language so far, so a toggle doesn't move as it flips
macro WHEEL_PAIR_CHARS = 21


# How far the page's slots turn counterclockwise: half a slot on the Checkpoints page, so
# its 6 have Place End and Place Start level at the sides (user, 2026-12-12), and on the
# Colors pages, so their 4 sit in the corners, the light shaft above the end ring (Load
# Wheel Page; user, 2026-12-20: a triangle without the blank corner was wrong). The
# Abilities, Defaults: Checkpoints and Defaults: Objects pages' 4 sit square, unturned
# (user, 2026-12-20: 5 with Shield Bounce, turned, and Defaults: Objects' blank slot looked
# off). Any other
# page of two sits them side by side too, the first on the left (user, 2026-11-24), unless
# either label is longer than WHEEL_PAIR_CHARS in the editor's language, which could run
# into the title or Undo and Redo: then one over the other. The first page's 7 turn half a
# slot too, so Select (ROOT_GRAB) sits at the bottom and the rest mirror each other (user,
# 2026-12-20: with Spawn Bot's blank slot the 8 looked lopsided). Worked out as the page
# loads (Load Wheel Page) into wheelTurn: its labels' lengths each tick cost the wheel's
# texts frames.
macro wheelTurnFor():
    (
        180
        * (
            # The Checkpoints page's 6, so Place End and Place Start sit right and left,
            # the first page's 7, so Select sits at the bottom, and the Objects page's 5 and
            # Defaults: Objects' 5, so Freewalk Cloud does
            editorPage == EDITOR_CPS
            or editorPage == EDITOR_ROOT
            or editorPage == EDITOR_OBJECTS
            or editorPage == EDITOR_SET_OBJECTS
            # The Colors pages' four corners (the last CP's one ring sits on top)
            or len(editorItems) == 4
            and (editorPage == EDITOR_SET_COLORS or editorPage == EDITOR_CP_COLORS)
            or len(editorItems) == 2
            and (
                editorPage == EDITOR_SWITCH
                or strLen(editorLabel(editorItems[0])) <= WHEEL_PAIR_CHARS
                and strLen(editorLabel(editorItems[1])) <= WHEEL_PAIR_CHARS
            )
        )
        / len(editorItems)
    )


# Every global is taken, so it's lbRunText, which editor builds never use (as blankCps)
macro wheelTurn = lbRunText


# Where option slot sits, of the page's options, the first at the top (or turned wheelTurn
# from it) and the rest clockwise
macro wheelSlotAngle(slot):
    (90 + wheelTurn - slot * 360 / len(editorItems))


macro wheelSlotAt(slot):
    (
        editorPlayer.getEyePosition()
        + editorDir * WHEEL_DISTANCE
        + (
            editorRight * cosDeg(wheelSlotAngle(slot))
            + editorUp * sinDeg(wheelSlotAngle(slot))
        )
    )


# The option the host looks at: the slot nearest the way they've turned from the middle, or
# Undo or Redo out to the sides
macro wheelLookedAt():
    (
        -1
        if angleBetweenVectors(eventPlayer.getFacingDirection(), editorDir)
        < WHEEL_DEADZONE
        else (
            (
                PICK_UNDO
                if dotProduct(eventPlayer.getFacingDirection(), editorRight) < 0
                else PICK_REDO
            )
            # Copy or Paste, above them
            - 4
            * (
                dotProduct(eventPlayer.getFacingDirection(), editorUp)
                > COPY_ROW_SPLIT * WHEEL_RADIUS
            )
            if angleBetweenVectors(eventPlayer.getFacingDirection(), editorDir)
            > WHEEL_ROW_ANGLE
            and abs(dotProduct(eventPlayer.getFacingDirection(), editorRight))
            > abs(dotProduct(eventPlayer.getFacingDirection(), editorUp)) * 2
            else round(
                (
                    (
                        450
                        + wheelTurn
                        - atan2Deg(
                            dotProduct(eventPlayer.getFacingDirection(), editorUp),
                            dotProduct(eventPlayer.getFacingDirection(), editorRight)
                        )
                    )
                    % 360
                )
                / (360 / len(editorItems))
            )
            % len(editorItems)
        )
    )


# The Abilities page's options, clockwise from the top: Piledriver's On or Off, Freewalk
# right, Bhops at the bottom, and Grapples left, with how many the CP gives (which opens its
# own page). Freewalk and Bhops step like the Grapples page (isStepPage) (user, 2026-11-26:
# Freewalk and Fastball Freewalk were two; 2026-11-30: Fly-Through gone; 2026-12-20: Shield
# Bounces gone, so the rest sit square). Picks go by label, not by place.
macro abilityItems():
    [
        L_PILEDRIVER_OFF + (cps[editorCp][4] != 0),
        L_WALK_OFF + freewalkOf(cps[editorCp][18]),
        L_BHOPS,
        L_GRAPPLES
    ]


# Which pick Show Pick last marked: where it is, and its size a thousand times over, as a CP's
# start and the end ring before it can share a spot. A lobby variable editor builds never use.
#!define pickShown eventPlayer.buttonAim
macro pickKey = editorGrab[4] + vect(editorGrab[3] * 1000, 0, 0)


# Which way a stepped value goes, from the fire that picked it (Wheel): Primary Fire's click a
# step less, Secondary Fire's a step more. The picking fire's state (1 pressed, 2 repeating)
# is above the other's (-1 held from before, 0 up), and Primary Fire wins a tie.
macro WHEEL_STEP_NOW = (editorInteract[1] > editorInteract[0]) * 2 - 1


# Worked out once as Choose starts, into a lobby variable editor builds never use (the
# lobby is left out of them): read 7 times, it cost ~15 elements a read (2026-11-24 trim)
macro wheelStep():
    (eventPlayer.lobbyAim)


# Freewalk's places on the wheel's cycle, Off, On, Grapple/Fireball, Fireball (user,
# 2026-11-26), by freewalkOf, which has On and Grapple/Fireball the other way round: the
# swap goes both ways
macro walkCycle(WALK):
    ([0, FREEWALK_ON, FREEWALK_GRAPPLE, FREEWALK_FIREBALL][WALK])


# Rules with their freewalk a step on the cycle, back with Primary Fire, on with Secondary
# Fire (wheelStep), wrapping around. The Abilities page's and Defaults: Checkpoints'.
macro withWalkStep(RULES):
    (
        RULES
        + CP_FREEWALK
        * (
            walkCycle((walkCycle(freewalkOf(RULES)) + wheelStep() + 4) % 4)
            - freewalkOf(RULES)
        )
    )


# The pages where Secondary Fire picks too, as a step up (Wheel): the Abilities page (its
# Bhops), its Grapples page, and the Defaults page's
# Objects and Checkpoints
macro isStepPage():
    (editorPage == EDITOR_ABILITIES or editorPage >= EDITOR_GRAPPLE)


# The label of what Grab dropped, or of the option picked, on the Abilities page what it
# turns the ability to, and on its Grapples page the ability's name:
# Save Undo's message for any edit but a hint's or CP Start's and CP End's, which it says
# by constant labels
macro grabOrOptionLabel():
    (
        (
            editorGrab[6]
            if editorGrab[6]
            # Otherwise what changed (dropGrab keeps no step for no change)
            else (
                (L_MOVE_RESIZE if grabResized else L_CP_MOVE) if grabMoved else L_RESIZE
            )
        )
        if editorPage == EDITOR_GRABBING
        else (
            # A CP's own color, as Colors (Choose)
            (L_COLORS if editorPage == EDITOR_CP_COLORS else L_GRAPPLE)
            if editorPage >= EDITOR_GRAPPLE
            # The option, which the Abilities page's toggles and Freewalk set to their new
            # state before Save Undo (Checkpoint Option), or Bhops' name (L_BHOPS + 1)
            else editorItems[editorPick] + (editorItems[editorPick] == L_BHOPS)
        )
    )


# The label of the edit being saved: a hint, what Grab dropped, or the option picked (by its
# full name)
macro editLabel():
    (
        L_HINT_SAVED
        if editorPick == PICK_HINT
        else (L_ORBS_RECORDED if editorPick == PICK_ORBS else grabOrOptionLabel())
        # CP Start's and CP End's by their full names (L_CP_ADD_NAME...)
        + (editorPage == EDITOR_START) * (L_CP_ADD_NAME - L_CP_ADD)
        + (editorPage == EDITOR_END) * (L_END_MOVE_NAME - L_END_HERE)
    )


# The keys the closed wheel's modes read (Wheel): Melee and Interact are their modifiers,
# so on its own each key is the game's (user, 2026-11-19: the ball grapples, the cat
# boosts). editorInteract keeps last tick's, so a chord counts once, as its key goes down.
macro KEY_INTERACT = 0
macro KEY_RELOAD = 1
macro KEY_PRIMARY = 2
macro KEY_SECONDARY = 3
macro KEY_ABILITY_2 = 4
macro KEY_JUMP = 5
# Grab's and repeat mode's chords are Melee's and Interact's, not Reload's, so Reload
# resets the CP there (user, 2026-11-22, Grab 2026-11-23); it's still Discard/Done with
# Melee. Melee and Interact swapped (user, 2026-11-23): Interact edits and selects, Melee
# places, locks, and finishes.
macro KEY_MELEE = 6
# Crouch, for repeat mode's way back to the wheel (Crouch + Interact)
macro KEY_CROUCH = 7


macro modeKeys():
    [
        eventPlayer.isHoldingButton(Button.INTERACT),
        eventPlayer.isHoldingButton(Button.RELOAD),
        eventPlayer.isHoldingButton(Button.PRIMARY_FIRE),
        eventPlayer.isHoldingButton(Button.SECONDARY_FIRE),
        eventPlayer.isHoldingButton(Button.ABILITY_2),
        eventPlayer.isHoldingButton(Button.JUMP),
        eventPlayer.isHoldingButton(Button.MELEE),
        eventPlayer.isHoldingButton(Button.CROUCH)
    ]


macro pressedKey(BUTTON, KEY):
    (eventPlayer.isHoldingButton(BUTTON) and not editorInteract[KEY])


# What Grab last sent for Jump [0], the fires [1], and Ability 2 [2], as 1 + the state that
# decided it, so it sends each only as that changes: Allow/Disallow Button for all four,
# every tick, was most of Grab's own load (resize lab H, 2026-12-13). allTimeRunsText, the
# lobby's, which editor builds don't show.
macro grabButtonsSent = allTimeRunsText
# This tick's state for one of them, worked out once (allTimeAssistedText, the lobby's too)
macro grabButtonsNow = allTimeAssistedText


# Grab sends them all again next tick: as it starts, and after anything else changes them
# meanwhile (Controls: HUD Input, Freecam)
macro forgetGrabButtons():
    grabButtonsSent = []


# Each tick in those modes: a key that's part of a chord stays off while its modifier is
# held (Secondary Fire, which grapples, with Melee; Ability 2, the cat's speed, with
# either), and Ultimate's HUD takes them away too. Primary Fire stays off throughout: it
# only shot (the cat, and crab form's guns, user, 2026-11-19). The cat's Crouch, off while
# the wheel was open, comes back once let go of.
# The keys held this tick, for pressedKey next tick: a subroutine, as both modes need it
# on starting and every tick
def setModeKeys():
    @Name "Set Mode Keys"

    if isEditorOn:
        editorInteract = modeKeys()


def holdModeKeys():
    @Name "Hold Mode Keys"

    # A subroutine, as both of those modes run it
    if isEditorOn:
        # Ability 2 pressed with Interact or Melee stays theirs until let go of
        # (isEditorChord)
        eventPlayer.grabHeld[0] = eventPlayer.isHoldingButton(Button.ABILITY_2) and (
            eventPlayer.grabHeld[0]
            or eventPlayer.isHoldingButton(Button.INTERACT)
            or eventPlayer.isHoldingButton(Button.MELEE)
        )
        # Secondary Fire pressed before Interact, Melee, or Ultimate stays allowed until
        # let go of: disallowing it lets go of the grapple, Interact retracts it (user,
        # 2026-11-23), and Is Firing Secondary turns on too late for a quick Interact
        eventPlayer.grabHeld[1] = eventPlayer.isHoldingButton(
            Button.SECONDARY_FIRE
        ) and (
            eventPlayer.grabHeld[1]
            or not (
                eventPlayer.isHoldingButton(Button.INTERACT)
                or eventPlayer.isHoldingButton(Button.ULTIMATE)
                or eventPlayer.isHoldingButton(Button.MELEE)
            )
        )
        # Melee too, as Select's Melee + Secondary Fire cycles rather than grapples.
        # Primary Fire alike: on its own it does nothing in these modes, so it shoots
        # (user, 2026-11-22), and its edits all go with Melee, Interact, or Ultimate.
        # In Grab, only as what decides them changes (grabButtonsSent); repeat mode every
        # tick. Each is even while a key that holds it back is down.
        grabButtonsNow = (
            1
            + (
                eventPlayer.isHoldingButton(Button.INTERACT)
                or eventPlayer.isHoldingButton(Button.ULTIMATE)
                or eventPlayer.isHoldingButton(Button.MELEE)
            )
            + 2 * eventPlayer.grabHeld[1]
            + 4 * isPrimaryHeldBack(eventPlayer)
        )
        if editorPage != EDITOR_GRABBING or grabButtonsSent[1] != grabButtonsNow:
            grabButtonsSent[1] = grabButtonsNow
            if not grabButtonsNow % 2:
                eventPlayer.disallowButton(Button.PRIMARY_FIRE)
                # Not one held first, which doesn't edit either (Grab Mode)
                if not eventPlayer.grabHeld[1]:
                    eventPlayer.disallowButton(Button.SECONDARY_FIRE)
            else:
                # Not while Record Goal Orbs holds it back (isPrimaryHeldBack)
                if not isPrimaryHeldBack(eventPlayer):
                    eventPlayer.allowButton(Button.PRIMARY_FIRE)
                eventPlayer.allowButton(Button.SECONDARY_FIRE)
        # The hero too, as allowAbility leaves the cat's alone
        grabButtonsNow = (
            1
            + (
                eventPlayer.isHoldingButton(Button.MELEE)
                or eventPlayer.isHoldingButton(Button.INTERACT)
                or eventPlayer.isHoldingButton(Button.ULTIMATE)
                or eventPlayer.grabHeld[0]
            )
            + 2 * (eventPlayer.getHero() == Hero.JETPACK_CAT)
        )
        if editorPage != EDITOR_GRABBING or grabButtonsSent[2] != grabButtonsNow:
            grabButtonsSent[2] = grabButtonsNow
            if not grabButtonsNow % 2:
                eventPlayer.disallowButton(Button.ABILITY_2)
            else:
                allowAbility(Button.ABILITY_2)
        if (
            not eventPlayer.isHoldingButton(Button.CROUCH)
            and eventPlayer.getHero() == Hero.JETPACK_CAT
        ):
            eventPlayer.allowButton(Button.CROUCH)


# Place Start's and Place End's options, whose ring Grab holds where the crosshair is until
# Melee places it (Checkpoint Option)
macro isAimedCpOption():
    (editorChoice == L_CP_ADD or editorChoice == L_END_HERE)


# Grab holds one of those (its page in repeatPage, as the wheel's opening clears it), so
# dropping it runs the option there (Drop Grab)
# (Place Start 3 and Place End 9, the only pages 3 from 6: one compare, 2026-11-26 trim)
macro isAiming = abs(repeatPage - 6) == 3
# Select's pick is a blank course's hidden ring (Blank Course), which it doesn't mark or take
# (user, 2026-11-22: a phantom CP where Delete made the course blank): its CP's while neither
# is placed (blankCps 2), its end ring until the finish is (1). Place Start and Place End
# still hold them (Drop Grab).
macro isGrabHidden = blankCps > 1 - editorGrab[0] and editorGrab[0] <= GRAB_END


# Which way a locked ring slides: the facing, flat, forward for Secondary Fire and
# back for Primary (editorGrab[12]'s sign)
macro slideDir():
    (
        directionTowards(
            vect(0, 0, 0),
            vect(
                eventPlayer.getFacingDirection().x,
                0,
                eventPlayer.getFacingDirection().z
            )
        )
        * (1 if editorGrab[12] > 0 else -1)
    )


# Interact held edits what Grab holds: the fires move it, and with Jump they size it (with
# Ability 2 they set a bounce pad's strength, gone, user, 2026-12-20)
macro isEditing():
    (
        eventPlayer.isHoldingButton(Button.INTERACT)
        and not eventPlayer.isHoldingButton(Button.MELEE)
        and not eventPlayer.isHoldingButton(Button.ULTIMATE)
    )


# An add closes the wheel and Grab holds the new orb or object, THING [position, size,
# objectKind], so it goes where the host looks and not where they aimed as the
# wheel opened, a wheel's radius off (user, 2026-11-19). It's only added once dropped (Drop
# Grab), past the CP's last, as one Undo step labeled LABEL, so canceling leaves the CP be.
macro startAddGrab(KIND, THING, LABEL):
    editorGrab = [
        KIND,
        0,
        distance(editorEye, THING[0]),
        THING[1],
        THING[0],
        THING[2],
        LABEL,
        0
    ]
    editorPage = EDITOR_GRABBING
    doneSound()


# What Grab's Reset (Melee + Jump) puts back, and what Grab gives something just added: the
# size a new one of what it holds gets (Defaults). An object's by its kind (Defaults:
# Objects): an anti-orb (0), a grapple orb (10), and an anti-grapple orb their own, goal orbs
# SET_ORB, and a freewalk cloud its own (1 to 8 were refresh orbs and the jump cloud's, 9
# the bounce pad's, and GRAB 2 the bot spot's).
macro grabDefaultSize():
    [
        editorSettings[SET_RING],
        editorSettings[SET_END],
        0,
        editorSettings[
            [
                SET_ANTI_ORB_SIZE,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                SET_GRAPPLE_ORB_SIZE,
                SET_ANTI_GRAPPLE_SIZE,
                SET_ORB,
                SET_WALK_CLOUD_SIZE
            ][editorGrab[5]]
        ]
    ][editorGrab[0]]


# Whether Reset would change what Grab holds, by at least the step shown (half of
# 1 / GRAB_ROUND), so its key shows only then (user, 2026-11-20). Against what Reset puts
# back, worked out once as Grab takes it ([18] size), as the HUD working it out again cost
# ~130 elements.
macro grabNeedsReset():
    (abs(editorGrab[3] - editorGrab[18]) > 0.02)


# Where an add starts: the aim, short of what it's on and no further than ORB_REACH. Worked
# out once a view, into editorOrbAt (Set Editor View), as Show Wheel's previews and Object
# Option read it: hudBoxPos, which only the lobby uses (2026-11-26 trim).
macro editorOrbAt = hudBoxPos

# Grab's size number (Sync Grab HUD), in its own global the HUD reads: kept in editorHud,
# every resize step rewrote the array and re-evaluated each text reading it (resize FPS
# lag, labs C-E, 2026-11-27). A lobby-only HUD page global, unused here.
macro grabSizeShown = hudPageScorecard


macro orbAtAim():
    (
        editorEye
        + directionTowards(editorEye, editorAim)
        * min(distance(editorEye, editorAim) - ORB_GAP, ORB_REACH)
    )


# Where the crosshair hits, for what goes where the host aims: as the wheel opens (Wheel), and
# each tick in repeat mode (Repeat Mode)
macro aimHit():
    raycast(
        eventPlayer.getEyePosition(),
        eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * AIM_DISTANCE,
        null,
        getAllPlayers(),
        false
    ).getHitPosition()


# The editor's view, for what an option reads (editorEye, editorDir, editorAim), which
# Select's own page keeps up only as it needs to (Repeat Mode), and the wheel sets as it opens.
# A subroutine, as a macro's copies cost ~15 elements each (2026-11-25 trim).
def setEditorView():
    @Name "Set Editor View"

    if isEditorOn:
        editorEye = eventPlayer.getEyePosition()
        editorDir = eventPlayer.getFacingDirection()
        editorAim = aimHit()
        editorOrbAt = orbAtAim()


# An editor label in PLAYER's language, for anyone but the editor (editorLabel)
macro editorLabelFor(PLAYER, LABEL):
    editorText[EDITOR_LANG_AT + 1 + PLAYER.__languageIndex__][LABEL]


# An editor label in the editor's language, for a message about a variable set this tick.
# The server works it out, as it reads no localPlayer: _() made each game work it out with
# localPlayer, and the game hadn't got the new value yet, so a toggle's message said the
# state from before it.
macro editorSays(LABEL):
    editorText[LABEL]


# An edit's message with the CP it was made on, as Undo and Redo say it (user, 2026-11-21),
# and NOUN (L_NOUNS + NOUN) in a drop's label: "Move Anti-Orb (CP 5)"
macro editorSaysNounOnCp(LABEL, NOUN, NUMBER):
    "{} (CP {})".format(
        editorSays(LABEL).replace(atMark(0), editorSays(L_NOUNS + (NOUN))), NUMBER
    )


# The step Say Step says (sayLater): hudPageTopRunsText, which only the lobby's HUD page
# uses, and editor builds have none
macro stepSaid = hudPageTopRunsText
# What Say Step puts before it: 0 nothing, 1 Undo's word, 2 Redo's (lobbyAngle, the
# lobby's)
macro stepSaidAs = lobbyAngle
# A second step said after it, or -1, for two saved in the same tick (isHudPageReady, the
# HUD page's)
macro stepSaidToo = isHudPageReady
# When sayLater last started Say Step, to tell a second step that tick (lobbyStats, the
# lobby's)
macro stepSaidAt = lobbyStats


# A step's message: its label, CP, and noun (label + UNDO_CP * CP + UNDO_NOUN * noun), as
# Undo says it
macro stepMessage(SAID_STEP):
    editorSaysNounOnCp(
        SAID_STEP % UNDO_CP,
        floor(SAID_STEP / UNDO_NOUN),
        floor(SAID_STEP / UNDO_CP) % (UNDO_NOUN / UNDO_CP)
    )


# Every message that names an edit or a CP is said this way, 1 s later, from numbers the
# server worked out at the press. Each player's game works a message out from its own copy
# of the variables, which can be behind the server or already past the press: said at once,
# a message read the page and pick from before (user, 2026-11-23: resizing CP 7's end ring
# said "Export Course (CP 7)"), or from after (Hint Saved said "Delete Hint (CP 15)" for CP
# 14, 2026-12-12), and Undo named the step before the one it took back. It reads only
# stepSaid and its two neighbours, numbers nothing else writes: a player's copy of
# editorUndo, which holds whole CPs, can still lack the step 0.1 s later (placing a bounce
# pad on CP 8 said "(CP 0)", user, 2026-11-28). Even stepSaid can come late, most of all
# after a hint save, which writes the big route globals: 0.25 s and 0.5 s were still
# sometimes wrong, 1 s always right (saylab.04/.05, 2026-12-14, beside a HUD line the server
# worked out). Two saves in different ticks within 1 s say the last one's; two in one tick
# say both (stepSaidToo). A hint's and its goal orbs' are said by sayRecorded.
macro sayLater(STEP_SAID, SAID_AS):
    if stepSaidAt == getTotalTimeElapsed():
        stepSaidToo = STEP_SAID
    else:
        stepSaid = STEP_SAID
        stepSaidAs = SAID_AS
        stepSaidToo = -1
        stepSaidAt = getTotalTimeElapsed()
        # Not RESTART: a server crashes after ~465 restarts of a subroutine mid-wait (OverPy's
        # w_start_rule_crash). Say Step waits for the last one's time itself.
        startRule(sayStep, AsyncBehavior.NOOP)


macro sayRecordedAt(LABEL, SLOT):
    smallMessage(
        eventPlayer,
        "{} (CP {})".format(editorSays(LABEL), eventPlayer.hintRecordCp[SLOT])
    )


# A clear's Hint Saved or Goal Orbs Recorded, at once. A long route's points hold up every
# variable written after them on the way to a player's game, for more than sayLater's 1 s
# after a 16 s hint: it said the edit before, Bhops (user, 2026-12-31), and evalOnce didn't
# send the number along. So it reads nothing new: its label is a constant, and the CP's number
# was written as its recording started, or already the one before's. The CP reached next leaves
# that slot as it is, should the message come after it.
macro sayRecorded(LABEL):
    if eventPlayer.runCurrentCp % 3 == 0:
        sayRecordedAt(LABEL, 0)
    elif eventPlayer.runCurrentCp % 3 == 1:
        sayRecordedAt(LABEL, 1)
    else:
        sayRecordedAt(LABEL, 2)


# The players Transfer Control can pass the editor to: everyone but the editor
macro otherPlayers():
    getAllPlayers().filter(lambda other: other != editorPlayer)


# The CPs Reload Others reloads, [first, last], in a lobby global editor builds never use
macro editorReloads = lobbyPulled


# The other players on CPs FROM_CP to TO_CP load their CP again (Sync Viewed Checkpoint), as
# an edit changed it. Their rule runs once the editor's has gone on to its next wait, so after
# the edit's writes even when marked before them (Save Undo).
# A subroutine, as each copy of the filter cost ~30 elements.
# Every edit of a CP comes here, so the live export logs the same CPs again after it, and the
# one after them (liveMark): Add CP's new CP, which Save Undo marks before it comes in.
def reloadOthers():
    @Name "Reload Others"

    if isEditorOn:
        liveMark(editorReloads[0], editorReloads[1] + 1, false)
        getAllPlayers().filter(
            lambda other: other != editorPlayer
            and not other.isDummy()
            and other.runCurrentCp >= editorReloads[0]
            and other.runCurrentCp <= editorReloads[1]
        ).viewCp = VIEW_RELOAD


macro reloadOthersOn(FROM_CP, TO_CP):
    editorReloads = [FROM_CP, TO_CP]
    reloadOthers()


# Shift CPs' slot in each player's per-CP stats (shiftAt), what goes there ([0] for a CP
# that came in, [] for one that went out), where the rest picks up (shiftTail), and the
# player being shifted, in lobby and leaderboard globals editor builds never use
macro shiftAt = lbRunPad
macro shiftGap = lbRunInfoText
macro shiftTail = lbRowText
macro statsPlayer = lobbyCam


# After a CP comes in past editorReloads[0] (editorReloads[1] 1) or goes out there (-1), once
# lastCp has changed: the CP numbers past it move, so other players stay on their CP, those on
# a deleted last CP going to the new last one (min()), and everyone's furthest CP and per-CP
# stats stay with their CPs: the Splits' Best and Avg, the attempts, and mistakes (user,
# 2026-11-24). The editor's own CP is set by each edit.
def shiftCps():
    @Name "Shift CPs"

    if isEditorOn:
        getAllPlayers().filter(
            lambda other: other != editorPlayer
            and other.runCurrentCp > min(editorReloads[0], lastCp)
        ).runCurrentCp += editorReloads[1]
        # Or a run there would count as skipping ahead (Start/Resume Run)
        getAllPlayers().filter(
            lambda other: other.runFurthestCp > min(editorReloads[0], lastCp)
        ).runFurthestCp += editorReloads[1]
        shiftAt = editorReloads[0] + (editorReloads[1] > 0)
        # The live export's shift line, where the CP came in or went out (export.opy), so the
        # importers move the CPs past it too. While it logs the course, it starts over.
        if liveState == LIVE_ON:
            enableInspector()
            logToInspector(
                "editor export shift {} {}".format(shiftAt, editorReloads[1])
            )
            if not isDebugOn:
                disableInspector()
        else:
            liveState = LIVE_AGAIN
        shiftGap = [0] if editorReloads[1] > 0 else []
        shiftTail = editorReloads[0] + 1
        for index in range(len(getAllPlayers())):
            statsPlayer = getAllPlayers()[index]
            # Each per-CP stat with the CP's slot added or taken out
            statsPlayer.attemptBests = (
                statsPlayer.attemptBests.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.attemptBests.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.attemptTotals = (
                statsPlayer.attemptTotals.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.attemptTotals.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.attemptClears = (
                statsPlayer.attemptClears.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.attemptClears.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.splitBests = (
                statsPlayer.splitBests.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.splitBests.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.splitTotals = (
                statsPlayer.splitTotals.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.splitTotals.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.splitClears = (
                statsPlayer.splitClears.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.splitClears.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.splitStatsFormatted = (
                statsPlayer.splitStatsFormatted.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.splitStatsFormatted.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.cpAttempts = (
                statsPlayer.cpAttempts.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.cpAttempts.slice(shiftTail, Math.INFINITY))
            )
            statsPlayer.cpMistakes = (
                statsPlayer.cpMistakes.slice(0, shiftAt)
                .concat(shiftGap)
                .concat(statsPlayer.cpMistakes.slice(shiftTail, Math.INFINITY))
            )


macro shiftCpsPast(AFTER_CP, STEP):
    editorReloads = [AFTER_CP, STEP]
    shiftCps()


# Passes the editor from FROM to TO (Transfer Control, or the host taking it back), telling
# both in their own language. Before editorPlayer changes: a message reading a variable just
# set showed the old value.
macro handEditor(FROM, TO):
    smallMessage(
        FROM, editorLabelFor(FROM, L_NOW_EDITOR).replace(atMark(0), "{}".format(TO))
    )
    smallMessage(
        TO, editorLabelFor(TO, L_NOW_EDITOR).replace(atMark(0), "{}".format(TO))
    )
    # Record Goal Orbs' hold on Primary Fire goes with it (isPrimaryHeldBack)
    if isRecordingOrbs:
        FROM.allowButton(Button.PRIMARY_FIRE)
        TO.disallowButton(Button.PRIMARY_FIRE)
    editorPlayer = TO
    # The whole course in the Inspector log again (Live Export), in case only the new
    # editor's game is writing one (user, 2026-12-21)
    liveState = LIVE_AGAIN


# The setting a wheel slot's label stands for (Settings page), and what the editor starts
# it at (Load Wheel): the course's cpDefaults, kept after the settings (SET_DEFAULTS)
macro slotSetting(ITEM):
    editorSettings[setOf(ITEM) + 1]


macro slotDefault(ITEM):
    editorSettings[setOf(ITEM) + SET_DEFAULTS]


# The host edits from the start, and again as whoever had the editor leaves: whatever they
# had open closes, as their own rules stopped as they left
rule "Keep Editor":
    @Condition isEditorOn == true
    @Condition entityExists(editorPlayer) == false

    editorPage = -1
    editorPick = -1
    editorPlayer = hostPlayer
    # Record Goal Orbs' hold on Primary Fire with it (isPrimaryHeldBack)
    if isRecordingOrbs:
        editorPlayer.disallowButton(Button.PRIMARY_FIRE)
    # Until the host is in, at the start
    wait()
    if RULE_CONDITION:
        loop()


# Keeps the start of editorText (editorLabel) in the editor's language, as the editor changes
# (Transfer Control) or changes language (Prev./Next Language). Rounded, as a player's
# language is 0.1 until their game's is known (Player: Joins).
rule "Editor Language":
    @Condition isEditorOn == true
    @Condition editorText[EDITOR_LANG_AT] != round(editorPlayer.__languageIndex__)

    editorText = (
        editorText[EDITOR_LANG_AT + 1 + round(editorPlayer.__languageIndex__)]
        .concat([round(editorPlayer.__languageIndex__)])
        .concat(editorText.slice(EDITOR_LANG_AT + 1, LANGUAGES))
    )
    # Edge-triggered: two changes in one tick need a second look
    wait()
    if RULE_CONDITION:
        loop()


# Keeps wheelEditor to the editor while their wheel is open, a tick behind at most. Only
# the wheel's state: the Controls list's lines were only ever gray while it was open, Grab
# moving something placed included (user, 2026-11-24).
rule "Sync Wheel Editor":
    @Condition isEditorOn == true
    @Condition wheelEditor != (editorPlayer if editorPage >= 0 else null)

    wheelEditor = editorPlayer if editorPage >= 0 else null
    # Edge-triggered: two changes in one tick need a second look
    wait()
    if RULE_CONDITION:
        loop()
