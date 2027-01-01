# Tags on the end of VERSION (e.g. 2026.11.13-beta.01+stats+load) compile in the dev-only
# features, already on, so release builds and builds tagged for one feature don't spend elements
# on the others. Any number of tags can go on, in any order:
#   +inspector: the Workshop Inspector and its logs, and raw times in place of formatted ones
#   +load (or +server-load): the host's Server Load HUD
#   +stats: Lobby Stats
#   +course-maker: the course maker (hold Interact, press Crouch for its wheel): checkpoints,
#     objects, and hints, exported for tools/course_maker.py import. It leaves out the lobby,
#     the run's end, the Top 3s, spectating, and the FAQ, which it has no use for, to save
#     elements.
#   +all-ctrls: every Controls line on screen at once, the ones a text switches to (Press,
#     Lobby) in texts of their own, for checking their padding
#   +no-minify: the compiled script keeps its variables' and subroutines' names and its
#     indentation, for reading it in the Workshop editor or Inspector (see minify.js)
macro isDebugOn = strContains(VERSION, "+inspector")
macro isServerLoadOn = strContains(VERSION, "+load") or strContains(
    VERSION, "+server-load"
)
macro isLobbyStatsOn = strContains(VERSION, "+stats")
# +editor was its name until 2026-12-31, and what ballkour.com still adds until it's updated
macro isEditorOn = strContains(VERSION, "+course-maker") or strContains(
    VERSION, "+editor"
)
# The lobby finder (+lobby-finder, tools/course_maker.py): a build only for finding where the
# course's lobby goes (src/engine/lobby-finder.opy)
macro isLobbyFinderOn = strContains(VERSION, "+lobby-finder")
# The host's settings from ballkour.com's course compiler, off unless it wrote them in
#!include "host-settings.opy"
# How many goal orbs and objects the course maker lets a CP have, all together: 24, the most a run
# can track, as usedThings (orbs grabbed) keeps a bit each, by their place among
# them, in a number exact to 2^24 (user, 2026-11-20: as many as can be; 2026-11-22: one cap,
# 24 per CP). An effect each, for as many as the CP with the most needs
# (Checkpoint: Add Effect Slots).
macro EDITOR_OBJECT_SLOTS = 24
# How many CPs the course maker lets a course have, past CP 0 (user, 2026-11-21: 250, was 200):
# the longest course run so far (the 250-CP lab, 2026-11-20). ~5.7 elements a CP with its
# hint, ~2.5 more with an orb, object, and DED each: 250 CPs with a hint on each came to
# 28,611 of 32,768 to play and 31,455 in the course maker (31,459 / 30,019 with ORB_SIZES,
# CP_OBJECTS, and FREEWALK on, 2026-11-21). Past ~333, cps' 3 entries a CP may pass a
# 1,000-entry array cap (untested).
macro MAX_CPS = 250
# What an Undo step keeps, its [0] (Course Maker: Save Undo): one CP and the one before it, one
# CP's hint, or the CP added or deleted, with the one before it and where its hint is. 1 was
# the DEDs a step added and removed, gone with them (2026-11-23).
macro STEP_CP = 0
macro STEP_HINT = 2
macro STEP_ADD_DELETE = 3
macro ALL_CONTROLS = strContains(VERSION, "+all-ctrls")

# Leaderboard
globalvar lb
# The assisted leaderboard, for runs played in Assist Mode, laid out like lb
globalvar assistedLb
# The legacy leaderboard, from before May 2026, laid out like lb, in the courses that have
# one (legacy.opy). Load Leaderboard swaps it for its run count, -1 or 0 without one.
globalvar legacyLb
globalvar lbPos
globalvar lbObj
globalvar lbRank
globalvar lbRunCount
globalvar assistedRunCount
# Each row's text, the regular leaderboard's at 1 to 10, the assisted one's at 11 to 20, and
# the legacy one's at 21 to 30, with and without its alignment (Lobby: Load Leaderboard)
globalvar lbRowText
globalvar lbRunText
globalvar lbRunPad
globalvar lbRunInfoText
globalvar timeToBeat
globalvar timeToBeatFormatted

# Checkpoints
globalvar cps
# -1 until Checkpoint: Expand Data has built every CP, about a second in on a long course, so
# nobody counts as being on the final checkpoint. Rules that need the CPs wait for it.
globalvar lastCp = -1
# cpDefaults[i]: [0]cpSize [1]orbSize [2]nextCpSize [3]cpColor [4]nextCpColor [5]the end
# ring's light shaft's color, the colors as indexes of ringColors (cpDefaults[3 + PART],
# PART as ringColorIndex). [9]lobbyCam [6]lobbyAngle [8]lobbyTilt: where the course's lobby
# puts players' cameras, 0 for LOBBY_HEIGHT above CP 0, the horizontal angle they face, and how
# many degrees lower than usual they look, each 0 unless set (Lobby: Load Buttons; from the
# lobby finder, user, 2026-11-29). [7] is the course's own CP colors, compressed, until
# Expand Data unpacks them into the CPs (CP_COLOR_SLOT).
globalvar cpDefaults
# The colors a CP's ring and end ring, and its end ring's light shaft, can be (Checkpoint:
# Load Objects): [0]the Workshop colors [1]their names [2]their <fg> tags, at the same indexes,
# [3]Rainbow Rings' effects. Every Workshop color but Team 1 and Team 2, which change with the
# viewer's team.
globalvar ringColors
macro RING_COLORS = 17
# Past the Workshop colors: Rainbow, the ring red with RAINBOW_BANDS more inside it in the
# rainbow's colors (Rainbow Rings), and Color Cycle, one ring going around the color wheel
# (cpColorOf). Both are a course's default or a lobby pick (user, 2026-11-23).
macro RING_RAINBOW = 15
macro RING_CYCLE = 16
# A light shaft has no Rainbow: its index is None there, no light shaft (user, 2026-11-23),
# named at RING_NONE_NAME. A course, a CP, or a player's lobby pick can be None.
macro RING_NONE = 15
macro RING_NONE_NAME = 18
# The lobby's Course Default: the course's color for the CP (its own, else cpDefaults), which
# players start on (user, 2026-11-23: a lobby pick wins over a CP's own color)
macro RING_COURSE = 17
# Gray: the light shaft a course has unless it changes it (user, 2026-11-23), and where the
# course maker's held ring stood (Resolve Colors)
macro RING_GRAY = 13
# A CP's own colors, past its cpData's slots (Expand Data, the course maker's CP Colors page):
# [CP_COLOR_SLOT + PART] for PART 0 its ring, 1 its end ring, 2 its end ring's light shaft,
# each a ringColors index + 1, or 0 (unset) for the course's (cpDefaults[3 + PART]). The
# slot after is unused.
macro CP_COLOR_SLOT = 27
# Where ringColor has the colors a player sees for the CP they view, after their picks
# (Resolve Colors, ringColorIndex). In the course maker, then which of them it grays (editorHud[7])
# and both as they were (grabColor).
macro CP_SHOWN_AT = 3
macro RAINBOW_BANDS = 6
# Rainbow Rings' effects, only while someone sees a Rainbow ring (effects that show nothing
# still cost frames, 2026-11-19 lab), in ringColors as every global is taken
macro rainbowRings = ringColors[3]
# Effects that show only now and then, made while someone sees them and destroyed after, as
# effects that show nothing still cost frames (2026-11-25 FPS labs: ~25 FPS for these):
# [0] the hint orb, [1] its grapple beam (Hints: Hint Effects), [2] the lobby's eye (Lobby:
# Lobby Eye), [3] and [4] the first course log's HUD texts (Course Maker: Say First Log), [5] the
# sparkles in Grapple/Fireball (aqua) and Fireball (orange) freewalk CPs' start rings and the
# clouds in On ones' (Checkpoint: Freewalk Effects)
globalvar onDemandFx = [null, null, null, null, 0, []]
# Seconds an on-demand effect is kept once nobody sees it, so it isn't remade at every turn
macro FX_KEEP = 5
# Orbs past each checkpoint line's own, as pairs: vect(checkpoint, 0, 0), then the orb
globalvar cpExtraOrbs
# Sizes past cpDefaults, one vect(checkpoint, cpSize, nextCpSize) each; 0 keeps the default
globalvar cpSizes = []
# Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to it
# lands; clearing it there teleports the player to the checkpoint
globalvar cpLandings = []
globalvar cpOrbScratch
# Each size a start ring has (Load Objects), for the freewalk effects
globalvar cpRingSizes
# The goal orb and object effects (Checkpoint: Add Effect Slots): [0] how many slots, one per
# thing the CP with the most of them has, [1] how many of them have a freewalk cloud's cloud,
# [2] true once a CP has a freewalk cloud (Expand Data, the course maker's Object Option)
globalvar effectSlots = [0, 0, false]
# Checkpoint rules: one vect(checkpoint, rules, 0) each, rules adding up CP_FREEWALK and
# CP_WALK (freewalkOf) and the bhops (CP_BHOPS)
globalvar cpRules
# Each checkpoint's other objects, as pairs: vect(checkpoint, value, kind), then where it is.
# Kinds (OBJECT_*): an anti-orb, an anti-grapple orb, or a freewalk cloud. The value is its
# size.
globalvar cpObjects
# A grapple as it's fired (Movement: Grapple Use): where the claw pulls from, and from
# there to where it's aimed
globalvar grappleFrom
globalvar grappleRay


