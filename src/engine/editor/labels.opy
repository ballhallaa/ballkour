#!mainFile "../../main.opy"
#!rulePrefix "Editor"

# The editor's labels (Label Sources), the L_* index of each, and editorLabel to show one.
# Load Labels (labels-packed.opy) holds them as one string per language, split at run time, which cost ~670 elements fewer than a translated string per
# label (2026-11-23). tools/translations.py writes it from Label Sources and the .po files,
# and tools/format.py checks it's up to date.


# A label in the editor's language (Editor Language), for a HUD text, in-world text or
# message only the editor sees
macro editorLabel(LABEL):
    editorText[LABEL]


# editorText: every option's label, then each page's title, then the HUD's lines
macro L_MISC = 14
# Misc.'s toggle, Off then On
macro L_NEAR_OFF = 129
macro L_CPS = 1
macro L_HINTS_OFF = 2
macro L_HINTS_ON = 3
macro L_CP_ADD = 8
macro L_CP_MOVE = 9
macro L_CP_DELETE = 10
macro L_ABILITIES = 12
# Transfer Control (user, 2026-11-21: Switch Editor sounded like there were several
# editors), and its page's More past WHEEL_SLOTS players, where Smaller Ring and Smaller
# End Ring were
macro L_SWITCH = 15
# Transfer Control grayed out, with nobody else here to take it (Load Wheel Page)
macro L_SWITCH_OFF = 25
macro L_MORE = 17
# The grapple's and shield bounce's names, which their pages' edits say (editLabel), and the
# piledriver's Off, then On
macro L_GRAPPLE = 18
macro L_SHIELD_BOUNCE = 20
macro L_PILEDRIVER_OFF = 22
# How many grapples and shield bounces a CP or the next refresh orb has, and a CP's cooldown
# for them, each with its value as @0 (Load Wheel), and the value for any number. Load Wheel
# takes every label from L_GRAPPLES up for one of these.
macro L_GRAPPLES = 144
macro L_SHIELD_BOUNCES = 145
macro L_COOLDOWN = 146
macro L_UNLIMITED = 147
macro L_ORB_ADD = 24
macro L_END_HERE = 26
macro L_END_DELETE = 27
macro L_CP_START = 28
macro L_CP_END = 29
macro L_HUD = 34
macro L_HUD_WHEEL = 35
# The same on the first page, whose middle does nothing
macro L_HUD_WHEEL_ROOT = 114
# And on the Defaults pages, with Melee's reset (Reset Default)
macro L_HUD_WHEEL_RESET = 7
macro L_HUD_HINTS_OFF = 36
macro L_HUD_HINTS_READY = 37
macro L_HUD_HINTS_RECORDING = 38
macro L_MENU_KEYS = 39
macro L_TOO_MANY_ORBS = 45
macro L_GRAB = 46
macro L_HUD_GRAB = 47
# Grab's size line, and each line with its Reset chord, once it would change something
# (Load HUD)
macro L_HUD_GRAB_SIZE = 143
macro L_HUD_GRAB_RESET = 44
macro L_HUD_GRAB_SIZE_RESET = 51
macro L_UNDO = 48
macro L_REDO = 49
# What an edit's message says, and Undo's and Redo's (Editor: Save Undo, Undo or Redo)
macro L_HINT_SAVED = 50
macro L_CANCELED = 52
macro L_UNDONE = 53
macro L_REDONE = 54
macro L_NOTHING_UNDO = 55
macro L_NOTHING_REDO = 56
# Copy and Paste, Load Wheel's row above Undo and Redo
macro L_COPY = 4
macro L_PASTE = 5
macro L_COPIED = 149
# The Objects page, and the Refresh Orb page's Add (its toggles are the Abilities page's)
macro L_OBJECTS = 62
macro L_ANTI_ORB = 63
# Below L_SET_COLOR, as a wheel option's label from there up shows a value (Load Wheel)
macro L_ANTI_GRAPPLE = 6
macro L_REFRESH = 64
macro L_CLOUD = 65
macro L_PAD = 66
# The freewalk cloud's (OBJECT_FREEWALK_CLOUD), the same way
macro L_WALK_CLOUD = 19
macro L_OBJECT_REMOVE = 67
macro L_REFRESH_ADD = 68
macro L_NO_OBJECTS = 69
# Freewalk's four (user, 2026-11-26), in freewalkOf's order: Off, Grapple/Fireball, On,
# Fireball, so a CP's is L_WALK_OFF + its freewalk
macro L_WALK_OFF = 40
# Fly-through's Off, then On (CP_FLY_THROUGH; user, 2026-11-26), an even number like the
# piledriver's (Checkpoint Option takes the Off one as the label less its last bit)
macro L_FLY_OFF = 70
# Bhops: @0, even so its edits say L_BHOPS + 1, Bhops (grabOrOptionLabel)
macro L_BHOPS = 138
macro L_TOO_MANY_OBJECTS = 72
# Misc.'s Spawn Bot, which places the CP's boop-practice bot spot, and Select's Remove Bot
# (src/engine/bots.opy)
macro L_BOT_SPAWN = 57
macro L_BOT_REMOVE = 58
# The Goal Orb page's Record Goal Orbs, Off then On, and its message on a clear (Record Goal
# Orbs)
macro L_ORB_REC_OFF = 59
macro L_ORBS_RECORDED = 61
# Its Primary Fire toggle's messages, Off then On (Editor: Place Goal Orbs)
macro L_ORB_PLACE_OFF = 30
# Its page's Orb Size, the recorded goal orbs' own (SET_REC_ORB, user, 2026-11-24)
macro L_REC_ORB_SIZE = 92
macro L_NO_REFRESH = 73
macro L_HUD_GRAB_STRENGTH = 74
# The Settings page and its options, in editorSettings order from SET_ORB
macro L_SETTINGS = 75
macro L_SET_ORB = 76
# Defaults: Objects' anti-orb, anti-grapple orb and refresh orb sizes (user, 2026-11-26), past
# the titles as the slots after L_SET_ORB were taken: setOf puts each at its editorSettings
# slot (SET_ANTI_ORB_SIZE on), and as it's past L_TITLES it steps as Orb Size does (setKind).
# The refresh orb's is on its own page (EDITOR_SET_REFRESH), as are the jump cloud's and
# bounce pad's, right after (SET_CLOUD_SIZE, SET_PAD_SIZE), beside their strengths
# (L_SET_ORB + 3 and + 4).
macro L_SET_ANTI_ORB = 98
macro L_SET_CLOUD_SIZE = 101
# Defaults: Objects' Refresh Orb, Jump Cloud and Bounce Pad, which open their pages: their
# nouns (L_NOUNS + 5 to + 7), whose titles are the same labels
macro L_SET_OPENERS = 164
# Defaults: Checkpoints' Grapple, Shield Bounce and Ring Size, which open their pages
# (EDITOR_SET_GRAPPLE on), whose titles are the same labels
macro L_SET_CP_OPENERS = 176
# One per page, in EDITOR_* order
macro L_TITLES = 81
# Export Course (the first page) and its message, in slots the old Orbs page left
macro L_EXPORT = 105
macro L_EXPORTED = 13
# Export Course's page's options, Cancel left and Confirm right (wheelTurn); its title is
# L_TITLES + EDITOR_EXPORT
macro L_CONFIRM = 106
macro L_CANCEL = 107
# Add CP past MAX_CPS
macro L_TOO_MANY_CPS = 108
# The Colors pages' colors (PART as ringColorIndex): L_SET_COLOR for the CP ring, + 1 the
# end ring. Defaults: Colors sets the course's
# (cpDefaults[3 + PART]), CP Colors the CP's own (CP_COLOR_SLOT + PART). The wheel's texts
# take any label from L_SET_COLOR up for a color (Load Wheel), so only labels without @0, or
# never on the wheel, follow.
macro L_SET_COLOR = 109
# A blank course's HUD line, for its start and for its finish, and Export Course before
# they're placed (Blank Course)
macro L_BLANK_START = 172
macro L_BLANK_FINISH = 173
macro L_BLANK_EXPORT = 174
# Who has the editor, for anyone else opening it (Wheel), and as it's passed on (handEditor)
macro L_IS_EDITOR = 150
macro L_NOW_EDITOR = 136
# Set Endpoint on a blank course before its start is placed (Checkpoint Option)
macro L_BLANK_START_FIRST = 158
# CP Start's and CP End's edits by their full names, for messages and Undo (user,
# 2026-11-21). Each sits a page's offset past its label (editLabel): CP Start's Place
# (L_CP_ADD) and Select's Delete CP (L_CP_DELETE), CP End's Move (L_END_HERE) and Select's
# Delete Endpoint (L_END_DELETE).
macro L_CP_ADD_NAME = 113
macro L_CP_DELETE_NAME = 115
macro L_END_MOVE_NAME = 116
macro L_END_DELETE_NAME = 117
# Select's cycle keys (HUD)
macro L_PREVIOUS = 118
macro L_NEXT = 119
# What Select's drop changed, for its message and Undo (editLabel), with L_CP_MOVE's Move
# (user, 2026-11-21: "Placed" for a resize made no sense). Each names what was dropped as
# @0 (user, 2026-11-22: "Move (CP 5)" didn't say what moved): L_NOUNS + grabNoun.
macro L_RESIZE = 120
macro L_CHANGE_STRENGTH = 121
macro L_MOVE_RESIZE = 122
macro L_NOUNS = 159
# An Undo step's label also holds the CP it was made on, and what a drop moved, as label +
# UNDO_CP * CP + UNDO_NOUN * grabNoun, which Undo or Redo's message shows (user, 2026-11-21:
# "Place (CP 89)"). At most ~11.3 million (a freewalk cloud's noun, 11), under 2^24,
# so it stays exact.
macro UNDO_CP = 1000
macro UNDO_NOUN = 1000000
# What Select's drop changed since it was picked up ([22] onward, Wheel)
macro grabMoved = distance(editorGrab[4], editorGrab[22]) > 0.01
macro grabResized = abs(editorGrab[3] - editorGrab[23]) > 0.02
macro grabRestrengthened = abs(editorGrab[8] - editorGrab[24]) > 0.02
# The closed wheel's key lines (Load HUD): one chord, a chord for two options (Select's
# cycle), and Grab's Place and Discard
macro L_HUD_KEY_ONE = 151
macro L_HUD_KEY_SPLIT = 32
macro L_HUD_GRAB_PLACE = 142
# Lock's label each way
macro L_LOCK = 123
# Reload's label while Select holds something: Done after an add, Discard otherwise
macro L_DONE = 140
macro L_DISCARD = 141
macro L_UNLOCK = 124
# Why a grayed-out option does nothing (Choose; user, 2026-11-21): Transfer Control with
# nobody else here, and Place End on the last CP
macro L_NO_OTHERS = 125
macro L_LAST_CP_END = 126
# Interact + Melee's line for a ring sharing its spot (Grab): This Ring Only, then Both
# Rings (Sync Grab HUD's [9] - 1)
macro L_RING_ONLY = 152
# The Defaults and Checkpoints pages' Colors, and the titles of the pages it opens, from
# EDITOR_SET_COLORS on (the titles past L_TITLES were taken)
macro L_COLORS = 154
macro L_COLOR_TITLES = 155
# Every 30 minutes, to export (Export Reminder): Big Message, then its Small Message, past
# the rest as L_NOUNS + 11 is the freewalk cloud's noun
macro L_EXPORT_REMINDER = 180
# Then the match's elapsed time under it, so the editor knows how long the server has run
# (user, 2026-11-26)
macro L_EXPORT_ELAPSED = 179


