# The custom game settings every course shares: see courses/<course>/<course>.opy for what differs.
# Every player is on team 1, the only team with slots. The engine says PLAYER_TEAM, as black
# can't read OverPy's Team.1, and TEAM_NUMBER for text. A course of the course maker's can start on
# team 2, the map's other spawn, by defining these three again (tools/course_maker.py --team 2).
#!define PLAYER_TEAM Team.1
#!define TEAM_NUMBER 1
#!define TEAM_SLOTS "team1Slots": 12, "team2Slots": 0
# The control point a course on a Control map is on (its game mode entry's Limit Valid
# Control Points: 1 first, 2 second, 3 third), which Export Course logs so an import keeps
# it. 0 on every other map. A course on one defines it again (tools/course_maker.py --point).
#!define CONTROL_POINT 0
# The lines that say who made the course in the course maker's log (Live Export), "m <who> <name>":
# who is ballkour.com's token for someone tagged there, as digits, or - for no tag. Here it's
# one line with everyone, and ballkour.com's course maker codes define it again, with a line each.
#!define MAKER_LINES ["m - {}".format(COURSE_AUTHOR)]
# Text arguments go in without quotes, as #!define swaps them into the strings below.
# GAMEMODE is the course's game mode entry: "skirmish" with its map, or "practiceRange".
# Every entry turns perks off ("enablePerks": false): Overwatch keeps that per mode, not in
# "general". The Practice Range's also turns off its training bots and partner.
# Each course file also sets GRAPPLE_COOLDOWN, the grapple's cooldown in %, and COURSE_ID and
# COURSE_NAME (in quotes), which the course maker and the lobby finder log too, before this macro.
#!define gameSettings(DESCRIPTION, GAMEMODE) { \
    "main": { \
        "description": DESCRIPTION, \
        "modeName": "Ball Parkour ● ballkour.com" \
    }, \
    "lobby": { \
        "allowPlayersInQueue": true, \
        "mapRotation": "paused", \
        "enableMatchVoiceChat": true, \
        "spectatorSlots": 12, \
        TEAM_SLOTS, \
        "returnToLobby": "never", \
        "swapTeamsAfterMatch": false \
    }, \
    "gamemodes": { \
        GAMEMODE, \
        "general": { \
            "heroLimit": "off" \
        } \
    }, \
    "heroes": { \
        "allTeams": { \
            "wreckingBall": { \
                "ability2Cooldown%": 0, \
                "secondaryFireCooldown%": GRAPPLE_COOLDOWN, \
                "ability3Cooldown%": 0, \
                "enableUlt": false, \
                "passiveUltGen%": 0, \
                "combatUltGen%": 0 \
            }, \
            "jetpackCat": { \
                "enablePassiveUnlimitedFuel": true, \
                "enableAbility1": false, \
                "enableAbility2": false \
            }, \
            "enabledHeroes": [ \
                "wreckingBall" \
            ], \
            "general": { \
                "enableInfiniteAmmo": true, \
                "passiveUltGen%": 0, \
                "combatUltGen%": 0 \
            } \
        } \
    } \
}
# Ballkour's courses: their number and name, who made them, and where their newest version is:
# no Workshop code, as Get code makes it, on the course's page (ballkour.com/courses/<n>).
# COURSE_AUTHOR has to come before it in the course file.
#!define courseSettings(GAMEMODE) gameSettings( \
    f"Course {COURSE_ID} ● {COURSE_NAME} \nBy {COURSE_AUTHOR} \n\nv{VERSION} \nLatest version @ ballkour.com/courses/{COURSE_ID}", \
    GAMEMODE \
)
# Courses made with the course maker (tools/course_maker.py import): their name and who made them.
# They have no number or page until they're published on ballkour.com, so they say [WIP] in its
# place, and not where their latest version is. In square brackets, as Overwatch has tags of its
# own in <>. ballkour.com reads the name back from here (parseCode in its course-maker/import.js).
# COURSE_AUTHOR has to come before it in the course file.
#!define editorCourseSettings(GAMEMODE) gameSettings( \
    f"Course [WIP] ● {COURSE_NAME} \nBy {COURSE_AUTHOR} \n\nv{VERSION}", \
    GAMEMODE \
)
