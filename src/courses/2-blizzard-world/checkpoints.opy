#!mainFile "2-blizzard-world.opy"
# 1 once a checkpoint has other objects (cpObjects) or rules (cpRules:
# freewalk, bhops), which Expand Data then reads (HAS_OBJECTS, HAS_FREEWALK); tools/editor.py
# sets them
#!define CP_OBJECTS 1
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
    # The lobby (tools/editor.py lobby): [9] where it holds players' eyes, 0 for
    # 500 m above CP 0, [6] the horizontal angle they face, and [8] how many degrees
    # lower than usual they look
    cpDefaults[9] = vect(-139.86, 62.6, 90.42)
    cpDefaults[6] = -50.06
    cpDefaults[8] = 29.7
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, shield bounces, isPiledriverAllowed), and its
    # orb location, or vect(0, 0, 0) without an orb. Put it where the jump takes the player. The
    # final checkpoint only has its location.
    # Grapples and shield bounces: how many each attempt gets (0 to 5, 7 for any number), + 8
    # times the seconds between them (0 to 5).
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(3.02, 0.15, -7.06), vect(0, 0, 1), vect(0, 0, 0),
            vect(3.17, -2.1, -15.2), vect(7, 0, 1), vect(0, 0, 0),
            vect(-12.52, -2.1, -28.28), vect(7, 0, 1), vect(0, 0, 0),
            vect(-16.05, -2.1, -8.25), vect(7, 0, 1), vect(0, 0, 0),
            vect(-3.07, 1.9, 9.78), vect(7, 0, 1), vect(0, 0, 0),
            vect(18.41, 1.15, -6.99), vect(7, 0, 1), vect(0, 0, 0),
            vect(17.77, -3.1, 16.48), vect(7, 0, 1), vect(0, 0, 0),
            vect(-1.47, -3.1, 16.58), vect(0, 0, 1), vect(0, 0, 0),
            vect(-10.07, -2.28, 16.66), vect(7, 0, 1), vect(0, 0, 0),
            vect(-24.03, 0, 7.65), vect(7, 0, 1), vect(0, 0, 0),
            vect(2.93, 1.9, 20.72), vect(7, 0, 1), vect(0, 0, 0),
            vect(-8.597, 6, 48.236), vect(7, 0, 1), vect(0, 0, 0),
            vect(-11.95, -2.1, -1.79), vect(7, 0, 1), vect(0, 0, 0),
            vect(-2, 4.5, 14.38), vect(7, 0, 1), vect(0, 0, 0),
            vect(-12.01, 1.013, 34.086), vect(7, 0, 1), vect(0, 0, 0),
            vect(-9.78, 1.894, 65.491), vect(7, 0, 1), vect(0, 0, 0),
            vect(19.25, 2, 73.15), vect(0, 0, 1), vect(0, 0, 0),
            vect(24.36, 6, 69.08), vect(0, 0, 1), vect(0, 0, 0),
            vect(23.43, 8.66, 65.94), vect(7, 0, 1), vect(0, 0, 0),
            vect(-3.48, -1.03, 110.69), vect(7, 0, 1), vect(0, 0, 0),
            vect(-19.706, 0.286, 115.325), vect(7, 0, 1), vect(0, 0, 0),
            vect(-39.2, -0.13, 122.63), vect(7, 0, 1), vect(0, 0, 0),
            vect(-14.32, 1.89, 87), vect(7, 0, 1), vect(0, 0, 0),
            vect(3.18, 9.45, 80.8), vect(7, 0, 1), vect(0, 0, 0),
            vect(-40.516, -0.205, 111.274), vect(7, 0, 1), vect(0, 0, 0),
            vect(-18.17, 2, 100.17), vect(0, 0, 1), vect(0, 0, 0),
            vect(-9.743, -0.971, 110.646), vect(7, 0, 1), vect(0, 0, 0),
            vect(5.8, 6, 98.52), vect(7, 0, 1), vect(0, 0, 0),
            vect(22.295, 6, 57.364), vect(7, 0, 1), vect(0, 0, 0),
            vect(2.488, 3.6, 43.773), vect(7, 0, 1), vect(0, 0, 0),
            vect(11.297, 6, 83.438), vect(7, 0, 1), vect(0, 0, 0),
            vect(-12.44, 1.93, 88.85), vect(7, 0, 1), vect(0, 0, 0),
            vect(-29.986, 11.896, 88.363), vect(7, 0, 1), vect(0, 0, 0),
            vect(-66.556, 6.329, 102.812), vect(0, 0, 1), vect(0, 0, 0),
            vect(-56.331, 4.718, 92.693), vect(0, 0, 1), vect(0, 0, 0),
            vect(-56.56, 3.64, 81.01), vect(0, 0, 1), vect(0, 0, 0),
            vect(-63.286, 5.689, 99.603), vect(7, 0, 1), vect(0, 0, 0),
            vect(-75.88, 0.795, 118.482), vect(7, 0, 1), vect(0, 0, 0),
            vect(-121.6, -0.05, 110.73), vect(7, 0, 1), vect(0, 0, 0),
            vect(-110.85, -4.25, 111.66), vect(0, 0, 1), vect(0, 0, 0),
            vect(-107.28, -2.25, 101.48), vect(7, 0, 1), vect(0, 0, 0),
            vect(-128.399, 1.75, 91.229), vect(7, 0, 1), vect(0, 0, 0),
            vect(-110.67, -4.25, 113.8), vect(7, 0, 1), vect(0, 0, 0),
            vect(-116.63, 4.75, 130.32), vect(0, 0, 1), vect(0, 0, 0),
            vect(-106.14, 4.25, 142.91), vect(7, 0, 1), vect(0, 0, 0),
            vect(-95.923, -1.253, 109.751), vect(0, 0, 1), vect(0, 0, 0),
            vect(-109.6, -3.77, 121.62), vect(0, 0, 1), vect(0, 0, 0),
            vect(-99.85, -1.25, 116.4), vect(7, 0, 1), vect(0, 0, 0),
            vect(-138.975, 0.747, 130.492), vect(7, 0, 1), vect(0, 0, 0),
            vect(-105.96, 4.75, 131.47), vect(7, 0, 1), vect(0, 0, 0),
            vect(-60.888, 0.747, 124.561), vect(7, 0, 1), vect(0, 0, 0),
            vect(-76.79, 5.3, 104.53), vect(7, 0, 1), vect(0, 0, 0),
            vect(-42.82, -0.24, 116.72), vect(7, 0, 1), vect(0, 0, 0),
            vect(-35.32, 5.81, 93.25), vect(7, 0, 1), vect(0, 0, 0),
            vect(-21.563, 1.917, 80.519), vect(7, 0, 1), vect(0, 0, 0),
            vect(-4.203, 6, 53.199), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.18, 6.53, 64.24), vect(7, 0, 1), vect(0, 0, 0),
            vect(16.41, 1.98, 68.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(18.14, 4.46, 67.66), vect(0, 0, 1), vect(0, 0, 0),
            vect(21.55, 6, 57.536), vect(7, 0, 1), vect(0, 0, 0),
            vect(6.128, -0.09, 38.622), vect(0, 0, 1), vect(0, 0, 0),
            vect(4.43, 3.6, 40.51), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.62, 3.6, 43.804), vect(0, 0, 1), vect(0, 0, 0),
            vect(-9.2, 6, 48.92), vect(7, 0, 1), vect(0, 0, 0),
            vect(-42.94, -0.8, 73.59), vect(7, 0, 1), vect(0, 0, 0),
            vect(-52.68, 3.95, 78.62), vect(7, 0, 1), vect(0, 0, 0),
            vect(-41.03, 9.43, 102.35), vect(7, 0, 1), vect(0, 0, 0),
            vect(0.99, 6.55, 64.25), vect(7, 0, 1), vect(0, 0, 0),
            vect(7.88, 0.91, 44.48), vect(7, 0, 1), vect(0, 0, 0),
            vect(15.65, -3, 21.29), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.51, 2, 21.17), vect(7, 0, 1), vect(0, 0, 0),
            vect(0.83, -2, 1.18), vect(0, 0, 1), vect(0, 0, 0),
            vect(-0.53, 4.37, 3.87), vect(7, 0, 1), vect(0, 0, 0),
            vect(18.49, 1.15, -6.94), vect(0, 0, 1), vect(0, 0, 0),
            vect(19.35, -3.1, 6.21), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.75, 2, 12.64), vect(7, 0, 1), vect(0, 0, 0),
            vect(-5.78, 2, 27.28), vect(7, 0, 1), vect(0, 0, 0),
            vect(-1.27, 1, 49.36), vect(0, 0, 1), vect(0, 0, 0),
            vect(-5.38, 6.13, 50.14), vect(7, 0, 1), vect(0, 0, 0),
            vect(23.501, 6, 61.909), vect(7, 0, 1), vect(0, 0, 0),
            vect(6.62, -1, 106.22), vect(0, 0, 1), vect(0, 0, 0),
            vect(19.28, -1, 96.78), vect(0, 0, 1), vect(0, 0, 0),
            vect(6.91, 6, 88.72), vect(0, 0, 1), vect(0, 0, 0),
            vect(6.23, 2.1, 78.4), vect(0, 0, 1), vect(0, 0, 0),
            vect(6.542, 6, 81.517), vect(0, 0, 1), vect(0, 0, 0),
            vect(3.49, 9.68, 81.4), vect(7, 0, 1), vect(0, 0, 0),
            vect(-41.99, 0, 61.52), vect(7, 0, 1), vect(0, 0, 0),
            vect(-52.68, 3.76, 80.09), vect(0, 0, 1), vect(0, 0, 0),
            vect(-42.56, 3.46, 90.23), vect(0, 0, 1), vect(0, 0, 0),
            vect(-51.65, 3.26, 84.7), vect(7, 0, 1), vect(0, 0, 0),
            vect(-37.447, -0.359, 122.8), vect(0, 0, 1), vect(0, 0, 0),
            vect(-41.957, -0.205, 133.756), vect(7, 0, 1), vect(0, 0, 0),
            vect(-64.38, 0.75, 128.98), vect(0, 0, 1), vect(0, 0, 0),
            vect(-61.18, 7.02, 129.5), vect(7, 0, 1), vect(0, 0, 0),
            vect(-78.123, 0.597, 127.947), vect(7, 0, 1), vect(0, 0, 0),
            vect(-109.71, 4.91, 141.21), vect(7, 0, 1), vect(0, 0, 0),
            vect(-97.142, -1.252, 101.891), vect(7, 0, 1), vect(0, 0, 0),
            vect(-103.36, 4.75, 144.22), vect(7, 0, 1), vect(0, 0, 0),
            vect(-76.43, 0.75, 139.58), vect(7, 0, 1), vect(0, 0, 0),
            vect(-78.2, 5.32, 106.25), vect(0, 0, 0), vect(0, 0, 0),
            vect(-71.9, 0.77, 117.9), vect(7, 0, 1), vect(-54.38, 4.39, 122.54),
            vect(-43.34, 3.84, 124.86), vect(7, 0, 1), vect(0, 0, 0),
            vect(-10.367, 1.9, 86.273), vect(0, 0, 1), vect(0, 0, 0),
            vect(-0.622, 6.034, 81.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(8.636, 1.9, 74.911), vect(7, 0, 1), vect(-8.42, 5.49, 75.7),
            vect(-0.68, 6.5, 81.11), vect(7, 0, 1), vect(0, 0, 0),
            vect(-1.234, 1.173, 60.973), vect(7, 0, 1), vect(0, 0, 0),
            vect(2.88, 1.89, 31.03), vect(7, 0, 1), vect(0, 0, 0),
            vect(-7.25, -2, -16.38), vect(7, 0, 1), vect(-1.91, -2.2, -11.51),
            vect(3, 2, 5.61), vect(0, 0, 1), vect(0, 0, 0),
            vect(3.01, 0.15, -6.79)
        ]
    )
    # More orbs, for checkpoints with several: the checkpoint's number, then the orb. All of a
    # checkpoint's orbs have to be grabbed, in any order.
    cpExtraOrbs = hintPack(
        [
            vect(100, 0, 0), vect(-67.04, 0.54, 119.27),
            vect(100, 0, 0), vect(-62.02, 0.47, 120.59),
            vect(104, 0, 0), vect(2.48, 1.95, 75.27),
            vect(104, 0, 0), vect(-3.75, 2, 75.45),
            vect(108, 2.25, 0), vect(1.55, 1.61, -7.33)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(0, 2, 0), vect(4, 0, 1.15), vect(5, 1.15, 0), vect(7, 0, 3.05),
            vect(8, 3.05, 0), vect(15, 0, 3.2), vect(16, 3.2, 0), vect(17, 0, 1.3),
            vect(18, 1.3, 0), vect(21, 0, 3.15), vect(22, 3.15, 2.9), vect(23, 2.9, 0),
            vect(25, 3.5, 0), vect(46, 0, 2.8), vect(47, 2.8, 0), vect(55, 0, 4.8),
            vect(56, 4.8, 0.95), vect(57, 0.95, 1), vect(58, 1, 0), vect(64, 0, 3.1),
            vect(65, 3.1, 0), vect(66, 0, 7.1), vect(67, 7.1, 0), vect(70, 0, 3.55),
            vect(71, 3.55, 1.5), vect(72, 1.5, 1.15), vect(73, 1.15, 0), vect(76, 0, 2),
            vect(77, 2, 4.1), vect(78, 4.1, 0), vect(80, 0, 2.9), vect(81, 2.9, 0),
            vect(84, 0, 2.9), vect(85, 2.9, 0), vect(92, 0, 1.55), vect(93, 1.55, 0),
            vect(94, 0, 3.7), vect(95, 3.7, 0), vect(100, 0, 4.8), vect(101, 4.8, 0),
            vect(108, 0, 4.6), vect(109, 4.6, 2.05), vect(110, 2.05, 0)
        ]
    )
    # Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to
    # it lands. Clearing it there teleports the player to the checkpoint.
    cpLandings = hintPack(
        [
            vect(25, 0, 0), vect(-32.35, 5.81, 100.07),
            vect(82, 0, 0), vect(13.73, 5.92, 91.55)
        ]
    )
    # Checkpoint rules: vect(checkpoint, rules, 0), rules adding up 2 for Grapple/Fireball
    # freewalk
    cpRules = hintPack(
        [
            vect(100, 2, 0),
            vect(104, 2, 0),
            vect(108, 2, 0)
        ]
    )
    # Other objects, as pairs: vect(checkpoint, value, code), then where it is. The code is
    # (kind + 14 * size * 20) / 100. Kinds: 0 anti-orb, 9 bounce pad, 11 anti-grapple orb,
    # 13 freewalk cloud. The value is a bounce pad's strength, or the others' size. Code -1 is
    # a boop-practice bot's spot.
    cpObjects = hintPack(
        [
            vect(82, 2.8, 7.84), vect(8.63, 5.74, 84.69),
            vect(88, 3.05, 8.54), vect(-46.84, 3.41, 88.05),
            vect(108, 2, 5.6), vect(5.99, 4.48, 3.66),
            vect(108, 2, 5.6), vect(4.63, 4.59, 3.9),
            vect(108, 2, 5.6), vect(3.3, 4.74, 3.99),
            vect(108, 2, 5.6), vect(2.05, 4.74, 3.97),
            vect(108, 2, 5.6), vect(0.72, 4.21, 3.96),
            vect(108, 3, 8.51), vect(-3.86, 1.19, -10.02),
            vect(108, 13.45, 37.77), vect(1.82, 7.98, -19.52)
        ]
    )
