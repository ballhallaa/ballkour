#!mainFile "14-kings-row.opy"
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
            vect(0.3, 1.61, 39.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(-8.23, 5, 40.98), vect(0, 0, 1), vect(0, 0, 0),
            vect(-9.22, 5, 33.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-1.91, 9.06, 25.98), vect(0, 0, 1), vect(0, 0, 0),
            vect(-4.06, 14.55, 17.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(-10.12, 16.77, 6.05), vect(0, 0, 1), vect(0, 0, 0),
            vect(-24.84, 3.31, 19.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(-25.89, 6.38, 8.55), vect(0, 0, 1), vect(0, 0, 0),
            vect(-19.22, 6.1, -0.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(-12.85, 6.42, -14.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(4.36, 6.25, -9.74), vect(0, 0, 1), vect(0, 0, 0),
            vect(-12.32, 6.11, -17.22), vect(0, 0, 1), vect(0, 0, 0),
            vect(-0.94, 5.86, -2.89), vect(0, 0, 1), vect(0, 0, 0),
            vect(-12.55, 6.5, -15.17), vect(0, 0, 1), vect(0, 0, 0),
            vect(5.67, 6.39, -28.01), vect(0, 0, 1), vect(0, 0, 0),
            vect(-7.89, 6.74, -40.33), vect(0, 0, 1), vect(0, 0, 0),
            vect(-5.61, 4.57, -25.2), vect(0, 0, 1), vect(0, 0, 0),
            vect(-11.25, 6.15, -41.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(-25.52, 2.76, -37.33), vect(0, 0, 1), vect(0, 0, 0),
            vect(-33.89, 9.01, -33.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(-49.08, 9.26, -37.49), vect(0, 0, 1), vect(0, 0, 0),
            vect(-67.81, 5.54, -34.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(-56.27, 0.46, -44.91), vect(0, 0, 1), vect(0, 0, 0),
            vect(-70.73, 0.35, -42.04), vect(0, 0, 1), vect(0, 0, 0),
            vect(-69.44, 4.58, -35.81), vect(0, 0, 1), vect(0, 0, 0),
            vect(-62.71, 0.22, -16.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(-59.83, 5.04, -17.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(-67.03, 5.02, -14.11), vect(0, 0, 1), vect(0, 0, 0),
            vect(-82.99, 1.73, -26.44), vect(0, 0, 1), vect(0, 0, 0),
            vect(-86.82, 6.93, -17.74), vect(0, 0, 1), vect(0, 0, 0),
            vect(-82.75, 5.06, -39.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(-94.63, 7.22, -26.64), vect(0, 0, 1), vect(0, 0, 0),
            vect(-94.26, 7.24, -5.39), vect(0, 0, 1), vect(0, 0, 0),
            vect(-73.39, 0.27, -2.43), vect(0, 0, 1), vect(0, 0, 0),
            vect(-71.98, 0.38, -16.24), vect(0, 0, 1), vect(0, 0, 0),
            vect(-81.79, 0.8, -21.58), vect(0, 0, 1), vect(0, 0, 0),
            vect(-86.93, 7.28, -17.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-101.37, 6.99, -5.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(-107.96, 1.5, 3.4), vect(0, 0, 1), vect(0, 0, 0),
            vect(-114.36, 6.75, 5.21), vect(0, 0, 1), vect(0, 0, 0),
            vect(-131.53, 1, -4.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(-130.59, 7.01, 8.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(-148.13, -2.38, 15.32), vect(0, 0, 1), vect(0, 0, 0),
            vect(-151.4, 0.5, 4.58), vect(0, 0, 1), vect(0, 0, 0),
            vect(-154.81, -3.2, 19.3), vect(0, 0, 1), vect(0, 0, 0),
            vect(-152.64, -3.2, 30.93), vect(0, 0, 1), vect(0, 0, 0),
            vect(-145.72, 1.08, 35.25), vect(0, 0, 1), vect(0, 0, 0),
            vect(-138.39, 0.6, 42.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(-136.8, 6.98, 34.87), vect(0, 0, 1), vect(0, 0, 0),
            vect(-130.86, 1.3, 29.85), vect(0, 0, 1), vect(0, 0, 0),
            vect(-145.81, 1.11, 35.18)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 8, 0), vect(2, 0, 2.98), vect(3, 2.98, 0), vect(4, 2.9, 2.88),
            vect(5, 2.88, 0), vect(6, 0, 3.52), vect(7, 3.52, 2.95), vect(8, 2.95, 2.95),
            vect(9, 2.95, 2.83), vect(10, 2.83, 0), vect(11, 0, 2.8), vect(12, 2.8, 3),
            vect(13, 3, 3.17), vect(14, 3.17, 2.88), vect(15, 2.88, 3.1), vect(16, 3.1, 3.45),
            vect(17, 3.45, 0), vect(18, 0, 3), vect(19, 3, 2.95), vect(20, 2.95, 2.62),
            vect(21, 2.62, 5.67), vect(22, 5.67, 0), vect(23, 0, 4.47), vect(24, 4.47, 3.17),
            vect(25, 3.17, 2.7), vect(26, 2.7, 0), vect(27, 0, 3.08), vect(28, 3.08, 0),
            vect(30, 0, 4.42), vect(31, 4.42, 3.08), vect(32, 3.08, 3.67), vect(33, 3.67, 3.25),
            vect(34, 3.25, 2.7), vect(35, 2.7, 0), vect(36, 0, 3.17), vect(37, 3.17, 2.75),
            vect(38, 2.75, 3.35), vect(39, 3.35, 0), vect(40, 0, 3.6), vect(41, 3.6, 2.42),
            vect(42, 2.42, 4), vect(43, 4, 0), vect(46, 0, 3.12), vect(47, 3.12, 5.35),
            vect(48, 5.35, 3.23), vect(49, 3.23, 0)
        ]
    )
    # Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to
    # it lands. Clearing it there teleports the player to the checkpoint.
    cpLandings = hintPack(
        [
            vect(4, 0, 0), vect(-3.15, 14.38, 22.22)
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
            vect(42, 48, 0),
            vect(43, 48, 0),
            vect(44, 48, 0),
            vect(45, 48, 0),
            vect(46, 48, 0),
            vect(47, 48, 0),
            vect(48, 48, 0),
            vect(49, 48, 0)
        ]
    )
