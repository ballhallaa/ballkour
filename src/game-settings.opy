# The custom game settings every course shares: see courses/<course>/<course>.opy for what differs.
# Every player is on team 1, the only team with slots. The engine says PLAYER_TEAM, as black
# can't read OverPy's Team.1, and TEAM_NUMBER for text. A course of the editor's can start on
# team 2, the map's other spawn, by defining these three again (tools/editor.py --team 2).
#!define PLAYER_TEAM Team.1
#!define TEAM_NUMBER 1
#!define TEAM_SLOTS "team1Slots": 12, "team2Slots": 0
# 1 in builds with boop-practice bots (src/engine/bots.opy): every editor build, and a course
# with a bot spot, which tools/editor.py import marks (BOTS_LINES). They take the Spawn More
# Dummy Bots extension, whose 2 extension points the lobby only has with a player slot less:
# 11, not 12 (user, 2026-11-22). Those lines define this and TEAM_SLOTS again.
#!define BOTS 0
# Text arguments go in without quotes, as #!define swaps them into the strings below.
# GAMEMODE is the course's game mode entry: "skirmish" with its map, or "practiceRange".
# Every entry turns perks off ("enablePerks": false): Overwatch keeps that per mode, not in
# "general". The Practice Range's also turns off its training bots and partner.
# Each course file also sets GRAPPLE_COOLDOWN, the grapple's cooldown in %, and COURSE_ID and
# COURSE_NAME (in quotes), which Match: Source Code logs too, before this macro.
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
# Ballkour's courses: their number and name, and who made them. Courses 1–5 also list their
# Beta code, the only one they list for now (#954). The rest have none, as ballkour.com's
# Get code makes it. COURSE_AUTHOR has to come before either in the course file.
#!define courseSettings(GAMEMODE) gameSettings( \
    f"Course {COURSE_ID} ● {COURSE_NAME} \nBy {COURSE_AUTHOR} \n\nv{VERSION}", \
    GAMEMODE \
)
#!define betaCourseSettings(BETA_CODE, GAMEMODE) gameSettings( \
    f"Course {COURSE_ID} ● {COURSE_NAME} \nBy {COURSE_AUTHOR} \n\nv{VERSION} \n\nBeta Code: BETA_CODE", \
    GAMEMODE \
)
# Courses made with the editor (tools/editor.py import): their name, who made them, and
# their code. COURSE_AUTHOR has to come before it in the course file.
#!define editorCourseSettings(CODE, GAMEMODE) gameSettings( \
    f"{COURSE_NAME} \nBy {COURSE_AUTHOR} \n\nv{VERSION} \n\nCode: CODE", \
    GAMEMODE \
)
