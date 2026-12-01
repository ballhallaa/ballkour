#!mainFile "12-circuit-royal.opy"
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
            vect(-61.38, 4.22, -78.08), vect(0, 0, 0), vect(0, 0, 0),
            vect(-45.93, 3.32, -64.25), vect(0, 0, 1), vect(0, 0, 0),
            vect(-58.94, 5.57, -59.42), vect(0, 0, 1), vect(0, 0, 0),
            vect(-66.01, 5.27, -53.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-63.37, 13.39, -48.01), vect(0, 0, 1), vect(0, 0, 0),
            vect(-52.71, 6.1, -21.08), vect(0, 0, 1), vect(0, 0, 0),
            vect(-41.86, 10.14, -34), vect(0, 0, 1), vect(0, 0, 0),
            vect(-47.09, 4.54, -57.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(-43.87, 5.47, -42.85), vect(0, 0, 1), vect(0, 0, 0),
            vect(-42.72, 10.11, -35.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-31.68, 10.04, -35.31), vect(0, 0, 1), vect(0, 0, 0),
            vect(-29.52, 6.59, -54.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-25.47, 10, -54.88), vect(0, 0, 1), vect(0, 0, 0),
            vect(-18.11, 12.5, -51.54), vect(0, 0, 1), vect(0, 0, 0),
            vect(-30.87, 10.1, -34.77), vect(0, 0, 1), vect(0, 0, 0),
            vect(-14.98, 13, -35.31), vect(0, 0, 1), vect(0, 0, 0),
            vect(-10.88, 14.09, -24.9), vect(0, 0, 1), vect(0, 0, 0),
            vect(-22.63, 12.88, -9.84), vect(0, 0, 1), vect(0, 0, 0),
            vect(-22.51, 12.89, -3.12), vect(0, 0, 0), vect(0, 0, 0),
            vect(-7.94, 5.96, 8.92), vect(0, 0, 1), vect(0, 0, 0),
            vect(-22.29, 6.16, 4.07), vect(0, 0, 1), vect(0, 0, 0),
            vect(-21.93, 12.88, -3.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(-11.06, 8.47, 14.92), vect(0, 0, 1), vect(0, 0, 0),
            vect(-2.4, 5.91, 8.94), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.47, 6.24, -4.64), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.05, 13.03, 6.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.4, 14.84, 8.24), vect(0, 0, 0), vect(0, 0, 0),
            vect(16.27, 8.68, -9.5), vect(0, 0, 1), vect(0, 0, 0),
            vect(21.72, 13.89, -13.8), vect(0, 0, 1), vect(0, 0, 0),
            vect(17.71, 10.52, -29.49), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.92, 12.79, -25.9), vect(0, 0, 1), vect(0, 0, 0),
            vect(1.31, 6.28, -12.96), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.27, 9.97, -28.34), vect(1, 0, 1), vect(0, 0, 0),
            vect(11.59, 17.06, -43.74), vect(0, 0, 0), vect(0, 0, 0),
            vect(25.74, 15.07, -39.39), vect(0, 0, 1), vect(0, 0, 0),
            vect(28.71, 16.07, -27.96), vect(0, 0, 1), vect(0, 0, 0),
            vect(30.16, 16.14, -19.28), vect(0, 0, 1), vect(0, 0, 0),
            vect(40.9, 18.96, -20.73), vect(0, 0, 1), vect(0, 0, 0),
            vect(56.12, 14.15, -13.29), vect(1, 0, 1), vect(0, 0, 0),
            vect(72.5, 18.06, 10.28), vect(0, 0, 0), vect(0, 0, 0),
            vect(61.92, 17.96, 16.38), vect(0, 0, 1), vect(0, 0, 0),
            vect(48.09, 18.95, 12.31), vect(0, 0, 1), vect(0, 0, 0),
            vect(59.88, 19.26, 22.81), vect(0, 0, 1), vect(0, 0, 0),
            vect(60.67, 14.11, 33.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(61.24, 18.95, 24.52), vect(1, 0, 1), vect(0, 0, 0),
            vect(56.62, 15.96, 51.09), vect(1, 0, 1), vect(0, 0, 0),
            vect(59.4, 16.71, 61.81), vect(0, 0, 1), vect(0, 0, 0),
            vect(67.19, 17.06, 67.47), vect(0, 0, 1), vect(0, 0, 0),
            vect(76.38, 18.17, 65.8), vect(0, 0, 1), vect(0, 0, 0),
            vect(86.42, 18.11, 59.79), vect(0, 0, 1), vect(0, 0, 0),
            vect(97.61, 17.61, 50.82), vect(0, 0, 1), vect(0, 0, 0),
            vect(100.61, 15.58, 38.6), vect(0, 0, 1), vect(0, 0, 0),
            vect(92.44, 17.87, 37.88), vect(0, 0, 1), vect(0, 0, 0),
            vect(94.56, 20.83, 36.84), vect(0, 0, 1), vect(0, 0, 0),
            vect(99.22, 9.75, 33.49), vect(0, 0, 1), vect(0, 0, 0),
            vect(108.55, 10.44, 33.54), vect(0, 0, 1), vect(0, 0, 0),
            vect(107.62, 16.01, 30.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(106.06, 15.96, 14.88), vect(1, 0, 1), vect(0, 0, 0),
            vect(60.93, 19.11, 22.2), vect(1, 0, 1), vect(0, 0, 0),
            vect(7.01, 6.03, -9.18), vect(1, 0, 1), vect(0, 0, 0),
            vect(-53.04, 6.12, -29.83), vect(0, 0, 1), vect(0, 0, 0),
            vect(-66.14, 6.34, -29.64), vect(0, 0, 1), vect(0, 0, 0),
            vect(-64.17, 13.4, -33.55), vect(1, 0, 1), vect(0, 0, 0),
            vect(-21.97, 12.88, -3.13), vect(1, 0, 1), vect(0, 0, 0),
            vect(40.73, 18.96, -20.16), vect(1, 0, 1), vect(0, 0, 0),
            vect(59.95, 19.24, 22.85), vect(1, 0, 1), vect(0, 0, 0),
            vect(109.16, 15.96, 12.76)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 0, 3.73), vect(1, 3.73, 0), vect(2, 0, 2.8), vect(3, 2.8, 3.25),
            vect(4, 3.25, 2.85), vect(5, 2.85, 4.2), vect(6, 4.2, 3.17), vect(7, 3.17, 0),
            vect(10, 0, 6), vect(11, 6, 0), vect(12, 0, 3.85), vect(13, 3.85, 0),
            vect(19, 0, 3.55), vect(20, 3.55, 0), vect(23, 0, 2.62), vect(24, 2.62, 0),
            vect(26, 0, 4), vect(27, 4, 0), vect(28, 0, 3.35), vect(29, 3.35, 2.75),
            vect(30, 2.75, 2.7), vect(31, 2.7, 0), vect(33, 0, 2.7), vect(34, 2.7, 0),
            vect(35, 0, 2.55), vect(36, 2.55, 0), vect(37, 0, 2.83), vect(38, 2.83, 0),
            vect(40, 0, 2.55), vect(41, 2.55, 3.48), vect(42, 3.48, 0), vect(50, 0, 3.65),
            vect(51, 3.65, 2.92), vect(52, 2.92, 0), vect(53, 0, 3.08), vect(54, 3.08, 4.1),
            vect(55, 4.1, 2.92), vect(56, 2.92, 0), vect(57, 0, 4.05), vect(58, 4.05, 3.98),
            vect(59, 3.98, 2.73), vect(60, 2.73, 2.7), vect(61, 2.7, 2.7), vect(62, 2.7, 0),
            vect(64, 0, 3.75), vect(65, 3.75, 0)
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
            vect(49, 48, 0),
            vect(50, 48, 0),
            vect(51, 48, 0),
            vect(52, 48, 0),
            vect(53, 48, 0),
            vect(54, 48, 0),
            vect(55, 48, 0),
            vect(56, 48, 0),
            vect(57, 48, 0),
            vect(58, 48, 0),
            vect(59, 48, 0),
            vect(60, 48, 0),
            vect(61, 48, 0),
            vect(62, 48, 0),
            vect(63, 48, 0),
            vect(64, 48, 0),
            vect(65, 48, 0)
        ]
    )