# Hints
# The courses' hint routes, 10 CPs to a block (Hints: Decompress Routes), each a string of
# vectors from hintPack (src/hint-pack.js), 2 symbols a number from hintAlphabetText:
# HINT_BASE of them, numbers in hundredths, less HINT_OFFSET (the script's, kept in step)
globalvar hintData
globalvar hintScratch
#!define hintPack(data) __script__("hint-pack.js")
#!define hintAlphabet(alphabetOnly) __script__("hint-pack.js")
macro HINT_BASE = 496
macro HINT_OFFSET = 1230


# Where a CP's hint is in the hint arrays: in the course maker, a map (Hints: Decompress Routes)
macro hintCp(HINT_CP):
    (hintScratch[HINT_CP] if isEditorOn else HINT_CP)


globalvar hintDecodeIndex
globalvar hintRoutes
globalvar hintTimes
globalvar hintActions
globalvar hintAnchors
# The course's text hints, which its maker wrote in its Edit form on ballkour.com
# (hint-texts.opy, written by tools/course.py): [0] the CPs with one, [1] each one's text,
# its lines already broken, as a HUD text doesn't wrap (Run: Load HUD). Both empty without
# any. One variable, as the script can't declare more than 128.
globalvar hintTexts = [[], []]


# What viewHasHint holds for CP_NUMBER: 2 + its text's place in hintTexts[1] when it has a
# text hint, else whether it has a route (true or false)
macro cpHint(CP_NUMBER):
    (
        hintTexts[0].index(CP_NUMBER) + 2
        if CP_NUMBER in hintTexts[0]
        else len(hintRoutes[hintCp(CP_NUMBER)]) > 1
    )


# The HUD's orange, first as a read of it costs 3 elements there and 5 further on, and it has
# the most. Then the hint actions' colors (an action's kind + 1, Hints: Playback): movement,
# grapple, piledrive, then the shield bounce's (gone, user, 2026-12-20), which old hints still
# hold, drawn as movement, then jump (user, 2026-11-26): the piledrive pure red, as the HUD's red
# (255, 70, 70) it shared read pink beside the movement's violet. Then the HUD's other custom
# colors, read from here as each rgb() written out cost 9 elements. Set here, so in the first
# rule, before any text takes its color.
macro allColors():
    [
        rgb(249, 158, 26),
        Color.VIOLET,
        rgb(255, 210, 0),
        Color.RED,
        Color.VIOLET,
        Color.WHITE,
        Color.LIGHT_VIOLET,
        rgb(0, 223, 176),
        rgb(255, 70, 70)
    ]


globalvar hintColors = allColors()
# The HUD's orange, red, the course maker's violet, and the green (ballkour.com, the wheel's pick)
macro HUD_ORANGE = hintColors[0]
macro HUD_RED = hintColors[8]
macro EDITOR_VIOLET = hintColors[6]
macro HUD_GREEN = hintColors[7]

# Lobby
globalvar lobbyCam
globalvar lobbyArrows
globalvar langPos
globalvar langNames
globalvar lobbyAngle
globalvar lobbyForward
globalvar lobbyUp
globalvar lobbyRight
globalvar lobbyPos
globalvar lobbyStats
# The HUD page's rows in its right column, from 1
globalvar hudRightPos
# The HUD page's boxes (Lobby: Load HUD Page): [0] ballkour.com and the credit, [1] to [5]
# the left column's, [6] to [9] the right column's. Each box's lines' HUD_ numbers, the page
# angle of its first line, where a look at it is measured from across the page, and where
# its text goes
globalvar hudBoxLines
globalvar hudBoxTop
globalvar hudBoxAcross
globalvar hudBoxPos
# The HUD page's texts, which only exist while someone's on it (Lobby: Show HUD Page)
globalvar hudPageTexts
# Whether the HUD page's own texts exist yet, which the main page's texts it borrows wait for
# (Lobby: Show HUD Page)
globalvar isHudPageReady
# The lobby players Pull Back or Release is turning, for the tick it runs
globalvar lobbyPulled
# Made-up rows the HUD shows on the HUD page in place of the scorecard and Top 3s
globalvar hudPageScorecard
globalvar hudPageAllTimeText
globalvar hudPageTopRunsText

