#!mainFile "8-paraíso.opy"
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
            vect(-68.64, -1.52, 71.76), vect(1, 0, 1), vect(0, 0, 0),
            vect(-51.21, -3.02, 58.12), vect(1, 0, 1), vect(0, 0, 0),
            vect(-43.02, -3.46, 86.11), vect(1, 0, 1), vect(0, 0, 0),
            vect(-31.43, -1.81, 64.91), vect(1, 0, 1), vect(0, 0, 0),
            vect(-44.51, 2.39, 44.34), vect(1, 0, 1), vect(0, 0, 0),
            vect(-54.25, 3.24, 40.56), vect(1, 0, 1), vect(0, 0, 0),
            vect(-35.23, 4.03, 24.34), vect(1, 0, 1), vect(0, 0, 0),
            vect(-21.15, 5.98, 20.92), vect(1, 0, 1), vect(0, 0, 0),
            vect(-19.43, 0.5, 18.9), vect(1, 0, 1), vect(0, 0, 0),
            vect(-17.68, 5.75, 5.27), vect(1, 0, 1), vect(0, 0, 0),
            vect(-16.66, 5.87, 16.1), vect(1, 0, 1), vect(0, 0, 0),
            vect(-11.21, 5.91, 28.15), vect(1, 0, 1), vect(0, 0, 0),
            vect(5.55, 4.24, 8.48), vect(1, 0, 1), vect(0, 0, 0),
            vect(10.11, 5.33, -23.11), vect(1, 0, 1), vect(0, 0, 0),
            vect(-18.09, 8.17, -22.64), vect(1, 0, 1), vect(0, 0, 0),
            vect(-7.94, 5, -3.79), vect(1, 0, 1), vect(0, 0, 0),
            vect(-24.24, 6.23, 0.24), vect(1, 0, 1), vect(0, 0, 0),
            vect(-13.13, 8.26, -27.25), vect(1, 0, 1), vect(0, 0, 0),
            vect(-2.52, 8.05, -21.05), vect(1, 0, 1), vect(0, 0, 0),
            vect(11.18, 5.32, -24.07), vect(1, 0, 1), vect(0, 0, 0),
            vect(6.32, 8.86, -45.23), vect(1, 0, 1), vect(0, 0, 0),
            vect(-11.94, 8.19, -44.71), vect(1, 0, 1), vect(0, 0, 0),
            vect(-13.76, 8.16, -29), vect(1, 0, 1), vect(0, 0, 0),
            vect(-20.85, 11.41, -52.43), vect(1, 0, 1), vect(0, 0, 0),
            vect(-7.96, 10.99, -53.19), vect(1, 0, 1), vect(0, 0, 0),
            vect(1.3, 11.53, -62), vect(1, 0, 1), vect(0, 0, 0),
            vect(12.31, 11.05, -53.74), vect(1, 0, 1), vect(0, 0, 0),
            vect(22.45, 11.15, -82.08), vect(1, 0, 1), vect(0, 0, 0),
            vect(-0.33, 10.71, -82.28), vect(1, 0, 1), vect(0, 0, 0),
            vect(19.48, 11.39, -87.48), vect(1, 0, 1), vect(0, 0, 0),
            vect(1.34, 5.49, -99.36), vect(1, 0, 1), vect(0, 0, 0),
            vect(-2.2, 11.23, -115.04), vect(1, 0, 1), vect(0, 0, 0),
            vect(5.49, 11.33, -122.42), vect(1, 0, 1), vect(0, 0, 0),
            vect(-8.47, 7.85, -125.85), vect(1, 0, 1), vect(0, 0, 0),
            vect(-9.74, 6.81, -140.24), vect(1, 0, 1), vect(0, 0, 0),
            vect(-24.58, 7.7, -141.74), vect(1, 0, 1), vect(0, 0, 0),
            vect(-39.15, 6.8, -133.4), vect(1, 0, 1), vect(0, 0, 0),
            vect(-46.76, 6.8, -141.59), vect(1, 0, 1), vect(0, 0, 0),
            vect(-40.26, 4.63, -155.2), vect(1, 0, 1), vect(0, 0, 0),
            vect(-26.79, 8.65, -158.12), vect(1, 0, 1), vect(0, 0, 0),
            vect(-8.34, 7.7, -126.02), vect(1, 0, 1), vect(0, 0, 0),
            vect(1.08, 5.33, -99.87), vect(1, 0, 1), vect(0, 0, 0),
            vect(20.84, 11.45, -84), vect(1, 0, 1), vect(0, 0, 0),
            vect(9.94, 11.37, -51.21), vect(1, 0, 1), vect(0, 0, 0),
            vect(-2.65, 8.22, -20.7), vect(1, 0, 1), vect(0, 0, 0),
            vect(-19.03, 6.54, 19.64), vect(1, 0, 1), vect(0, 0, 0),
            vect(-35.57, -2.51, 53.3)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 4.9, 3.45), vect(1, 3.45, 3.8), vect(2, 3.8, 3.95), vect(3, 3.95, 0),
            vect(4, 0, 2.65), vect(5, 2.65, 0), vect(6, 0, 2.9), vect(7, 2.9, 3.5),
            vect(8, 3.5, 3.27), vect(9, 3.27, 3.58), vect(10, 3.58, 3.15), vect(11, 3.15, 3.45),
            vect(12, 3.45, 3.1), vect(13, 3.1, 3.1), vect(14, 3.1, 0), vect(15, 0, 3.4),
            vect(16, 3.4, 4.38), vect(17, 4.38, 3.48), vect(18, 3.48, 2.98), vect(19, 2.98, 3.67),
            vect(20, 3.67, 3.75), vect(21, 3.75, 3.27), vect(22, 3.27, 3.12), vect(23, 3.12, 0),
            vect(24, 0, 2.55), vect(25, 2.55, 3.48), vect(26, 3.48, 3.3), vect(27, 3.3, 3.2),
            vect(28, 3.2, 2.98), vect(29, 2.98, 4.62), vect(30, 4.62, 3), vect(31, 3, 2.83),
            vect(32, 2.83, 2.9), vect(33, 2.9, 3.55), vect(34, 3.55, 0), vect(37, 0, 3.4),
            vect(38, 3.4, 2.98), vect(39, 2.98, 0), vect(40, 0, 4.33), vect(41, 4.33, 5.72),
            vect(42, 5.72, 5.67), vect(43, 5.67, 3.45), vect(44, 3.45, 4.62), vect(45, 4.62, 3.65)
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
            vect(45, 48, 0)
        ]
    )
