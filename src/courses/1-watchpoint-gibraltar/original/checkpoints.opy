#!mainFile "1-watchpoint-gibraltar.opy"
# 1 once a checkpoint has other objects (cpObjects) or rules (cpRules:
# freewalk, bhops), which Expand Data then reads (HAS_OBJECTS, HAS_FREEWALK); tools/editor.py
# sets them
#!define CP_OBJECTS 0
#!define FREEWALK 1

rule "Checkpoints":
    # cpDefaults[i]: [0]cpSize [1]orbSize [2]nextCpSize [3]cpColor [4]nextCpColor [5]the end
    # ring's light shaft's color, the colors as indexes of ringColors (0 white, 13 gray, 15
    # Rainbow, None for the light shaft, 16 Color Cycle; Checkpoint: Load Objects)
    cpDefaults = []
    cpDefaults[0] = 2.5
    cpDefaults[1] = 1
    cpDefaults[2] = 2.5
    cpDefaults[3] = 0
    cpDefaults[4] = 16
    cpDefaults[5] = 13
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, shield bounces, isPiledriverAllowed), and its
    # orb location, or vect(0, 0, 0) without an orb. Put it where the jump takes the player. The
    # final checkpoint only has its location.
    # Grapples and shield bounces: how many each attempt gets (0 to 5, 7 for any number), + 8
    # times the seconds between them (0 to 5).
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(30.354, 5, -151.022), vect(0, 0, 1), vect(0, 0, 0),
            vect(36.24, 5.00, -145.78), vect(0, 0, 1), vect(0, 0, 0),
            vect(42.536, 3.218, -140.939), vect(7, 0, 1), vect(0, 0, 0),
            vect(37.89, 4.03, -125.11), vect(7, 0, 1), vect(0, 0, 0),
            vect(19.90, 6.00, -130.76), vect(7, 1, 1), vect(0, 0, 0),
            vect(46.563, 4.01, -129.999), vect(7, 1, 1), vect(0, 0, 0),
            vect(32.38, 6.56, -108.87), vect(7, 0, 1), vect(0, 0, 0),
            vect(27.37, 4, -88.81), vect(7, 0, 1), vect(0, 0, 0),
            vect(16.181, 3.046, -67.936), vect(0, 0, 1), vect(0, 0, 0),
            vect(27.89, 3.05, -70.12), vect(7, 1, 1), vect(0, 0, 0),
            vect(28.072, 3.998, -105.3), vect(7, 1, 1), vect(0, 0, 0),
            vect(60.854, 1, -113.372), vect(7, 1, 1), vect(0, 0, 0),
            vect(44.86, 4.01, -131.47), vect(0, 0, 1), vect(0, 0, 0),
            vect(39.7, 1, -144.094), vect(0, 0, 1), vect(0, 0, 0),
            vect(44.91, 1, -138.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(44.35, 4.01, -130.82), vect(7, 1, 1), vect(0, 0, 0),
            vect(33.83, 4, -90), vect(7, 0, 1), vect(0, 0, 0),
            vect(30.991, 3, -72.417), vect(7, 0, 1), vect(0, 0, 0),
            vect(39.06, -4.95, -75.70), vect(0, 0, 1), vect(0, 0, 0),
            vect(45.022, -5, -69.766), vect(7, 1, 1), vect(0, 0, 0),
            vect(47.22, 6, -67.5), vect(0, 0, 1), vect(0, 0, 0),
            vect(45.4, 5.31, -51.18), vect(0, 0, 1), vect(0, 0, 0),
            vect(36.368, -2.134, -56.973), vect(7, 1, 1), vect(0, 0, 0),
            vect(45.662, 3, -36.151), vect(7, 1, 1), vect(0, 0, 0),
            vect(67.50, 9.01, -42.18), vect(7, 1, 1), vect(0, 0, 0),
            vect(41.77, 3, -73.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(36.668, -2.134, -57.072), vect(7, 1, 1), vect(0, 0, 0),
            vect(53.683, 8.908, -36.387), vect(7, 1, 1), vect(0, 0, 0),
            vect(81.77, 3, -33.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(86.119, 3.01, -29.821), vect(7, 1, 1), vect(0, 0, 0),
            vect(77.563, 6, 6.752), vect(7, 1, 1), vect(0, 0, 0),
            vect(101.21, -0.94, 40.44), vect(7, 1, 1), vect(0, 0, 0),
            vect(91.745, 6, 9.719), vect(7, 1, 1), vect(0, 0, 0),
            vect(83.1, 1, 56.16), vect(7, 1, 1), vect(0, 0, 0),
            vect(81.151, 2.845, 28.89), vect(7, 1, 1), vect(0, 0, 0),
            vect(71.21, 1, 18.59), vect(7, 1, 1), vect(0, 0, 0),
            vect(77.622, 6.01, 6.08), vect(0, 0, 1), vect(0, 0, 0),
            vect(75.526, 10, 7.506), vect(0, 0, 1), vect(0, 0, 0),
            vect(69.811, 9.01, 12.958), vect(0, 0, 1), vect(0, 0, 0),
            vect(66.62, 8.32, 26.39), vect(7, 1, 1), vect(0, 0, 0),
            vect(98.87, 2.74, -16.18), vect(7, 1, 1), vect(0, 0, 0),
            vect(68.47, -3.14, -13.22), vect(0, 0, 1), vect(0, 0, 0),
            vect(64.54, -3, -17.9), vect(7, 1, 1), vect(0, 0, 0),
            vect(63.25, 9.66, -31.94), vect(0, 0, 1), vect(0, 0, 0),
            vect(52.38, 8.55, -39.45), vect(7, 0, 1), vect(0, 0, 0),
            vect(35.71, 6.54, -48.06), vect(0, 0, 0), vect(0, 0, 0),
            vect(45.993, 3, -36.446), vect(7, 1, 1), vect(0, 0, 0),
            vect(57.496, 3, -54.121), vect(7, 0, 1), vect(0, 0, 0),
            vect(47.01, 6.00, -67.42), vect(0, 0, 1), vect(0, 0, 0),
            vect(32.01, -5.15, -56.54), vect(0, 0, 1), vect(0, 0, 0),
            vect(34.29, 1.19, -53.24), vect(0, 0, 1), vect(0, 0, 0),
            vect(38.98, -5.01, -49.36), vect(0, 0, 1), vect(0, 0, 0),
            vect(43.11, -0.51, -49.171), vect(7, 1, 1), vect(0, 0, 0),
            vect(65.46, -3.14, -26.55), vect(0, 0, 1), vect(0, 0, 0),
            vect(62.097, 2.028, -22.853), vect(7, 1, 1), vect(0, 0, 0),
            vect(73.6, -3.14, -38.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(74.91, 2.11, -34.29), vect(7, 1, 1), vect(0, 0, 0),
            vect(50.72, 8.72, -47.45), vect(0, 0, 1), vect(0, 0, 0),
            vect(45.49, 3, -36.66), vect(7, 1, 1), vect(0, 0, 0),
            vect(47.22, 6, -67.5), vect(7, 1, 1), vect(0, 0, 0),
            vect(39.46, -5.02, -75.88), vect(7, 1, 1), vect(0, 0, 0),
            vect(14.08, 3.05, -70.07), vect(7, 1, 1), vect(0, 0, 0),
            vect(27.17, 0, -104.23), vect(0, 0, 1), vect(0, 0, 0),
            vect(29.24, 4, -106.27), vect(0, 0, 1), vect(0, 0, 0),
            vect(42.742, -6.137, -119.077), vect(0, 0, 1), vect(0, 0, 0),
            vect(36.423, 0, -112.203), vect(0, 0, 1), vect(0, 0, 0),
            vect(33.015, 6.561, -109.607), vect(0, 0, 1), vect(0, 0, 0),
            vect(38.88, 0, -99.49), vect(0, 0, 1), vect(0, 0, 0),
            vect(32.37, 4.00, -93.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(39.957, 3.998, -102.764), vect(7, 0, 1), vect(0, 0, 0),
            vect(33.417, 4.01, -86.09), vect(7, 1, 1), vect(0, 0, 0),
            vect(44.14, 4.03, -131.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(35.78, 5.00, -144.54), vect(7, 0, 1), vect(0, 0, 0),
            vect(13.49, -1.07, -134.63), vect(7, 0, 1), vect(25.58, 1.66, -128.57),
            vect(37.649, 4.01, -124.211), vect(7, 1, 1), vect(0, 0, 0),
            vect(61.45, -7.19, -141.70), vect(7, 0, 1), vect(64.38, -2.63, -130.08),
            vect(60.992, 1, -115.213), vect(7, 0, 1), vect(35.44, 3.72, -92.09),
            vect(27.284, 3.013, -84.642), vect(0, 0, 1), vect(0, 0, 0),
            vect(16.503, -5, -70.262), vect(7, 0, 1), vect(25.47, -1.45, -83.09),
            vect(29.458, 6.938, -90.962), vect(7, 1, 1), vect(0, 0, 0),
            vect(38.80, -5.00, -77.63), vect(7, 0, 1), vect(0, 0, 0),
            vect(56.069, 3, -52.942), vect(7, 0, 1), vect(0, 0, 0),
            vect(47.966, -5, -68.898), vect(7, 0, 1), vect(39.47, -1.49, -56.87),
            vect(36.26, -0.26, -47.19), vect(7, 1, 1), vect(0, 0, 0),
            vect(62.694, -3.003, -16.511), vect(7, 0, 1), vect(76.55, 0.30, -8.49),
            vect(83.65, 6.00, 1.31), vect(0, 0, 0), vect(0, 0, 0),
            vect(97.81, 1, 12.53), vect(7, 1, 1), vect(0, 0, 0),
            vect(82.13, 10.36, 14.07), vect(0, 0, 1), vect(0, 0, 0),
            vect(75.569, 9, 22.556), vect(0, 0, 1), vect(0, 0, 0),
            vect(59.696, 8.354, 20.334), vect(0, 0, 1), vect(0, 0, 0),
            vect(51.531, 9, 9.279), vect(0, 0, 1), vect(0, 0, 0),
            vect(41.032, 3, 7.798), vect(0, 0, 1), vect(0, 0, 0),
            vect(46.18, 9, 10.57), vect(0, 0, 1), vect(0, 0, 0),
            vect(45.06, 3, 3.14), vect(0, 0, 1), vect(0, 0, 0),
            vect(48.646, 9, 7.999), vect(7, 1, 1), vect(0, 0, 0),
            vect(81.852, 1, 23.622), vect(0, 0, 1), vect(0, 0, 0),
            vect(79.799, 9, 21.207), vect(7, 0, 1), vect(0, 0, 0),
            vect(86.01, -3.14, -1.91), vect(0, 0, 1), vect(0, 0, 0),
            vect(83.375, 6, 0.473), vect(0, 0, 1), vect(0, 0, 0),
            vect(95.64, -2.75, -16.66), vect(7, 0, 1), vect(84.82, 0.4, -1.01),
            vect(83.375, 6, 0.473)
        ]
    )
    # More orbs, for checkpoints with several: the checkpoint's number, then the orb. All of a
    # checkpoint's orbs have to be grabbed, in any order.
    cpExtraOrbs = hintPack(
        [
            vect(73, 0, 0), vect(20.58, -1, -130.11),
            vect(75, 0, 0), vect(63.03, -6.19, -135.44),
            vect(76, 0, 0), vect(46.93, 1, -103.86),
            vect(78, 0, 0), vect(21.39, -4.16, -77.67),
            vect(80, 1.6, 0), vect(46.67, -1.48, -56.75),
            vect(80, 0, 0), vect(43.21, -4.93, -64.69),
            vect(84, 0, 0), vect(69.62, -3.11, -12.70),
            vect(99, 1.5, 0), vect(78.16, 10.48, -2.62),
            vect(99, 0, 0), vect(89.72, -2.91, -8.28)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(48, 0, 3.75), vect(49, 3.75, 0), vect(55, 0, 2.05), vect(56, 2.05, 0)
        ]
    )
    # Checkpoint rules: vect(checkpoint, rules, 0), rules adding up 2 for Grapple/Fireball
    # freewalk
    cpRules = hintPack(
        [
            vect(73, 2, 0),
            vect(75, 2, 0),
            vect(76, 2, 0),
            vect(78, 2, 0),
            vect(80, 2, 0),
            vect(82, 2, 0),
            vect(84, 2, 0),
            vect(99, 2, 0)
        ]
    )