# Match
globalvar elapsedTime
globalvar elapsedTimeFormatted
# Color Cycle's color now, an index of ringColors[0] (Checkpoint: Ring Cycle)
globalvar ringCycle
# Color Cycle's color for the end ring's flag, blended between ringCycle's colors (Checkpoint:
# Flag Cycle)
globalvar flagColor
# Match: Fence Breaker's points and count, -1 until it starts and null once it's done
globalvar fenceBreaker = -1
# A blank course's CPs still to place (Course Maker: Blank Course): 2 for the start and the
# finish, 1 for the finish, 0 once placed or for any other course. Every global is taken,
# so it's lbRank, which course maker builds (no leaderboard) never use: 2 elements a read where
# an array slot cost 5, and the course maker reads it ~50 times (2026-11-23). Course maker code
# only: in other builds this is the leaderboard's.
macro blankCps = lbRank
# The editor while their wheel is open (editorPage >= 0), else null: the Controls list grays
# out lines for them (isWheelOpenFor), which read it as one value rather than checking it
# all each time. Synced by Course Maker: Sync Wheel User. Every global is taken, so it's lbPos,
# which course maker builds never use (as blankCps). Course maker code only.
macro wheelEditor = lbPos
# The last CP as placed: a blank course's finish sits on its start until Place End places it,
# so it has none. Next CP and Next Step go nowhere there, grayed out as on the last CP (user,
# 2026-11-21: Next CP finished the run and disqualified it), and the HUD's CP counts read 0
# (user, 2026-11-21: "0/1" with no CPs).
macro placedLastCp = (lastCp - (blankCps > 0)) if isEditorOn else lastCp
# The CPs Reset CP works on: up to the last CP, and in course maker builds the last one too, which
# puts you back on the finish (user, 2026-11-21). Not on a blank course, as before.
macro resetCpEnd = (lastCp + (blankCps == 0)) if isEditorOn else lastCp
# The CPs Freemode toggles on: before the last CP, and in course maker builds the last one too,
# so its orbs and objects can be tried there (user, 2026-11-23). Not on a blank course,
# which stays in Freemode.
macro freemodeCpEnd = (placedLastCp + (blankCps == 0)) if isEditorOn else lastCp

# Course maker (+course-maker)
# The wheel's page (EDITOR_*), or -1 while it's closed, and the option looked at, or -1.
# Course Maker: Load Wheel starts them at -1, so other builds don't spend elements on it.
globalvar editorPage
globalvar editorPick
# The wheel's options for its page, as indexes of editorText, and every label it shows
globalvar editorItems


# The "@0" to "@8" that texts' placeholders are replaced at, in one array (Match: Initialize):
# a Custom String costs 4 elements wherever it's written, a read of this 2 or 3 (2026-11-26
# trim, ~130 in course maker builds). Every global is taken, so it borrows one each build never
# uses: the HUD page's texts in course maker builds (no lobby), the wheel's options in the others.
# One text split up, as each in a list of them costs 5 (2026-12-28 trim). Then the
# leaderboards' colors (rankColor), which course maker builds don't use, and the scorecard's
# (sectionColor), which they do.
macro AT_MARKS_AND_COLORS = "@0`@1`@2`@3`@4`@5`@6`@7`@8`<fgFFFF00FF>`<fgB0C4DEFF>`<fgC46A30FF>`<fgFFFFFFFF>``<fgFF4646FF>`<fgFF80C0FF>`<fgCB87FFFF>`<fg00BEFFFF>`<fg808080FF>".split(
    "`"
)


macro atMark(MARK):
    (hudPageTexts if isEditorOn else editorItems)[MARK]


# A leaderboard rank's color, by its rank: gold, silver, and bronze, then the rest (4), or gray
# without a run (RANK_OPEN)
macro rankColor(RANK):
    atMark(8 + (RANK))


macro RANK_OPEN = 10


# The color of a section of the scorecard (scorecardSectionOf), none for the runners' (Run:
# Update Scorecard)
macro sectionColor(SECTION):
    atMark(13 + (SECTION))


globalvar editorText
# The view when the wheel opened or turned a page, which its options circle: ahead, right,
# and up
globalvar editorDir
globalvar editorRight
globalvar editorUp
# Where the host's eye was and what they aimed at when the wheel opened, for orbs and objects
globalvar editorEye
globalvar editorAim
# The lobby finder's usual spot (LOBBY_HEIGHT above CP 0) and the angle Reset goes back to
# (Lobby Finder: Start). Every global is taken, so they're editorEye and editorDir, which
# only course maker builds use.
macro lobbyFinderSpot = editorEye
macro lobbyFinderAngle = editorDir
# And the lobby as last set (Set, Reset), which Preview shows: editorAim, editorRight, and
# editorUp
macro lobbySetSpot = editorAim
macro lobbySetAngle = editorRight
macro lobbySetTilt = editorUp
# Interact, Primary Fire, and Secondary Fire in the wheel: 1 held, 0 not, -1 held since a pick
# (no pick when let go of)
globalvar editorInteract
# The checkpoint an edit changes, and scratch for building its new data
globalvar editorCp
globalvar editorScratch
# Who uses the course maker: the host, until the wheel's Transfer Control passes it on, and the
# host again as the editor leaves or the host holds the wheel's keys (Course Maker: Give To
# Host, Wheel)
globalvar editorPlayer
# Hint Recorder: Record Route only records while the wheel has it on
globalvar isRecordingHints
# Whether the host is flying in the lobby finder, not in Preview, for its HUD (Lobby Finder: Sync
# Cat)
globalvar isHostLobbyCat
# When a wheel option held down repeats next (Course Maker: Wheel)
globalvar nextHeldPick
# Select's cycle (Course Maker: grabCycle)
globalvar grabCycle
globalvar grabCycleStep
# Where the course maker's live export is (Course Maker: Live Export): 0 until the hints are
# decoded and while it logs the course, LIVE_AGAIN as a CP came in or went out meanwhile (Shift
# CPs), so it logs it all again, and LIVE_ON once it's logged, then each edit
globalvar liveState
macro LIVE_AGAIN = 1
macro LIVE_ON = 2
# The first log, as the match starts (Decompress Routes), whose message is a HUD text
# (Course Maker: Say First Log)
macro LIVE_FIRST = 3
# What the next of each object gets (Course Maker: SET_*)
globalvar editorSettings
# The course maker HUD's counts, [1]CPs with a hint [2]Undo steps [3]Redo steps, worked out on
# the server (Course Maker: Count Steps): counting in the HUD's string showed -2147483648. [0]
# holds hintPack's alphabet until Decompress Routes is done with it (hintAlphabetText), as
# every global is taken.
globalvar editorCounts = [hintAlphabet(1)]
macro hintAlphabetText = editorCounts[0]


# One symbol of a hintPack vector's, as its place in the alphabet. Not K or J for the
# symbol's place: OverPy reads those as the Workshop's global variables (it read every
# symbol from Global K's place, 2026-11-26).
macro hintSymbol(PACKED, SYMBOL_AT):
    hintAlphabetText.strIndex(PACKED.charAt(SYMBOL_AT))


# The vector a string of hintPack's starts with (Hints: Decompress Scratch)
macro unpacked(PACKED):
    (
        vect(hintSymbol(PACKED, 0), hintSymbol(PACKED, 2), hintSymbol(PACKED, 4)) * 0.01
        + vect(hintSymbol(PACKED, 1), hintSymbol(PACKED, 3), hintSymbol(PACKED, 5))
        * (HINT_BASE / 100)
        - vect(HINT_OFFSET, HINT_OFFSET, HINT_OFFSET)
    )


