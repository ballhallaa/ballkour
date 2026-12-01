#!mainFile "13-neon-junction.opy"
# 1 once a checkpoint has other objects (cpObjects) or rules (cpRules:
# freewalk, bhops), which Expand Data then reads (HAS_OBJECTS, HAS_FREEWALK); tools/editor.py
# sets them
#!define CP_OBJECTS 0
#!define FREEWALK 1


rule "Checkpoints":
    # Ported from Senimar's course, made in the Giga parkour editor (rev 7). Any number of bhops on
    # every checkpoint (cpRules), as in the editor.
    # cpDefaults[i]: [0]cpSize [1]orbSize [2]nextCpSize [3]cpColor [4]nextCpColor [5]the end
    # ring's light shaft's color, the colors as indexes of ringColors (0 white, 13 gray, 15
    # Rainbow, None for the light shaft, 16 Color Cycle; Checkpoint: Load Objects)
    cpDefaults = []
    cpDefaults[0] = 2.4
    cpDefaults[1] = 1
    cpDefaults[2] = 2.4
    cpDefaults[3] = 0
    cpDefaults[4] = 16
    cpDefaults[5] = 13
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, isShieldBounceAllowed, isPiledriverAllowed), and its orb
    # location, or vect(0, 0, 0) without an orb. grapples is how many grapples each attempt
    # gets: 0 for none, 7 for any number. The final checkpoint only has its location.
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(-46.94, 6.58, 236.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(-44.72, 9.26, 226.32), vect(0, 0, 0), vect(0, 0, 0),
            vect(-41.72, 9.26, 247.64), vect(1, 0, 1), vect(0, 0, 0),
            vect(-42.21, 15.35, 246.95), vect(0, 0, 1), vect(0, 0, 0),
            vect(-65.55, 3.39, 246.77), vect(0, 0, 1), vect(0, 0, 0),
            vect(-65.08, 9.17, 251.27), vect(1, 0, 1), vect(0, 0, 0),
            vect(-28.55, 1.74, 252.84), vect(1, 0, 1), vect(0, 0, 0),
            vect(9.77, 4.7, 254.4), vect(1, 0, 1), vect(0, 0, 0),
            vect(-15.68, 8.17, 220.78), vect(1, 0, 1), vect(0, 0, 0),
            vect(9.67, 13.17, 266.18), vect(0, 0, 0), vect(0, 0, 0),
            vect(17.07, 6.96, 259.3), vect(0, 0, 1), vect(0, 0, 0),
            vect(22.15, 4.89, 251.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(15.08, 5.27, 242.88), vect(1, 0, 1), vect(0, 0, 0),
            vect(-36.3, 15.27, 245.65), vect(0, 0, 1), vect(0, 0, 0),
            vect(-22.25, 4.87, 232.24), vect(0, 0, 1), vect(0, 0, 0),
            vect(-18, 8.49, 221.51), vect(1, 0, 1), vect(0, 0, 0),
            vect(10.15, 13.07, 266.6), vect(0, 0, 0), vect(0, 0, 0),
            vect(37.93, 1.25, 276.47), vect(0, 0, 1), vect(0, 0, 0),
            vect(31.89, 7.79, 287.38), vect(0, 0, 1), vect(0, 0, 0),
            vect(32.11, 1.22, 270.5), vect(0, 0, 1), vect(0, 0, 0),
            vect(32.54, 6.04, 268.13), vect(0, 0, 1), vect(0, 0, 0),
            vect(43.53, 6.54, 279.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(33.48, 7.79, 287.72), vect(0, 0, 1), vect(0, 0, 0),
            vect(34.9, 0.07, 297.56), vect(0, 0, 1), vect(0, 0, 0),
            vect(43.24, 6.24, 301.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(31.66, 7.95, 294.96), vect(0, 0, 1), vect(0, 0, 0),
            vect(18.21, 6.15, 305.1), vect(0, 0, 1), vect(0, 0, 0),
            vect(16.18, 2, 331.78), vect(2, 0, 1), vect(0, 0, 0),
            vect(31.51, 6.45, 267.55), vect(2, 0, 1), vect(0, 0, 0),
            vect(-36.24, 15.27, 246.1), vect(1, 0, 1), vect(0, 0, 0),
            vect(9.9, 12.93, 266.87), vect(1, 0, 1), vect(0, 0, 0),
            vect(2.05, 8.36, 320.87), vect(1, 0, 1), vect(0, 0, 0),
            vect(-16.63, 7.33, 358.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(-5.81, 11.02, 351.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(4.39, 8.26, 363.06), vect(1, 0, 1), vect(0, 0, 0),
            vect(-7.91, 8.55, 370.42), vect(1, 0, 1), vect(0, 0, 0),
            vect(-7.31, 6.75, 401.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(-14.92, 4.52, 387.78), vect(1, 0, 1), vect(0, 0, 0),
            vect(-31.48, 5.55, 374.41), vect(0, 0, 1), vect(0, 0, 0),
            vect(-21.03, 9.13, 374.48), vect(0, 0, 1), vect(0, 0, 0),
            vect(-15.89, 7.27, 358.85), vect(1, 0, 1), vect(0, 0, 0),
            vect(0.36, 3.77, 337.04), vect(4, 0, 1), vect(0, 0, 0),
            vect(-36.3, 15.27, 245.66), vect(1, 0, 1), vect(0, 0, 0),
            vect(6.9, 5.32, 232.88)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(1, 0, 3.8), vect(2, 3.8, 4.05), vect(3, 4.05, 3.42), vect(4, 3.42, 3.4),
            vect(5, 3.4, 3.8), vect(6, 6.7, 3.55), vect(7, 3.55, 5), vect(8, 5, 5.28),
            vect(9, 5.28, 0), vect(10, 0, 4.7), vect(11, 4.7, 0), vect(14, 0, 3.38),
            vect(15, 3.38, 5.42), vect(16, 5.42, 2.95), vect(17, 2.95, 3.2), vect(18, 3.2, 3.42),
            vect(19, 3.42, 3.08), vect(20, 3.08, 0), vect(21, 0, 3.23), vect(22, 3.23, 4.05),
            vect(23, 4.05, 0), vect(24, 0, 3.8), vect(25, 3.8, 3.3), vect(26, 3.3, 3.35),
            vect(27, 3.35, 3.33), vect(28, 3.33, 0), vect(29, 0, 5.6), vect(30, 5.6, 0),
            vect(31, 0, 4.85), vect(32, 4.85, 2.83), vect(33, 2.83, 0), vect(34, 0, 3.35),
            vect(35, 3.35, 0), vect(37, 0, 2.83), vect(38, 2.83, 3.3), vect(39, 3.3, 3.17),
            vect(40, 3.17, 6.1), vect(41, 6.1, 0)
        ]
    )
    # Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to
    # it lands. Clearing it there teleports the player to the checkpoint.
    cpLandings = hintPack(
        [
            vect(6, 0, 0), vect(-63.92, 8.17, 259.53)
        ]
    )
    # Checkpoint rules: vect(checkpoint, rules, 0), rules adding up the freewalk (2
    # Grapple/Fireball, 4 On, 6 Fireball) and 8 * ((bhops + 7) % 8) (0 to 5 bhops, 7 for any
    # number)
    cpRules = hintPack(
        [
            vect(0, 48, 0),
            vect(1, 48, 0),
            vect(2, 48, 0),
            vect(3, 48, 0),
            vect(4, 48, 0),
            vect(5, 48, 0),
            vect(6, 48, 0),
            vect(7, 48, 0),
            vect(8, 48, 0),
            vect(9, 48, 0),
            vect(10, 48, 0),
            vect(11, 48, 0),
            vect(12, 48, 0),
            vect(13, 48, 0),
            vect(14, 48, 0),
            vect(15, 48, 0),
            vect(16, 48, 0),
            vect(17, 48, 0),
            vect(18, 48, 0),
            vect(19, 48, 0),
            vect(20, 48, 0),
            vect(21, 48, 0),
            vect(22, 48, 0),
            vect(23, 48, 0),
            vect(24, 48, 0),
            vect(25, 48, 0),
            vect(26, 48, 0),
            vect(27, 48, 0),
            vect(28, 48, 0),
            vect(29, 48, 0),
            vect(30, 48, 0),
            vect(31, 48, 0),
            vect(32, 48, 0),
            vect(33, 48, 0),
            vect(34, 48, 0),
            vect(35, 48, 0),
            vect(36, 48, 0),
            vect(37, 48, 0),
            vect(38, 48, 0),
            vect(39, 48, 0),
            vect(40, 48, 0),
            vect(41, 48, 0),
            vect(42, 48, 0)
        ]
    )
