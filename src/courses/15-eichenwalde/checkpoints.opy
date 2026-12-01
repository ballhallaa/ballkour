#!mainFile "15-eichenwalde.opy"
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
            vect(128.17, 13.72, -8.59), vect(0, 0, 0), vect(0, 0, 0),
            vect(131.39, 10.72, 4.5), vect(1, 0, 1), vect(0, 0, 0),
            vect(123.62, 18.86, -26.36), vect(0, 0, 0), vect(0, 0, 0),
            vect(119.38, 10.91, -15.58), vect(0, 0, 1), vect(0, 0, 0),
            vect(112.98, 14.81, -27.75), vect(0, 0, 1), vect(0, 0, 0),
            vect(125.66, 14.61, -18.37), vect(0, 0, 0), vect(0, 0, 0),
            vect(123.62, 18.86, -26.36), vect(0, 0, 1), vect(0, 0, 0),
            vect(118.78, 18.86, -44.73), vect(1, 0, 1), vect(0, 0, 0),
            vect(143.41, 17.89, -35.73), vect(1, 0, 0), vect(0, 0, 0),
            vect(136.72, 17.97, -60.66), vect(0, 0, 0), vect(0, 0, 0),
            vect(126.91, 9.6, -44.89), vect(0, 0, 1), vect(0, 0, 0),
            vect(128.64, 14.4, -38.51), vect(1, 0, 1), vect(0, 0, 0),
            vect(89.36, 20.8, -62.68), vect(1, 0, 1), vect(0, 0, 0),
            vect(112.87, 14.89, -33.73), vect(1, 0, 1), vect(0, 0, 0),
            vect(92.89, 14.18, -61.69), vect(0, 0, 1), vect(0, 0, 0),
            vect(89.34, 20.8, -62.55), vect(0, 0, 1), vect(0, 0, 0),
            vect(97.96, 12.61, -78.33), vect(1, 0, 1), vect(0, 0, 0),
            vect(63.7, 4.76, -82.63), vect(1, 0, 1), vect(0, 0, 0),
            vect(101.87, 9.81, -91.49), vect(0, 0, 1), vect(0, 0, 0),
            vect(86.81, 13.27, -87.92), vect(1, 0, 1), vect(0, 0, 0),
            vect(37.09, 12.68, -81.3), vect(0, 0, 1), vect(0, 0, 0),
            vect(27.74, 10.93, -71.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.14, 11.48, -83.22), vect(1, 0, 1), vect(0, 0, 0),
            vect(58.87, 18.2, -96.13), vect(1, 0, 1), vect(0, 0, 0),
            vect(56.04, 23.72, -104.36), vect(0, 0, 0), vect(0, 0, 0),
            vect(33.94, 10.53, -92.78), vect(0, 0, 1), vect(0, 0, 0),
            vect(29.86, 14.31, -82.8), vect(0, 0, 0), vect(0, 0, 0),
            vect(24.58, 5.15, -61.55), vect(1, 0, 1), vect(0, 0, 0),
            vect(2.35, 6.42, 0.65), vect(1, 0, 1), vect(0, 0, 0),
            vect(4.36, 8.37, -61.42), vect(0, 0, 1), vect(0, 0, 0),
            vect(18.71, 5.27, -53.76), vect(0, 0, 1), vect(0, 0, 0),
            vect(16.95, 9.28, -40.27), vect(0, 0, 0), vect(0, 0, 0),
            vect(20.3, 9.49, -23.66), vect(0, 0, 1), vect(0, 0, 0),
            vect(10.42, 2, -10.31), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.54, 6.4, -0.9), vect(0, 0, 0), vect(0, 0, 0),
            vect(-1.48, 5.15, -14.23), vect(0, 0, 0), vect(0, 0, 0),
            vect(-23.29, -1.18, -14.55), vect(1, 0, 1), vect(0, 0, 0),
            vect(10.07, 10.29, -40.48), vect(1, 0, 1), vect(0, 0, 0),
            vect(59.71, 6.93, -72.77), vect(1, 0, 1), vect(0, 0, 0),
            vect(63.7, 4.76, -82.63), vect(1, 0, 0), vect(0, 0, 0),
            vect(89.33, 20.8, -62.66)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 4.2, 0), vect(1, 0, 4.05), vect(2, 4.05, 3.75), vect(3, 3.75, 2.83),
            vect(4, 2.83, 2.98), vect(5, 2.98, 4.05), vect(6, 4.05, 3.65), vect(7, 3.65, 1.95),
            vect(8, 1.95, 2.83), vect(9, 2.83, 3.98), vect(10, 3.98, 2.8), vect(11, 2.8, 0),
            vect(12, 0, 3), vect(13, 3, 3.23), vect(14, 3.23, 0), vect(15, 0, 2.8),
            vect(16, 2.8, 3.88), vect(17, 3.88, 3.83), vect(18, 3.83, 3.27), vect(19, 3.27, 0),
            vect(20, 0, 3.55), vect(21, 3.55, 3.05), vect(22, 3.05, 3.62), vect(23, 3.62, 0),
            vect(24, 0, 3.33), vect(25, 3.33, 4.2), vect(26, 4.2, 2.92), vect(27, 2.92, 3.6),
            vect(28, 3.6, 3.1), vect(29, 3.1, 5.2), vect(30, 5.2, 3.27), vect(31, 3.27, 3.62),
            vect(32, 3.62, 3.62), vect(33, 3.62, 3.4), vect(34, 3.4, 0), vect(35, 0, 2.85),
            vect(36, 2.85, 3.5), vect(37, 3.5, 3.6), vect(38, 3.6, 3.88), vect(39, 3.88, 0)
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
            vect(39, 48, 0)
        ]
    )