# Every label at its index (L_*), where tools/translations.py reads them to write Load Labels.
# Never compiled in (its conditions can't both hold), but OverPy still keeps each _() in the
# .po files, which is what translators see. tools/format.py checks each "# index name"
# against the macros, so a label out of place stops the format.
rule "Label Sources":
    @Condition isEditorOn == true
    @Condition isEditorOn == false

    editorText = [
        null,  # 0 unused
        _("Checkpoints"),  # 1 L_CPS
        _("Record Hints: Off"),  # 2 L_HINTS_OFF
        _("Record Hints: On"),  # 3 L_HINTS_ON
        # The wheel's Copy and Paste, above Undo and Redo (user, 2026-11-26)
        _("Copy"),  # 4 L_COPY
        _("Paste"),  # 5 L_PASTE
        _("Add Anti-Grapple Orb"),  # 6 L_ANTI_GRAPPLE
        # On the Defaults pages, with Melee's reset (user, 2026-11-23). Slot 7 was Clear This
        # CP's DEDs, gone with Select's Remove DED.
        _("Pick: @0 | Back: Middle Option | Reset: @1"),  # 7 L_HUD_WHEEL_RESET
        # CP Start's and CP End's options are short verbs, as the page's title names the
        # point (user, 2026-11-21)
        _("Place"),  # 8 L_CP_ADD
        _("Move @0"),  # 9 L_CP_MOVE
        _("Delete"),  # 10 L_CP_DELETE
        null,  # 11 unused
        _("Abilities"),  # 12 L_ABILITIES
        _("Course exported"),  # 13 L_EXPORTED
        _("Misc."),  # 14 L_MISC
        _("Transfer Control"),  # 15 L_SWITCH
        null,  # 16 unused
        _("More"),  # 17 L_MORE
        _("Grapple"),  # 18 L_GRAPPLE
        _("Add Freewalk Cloud"),  # 19 L_WALK_CLOUD
        _("Shield Bounce"),  # 20 L_SHIELD_BOUNCE
        null,  # 21 unused
        _("Piledriver: Off"),  # 22 L_PILEDRIVER_OFF
        _("Piledriver: On"),  # 23 L_PILEDRIVER_OFF + 1
        _("Add Goal Orb"),  # 24 L_ORB_ADD
        _("Transfer Control"),  # 25 L_SWITCH_OFF
        null,  # 26 L_END_HERE
        null,  # 27 L_END_DELETE
        _("Place Start"),  # 28 L_CP_START
        _("Place End"),  # 29 L_CP_END
        _("Placing Goal Orbs: Off"),  # 30 L_ORB_PLACE_OFF
        _("Placing Goal Orbs: On"),  # 31 L_ORB_PLACE_OFF + 1
        _("@0 + @1 / @2: @3 / @4"),  # 32 L_HUD_KEY_SPLIT
        null,  # 33 unused
        _("Hints: @0/@1 (Recorder: @2)"),  # 34 L_HUD
        _("Pick: @0 | Back: Middle Option"),  # 35 L_HUD_WHEEL
        _("Off"),  # 36 L_HUD_HINTS_OFF
        _("Ready"),  # 37 L_HUD_HINTS_READY
        _("<fgFF4646FF>Active</fg>"),  # 38 L_HUD_HINTS_RECORDING
        _("Editor: <fgFFFFFFFF>@0 (Hold) + @1</fg>"),  # 39 L_MENU_KEYS
        _("Freewalk: Off"),  # 40 L_WALK_OFF
        _("Freewalk: Grapple/Fireball"),  # 41 L_WALK_OFF + FREEWALK_GRAPPLE
        _("Freewalk: On"),  # 42 L_WALK_OFF + FREEWALK_ON
        _("Freewalk: Fireball"),  # 43 L_WALK_OFF + FREEWALK_FIREBALL
        # Grab's lines with their Reset chord on them, the line it resets (user, 2026-11-22)
        _("@2 + @0 / @1: Closer / Farther (Reset: @3 + @0)"),  # 44 L_HUD_GRAB_RESET
        _("Goal orb limit reached"),  # 45 L_TOO_MANY_ORBS
        _("Select"),  # 46 L_GRAB
        # Grab's keys, a line each, as a text shows at most 4 key icons
        # Crouch held edits (isEditing): the fires move it, with Jump its size, with Melee its
        # strength
        _("@2 + @0 / @1: Closer / Farther"),  # 47 L_HUD_GRAB
        _("Undo"),  # 48 L_UNDO
        _("Redo"),  # 49 L_REDO
        _("Hint Saved"),  # 50 L_HINT_SAVED
        _(
            "@2 + @4 + @0 / @1: Smaller / Bigger (@3, Reset: @5 + @4)"
        ),  # 51 L_HUD_GRAB_SIZE_RESET
        _("Canceled"),  # 52 L_CANCELED
        _("Undo: @0"),  # 53 L_UNDONE
        _("Redo: @0"),  # 54 L_REDONE
        _("Nothing to undo"),  # 55 L_NOTHING_UNDO
        _("Nothing to redo"),  # 56 L_NOTHING_REDO
        _("Spawn Bot"),  # 57 L_BOT_SPAWN
        _("Remove Bot"),  # 58 L_BOT_REMOVE
        _("Record Goal Orbs: Off"),  # 59 L_ORB_REC_OFF
        _("Record Goal Orbs: On"),  # 60 L_ORB_REC_OFF + 1
        _("Goal Orbs Recorded"),  # 61 L_ORBS_RECORDED
        _("Objects"),  # 62 L_OBJECTS
        _("Add Anti-Orb"),  # 63 L_ANTI_ORB
        # The Objects page's option opens the Refresh Orb page, but reads like its siblings, and
        # it's the add's label (Undo, messages); on its page, the option that adds is Place
        # (user, 2026-11-20)
        _("Add Refresh Orb"),  # 64 L_REFRESH
        _("Add Jump Cloud"),  # 65 L_CLOUD
        _("Add Bounce Pad"),  # 66 L_PAD
        _("Remove Object"),  # 67 L_OBJECT_REMOVE
        _("Place"),  # 68 L_REFRESH_ADD
        _("This CP has no objects"),  # 69 L_NO_OBJECTS
        _("Fly-Through: Off"),  # 70 L_FLY_OFF
        _("Fly-Through: On"),  # 71 L_FLY_OFF + 1
        _("Object limit reached"),  # 72 L_TOO_MANY_OBJECTS
        _("Pick an ability first"),  # 73 L_NO_REFRESH
        _("@2 + @7 + @0 / @1: Weaker / Stronger (@8)"),  # 74 L_HUD_GRAB_STRENGTH
        _("Defaults"),  # 75 L_SETTINGS
        # The goal orbs' (user, 2026-11-26: was Orb Size, for every orb; + Size, 2026-11-27)
        _("Goal Orb Size: @0"),  # 76 L_SET_ORB
        _("CP Ring: @0"),  # 77 L_SET_ORB + 1
        _("End Ring: @0"),  # 78 L_SET_ORB + 2
        # On the jump cloud's and bounce pad's pages, whose titles say which
        _("Strength: @0"),  # 79 L_SET_ORB + 3
        _("Strength: @0"),  # 80 L_SET_ORB + 4
        _("Editor | CP @0"),  # 81 L_TITLES + EDITOR_ROOT
        _("Goal Orb"),  # 82 L_TITLES + EDITOR_GOAL_ORBS
        _("CP @0 of @1"),  # 83 L_TITLES + EDITOR_CPS
        null,  # 84 unused
        _("CP @0 Abilities"),  # 85 L_TITLES + EDITOR_ABILITIES
        _("CP @0 Objects"),  # 86 L_TITLES + EDITOR_OBJECTS
        _("Refresh Orb"),  # 87 L_TITLES + EDITOR_REFRESH
        null,  # 88 unused
        _("Defaults for New Ones"),  # 89 L_TITLES + EDITOR_SETTINGS
        null,  # 90 unused
        _("Export Course?"),  # 91 L_TITLES + EDITOR_EXPORT
        _("Orb Size: @0"),  # 92 L_REC_ORB_SIZE
        _("Misc. | CP @0"),  # 93 L_TITLES + EDITOR_MISC
        _("CP @0 Grapple"),  # 94 L_TITLES + EDITOR_GRAPPLE
        _("CP @0 Shield Bounce"),  # 95 L_TITLES + EDITOR_SHIELD
        _("Defaults: Objects"),  # 96 L_TITLES + EDITOR_SET_OBJECTS
        _("Defaults: Checkpoints"),  # 97 L_TITLES + EDITOR_SET_CPS
        _("Anti-Orb Size: @0"),  # 98 L_SET_ANTI_ORB
        _("Anti-Grapple Orb Size: @0"),  # 99 L_SET_ANTI_ORB + 1
        # The refresh orb's, jump cloud's and bounce pad's, on their own pages
        _("Size: @0"),  # 100 L_SET_ANTI_ORB + 2
        _("Size: @0"),  # 101 L_SET_CLOUD_SIZE
        _("Size: @0"),  # 102 L_SET_CLOUD_SIZE + 1
        null,  # 103 unused
        null,  # 104 unused
        _("Export Course"),  # 105 L_EXPORT
        _("Confirm"),  # 106 L_CONFIRM
        _("Cancel"),  # 107 L_CANCEL
        _("A course can have up to 250 CPs"),  # 108 L_TOO_MANY_CPS
        _("CP Ring Color: @0"),  # 109 L_SET_COLOR
        _("End Ring Color: @0"),  # 110 L_SET_COLOR + 1
        # The light shafts' were here, gone with them (2026-11-26)
        null,  # 111 unused
        null,  # 112 unused
        # Place needs no more, as there's one (user, 2026-11-21)
        _("Place"),  # 113 L_CP_ADD_NAME
        _("Pick: @0"),  # 114 L_HUD_WHEEL_ROOT
        _("Delete CP"),  # 115 L_CP_DELETE_NAME
        _("Move Endpoint"),  # 116 L_END_MOVE_NAME
        _("Delete Endpoint"),  # 117 L_END_DELETE_NAME
        _("Previous"),  # 118 L_PREVIOUS
        _("Next"),  # 119 L_NEXT
        _("Resize @0"),  # 120 L_RESIZE
        _("Change @0 Strength"),  # 121 L_CHANGE_STRENGTH
        _("Move & Resize @0"),  # 122 L_MOVE_RESIZE
        _("Lock Location"),  # 123 L_LOCK
        _("Unlock Location"),  # 124 L_UNLOCK
        _("No other players here"),  # 125 L_NO_OTHERS
        _("Cannot place end ring on last CP"),  # 126 L_LAST_CP_END
        null,  # 127 unused
        null,  # 128 unused
        _("Show Nearby CPs: Off"),  # 129 L_NEAR_OFF
        _("Show Nearby CPs: On"),  # 130 L_NEAR_OFF + 1
        null,  # 131 unused
        null,  # 132 unused
        null,  # 133 unused
        null,  # 134 unused
        null,  # 135 unused
        _("@0 is now editing"),  # 136 L_NOW_EDITOR
        null,  # 137 unused
        # The CP's bhops with their number, on the Abilities page and Defaults: Checkpoints
        # (Load Wheel takes every label from L_BHOPS up for an ability), then the name its
        # edits say (grabOrOptionLabel)
        _("Bhops: @0"),  # 138 L_BHOPS
        _("Bhops"),  # 139 L_BHOPS + 1
        _("Done"),  # 140 L_DONE
        _("Discard"),  # 141 L_DISCARD
        # Place first, then Discard, Done or Cancel (user, 2026-11-22)
        _("@0: Place | @0 + @1: @2"),  # 142 L_HUD_GRAB_PLACE
        _("@2 + @4 + @0 / @1: Smaller / Bigger (@3)"),  # 143 L_HUD_GRAB_SIZE
        # The Abilities pages' and Refresh Orb page's values (Load Wheel), and any number's
        _("Grapples: @0"),  # 144 L_GRAPPLES
        _("Shield Bounces: @0"),  # 145 L_SHIELD_BOUNCES
        _("Cooldown: @0s"),  # 146 L_COOLDOWN
        _("Unlimited"),  # 147 L_UNLIMITED
        # The Defaults page's cooldowns were here, now on their own pages as Cooldown
        # Copy's Melee + Reload, with how many it copied (Repeat Mode): one, then more
        _("Copied @0 Object"),  # 148 L_COPIED - 1
        _("Copied @0 Objects"),  # 149 L_COPIED
        # Never on the wheel, so past the ability labels (L_GRAPPLES) is fine
        _("@0 is editing"),  # 150 L_IS_EDITOR
        _("@0 + @1: @2"),  # 151 L_HUD_KEY_ONE
        # Interact + Melee's line while Select holds a ring that shares its spot: what
        # it switches to (user, 2026-11-23)
        _("This Ring Only"),  # 152 L_RING_ONLY
        _("Both Rings"),  # 153 L_RING_ONLY + 1
        # The Colors pages: their option, then their titles (user, 2026-11-23)
        _("Colors"),  # 154 L_COLORS
        _("Defaults: Colors"),  # 155 L_COLOR_TITLES
        _("CP @0 Colors"),  # 156 L_COLOR_TITLES + 1
        # Never on the wheel, so past the ability labels (L_GRAPPLES) is fine
        _("Record Goal Orbs"),  # 157 L_COLOR_TITLES + 2
        _("Place your start first (Place Start)"),  # 158 L_BLANK_START_FIRST
        # What Select drops (grabNoun), past the rest as there's one for each kind of
        # object (user, 2026-11-23: bot goal orbs)
        _("CP Ring"),  # 159 L_NOUNS
        _("End Ring"),  # 160 L_NOUNS + 1
        _("Bot"),  # 161 L_NOUNS + 2
        _("Goal Orb"),  # 162 L_NOUNS + 3
        _("Anti-Orb"),  # 163 L_NOUNS + 4
        _("Refresh Orb"),  # 164 L_NOUNS + 5
        _("Jump Cloud"),  # 165 L_NOUNS + 6
        _("Bounce Pad"),  # 166 L_NOUNS + 7
        null,  # 167 unused
        _("Anti-Grapple Orb"),  # 168 L_NOUNS + 9
        null,  # 169 unused
        # The freewalk cloud's noun, at its grabNoun (its kind, 13, puts it 11 past L_NOUNS)
        _("Freewalk Cloud"),  # 170 L_NOUNS + 11
        null,  # 171 unused
        # A blank course's HUD lines, never on the wheel
        _(
            "New course: <fgFFFFFFFF>Checkpoints > Place Start</fg>"
        ),  # 172 L_BLANK_START
        _("Then <fgFFFFFFFF>Place End</fg>"),  # 173 L_BLANK_FINISH
        _("Place a start and finish first"),  # 174 L_BLANK_EXPORT
        null,  # 175 unused
        # Defaults: Checkpoints' pages (user, 2026-11-26), their openers and titles
        _("Grapple"),  # 176 L_SET_CP_OPENERS
        _("Shield Bounce"),  # 177 L_SET_CP_OPENERS + 1
        _("Ring Size"),  # 178 L_SET_CP_OPENERS + 2
        _("Elapsed Time: @0"),  # 179 L_EXPORT_ELAPSED
        # Export Reminder's HUD texts: its header, its subheader, then the key that closes it
        _("REMEMBER TO EXPORT!"),  # 180 L_EXPORT_REMINDER
        _("OW SERVERS AUTO CLOSE AFTER A WHILE"),  # 181 L_EXPORT_REMINDER + 1
        _("Close: @0")  # 182 L_EXPORT_REMINDER + 2
    ]
