#!mainFile "3-paraíso.opy"
# 1 once a checkpoint has other objects (cpObjects) or rules (cpRules:
# freewalk, bhops), which Expand Data then reads (HAS_OBJECTS, HAS_FREEWALK); tools/editor.py
# sets them
#!define CP_OBJECTS 0
#!define FREEWALK 0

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
    # 100 m above CP 0, [6] the horizontal angle they face, and [8] how many degrees
    # lower than usual they look
    cpDefaults[6] = 180
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, shield bounces, isPiledriverAllowed), and its
    # orb location, or vect(0, 0, 0) without an orb. Put it where the jump takes the player. The
    # final checkpoint only has its location.
    # Grapples and shield bounces: how many each attempt gets (0 to 5, 7 for any number), + 8
    # times the seconds between them (0 to 5).
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(9.18, 4.99, -91.19), vect(0, 0, 1), vect(0, 0, 0),
            vect(17.75, 5.00, -93.00), vect(7, 0, 1), vect(0, 0, 0),
            vect(34.19, 5.00, -106.95), vect(0, 1, 1), vect(0, 0, 0),
            vect(14.04, 4.88, -107.30), vect(7, 1, 1), vect(0, 0, 0),
            vect(-1.69, 11.00, -84.34), vect(7, 1, 1), vect(0, 0, 0),
            vect(20.61, 3.00, -71.83), vect(0, 0, 1), vect(0, 0, 0),
            vect(22.44, 3.00, -59.43), vect(7, 0, 1), vect(0, 0, 0),
            vect(12.30, 1.78, -43.47), vect(7, 1, 1), vect(0, 0, 0),
            vect(-2.86, 8.00, -20.14), vect(7, 1, 1), vect(0, 0, 0),
            vect(-3.55, 5.00, 2.99), vect(0, 0, 1), vect(0, 0, 0),
            vect(-4.85, 3.67, 17.88), vect(7, 1, 1), vect(0, 0, 0),
            vect(-18.65, 8.00, -21.92), vect(0, 0, 1), vect(0, 0, 0),
            vect(-28.33, 6.00, -8.23), vect(7, 0, 1), vect(0, 0, 0),
            vect(-7.58, 5.00, -3.61), vect(7, 1, 1), vect(0, 0, 0),
            vect(-16.00, 5.75, 22.64), vect(7, 1, 1), vect(0, 0, 0),
            vect(-27.16, -2.14, 53.44), vect(7, 1, 1), vect(0, 0, 0),
            vect(-48.31, 2.14, 45.07), vect(0, 1, 1), vect(0, 0, 0),
            vect(-51.49, 1.43, 25.74), vect(7, 1, 1), vect(0, 0, 0),
            vect(-27.37, 1.65, 28.16), vect(0, 0, 1), vect(0, 0, 0),
            vect(-21.55, 5.75, 21.01), vect(7, 1, 1), vect(0, 0, 0),
            vect(-2.97, 8.00, -19.34), vect(7, 1, 1), vect(0, 0, 0),
            vect(-15.71, 9.49, -46.88), vect(0, 0, 1), vect(0, 0, 0),
            vect(-21.15, 4.85, -56.92), vect(7, 1, 1), vect(0, 0, 0),
            vect(-5.61, 10.00, -88.07), vect(7, 1, 1), vect(0, 0, 0),
            vect(0.49, 11.00, -63.08), vect(0, 0, 1), vect(0, 0, 0),
            vect(10.02, 10.04, -53.76), vect(0, 0, 1), vect(0, 0, 0),
            vect(5.65, 1.00, -40.71), vect(7, 1, 1), vect(0, 0, 0),
            vect(-22.90, 8.00, -19.73), vect(7, 1, 1), vect(0, 0, 0),
            vect(-19.16, 9.50, -49.11), vect(7, 1, 1), vect(0, 0, 0),
            vect(-8.33, 5.00, -85.18), vect(0, 0, 1), vect(0, 0, 0),
            vect(-6.35, 10.00, -86.90), vect(7, 1, 1), vect(0, 0, 0),
            vect(26.06, 5.00, -104.43), vect(7, 1, 1), vect(0, 0, 0),
            vect(19.55, 11.01, -87.68), vect(0, 0, 1), vect(0, 0, 0),
            vect(4.91, 4.82, -96.56), vect(7, 1, 1), vect(0, 0, 0),
            vect(8.63, 12.67, -123.70), vect(7, 1, 1), vect(0, 0, 0),
            vect(-16.09, 7.04, -138.80), vect(7, 1, 1), vect(0, 0, 0),
            vect(-48.08, 5.28, -132.20), vect(7, 1, 1), vect(0, 0, 0),
            vect(-28.03, 4.32, -159.00), vect(0, 0, 1), vect(0, 0, 0),
            vect(-31.90, 4.75, -163.92), vect(0, 0, 1), vect(0, 0, 0),
            vect(-42.35, 3.78, -156.35), vect(0, 0, 1), vect(0, 0, 0),
            vect(-44.27, 4.32, -143.61), vect(7, 1, 1), vect(0, 0, 0),
            vect(-11.08, 1.77, -117.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(-14.52, 6.34, -109.04), vect(7, 1, 1), vect(0, 0, 0),
            vect(-1.50, 12.67, -113.76), vect(7, 1, 1), vect(0, 0, 0),
            vect(-8.03, 7.04, -139.50), vect(0, 0, 1), vect(0, 0, 0),
            vect(5.03, 6.75, -135.12), vect(7, 1, 1), vect(0, 0, 0),
            vect(-22.71, 4.25, -123.58), vect(7, 1, 1), vect(0, 0, 0),
            vect(-48.29, 5.28, -132.41), vect(7, 1, 1), vect(0, 0, 0),
            vect(-22.57, 4.32, -124.03), vect(7, 1, 1), vect(0, 0, 0),
            vect(-10.97, 6.99, -104.05), vect(7, 1, 1), vect(0, 0, 0),
            vect(-18.15, 5.01, -80.34), vect(0, 0, 1), vect(0, 0, 0),
            vect(-14.90, 9.74, -76.17), vect(7, 1, 1), vect(0, 0, 0),
            vect(20.10, 11.01, -83.23), vect(7, 1, 1), vect(0, 0, 0),
            vect(8.45, 10.81, -49.45), vect(7, 1, 1), vect(0, 0, 0),
            vect(-16.07, 6.76, 16.67), vect(0, 1, 1), vect(0, 0, 0),
            vect(-20.06, -0.16, 18.23), vect(7, 1, 1), vect(0, 0, 0),
            vect(-13.25, 5.75, 27.06), vect(7, 1, 1), vect(0, 0, 0),
            vect(-61.88, -2.14, 68.41), vect(7, 1, 1), vect(0, 0, 0),
            vect(-35.23, 4.03, 23.95), vect(7, 1, 1), vect(0, 0, 0),
            vect(13.28, 4.19, 9.54), vect(0, 0, 1), vect(0, 0, 0),
            vect(18.38, 2.67, -3.12), vect(7, 1, 1), vect(0, 0, 0),
            vect(-14.66, 5.02, -41.68), vect(7, 1, 1), vect(0, 0, 0),
            vect(23.08, 5.00, -87.72), vect(0, 0, 1), vect(0, 0, 0),
            vect(22.85, 4.88, -93.00), vect(0, 0, 1), vect(0, 0, 0),
            vect(19.03, 6.61, -98.14), vect(7, 1, 1), vect(0, 0, 0),
            vect(7.96, 10.00, -81.59), vect(7, 1, 1), vect(0, 0, 0),
            vect(15.21, 2.99, -49.11), vect(7, 1, 1), vect(0, 0, 0),
            vect(13.96, 10.04, -51.00), vect(7, 1, 1), vect(0, 0, 0),
            vect(25.66, 5.00, -90.25), vect(0, 0, 1), vect(0, 0, 0),
            vect(22.16, 11.01, -84.71), vect(7, 1, 1), vect(0, 0, 0),
            vect(-27.35, 7.87, -57.25), vect(7, 1, 1), vect(0, 0, 0),
            vect(-9.88, 5.00, -78.57), vect(7, 1, 1), vect(0, 0, 0),
            vect(-17.63, 8.00, -22.52), vect(7, 1, 1), vect(0, 0, 0),
            vect(-4.12, 5.00, 2.39), vect(7, 1, 1), vect(0, 0, 0),
            vect(12.29, 10.04, -50.39), vect(0, 1, 1), vect(0, 0, 0),
            vect(-20.95, 4.85, -57.38), vect(7, 1, 1), vect(0, 0, 0),
            vect(16.84, 4.88, -100.58), vect(7, 1, 1), vect(0, 0, 0),
            vect(-3.81, 9.74, -61.53), vect(0, 0, 1), vect(0, 0, 0),
            vect(13.42, 7.83, -61.18), vect(7, 1, 1), vect(0, 0, 0),
            vect(-14.93, 5.75, 17.91), vect(0, 0, 1), vect(0, 0, 0),
            vect(-30.09, 4.03, 21.03), vect(7, 1, 1), vect(0, 0, 0),
            vect(-19.87, 8.00, -22.41), vect(7, 1, 1), vect(0, 0, 0),
            vect(-63.53, -2.00, 51.52), vect(7, 1, 1), vect(0, 0, 0),
            vect(-21.45, 5.75, 20.95), vect(7, 1, 1), vect(0, 0, 0),
            vect(-19.64, 1.00, -36.69), vect(7, 1, 1), vect(0, 0, 0),
            vect(13.34, 4.88, -102.45), vect(7, 1, 1), vect(0, 0, 0),
            vect(-7.65, 7.04, -139.10), vect(7, 1, 1), vect(0, 0, 0),
            vect(-11.39, 8.00, -97.87), vect(7, 1, 1), vect(0, 0, 0),
            vect(11.61, 7.83, -65.06), vect(7, 1, 1), vect(0, 0, 0),
            vect(-7.84, 8.74, -53.14), vect(7, 1, 1), vect(0, 0, 0),
            vect(-4.85, 0.00, 23.68), vect(7, 1, 1), vect(0, 0, 0),
            vect(-60.32, -2.00, 43.14), vect(7, 1, 1), vect(0, 0, 0),
            vect(-18.95, 5.75, 19.24), vect(7, 1, 1), vect(0, 0, 0),
            vect(-18.64, 9.49, -49.18), vect(7, 1, 1), vect(0, 0, 0),
            vect(8.48, 1.07, -1.28), vect(7, 1, 1), vect(0, 0, 0),
            vect(19.28, 3.00, -65.92), vect(7, 1, 1), vect(0, 0, 0),
            vect(-12.70, 8.00, -25.17), vect(7, 1, 1), vect(0, 0, 0),
            vect(28.68, 4.88, -110.37), vect(7, 1, 1), vect(0, 0, 0),
            vect(-9.66, 2.97, -48.15), vect(0, 0, 1), vect(0, 0, 0),
            vect(-5.96, 8.74, -52.41), vect(7, 1, 1), vect(0, 0, 0),
            vect(-46.38, -3.18, 81.13)
        ]
    )
