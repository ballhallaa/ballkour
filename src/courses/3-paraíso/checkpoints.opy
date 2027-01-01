#!mainFile "3-paraíso.opy"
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
    # The lobby (tools/course_maker.py lobby): [9] where it holds players' eyes, 0 for
    # 500 m above CP 0, [6] the horizontal angle they face, and [8] how many degrees
    # lower than usual they look
    cpDefaults[9] = vect(269.74, 209.37, -388.08)
    cpDefaults[6] = 34.61
    cpDefaults[8] = 34.4
    # The lobby (tools/editor.py lobby): [9] where it holds players' eyes, 0 for
    # 100 m above CP 0, [6] the horizontal angle they face, and [8] how many degrees
    # lower than usual they look
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, shield bounces, isPiledriverAllowed), and its
    # orb location, or vect(0, 0, 0) without an orb. Put it where the jump takes the player. The
    # final checkpoint only has its location.
    # Grapples and shield bounces: how many each attempt gets (0 to 5, 7 for any number), + 8
    # times the seconds between them (0 to 5).
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(9.18, 4.99, -91.19), vect(40, 0, 1), vect(0, 0, 0),
            vect(17.75, 5.00, -93.00), vect(41, 0, 1), vect(0, 0, 0),
            vect(34.19, 5.00, -106.95), vect(41, 0, 1), vect(0, 0, 0),
            vect(14.04, 4.88, -107.30), vect(41, 0, 1), vect(0, 0, 0),
            vect(-1.69, 11.00, -84.34), vect(41, 0, 1), vect(0, 0, 0),
            vect(20.61, 3.00, -71.83), vect(40, 0, 1), vect(0, 0, 0),
            vect(22.33, 3.00, -58.99), vect(41, 0, 1), vect(0, 0, 0),
            vect(12.30, 1.78, -43.47), vect(41, 0, 1), vect(0, 0, 0),
            vect(-2.86, 8.00, -20.14), vect(41, 0, 1), vect(0, 0, 0),
            vect(-3.55, 5.00, 2.99), vect(40, 0, 1), vect(0, 0, 0),
            vect(-4.85, 3.67, 17.88), vect(41, 0, 1), vect(0, 0, 0),
            vect(-10.28, 0.00, 17.89), vect(40, 0, 1), vect(0, 0, 0),
            vect(-15.95, 5.75, 17.31), vect(41, 0, 1), vect(0, 0, 0),
            vect(-13.97, 8.00, -24.93), vect(40, 0, 1), vect(0, 0, 0),
            vect(-28.33, 6.00, -8.23), vect(41, 0, 1), vect(0, 0, 0),
            vect(-7.58, 5.00, -3.61), vect(41, 0, 1), vect(0, 0, 0),
            vect(-16.00, 5.75, 22.64), vect(41, 0, 1), vect(0, 0, 0),
            vect(-39.34, -2.12, 50.14), vect(40, 0, 1), vect(0, 0, 0),
            vect(-44.27, 2.41, 44.28), vect(40, 0, 1), vect(0, 0, 0),
            vect(-46.87, 8.53, 37.16), vect(40, 0, 0), vect(0, 0, 0),
            vect(-27.09, 1.63, 28.53), vect(40, 0, 1), vect(0, 0, 0),
            vect(-21.55, 5.75, 21.01), vect(41, 0, 1), vect(0, 0, 0),
            vect(-2.97, 8.00, -19.34), vect(41, 0, 1), vect(0, 0, 0),
            vect(-15.71, 9.49, -46.88), vect(40, 0, 1), vect(-17.25, 12.28, -50.56),
            vect(-21.15, 4.85, -56.92), vect(41, 0, 1), vect(0, 0, 0),
            vect(-5.61, 10.00, -88.07), vect(41, 0, 1), vect(0, 0, 0),
            vect(0.49, 11.00, -63.08), vect(40, 0, 1), vect(0, 0, 0),
            vect(10.89, 10.04, -51.30), vect(40, 0, 1), vect(0, 0, 0),
            vect(5.65, 1.00, -40.71), vect(41, 0, 1), vect(0, 0, 0),
            vect(-22.90, 8.00, -19.73), vect(41, 0, 1), vect(0, 0, 0),
            vect(-19.16, 9.50, -49.11), vect(41, 0, 1), vect(0, 0, 0),
            vect(-8.33, 5.00, -85.18), vect(40, 0, 1), vect(0, 0, 0),
            vect(-5.58, 10.00, -87.80), vect(41, 0, 1), vect(0, 0, 0),
            vect(19.55, 11.01, -87.68), vect(40, 0, 1), vect(0, 0, 0),
            vect(4.91, 4.82, -96.56), vect(41, 0, 1), vect(0, 0, 0),
            vect(8.63, 12.67, -123.70), vect(41, 0, 1), vect(0, 0, 0),
            vect(-16.09, 7.04, -138.80), vect(41, 0, 1), vect(0, 0, 0),
            vect(-48.08, 5.28, -132.20), vect(41, 0, 1), vect(0, 0, 0),
            vect(-28.03, 4.32, -159.00), vect(40, 0, 1), vect(0, 0, 0),
            vect(-31.90, 4.75, -163.92), vect(40, 0, 1), vect(0, 0, 0),
            vect(-42.35, 3.78, -156.35), vect(40, 0, 1), vect(0, 0, 0),
            vect(-44.27, 4.32, -143.61), vect(41, 0, 1), vect(0, 0, 0),
            vect(-11.08, 1.77, -117.12), vect(40, 0, 1), vect(0, 0, 0),
            vect(-15.17, 6.32, -108.72), vect(41, 0, 1), vect(0, 0, 0),
            vect(-1.50, 12.67, -113.76), vect(41, 0, 1), vect(0, 0, 0),
            vect(-8.03, 7.04, -139.50), vect(40, 0, 1), vect(0, 0, 0),
            vect(5.03, 6.75, -135.12), vect(41, 0, 1), vect(0, 0, 0),
            vect(-22.71, 4.25, -123.58), vect(41, 0, 1), vect(0, 0, 0),
            vect(-48.29, 5.28, -132.41), vect(41, 0, 1), vect(0, 0, 0),
            vect(-22.57, 4.32, -124.03), vect(41, 0, 1), vect(0, 0, 0),
            vect(-10.97, 6.99, -104.05), vect(41, 0, 1), vect(0, 0, 0),
            vect(-17.54, 5.01, -81.82), vect(40, 0, 1), vect(0, 0, 0),
            vect(-14.90, 9.74, -76.17), vect(41, 0, 1), vect(0, 0, 0),
            vect(20.10, 11.01, -83.23), vect(41, 0, 1), vect(0, 0, 0),
            vect(8.80, 10.04, -50.66), vect(41, 0, 1), vect(0, 0, 0),
            vect(-16.33, 5.75, 15.80), vect(40, 0, 1), vect(0, 0, 0),
            vect(-20.06, -0.16, 18.23), vect(41, 0, 1), vect(-14.58, -0.41, 18.50),
            vect(-12.10, 5.75, 26.66), vect(41, 0, 1), vect(0, 0, 0),
            vect(-46.77, 8.52, 36.65), vect(40, 0, 0), vect(0, 0, 0),
            vect(-30.98, 4.02, 21.52), vect(41, 0, 1), vect(0, 0, 0),
            vect(13.28, 4.19, 9.54), vect(40, 0, 1), vect(0, 0, 0),
            vect(18.38, 2.67, -3.12), vect(41, 0, 1), vect(0, 0, 0),
            vect(-14.66, 5.02, -41.68), vect(41, 0, 1), vect(0, 0, 0),
            vect(23.08, 5.00, -87.72), vect(40, 0, 1), vect(0, 0, 0),
            vect(22.85, 4.88, -93.00), vect(40, 0, 1), vect(0, 0, 0),
            vect(13.11, 4.88, -104.37), vect(41, 0, 1), vect(16.92, 4.47, -100.60),
            vect(7.20, 10.00, -80.51), vect(40, 0, 1), vect(0, 0, 0),
            vect(3.05, 9.74, -63.78), vect(41, 0, 1), vect(0, 0, 0),
            vect(25.66, 5.00, -90.25), vect(40, 0, 1), vect(0, 0, 0),
            vect(22.16, 11.01, -84.71), vect(41, 0, 1), vect(0, 0, 0),
            vect(-16.97, 9.51, -47.04), vect(40, 0, 1), vect(0, 0, 0),
            vect(-14.81, 9.74, -75.80), vect(41, 0, 1), vect(0, 0, 0),
            vect(-17.63, 8.00, -22.52), vect(41, 0, 1), vect(0, 0, 0),
            vect(-4.12, 5.00, 2.39), vect(41, 0, 1), vect(0, 0, 0),
            vect(12.81, 10.04, -50.10), vect(41, 0, 1), vect(0, 0, 0),
            vect(1.45, 4.85, -81.70), vect(41, 0, 1), vect(-3.17, 4.67, -75.95),
            vect(-3.81, 9.74, -61.53), vect(40, 0, 1), vect(0, 0, 0),
            vect(13.42, 7.83, -61.18), vect(41, 0, 1), vect(0, 0, 0),
            vect(-7.26, 5.00, -0.58), vect(41, 0, 1), vect(0, 0, 0),
            vect(-32.29, 4.02, 22.38), vect(41, 0, 1), vect(0, 0, 0),
            vect(-44.92, 0.00, 29.12), vect(41, 0, 1), vect(0, 0, 0),
            vect(-27.79, -0.16, 19.89), vect(40, 0, 1), vect(0, 0, 0),
            vect(-29.84, 4.02, 20.90), vect(40, 0, 0), vect(0, 0, 0),
            vect(-22.19, 5.75, 21.35), vect(40, 0, 1), vect(0, 0, 0),
            vect(-16.90, 5.75, 5.44), vect(40, 0, 1), vect(0, 0, 0),
            vect(5.93, 0.00, -2.46), vect(41, 0, 1), vect(0, 0, 0),
            vect(3.42, 5.00, -0.48), vect(41, 0, 1), vect(0, 0, 0),
            vect(7.99, 5.01, -25.38), vect(41, 0, 1), vect(-1.21, 7.95, -19.87),
            vect(-16.96, 5.75, 5.20), vect(40, 0, 0), vect(0, 0, 0),
            vect(-27.03, 6.00, -6.90), vect(40, 0, 0), vect(0, 0, 0),
            vect(-19.20, 5.75, 6.19), vect(41, 0, 1), vect(0, 0, 0),
            vect(-19.87, 8.00, -22.41), vect(40, 0, 0), vect(0, 0, 0),
            vect(-5.94, 8.00, -25.11), vect(41, 0, 1), vect(0, 0, 0),
            vect(-16.91, 9.51, -47.03), vect(40, 0, 1), vect(0, 0, 0),
            vect(-13.13, 8.00, -27.67), vect(40, 0, 1), vect(0, 0, 0),
            vect(-12.98, 6.23, -49.06), vect(40, 0, 1), vect(0, 0, 0),
            vect(-11.74, 2.98, -52.87), vect(41, 0, 1), vect(0, 0, 0),
            vect(-6.69, 8.74, -51.72), vect(41, 0, 1), vect(0, 0, 0),
            vect(-13.28, 8.00, -27.63), vect(41, 0, 0), vect(0, 0, 0),
            vect(-24.00, 8.00, -18.49), vect(41, 0, 1), vect(0, 0, 0),
            vect(-46.75, 8.52, 36.65), vect(41, 0, 1)
        ]
    )
    # More orbs, for checkpoints with several: the checkpoint's number, then the orb. All of a
    # checkpoint's orbs have to be grabbed, in any order.
    cpExtraOrbs = hintPack(
        [
            vect(12, 3.35, 0), vect(-15.87, 2.65, 5.16),
            vect(30, 7.15, 0), vect(-19.54, 20.40, -71.61),
            vect(56, 3.8, 0), vect(-9.68, 6.03, 19.68),
            vect(59, 4, 0), vect(-19.73, 2.13, 18.48),
            vect(65, 5, 0), vect(15.07, 14.18, -88.84),
            vect(75, 5, 0), vect(-4.44, 11.77, -66.99),
            vect(80, 3, 0), vect(-26.67, 4.11, 27.55),
            vect(87, 3, 0), vect(-6.80, 15.24, -2.78),
            vect(90, 1.5, 0), vect(-24.98, 8.82, -3.76),
            vect(99, 4, 0), vect(-16.19, 2.05, 4.38)
        ]
    )
    # Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default
    cpSizes = hintPack(
        [
            vect(4, 0, 3.5), vect(5, 3.5, 3), vect(6, 3, 4.4), vect(7, 4.4, 3.5),
            vect(8, 3.5, 0), vect(10, 0, 4), vect(11, 4, 3), vect(12, 3, 2.85),
            vect(13, 2.85, 0), vect(18, 0, 7.5), vect(19, 7.5, 2.05), vect(20, 2.05, 0),
            vect(24, 0, 5), vect(25, 5, 5.75), vect(26, 5.75, 6.35), vect(27, 6.35, 0),
            vect(29, 0, 4), vect(30, 4, 0), vect(31, 0, 3.65), vect(32, 3.65, 0),
            vect(53, 0, 3.3), vect(54, 3.3, 4.2), vect(55, 4.2, 0), vect(56, 0, 3.25),
            vect(57, 3.25, 7), vect(58, 7, 3.2), vect(59, 3.2, 0), vect(65, 3, 3.5),
            vect(66, 3.5, 3.35), vect(67, 3.35, 0), vect(69, 0, 3.35), vect(70, 3.35, 0),
            vect(71, 3, 0), vect(73, 0, 4.95), vect(74, 4.95, 0), vect(75, 3, 0),
            vect(78, 5.35, 5.45), vect(79, 5.45, 0), vect(80, 3, 0), vect(83, 0, 4.9),
            vect(84, 4.9, 0), vect(86, 0, 5.6), vect(87, 5.6, 0), vect(89, 0, 3),
            vect(90, 3, 4), vect(91, 4, 0), vect(92, 0, 3), vect(93, 3, 5),
            vect(94, 5, 2.45), vect(95, 2.45, 0), vect(96, 0, 2.65), vect(97, 2.65, 5.5),
            vect(98, 5.5, 0), vect(99, 0, 7), vect(100, 7, 0)
        ]
    )
    # Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to
    # it lands. Clearing it there teleports the player to the checkpoint.
    cpLandings = hintPack(
        [
            vect(65, 0, 0), vect(19.03, 6.61, -98.14),
            vect(71, 0, 0), vect(-12.31, 9.74, -60.79),
            vect(75, 0, 0), vect(23.28, 4.87, -110.78),
            vect(78, 0, 0), vect(-7.71, 5.00, -3.66),
            vect(80, 0, 0), vect(-42.89, 8.54, 34.64),
            vect(81, 0, 0), vect(-21.79, 5.75, 21.10),
            vect(85, 0, 0), vect(-7.56, 5.00, -3.77),
            vect(89, 0, 0), vect(-27.06, 6.00, -3.27)
        ]
    )
    # Checkpoint rules: vect(checkpoint, rules, 0), rules adding up the freewalk (2
    # Grapple/Fireball, 4 On, 6 Fireball) and 8 * ((bhops + 7) % 8) (0 to 5 bhops, 7 for any
    # number)
    cpRules = hintPack(
        [
            vect(56, 2, 0),
            vect(57, 2, 0),
            vect(65, 2, 0),
            vect(67, 2, 0),
            vect(75, 2, 0),
            vect(80, 2, 0),
            vect(87, 2, 0),
            vect(90, 2, 0),
            vect(92, 2, 0)
        ]
    )
    # Other objects, as pairs: vect(checkpoint, value, code), then where it is. The code is
    # (kind + 14 * size * 20) / 100. Kinds: 0 anti-orb, 10 grapple orb, 11 anti-grapple orb,
    # 13 freewalk cloud. The value is its size.
    cpObjects = hintPack(
        [
            vect(5, 4.4, 12.32), vect(20.96, 3.90, -65.35),
            vect(19, 1.9, 5.32), vect(-42.18, 9.56, 34.43),
            vect(27, 2.5, 7), vect(15.71, 11.77, -48.81),
            vect(27, 2.5, 7), vect(11.65, 11.48, -47.33),
            vect(27, 2.5, 7), vect(13.93, 11.64, -46.77),
            vect(57, 1.5, 4.3), vect(-20.08, 6.66, 26.25),
            vect(66, 10, 28), vect(2.28, 3.31, -67.77),
            vect(79, 2.85, 8.08), vect(-38.77, 2.01, 31.39),
            vect(80, 10.25, 28.81), vect(-27.89, 11.41, 33.24),
            vect(80, 10, 28.11), vect(-30.58, 17.43, 37.33),
            vect(80, 10, 28.11), vect(-23.82, 17.83, 30.45),
            vect(80, 10, 28.11), vect(-29.18, 6.68, 37.63),
            vect(84, 2.85, 7.98), vect(-11.98, 6.90, 2.11),
            vect(92, 5.15, 14.42), vect(-14.93, 10.40, -30.85),
            vect(98, 1.5, 4.2), vect(-17.11, 9.66, -24.03)
        ]
    )
    # Checkpoints' own colors: vect(checkpoint, which, color), which 0 its ring, 1 its end ring,
    # 2 its end ring's light shaft, and color the color's index in cpDefaults' + 1.
    cpDefaults[7] = hintPack(
        [
            vect(86, 2, 1)
        ]
    )