# What the wheel's Grab takes and moves: [0]kind (GRAB_*) [1]its orb's or object's index
# [2]how far from the eye [3]size [4]where it is. Course Maker: Find Grab picks what's nearest the
# aim as the wheel opens, and Grab moves it while it's held.
globalvar editorGrab
# Find Grab's own working: [0]the crosshair's hit, then what it picks (as editorGrab), and
# the rings' sizes, then the candidates' order, then the pick's index. Kept apart, as each
# write to editorGrab or editorPick wakes what reads them (selectlab S1-S4, 2026-11-25).
globalvar pickResult
globalvar pickOrder
# Undo's and Redo's saved states (editorState), the newest last. Each edit saves one to
# editorUndo first (Course Maker: Save Undo) and clears editorRedo.
globalvar editorUndo
globalvar editorRedo
globalvar serverLoadAvg

# Players
globalvar players
globalvar hostPlayerName
globalvar nameplateObjs
globalvar scorecard
# The player whose row Update Scorecard is on
globalvar scorecardPlayer
globalvar scorecardDirty
globalvar scorecardPlayers
globalvar scorecardSorted
globalvar scorecardRow
globalvar scorecardTime
# Whether an assisted run is on the scorecard, whose ground time needs a wider column
globalvar scorecardHasGround
# The Lobby Top 3 (Completion: Record Top Run), assisted runs included, marked, and the
# All-Time Top 3 (Lobby: Load Leaderboard), of the leaderboard or, in Assist Mode, the
# assisted one
globalvar topRuns = []
globalvar topRunsScratch
globalvar topRunsText = ""
globalvar allTimeRunsText = ""
globalvar allTimeAssistedText = ""
# A row of the leaderboards or a Top 3 as it's built, with its rank in lbRank and its run in
# lbObj, [0]name [1]time (Lobby: Load Leaderboard, Run: Load Top 3 Row): its score, which is
# mistakes, or an assisted run's ground time, whether it's an assisted run's, whether no run
# holds it yet, and the Top 3 row. Every global is taken, so they're ones the scorecard and the
# slowest CPs only use within a tick too.
macro lbScore = topRunsScratch
macro isLbAssisted = scorecardHasGround
macro isLbOpen = scorecardTime
macro topRow = scorecardRow

# Spectating
globalvar playerToEnableFreecam
# Where Enable Freecam starts the freecam. It only runs outside course maker builds, which leave
# the course maker's scratch free, so it borrows that (every global is taken).
macro freecamStartPos = editorScratch
globalvar freecamQueue = []

# Translated HUD Text
# Each HUD text's translations are stored here once and shown with _(), instead of written into the HUD text.
# Overwatch reprocesses every HUD text's definition every 5s, and a translated string puts every language
# into it, which took that spike from ~66% to ~90% server load. A stored string can't have {} placeholders,
# so its arguments are @0, @1... markers, filled in with .replace(atMark(0), value) where it's shown.
globalvar ctrlsHudText = []
globalvar freemodeHudText
globalvar practiceModeHudText
globalvar hintsHudText = []
globalvar runHudText
globalvar creditHudText
globalvar counterHudText = []
globalvar splitsHudText = []
globalvar spectatorHudText = []
globalvar completionHudText = []
globalvar topRunsHudText
globalvar allTimeRunsHudText
globalvar lobbyHudText = []
globalvar faqHudText = []


# A line of the Controls list's colors: [0] what goes before its label and [1] before its
# keys, as it is when OK, else grayed out. Kept once, as each of the 12 lines writing its own
# out cost ~15 elements more (2026-12-28 trim). Every global is taken, so it borrows one each
# build never uses, as atMark does: the Lobby Top 3's title in course maker builds, the wheel's
# labels in the others.
macro LINE_COLORS = [["<fg808080FF>", ""], ["", "<fgFFFFFFFF>"]]


macro lineColors(OK):
    (topRunsHudText if isEditorOn else editorText)[OK]


globalvar index 127

# Player
playervar isLoading
playervar isInLobby
playervar nameplate
playervar isTiny

# Lobby
# The page they're on: 1 for the buttons and leaderboard, 2 for Lobby Stats, HUD_PAGE for
# the HUD page, SETTINGS_PAGE for the Settings page, or 0 outside the lobby. -SETTINGS_PAGE
# on the way into the lobby opens it on the Settings page (Lobby: Load).
playervar lobbyPage
playervar lobbyAim
# Where they look on the page: vect(lookDown, pageAcross, langDown), the last only as they
# click (Lobby: Lobby Aim, Select Input)
playervar lobbyLook
# The button they're looking at, from 0 (Lobby: Lobby Aim), and on the HUD page the HUD line
# (HUD_ number, -1 if none), which the page's texts show their arrows from; the next value
# and a box's line while working it out
playervar buttonAim
playervar hudAim
playervar hudAimNext
playervar hudAimLine
# Whether they're being turned back toward the page (Lobby: Pull Back)
playervar isPulledToPage
# The colors they picked in the lobby (Lobby: Select Input), [0]CP ring [1]end ring
# [2]end ring's light shaft, as indexes of ringColors: RING_COURSE, the course's, until
# then, from the start, as Resolve Colors reads them before Player: Joins is done. Then
# [CP_SHOWN_AT] on, the colors they see for the CP they view, in the same order.
playervar ringColor = [RING_COURSE, RING_COURSE, RING_COURSE]
# Their Misc picks on the Settings page (Lobby: Select Input): [0]Reset CP [1]Reset Run,
# true for Press (at once), else Hold, as before. Left unset until then, which reads as Hold.
playervar resetPress

# HUD
# The HUD lines a player turned off on the HUD page: true at each one's HUD_ number. It's
# HUD_LINES long from the moment they join (Player: Joins), so a slice of it is never short.
playervar hudHidden
# The HUD page's right column's rows, with their values, by row (Lobby: Load HUD Rows)
playervar hudRows

# Leaderboard
playervar lbInfoRow
# The leaderboard a player picked in the lobby: 0 for the regular one, 10 for the assisted
# one, or 20 for the legacy one, which is how far along lbRowText and lbRunText its rows are
# (Lobby: Select Input)
playervar lbBoard

# Run
playervar isRunLoaded
playervar isRunLegit
playervar isRunPaused
playervar isRunFinished
playervar isTimerActive
playervar runCurrentCp
# The furthest CP cleared this run, which can be skipped back to without losing legitimacy
playervar runFurthestCp
playervar runTime
playervar runTimeFormatted
playervar runMistakes
# Assist Mode: time on the ground where an unassisted run would have reset (Mistake: Ground Time)
playervar runGroundTime
playervar runGroundTimeFormatted
playervar runFinalTimeFormatted
playervar runFinalMistakes
playervar runCount
playervar isViewingRunCompletionText
playervar viewRunner

# Checkpoints
playervar cpData
# How far above or below its middle a ring still counts, whatever its size: a sphere, a big
# ring also cleared from a roof or the floor under it (user, 2026-12-27). 2.5 m, most rings'
# size, so those work as they did, and no recorded hint clears more than 2 m off its ring.
macro RING_HEIGHT = 2.5


