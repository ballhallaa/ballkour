#!mainFile "10-horizon-lunar-colony.opy"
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
            vect(-35.33, 10.18, -118.26), vect(1, 0, 1), vect(0, 0, 0),
            vect(-18.13, 9.54, -139.18), vect(0, 0, 1), vect(0, 0, 0),
            vect(-13.08, 5, -128.22), vect(0, 0, 1), vect(0, 0, 0),
            vect(-6.26, 10.15, -116.14), vect(0, 0, 1), vect(0, 0, 0),
            vect(-1.9, 14.99, -110), vect(0, 0, 1), vect(0, 0, 0),
            vect(7.36, 11.87, -98.74), vect(0, 0, 1), vect(0, 0, 0),
            vect(15.77, 11.86, -106.14), vect(0, 0, 1), vect(0, 0, 0),
            vect(7.36, 11.86, -98.64), vect(1, 0, 1), vect(0, 0, 0),
            vect(33.23, 14.01, -91.72), vect(0, 0, 1), vect(0, 0, 0),
            vect(42.48, 14, -81.58), vect(1, 0, 1), vect(0, 0, 0),
            vect(51.09, 9.62, -83.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(53.08, 14.29, -76.5), vect(0, 0, 1), vect(0, 0, 0),
            vect(47.81, 14, -60.07), vect(0, 0, 1), vect(0, 0, 0),
            vect(65.38, 13.11, -62.33), vect(1, 0, 1), vect(0, 0, 0),
            vect(80.4, 6.64, -41.02), vect(0, 0, 1), vect(0, 0, 0),
            vect(98.44, 16.69, -58.1), vect(0, 0, 1), vect(0, 0, 0),
            vect(80.5, 14.86, -72.27), vect(1, 0, 1), vect(0, 0, 0),
            vect(47.88, 13.94, -59.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(44.81, 13.31, -44.71), vect(1, 0, 1), vect(0, 0, 0),
            vect(51.4, 12, -33.91), vect(0, 0, 1), vect(0, 0, 0),
            vect(49.08, 12, -30.26), vect(1, 0, 1), vect(0, 0, 0),
            vect(51.38, 7.59, -28.82), vect(0, 0, 1), vect(0, 0, 0),
            vect(50.58, 12.17, -34.51), vect(0, 0, 1), vect(0, 0, 0),
            vect(44.38, 13.21, -44.56), vect(0, 0, 1), vect(0, 0, 0),
            vect(29.28, 12.95, -43.97), vect(1, 0, 1), vect(0, 0, 0),
            vect(22.92, 13.17, -32.53), vect(0, 0, 1), vect(0, 0, 0),
            vect(8.85, 13, -31.87), vect(1, 0, 1), vect(0, 0, 0),
            vect(33.32, 11.89, -21.55), vect(1, 0, 1), vect(0, 0, 0),
            vect(50.67, 12.27, -34.79), vect(1, 0, 1), vect(0, 0, 0),
            vect(53.42, 14.23, -77.63), vect(1, 0, 1), vect(0, 0, 0),
            vect(18.07, 6.49, -89.98), vect(1, 0, 1), vect(0, 0, 0),
            vect(-1.94, 15.01, -109.91), vect(1, 0, 1), vect(0, 0, 0),
            vect(-15.05, 2.61, -108.69), vect(1, 0, 1), vect(0, 0, 0),
            vect(-33.86, 10.32, -117.31), vect(1, 0, 1), vect(0, 0, 0),
            vect(-0.34, 6.81, -91.56), vect(1, 0, 1), vect(0, 0, 0),
            vect(42.96, 14.15, -80.59), vect(1, 0, 1), vect(0, 0, 0),
            vect(50.03, 12.47, -35.44), vect(1, 0, 1), vect(0, 0, 0),
            vect(54.33, 8.97, -90.57)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 3.83, 4.05), vect(1, 4.05, 3.23), vect(2, 3.23, 6.55), vect(3, 6.55, 0),
            vect(7, 0, 2.95), vect(8, 2.95, 0), vect(9, 0, 4.12), vect(10, 4.12, 3.77),
            vect(11, 3.77, 0), vect(12, 0, 2.95), vect(13, 2.95, 5.97), vect(14, 5.97, 3.58),
            vect(15, 3.58, 4.67), vect(16, 4.67, 2.92), vect(17, 2.92, 2.83), vect(18, 2.83, 0),
            vect(22, 0, 3.55), vect(23, 3.55, 2.7), vect(24, 2.7, 2.8), vect(25, 2.8, 0),
            vect(26, 0, 2.77), vect(27, 2.77, 0), vect(28, 0, 2.8), vect(29, 2.8, 3.98),
            vect(30, 3.98, 0), vect(32, 0, 3.1), vect(33, 3.1, 5.2), vect(34, 5.2, 3.25),
            vect(35, 3.25, 3.05), vect(36, 3.05, 3.6)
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
            vect(36, 48, 0)
        ]
    )
