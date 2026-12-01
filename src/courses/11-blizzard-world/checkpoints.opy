#!mainFile "11-blizzard-world.opy"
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
    cpDefaults[0] = 1.6
    cpDefaults[1] = 1
    cpDefaults[2] = 1.6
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
            vect(-11.57, -3.49, -24.78), vect(1, 0, 1), vect(0, 0, 0),
            vect(18.35, -0.83, -7.04), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.69, 2.47, 0.2), vect(1, 0, 1), vect(0, 0, 0),
            vect(2.9, -5.77, 16.63), vect(1, 0, 1), vect(0, 0, 0),
            vect(-26.78, -1.65, 13.05), vect(0, 0, 1), vect(0, 0, 0),
            vect(-15.33, -1.98, 20.96), vect(1, 0, 1), vect(0, 0, 0),
            vect(3.28, 3.87, 40.71), vect(0, 0, 1), vect(0, 0, 0),
            vect(-8.95, 3.92, 44.11), vect(1, 0, 1), vect(0, 0, 0),
            vect(28.98, 6.13, 70.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(31.91, 1.38, 86), vect(0, 0, 1), vect(0, 0, 0),
            vect(14.62, 0.17, 87.64), vect(0, 0, 1), vect(0, 0, 0),
            vect(9.01, 6.86, 87.07), vect(0, 0, 1), vect(0, 0, 0),
            vect(5.05, 10.18, 81.5), vect(1, 0, 1), vect(0, 0, 0),
            vect(-50.91, 0.18, 64.55), vect(1, 0, 1), vect(0, 0, 0),
            vect(-65.42, 6.57, 78.05), vect(0, 0, 1), vect(0, 0, 0),
            vect(-74.04, 6.28, 97.42), vect(0, 0, 1), vect(0, 0, 0),
            vect(-67.01, 6.79, 110.67), vect(0, 0, 1), vect(0, 0, 0),
            vect(-49.22, 0.51, 132.29), vect(1, 0, 1), vect(0, 0, 0),
            vect(-30.11, 11.92, 88.72), vect(1, 0, 1), vect(0, 0, 0),
            vect(-94.6, -0.47, 120.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(-102.97, 4.75, 129.97), vect(0, 0, 1), vect(0, 0, 0),
            vect(-115.03, 5.04, 127.86), vect(0, 0, 1), vect(0, 0, 0),
            vect(-109.75, -4.05, 110.42), vect(1, 0, 1), vect(0, 0, 0),
            vect(-128.01, 2.08, 89.86), vect(1, 0, 1), vect(0, 0, 0),
            vect(-99.82, 2.03, 121.07), vect(1, 0, 1), vect(0, 0, 0),
            vect(-48.63, 4, 128.13), vect(0, 0, 1), vect(0, 0, 0),
            vect(-48.13, 2.74, 117.22), vect(0, 0, 1), vect(0, 0, 0),
            vect(-45.39, 2.77, 104.53), vect(0, 0, 1), vect(0, 0, 0),
            vect(-37.37, 11.12, 104.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(-15.59, 5.14, 103.26), vect(0, 0, 1), vect(0, 0, 0),
            vect(0.29, -0.34, 102.57), vect(3, 0, 1), vect(0, 0, 0),
            vect(3.01, 2.63, 4.11), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.98, -1.8, -7.05)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 8, 0), vect(1, 0, 3.08), vect(2, 3.08, 3.75), vect(3, 3.75, 4.12),
            vect(4, 4.12, 2.62), vect(5, 2.62, 3.33), vect(6, 3.33, 0), vect(7, 0, 2.5),
            vect(8, 2.5, 4.55), vect(9, 4.55, 2.98), vect(10, 2.98, 3.98), vect(11, 3.98, 0),
            vect(12, 0, 4.25), vect(13, 4.25, 8), vect(14, 8, 3.98), vect(15, 3.98, 2.65),
            vect(16, 2.65, 3.67), vect(17, 3.67, 3.52), vect(18, 3.52, 5.58), vect(19, 5.58, 0),
            vect(20, 0, 3.5), vect(21, 3.5, 2.8), vect(22, 2.8, 2.85), vect(23, 2.85, 0),
            vect(24, 0, 1.93), vect(25, 1.93, 2.27), vect(26, 2.27, 3.45), vect(27, 3.45, 3.92),
            vect(28, 3.92, 3.55), vect(29, 3.55, 3.48), vect(30, 3.48, 2.52), vect(31, 2.52, 0)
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
            vect(31, 48, 0)
        ]
    )