# Whether a spot is in a ring. The size counts as 0 past RING_HEIGHT, where the spot is
# further off than that anyway.
macro isInRing(RING_POINT, RING_MIDDLE, RING_SIZE):
    (
        distance(RING_POINT, RING_MIDDLE)
        <= RING_SIZE * (abs((RING_POINT - RING_MIDDLE).y) <= RING_HEIGHT)
    )


# Whether a spot is in a player's CP's start ring, or its end ring. Every rule that judges a
# run goes through these or isOutsideRings, so they all agree.
macro isInStartRing(player, RING_POINT):
    isInRing(RING_POINT, player.cpData[0], player.cpData[1])


macro isInEndRing(player, RING_POINT):
    isInRing(RING_POINT, player.cpData[7], player.cpData[8])


# Whether a player is in neither ring, the check written once for both, ~20 elements less than
# the two above: cpData[0] with its size in [1], and [7] with its size in [8]. By index, as
# going over the places [0, 7] compiled to Null + True for [1].
macro isOutsideRings(player):
    (
        not [player.cpData[0], player.cpData[7]].any(
            lambda middle, ringAt: isInRing(
                player.getPosition(), middle, player.cpData[7 * ringAt + 1]
            )
        )
    )


# Whether the player is outside their start ring, as of the last checkOffCp()
playervar isOffCp
# Whether a player has left their start ring this attempt: by cpData[12], which leaving it by
# height sets too (Timer: Start Checkpoint Timer), or by distance alone, for the tick before
macro hasLeftStart(player):
    (
        player.cpData[12]
        or distance(player.getPosition(), player.cpData[0]) > player.cpData[1]
    )


# The goal orb or object the ball touches, or 0 (Orb Checkpoint: Touch Object), written every
# tick, so kept off cpData, whose conditions it would wake
playervar touched
# The CP's goal orbs grabbed and grapple orbs grappled this attempt, a bit each by their
# place in cpData[5]. Not in cpData, as every orb's effects read it: each jump or grapple's
# write to cpData made them all update.
playervar usedThings
# Whether their grapple reached fireball before its release (Movement: Grapple Use)
playervar hasFireballed
# Which live times are red, past their best or average: 1 the attempt, 2 the split, 4 the
# pace (Timer: Update Run Format). The HUD reads it, as a text comparing the running times
# themselves is worked out every frame.
playervar timesRed
playervar isCpTimerActive
playervar cpTime
playervar cpTimeFormatted
playervar cpStartMistakes
playervar cpAttempts
playervar cpMistakes
playervar viewCp
# cps[viewCp], which the checkpoint's effects read instead of cps (Load Objects)
playervar viewCpData
# Whether viewCp has a hint, which the hints line reads instead of the hint arrays (cpHint): 0
# or false for none, true for only a route, or 2 + its text's place in hintTexts[1] for a text
# hint, which the hint text reads. Not a player variable of its own, as there's 1 left.
playervar viewHasHint
# Two pairs of start and end rings (Load Objects), so a ring never moves and resizes while
# shown: [0] and [1] each [start position, start size, end position, end size, its CP + 1],
# [2] the pair shown, [3] the viewCp Stage CP Rings waits on, [4] the CP viewCpData holds
# (Show CP Rings)
playervar cpRings

# Splits
playervar splitStart
playervar splitTime
playervar splitTimeFormatted
playervar splitBests
playervar splitTotals
playervar splitClears
playervar splitStatsFormatted
playervar splitDelta
playervar isShowingSplitDelta
playervar splitCpBest
playervar attemptBests
playervar attemptTotals
# Attempt Best/Avg count Practice Mode's clears too, which aren't splits, so attempts keep
# their own count of clears
playervar attemptClears
playervar attemptCpBest
playervar splitDiff
playervar splitResult

# Pace
playervar paceEta
playervar paceEtaFormatted
playervar paceSplit
playervar paceSplitTotal
playervar paceSplitClears

# Hint Playback
playervar isHintOn
playervar isHintAutoOn
playervar isHintAutoOff
playervar isHintPlaying
playervar hintPlayCp
playervar hintKeyframes
playervar hintKeyframeTimes
playervar hintIndex
playervar hintStep
playervar hintTime
playervar hintPos
playervar hintS
playervar hintSpline
playervar hintColor
playervar hintAnchor

# Hint Recording
playervar hintRecording
playervar hintRecordStart
playervar hintRecordTimes
playervar hintRecordActions
playervar hintActionStarts
playervar hintRecordAnchors
playervar hintGrappleAnchor

# Time Formatting
playervar timeToFormat
playervar timeFormatted

# Controls
playervar isViewingCtrlsHud
# The FAQ page being read (1 to FAQ_PAGES), or 0 while it's closed
playervar faqPage
# FAQ: Open turns the pages, so they're counted here
macro FAQ_PAGES = 4
# The languages in #!translations (ballkour.opy), which __languageIndex__ counts from 0
macro LANGUAGES = 14
playervar isInFreemode
# Practice Mode (Controls: Practice Mode): the run waits, paused like in Freemode, while the
# player plays its current CP over and over, which starts again each time it's cleared
playervar isInPracticeMode
# Assist Mode (Controls: Assist Mode): every ability as often as they like, and landing
# anywhere, like Freemode, while the run's CPs still clear. It stays on, through New Run
# too, until it's turned off.
playervar isInAssistMode
# Whether Assist Mode was on for any of the run, which puts it on the assisted leaderboard
# instead, even after it's turned off again
playervar isRunAssisted
playervar scorecardKey
# The player's section of the scorecard (scorecardSectionOf), from 0 at the top
playervar scorecardSection
playervar scorecardSecond
# Ultimate Input / Watch Input: the buttons held (heldButtons) and the ones before, and
# whether that combination's input already ran, so holding it doesn't run it again
playervar ultInputKey
# ultInputKey without Melee's bit (ultInputIs)
playervar ultInputCombo
playervar ultInputLastKey
playervar ultInputDone
playervar watchInputKey
playervar watchInputLastKey
playervar watchInputDone
# Prev./Next CP held: [0] when the hold started, [1] the CP it started from, [2] the CP it's
# reached (cpHoldMoved). Step Route's too (Course Maker: Step Route), with [1] the stops taken.
playervar cpHold


# Prev./Next CP held: after the first CP and a 0.25s wait, CPs go by at CP_HOLD_SPEED a second,
# and that speed doubles every CP_HOLD_DOUBLE seconds held, so nearby CPs come slowly and are
# easy to stop on, while far ones rush by (10 CPs ~1.3s, 20 ~1.6s, 50 ~2s, 100 ~2.35s,
# 250 ~2.8s). The CPs passed by then are the speed summed over the time held.
macro CP_HOLD_SPEED = 2.6
macro CP_HOLD_DOUBLE = 0.33


# How far the hold has gone by now, from when it started ([0]): Prev./Next CP's CPs, Step
# Route's stops
macro cpHoldMoved():
    (
        1
        + floor(
            CP_HOLD_SPEED
            * CP_HOLD_DOUBLE
            / 0.6931
            * (
                2 ** ((getTotalTimeElapsed() - eventPlayer.cpHold[0]) / CP_HOLD_DOUBLE)
                - 1
            )
        )
    )


