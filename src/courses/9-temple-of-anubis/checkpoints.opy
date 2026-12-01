#!mainFile "9-temple-of-anubis.opy"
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
            vect(-12.08, 5.2, 140.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-13.18, 6.64, 127.82), vect(0, 0, 1), vect(0, 0, 0),
            vect(-22.86, 5.04, 128.27), vect(0, 0, 1), vect(0, 0, 0),
            vect(-30.25, 9.92, 122.69), vect(0, 0, 1), vect(0, 0, 0),
            vect(-28.79, 8.76, 113.78), vect(0, 0, 1), vect(0, 0, 0),
            vect(-19.66, 11.17, 108.08), vect(0, 0, 1), vect(0, 0, 0),
            vect(-24.32, 11.14, 102.29), vect(0, 0, 1), vect(0, 0, 0),
            vect(-26.8, 13.28, 94.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(-27.67, 14.22, 83.52), vect(1, 0, 1), vect(0, 0, 0),
            vect(-8.95, 14.42, 81.17), vect(0, 0, 1), vect(0, 0, 0),
            vect(-3.36, 12.87, 83.11), vect(1, 0, 1), vect(0, 0, 0),
            vect(5.24, 8.51, 67.97), vect(1, 0, 1), vect(0, 0, 0),
            vect(-32.19, 9.01, 56.7), vect(1, 0, 1), vect(0, 0, 0),
            vect(-29.07, 11.73, 76.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(-38.51, 5.73, 63.03), vect(1, 0, 1), vect(0, 0, 0),
            vect(-50.22, 9.89, 36.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(-58.9, 6.93, 45.19), vect(1, 0, 1), vect(0, 0, 0),
            vect(-27.72, 10.9, 17.88), vect(0, 0, 1), vect(0, 0, 0),
            vect(-31.56, 6.37, 28.5), vect(0, 0, 1), vect(0, 0, 0),
            vect(-33.04, 9.18, 44.68), vect(1, 0, 1), vect(0, 0, 0),
            vect(-14.41, 6.58, 49.58), vect(1, 0, 1), vect(0, 0, 0),
            vect(-11.56, 10.77, 50.32), vect(0, 0, 1), vect(0, 0, 0),
            vect(-14.45, 4.01, 39.45), vect(1, 0, 1), vect(0, 0, 0),
            vect(-31.34, 6.62, 28.41), vect(0, 0, 1), vect(0, 0, 0),
            vect(-27.17, 10.9, 18.32), vect(0, 0, 1), vect(0, 0, 0),
            vect(-11, 3.22, 32.1), vect(1, 0, 1), vect(0, 0, 0),
            vect(-4.77, 9.27, 31.54), vect(1, 0, 1), vect(0, 0, 0),
            vect(-11.44, 12.08, 15.17), vect(0, 0, 1), vect(0, 0, 0),
            vect(-2.24, 1.55, 0.31), vect(0, 0, 1), vect(0, 0, 0),
            vect(0.45, -2.52, -3.91), vect(1, 0, 1), vect(0, 0, 0),
            vect(-16.95, 9.66, -0.69), vect(1, 0, 1), vect(0, 0, 0),
            vect(-7.17, 9.17, -18.83), vect(1, 0, 1), vect(0, 0, 0),
            vect(14.11, 9.96, -4.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.25, 9.97, 2.2), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.11, 10.15, 11.92), vect(1, 0, 1), vect(0, 0, 0),
            vect(-31.62, 6.05, 28.5), vect(1, 0, 1), vect(0, 0, 0),
            vect(-12.6, 10.62, 53.64), vect(1, 0, 1), vect(0, 0, 0),
            vect(-9.55, 14.41, 81.21), vect(1, 0, 1), vect(0, 0, 0),
            vect(-19.04, 10.97, 105.63), vect(1, 0, 1), vect(0, 0, 0),
            vect(-32.31, 8.59, 55.49), vect(1, 0, 1), vect(0, 0, 0),
            vect(-31.26, 6.53, 28.74), vect(1, 0, 1), vect(0, 0, 0),
            vect(3.52, -2.55, -9.42)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 5.78, 3.73), vect(1, 3.73, 0), vect(4, 0, 5.25), vect(5, 5.25, 0),
            vect(13, 0, 3.27), vect(14, 3.27, 2.95), vect(15, 2.95, 3.42), vect(16, 3.42, 0),
            vect(17, 0, 3.35), vect(18, 3.35, 3.48), vect(19, 3.48, 0), vect(20, 0, 3.35),
            vect(21, 3.35, 3.2), vect(22, 3.2, 2.88), vect(23, 2.88, 0), vect(24, 0, 3.17),
            vect(25, 3.17, 3.12), vect(26, 3.12, 3.83), vect(27, 3.83, 0), vect(28, 0, 4.67),
            vect(29, 4.67, 0), vect(33, 0, 3.45), vect(34, 3.45, 4.25), vect(35, 4.25, 3.3),
            vect(36, 3.3, 2.95), vect(37, 2.95, 4.17), vect(38, 4.17, 3.45), vect(39, 3.45, 3.58),
            vect(40, 3.58, 5.62)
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
            vect(40, 48, 0)
        ]
    )