# Spectating
playervar spectating
playervar firstPersonSpectatingTime
playervar spectateTargets
# The course maker's wheel texts and effects while it's open, the host's (Course Maker: Show Wheel)
playervar editorWheelIds
# Where Freecam's Jetpack Cat was, and its facing, for Wrecking Ball as it's left (Course Maker:
# Freecam)
playervar editorFreecamAt
# Misc.'s Show Nearby CPs (Course Maker: Sync Nearby CPs): the CPs it draws
# (editorNearIdx), each one's [location, size, where its jump lands, end ring size, whether
# that's its own end ring] as drawn (editorNearCps), its ring's, beam's, and own end ring's
# effects and its number's text, four each, null for no own end ring, after 3 slots: where
# it last sorted, the CP it was on (-1 off, NEAR_EDITED after an edit), and the last CP
# (editorNearIds), the drawn CPs to take down (editorNearNext), and the CPs to draw
# (editorNearPick)
# Both start as [] (Course Maker: Load Wheel), as the rule appends to them: appending to an unset
# one made it [0, cp], a CP 0 counted as drawn with no effects, one ahead of editorNearIds,
# so taking a CP down destroyed the one before it and Select switched to CP 0 (lab,
# 2026-11-24: drawn 50, ids 147).
# Globals, as one editor draws them at a time: on the editor as player variables, a
# Transfer Control left the effects (shown to editorPlayer) with the new editor while the
# list stayed with the old one, so the new editor got them twice and they never came down.
# Each read through editorPlayer cost an element more too (2026-11-24). Lobby globals
# course maker builds never use (as blankCps). Course maker code only.
macro editorNearIdx = langPos
macro editorNearCps = langNames
macro editorNearIds = lobbyForward
macro editorNearNext = lobbyUp
macro editorNearPick = lobbyRight
# Sync Nearby CPs' drawn CP to take down this tick, by its place in editorNearIdx
macro editorNearAt = hudRightPos
# Whether the host was in ball form while the wheel was open, which it switches to mech
# (crab) form and back (Course Maker: Wheel): when it last pressed Ability 1 for that, 0 once
# the ball is back (or it never took it)
playervar editorWasBall
# What Grab's HUD lines show, the host's (Course Maker: Sync Grab HUD): [0]size [1]strength, to
# the step shown [2]isLocked [3]addLabel [4]needsReset [5]hasStrength [6]Select's held kind
# [7]the CP ring that goes gray while held (Resolve Colors). Their own copy, as
# reading editorGrab, whose held position changes every tick, rebuilt their strings every
# tick and took the host from ~340 FPS to ~130 (user's video, 2026-11-20).
playervar editorHud
# Select's view as Find Grab last looked ([0]eye [1]facing [2]CP [3]nearby rings drawn),
# which it looks again once that changes (Repeat Mode), and the CP's data, read once a look
# (Find Grab)
playervar pickView
playervar pickCp
# Hold Mode Keys' chords: [0]Ability 2 is a chord's until let go of [1]Secondary Fire stays
# allowed until let go of. Kept off editorGrab (its [21] and [28] until 2026-11-25), as
# writing them every tick woke all that reads editorGrab, and Select idled at 70% rather
# than 50% (selectlab S4, 2026-11-25)
playervar grabHeld
# The run's slowest CPs, for the run completion text (Completion: Load Slowest CPs): during
# the run, each cleared CP's [split, mistakes, ground time] by its number, and at the finish
# the text's rows. Normal builds only.
playervar slowestCps
# The run's ground time when the player got to the CP (Hints: Reset CP Mistakes), for its
# ground time in slowestCps. Normal builds only.
playervar cpStartGroundTime

playervar index 127

# Player
subroutine makeNameplate
subroutine showCpNameplate
subroutine hidePlayer

# Lobby
subroutine loadLobby
subroutine placeLobby
subroutine startLobbyFinder
subroutine leaveLobby
subroutine resumeRun
subroutine showRunInfo
subroutine loadHudRows
# Each course's leaderboard has its own, if it has runs
subroutine loadRunInfo

# Run
subroutine loadTopRow
subroutine newRun
subroutine resetRun
subroutine updateStats
subroutine pauseRun
subroutine startRunTimer

# Checkpoints
subroutine loadCpData
subroutine resolveCpColors
subroutine setCpAbilities
subroutine cpResetPlayer
subroutine resetCpTimer
subroutine stopBall
subroutine checkOffCp
subroutine useTouchedOrb
subroutine cpTips
subroutine faceNextCp

# Splits
subroutine recordSplit
subroutine recordTopRun
subroutine formatSplitResult

# Pace
subroutine loadPace

# Hints
subroutine decompressScratch
subroutine saveHintRoute
subroutine resetCpMistakes

# Course Maker: Save Route saves an undo step too
subroutine saveUndo
# Course Maker: Save Route says Hint Saved itself, a tick before it saves
subroutine sayHintSaved

# Time Formatting
subroutine formatTime

# Controls
subroutine syncCtrlsList
subroutine changeCpInput
subroutine newRunInput
subroutine freemodeInput
# The course maker's Freecam, which leaveEditorFreecam calls from rules before
# course-maker/freecam.opy
subroutine editorFreecam
# A blank course's start, which Player: Joins calls (Course Maker: Blank Course)
subroutine startBlankCourse
subroutine assistModeInput
subroutine practiceModeInput
subroutine lobbyInput
subroutine goToLobby
subroutine hudInput


# Turning Freemode off, Practice Mode on, or a new run leaves the course maker's Freecam first,
# as they'd play the course as the cat (Course Maker: Freecam)
macro leaveEditorFreecam():
    if isEditorOn:
        if eventPlayer.getHero() == Hero.JETPACK_CAT:
            editorFreecam()


# An ability's button back, but not for the course maker's Freecam cat: its own abilities (Purr
# breaks things) stay held back there, its keys only changing its speed (Course Maker: Freecam
# Speed)
macro allowAbility(BUTTON):
    if not (isEditorOn and eventPlayer.getHero() == Hero.JETPACK_CAT):
        eventPlayer.allowButton(BUTTON)


# Spectating
subroutine otherPlayerInput
subroutine crosshairPlayerInput
subroutine toggleSpectator
subroutine enableSpectator
subroutine disableSpectator
subroutine enableFreecam
subroutine swapToJetpackCat
subroutine swapToWreckingBall
subroutine enableFreecamForSpectators
subroutine syncSpectatorCps
subroutine reattachToSpectatingTarget
subroutine enableFirstPersonSpectator


# HUD
# The HUD's lines, numbered in the order the HUD page lists them: ballkour.com at the top,
# then the left column and the right column, each from the top down. A number is the
# line's spot in hudHidden.
macro HUD_SITE = 0
macro HUD_CONTROLS = 1
macro HUD_FAQ = 2
macro HUD_HINTS = 3
# Can't be turned off, as it says the run won't count: its row on the page is struck through
macro HUD_DISQUALIFIED = 4
macro HUD_FREEMODE = 5
macro HUD_SPECTATORS = 6
macro HUD_SPECTATING = 7
macro HUD_FREECAM = 8
macro HUD_DISCONNECTED = 9
macro HUD_SCORECARD = 10
macro HUD_RUNS = 11
macro HUD_ATTEMPTS = 12
macro HUD_CP_MISTAKES = 13
macro HUD_CP = 14
macro HUD_TIME = 15
macro HUD_MISTAKES = 16
macro HUD_SPLIT_CP = 17
macro HUD_ATTEMPT = 18
macro HUD_ATTEMPT_STATS = 19
macro HUD_SPLIT = 20
macro HUD_SPLIT_STATS = 21
macro HUD_PACE = 22
macro HUD_ALL_TIME_TOP = 23
macro HUD_LOBBY_TOP = 24
# The course's credit under ballkour.com, and Assist Mode On under Disqualified, last as they
# were added last
macro HUD_CREDIT = 25
macro HUD_ASSIST = 26
# The speedometer, under Pace
macro HUD_SPEED = 27
# Not a line of the HUD: the small messages about the CP (CP Tips, Piledriving), in the
# middle at the bottom of the HUD page (user, 2026-12-22)
macro HUD_CP_MESSAGES = 28
macro HUD_LINES = 29
# The lobby page that turns them on and off (lobbyPage)
macro HUD_PAGE = 3
# The lobby page with Customize HUD (the HUD page) and the ring colors (Lobby: Load Ring Colors)
macro SETTINGS_PAGE = 4
# The made-up spectator count the HUD shows on the HUD page, so Spectators has a number
macro HUD_PAGE_SPECTATORS = 2


# Whether the build has the lobby's Settings page, and the HUD page it opens: not course maker
# builds, which have no lobby, nor the lobby finder, whose page is only to look at (it only
# uses pages 0 and 1). Everything for them folds out of those builds.
macro hasSettingsPage = not isEditorOn and not isLobbyFinderOn


# Whether the build keeps the scorecard (Run: Update Scorecard): course maker builds too, for
# whoever plays the course while it's made (user, 2026-12-29), but not the lobby finder, which only
# shows a made-up one
macro hasScorecard = not isLobbyFinderOn


# Whether a player is in the lobby: never in the course maker, which has none, and always in the
# lobby finder, so what's only for the course folds out of it
macro inLobby(player):
    (isLobbyFinderOn or not isEditorOn and player.isInLobby)


# Whether a player reads the FAQ, spectates, does so in first person, or flies a disconnected
# freecam, which follows nobody. Only the builds with the Settings page have any of them, so the
# others leave these checks out.
macro isFaqOpen(player):
    (hasSettingsPage and player.faqPage)


macro isSpectating(player):
    (hasSettingsPage and player.spectating[0])


macro isInFirstPerson(player):
    (hasSettingsPage and player.spectating[5])


macro isFreecamDisconnected(player):
    (hasSettingsPage and player.spectating[3])


# The player whose run a player's HUD shows: viewRunner, or without spectating, themselves
macro shownRunner(player):
    (player.viewRunner if hasSettingsPage else player)


# Whether a player set a reset control to Press (resetPress): KIND 0 for Reset CP, 1 for
# Reset Run. Only builds with the Settings page (hasSettingsPage) can, so it's always Hold
# in the others, and everything for Press folds out of them.
macro isResetPress(player, KIND):
    (player.resetPress[KIND] if hasSettingsPage else false)


# Never without the page (hasSettingsPage), so the HUD texts' HUD page checks fold away there
# (~250 elements)
macro isHudPage(player):
    (hasSettingsPage and player.lobbyPage == HUD_PAGE)


# Whether a player is on the HUD page or the Settings page, whose first 3 buttons are Back's
# and others' in place of the main page's (Lobby: Load Buttons). Never without them
# (hasSettingsPage).
macro isLobbySubPage(player):
    (hasSettingsPage and player.lobbyPage >= HUD_PAGE)


# Whether a player has the lobby finder's Preview on (Lobby Finder: Toggle Preview), in a slot of
# editorFreecamAt that it leaves free
macro isInLobbyPreview(player):
    player.editorFreecamAt[2]


# Whether the main page's texts show a player: on it, but in the lobby finder not while its
# Controls list does (Lobby Finder: Controls Input), which is where the buttons are
macro isMainPageShown(player):
    (
        (player.lobbyPage == 1 and not player.isViewingCtrlsHud)
        if isLobbyFinderOn
        else player.lobbyPage == 1
    )


# Whether the main page's texts that are also the HUD page's (Lobby: Load Buttons, Load
# Languages) show a player either page: on the HUD page, only once its own texts exist, so
# its two sides show up together
macro isLobbyPageShown(player):
    (isHudPage(player) and isHudPageReady or isMainPageShown(player))


# Whether the main page's first 3 buttons show a player: those pages, and the Settings page
macro isButtonPageShown(player):
    (hasSettingsPage and player.lobbyPage == SETTINGS_PAGE or isLobbyPageShown(player))


# Whether a player sees the course's HUD: off the lobby, and on the HUD page, so they can see
# what each line they turn off was
macro isCourseHudShown(player):
    (isHudPage(player) or not inLobby(player))


macro isHudLineOn(player, line):
    (not player.hudHidden[line])


# Whether a player gets the small messages about the CP they're on or spectating
# (HUD_CP_MESSAGES). Builds without the HUD page (hasSettingsPage) always show them.
macro isCpMessagesOn(player):
    (isHudLineOn(player, HUD_CP_MESSAGES) if hasSettingsPage else true)


# Who gets the ones about the event player's CP: them and everyone spectating them
macro cpMessageViewers():
    (
        getAllPlayers().filter(
            lambda p: (
                p == eventPlayer or (p.spectating[0] and p.spectating[1] == eventPlayer)
            )
            and isCpMessagesOn(p)
        )
        if hasSettingsPage
        else eventPlayer
    )


# Whether every line that can be turned off is: all but Disqualified
macro areHudLinesAllOff(player):
    (len(player.hudHidden.filter(lambda line: line)) == HUD_LINES - 1)


# Whether the Controls list shows: while Ultimate is held (Controls: HUD Input), apart from
# in the lobby, where its controls are buttons, and the FAQ
macro isViewingCtrlsList(player):
    player.isViewingCtrlsHud


# Who a control's text shows for: who it normally does, or with ALL_CONTROLS, everyone,
# whatever they're doing, apart from in the FAQ
macro controlsVisible(normally):
    (not isFaqOpen(localPlayer) if ALL_CONTROLS else (normally))


# Whether a control picks the text that names its keys. Builds without ALL_CONTROLS compile
# it to just the check.
macro allControlsOr(check):
    (true if ALL_CONTROLS else (check))


# Run
# Freemode or Assist Mode: every ability as often as they like, and no mistakes for landing.
# Always in the lobby finder, whose cat has no CP: a boost counted as a grapple and turned
# Secondary Fire off once let go (Movement: Grapple Use; user, 2026-11-29).
macro isFreePlay(player):
    (isLobbyFinderOn or player.isInFreemode or player.isInAssistMode)


# A CP's grapples (cps[i][2]): how many each attempt gets, 0 for
# none, 1 to 5, or ABILITY_ANY for any number, plus ABILITY_COOLDOWN times the seconds
# (0 to 5) between them (user, 2026-11-23: set in the course maker's Abilities page). Courses from
# the Giga parkour editor count grapples the same way, with no cooldown of their own.
macro ABILITY_ANY = 7
macro ABILITY_COOLDOWN = 8
macro ABILITY_MAX = 5


# Checkpoint rules (cpRules), adding up. Their first bit (1) was fly-through, an end ring
# that cleared in the air too, removed (user, 2026-11-30).
# Freewalk, one option of four (user, 2026-11-26: was Freewalk and Fastball Freewalk), in
# CP_FREEWALK and CP_WALK (freewalkOf): where the ground isn't a Missed Checkpoint (Mistake:
# Missed Checkpoint). A landing still uses up the bhop (Movement: Bhopping).
macro CP_FREEWALK = 2
macro CP_WALK = 4
# CP_FREEWALK alone: at 15+ m/s or while the grapple is out (Grapple/Fireball)
macro FREEWALK_GRAPPLE = 1
# CP_WALK alone: anywhere, unless standing still (On)
macro FREEWALK_ON = 2
# Standing still: under this speed (m/s) with no movement input, on freewalk ground (user,
# 2026-12-27) or back in the start ring (Timer: Restart Checkpoint Timer, Record Route;
# user, 2026-12-28)
macro STILL_SPEED = 1
# How long after a piledrive lands standing still is fine with freewalk On, in seconds, as the
# landing stops the ball: time to roll off again (user, 2026-12-31)
macro PILEDRIVE_GRACE = 1
# The 3D speed (m/s) below which the start ring gives back used grapples (Movement: Reset
# Useless Jump/Grapple/Bhop), and the used orbs with them (Timer: Restart Checkpoint Timer)
macro ABILITY_REFUND_SPEED = 2
# Both: only at 15+ m/s (Fireball)
macro FREEWALK_FIREBALL = 3


# A CP's freewalk from its rules: 0 for Off, or FREEWALK_GRAPPLE, FREEWALK_ON, or
# FREEWALK_FIREBALL
macro freewalkOf(RULES):
    (floor(RULES / CP_FREEWALK) % 4)


# Bhops a CP allows (user, 2026-11-26), past the rules' bits: CP_BHOPS times (bhops + 7) % 8,
# so Ballkour's one bhop is none, and a CP without rules has one. 0 to 5 bhops, 7 any number
# (like ABILITY_ANY).
macro CP_BHOPS = 8


macro bhopsOf(RULES):
    ((floor(RULES / CP_BHOPS) + 1) % 8)


# A rules value with editorScratch's bhops
macro withBhops(RULES):
    (RULES + CP_BHOPS * ((editorScratch + 7) % 8 - floor(RULES / CP_BHOPS)))


# cpObjects' kinds. 1 to 7 were refresh orbs and 8 the jump cloud, gone (user, 2026-11-29:
# their elements); the rest keep their numbers, as courses' data has them.
macro OBJECT_ANTI_ORB = 0
# Kind 9 was a bounce pad's (gone, user, 2026-12-20). A grapple orb (user, 2026-12-20), sky
# blue: the claw fired through it grapples it, which the CP needs like its goal orbs
# (Movement: Grapple Use), and the ball goes through it. 10 was a bot goal orb's (gone,
# user, 2026-11-26), in no course's data since. In the course file its value is its size,
# like an anti-orb's.
macro OBJECT_GRAPPLE_ORB = 10
# An anti-grapple orb, which the ball can't grapple into or through (Movement: Grapple
# Use; user, 2026-11-25). Nothing happens on touching it. In the course file its value is
# its size, like an anti-orb's.
macro OBJECT_ANTI_GRAPPLE = 11
# A checkpoint's things (cps[i][5]) are its goal orbs first, as OBJECT_ORB, then cpObjects'.
# Only in cps: the cps line and cpExtraOrbs hold the orbs. No course's data has it.
macro OBJECT_ORB = 12
# A freewalk cloud, a white cloud (user, 2026-11-26): while the ball is in it, the
# ground is safe like freewalk On's (cpData[26] 3, isGroundAllowed). It isn't used up and
# makes no sound (user, 2026-12-24). In the course file its value is its size, like an
# anti-grapple orb's.
macro OBJECT_FREEWALK_CLOUD = 13
# How far Wrecking Ball's grappling claw reaches, in meters
macro GRAPPLE_RANGE = 20
# In the course file (cpObjects), every object's kind and size are one code, its z:
# (kind + OBJECT_CODE_KINDS * size * OBJECT_SIZE_STEPS) / 100, so a 100 m object (GRAB_SIZE_MAX)
# still fits hintPack's ±1230 (user, 2026-11-27: was kind + 200 * size, capped at 24 m by
# compress()). Its value (y) is its size (Expand Data), which was a bounce pad's strength.
macro OBJECT_CODE_KINDS = 14
macro OBJECT_SIZE_STEPS = 20


# Every mistake also ends an attempt at the CP. Practice Mode's don't count toward the run,
# which is paused. A subroutine, as many rules count mistakes.
def addMistake():
    @Name "Add Mistake"

    eventPlayer.runMistakes += not eventPlayer.isInPracticeMode
    eventPlayer.cpAttempts[eventPlayer.runCurrentCp]++
    eventPlayer.cpMistakes[eventPlayer.runCurrentCp]++


# Whether the player is off their CP, into isOffCp. A subroutine, as each check of the ring
# costs ~28 elements.
def checkOffCp():
    @Name "Check Off CP"

    eventPlayer.isOffCp = not isInStartRing(eventPlayer, eventPlayer.getPosition())


# Reset CP, a pause, or spectating, which are a mistake away from the CP
def mistakeOffCp():
    @Name "Mistake Off CP"

    checkOffCp()
    if eventPlayer.isOffCp:
        addMistake()


# Freemode, Practice Mode, or Assist Mode turned off, which puts the player back on the CP if
# they're away from it: a mistake only in a run that's going, never from Freemode
def resetOffCp():
    @Name "Reset Off CP"

    checkOffCp()
    if eventPlayer.isOffCp:
        if not eventPlayer.isRunPaused and not eventPlayer.isInFreemode:
            addMistake()
        cpResetPlayer()


# Leaderboard
# A run's submission date and video link, for the players who opened it from its row
# (Lobby: Select Input). The course leaderboards use it, so it's defined here.
# Workshop text is uppercase and video links aren't, so it's drawn as overlaid progress bar
# texts, which can show lowercase: OverPy's createCasedProgressBarIwt spreads the letters
# over them. It only takes literal text, which made 3 texts per run, about 170 elements
# a run. Instead run-info.js does the same split while compiling, into
# lbRunInfoText[rank], the 3 layers' strings, which Show Run Info's 3 texts pick from by
# the viewer's open run.
#!define lbRunInfo(rank, date, link) __script__("run-info.js")
# An assisted leaderboard run's, the same way: its rows are lbInfoRow 11 to 20, after the
# regular leaderboard's (Lobby: Load Leaderboard)
#!define assistedLbRunInfo(assistedRank, date, link) __script__("run-info.js")
