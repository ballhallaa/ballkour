#!mainFile "2-blizzard-world.opy"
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
            vect(3.011, -1.85, -6.987), vect(0, 0, 1), vect(0, 0, 0),
            vect(3.112, -4.1, -15.46), vect(7, 1, 1), vect(0, 0, 0),
            vect(-12.488, -4.1, -28.956), vect(7, 1, 1), vect(0, 0, 0),
            vect(-15.061, -4.1, -6.952), vect(7, 1, 1), vect(0, 0, 0),
            vect(-2.567, -0.1, 10.363), vect(7, 1, 1), vect(0, 0, 0),
            vect(22.806, -4.1, -6.891), vect(7, 1, 1), vect(0, 0, 0),
            vect(14.15, -5.1, 16.387), vect(7, 0, 1), vect(0, 0, 0),
            vect(-0.759, -5.1, 16.522), vect(0, 0, 1), vect(0, 0, 0),
            vect(-8.024, -5.1, 16.514), vect(7, 1, 1), vect(0, 0, 0),
            vect(-25.24, -2, 8.244), vect(7, 1, 1), vect(0, 0, 0),
            vect(2.963, -0.1, 21.386), vect(7, 1, 1), vect(0, 0, 0),
            vect(-8.597, 6, 48.236), vect(7, 1, 1), vect(0, 0, 0),
            vect(-10.812, -4.1, -1.167), vect(7, 1, 1), vect(0, 0, 0),
            vect(-2.16, 2.5, 14.995), vect(7, 1, 1), vect(0, 0, 0),
            vect(-12.01, 1.013, 34.086), vect(7, 1, 1), vect(0, 0, 0),
            vect(-9.78, 1.894, 65.491), vect(7, 0, 1), vect(0, 0, 0),
            vect(18.006, 2, 78.984), vect(7, 1, 1), vect(0, 0, 0),
            vect(37.491, 2.001, 78.629), vect(7, 0, 1), vect(0, 0, 0),
            vect(28.438, 5.938, 69.758), vect(7, 1, 1), vect(0, 0, 0),
            vect(-2.009, -0.971, 100.167), vect(7, 1, 1), vect(0, 0, 0),
            vect(-19.706, 0.286, 115.325), vect(7, 1, 1), vect(0, 0, 0),
            vect(-39.196, -0.135, 122.632), vect(7, 1, 1), vect(0, 0, 0),
            vect(-17.044, 2.099, 81.878), vect(7, 1, 1), vect(0, 0, 0),
            vect(3.142, 8.105, 80.104), vect(7, 1, 1), vect(0, 0, 0),
            vect(-40.516, -0.205, 111.274), vect(7, 1, 1), vect(0, 0, 0),
            vect(-32.354, 5.805, 100.072), vect(7, 1, 1), vect(0, 0, 0),
            vect(-9.743, -0.971, 110.646), vect(7, 1, 1), vect(0, 0, 0),
            vect(11.236, 6, 92.128), vect(7, 1, 1), vect(0, 0, 0),
            vect(22.295, 6, 57.364), vect(7, 1, 1), vect(0, 0, 0),
            vect(2.488, 3.6, 43.773), vect(7, 1, 1), vect(0, 0, 0),
            vect(11.297, 6, 83.438), vect(7, 1, 1), vect(0, 0, 0),
            vect(-12.436, 1.927, 88.845), vect(7, 1, 1), vect(0, 0, 0),
            vect(-29.986, 11.896, 88.363), vect(7, 1, 1), vect(0, 0, 0),
            vect(-66.556, 6.329, 102.812), vect(0, 0, 1), vect(0, 0, 0),
            vect(-56.331, 4.718, 92.693), vect(0, 0, 1), vect(0, 0, 0),
            vect(-62.475, 6.241, 84.122), vect(0, 0, 1), vect(0, 0, 0),
            vect(-63.286, 5.689, 99.603), vect(7, 1, 1), vect(0, 0, 0),
            vect(-75.88, 0.795, 118.482), vect(7, 1, 1), vect(0, 0, 0),
            vect(-121.605, -0.053, 110.725), vect(7, 1, 1), vect(0, 0, 0),
            vect(-109.674, -4.25, 111.782), vect(0, 0, 1), vect(0, 0, 0),
            vect(-103.549, -2.25, 100.17), vect(7, 1, 1), vect(0, 0, 0),
            vect(-128.399, 1.75, 91.229), vect(7, 1, 1), vect(0, 0, 0),
            vect(-110.239, -4.25, 113.923), vect(7, 1, 1), vect(0, 0, 0),
            vect(-114.552, 4.75, 129.523), vect(0, 0, 1), vect(0, 0, 0),
            vect(-105.666, 4.747, 141.857), vect(7, 1, 1), vect(0, 0, 0),
            vect(-95.923, -1.253, 109.751), vect(0, 0, 1), vect(0, 0, 0),
            vect(-109.511, -4.25, 121.231), vect(0, 0, 1), vect(0, 0, 0),
            vect(-97.917, -1.253, 116.947), vect(7, 1, 1), vect(0, 0, 0),
            vect(-138.975, 0.747, 130.492), vect(7, 1, 1), vect(0, 0, 0),
            vect(-104.378, 4.75, 131.192), vect(7, 1, 1), vect(0, 0, 0),
            vect(-60.888, 0.747, 124.561), vect(7, 1, 1), vect(0, 0, 0),
            vect(-78.806, 6.575, 99.486), vect(7, 1, 1), vect(0, 0, 0),
            vect(-42.825, -0.241, 116.719), vect(7, 1, 1), vect(0, 0, 0),
            vect(-35.323, 5.805, 93.245), vect(7, 1, 1), vect(0, 0, 0),
            vect(-21.563, 1.917, 80.519), vect(7, 1, 1), vect(0, 0, 0),
            vect(-4.203, 6, 53.199), vect(0, 0, 1), vect(0, 0, 0),
            vect(-2.225, 2, 67.376), vect(7, 1, 1), vect(0, 0, 0),
            vect(20.274, 2, 66.958), vect(0, 0, 1), vect(0, 0, 0),
            vect(18.322, 4.541, 68.009), vect(0, 0, 1), vect(0, 0, 0),
            vect(21.55, 6, 57.536), vect(7, 1, 1), vect(0, 0, 0),
            vect(6.128, -0.09, 38.622), vect(0, 0, 1), vect(0, 0, 0),
            vect(4.425, 3.6, 40.507), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.62, 3.6, 43.804), vect(0, 0, 1), vect(0, 0, 0),
            vect(-8.523, 6, 48.221), vect(7, 1, 1), vect(0, 0, 0),
            vect(-41.591, -0.394, 75.849), vect(7, 1, 1), vect(0, 0, 0),
            vect(-61.357, 6.359, 81.3), vect(7, 1, 1), vect(0, 0, 0),
            vect(-41.03, 9.425, 102.345), vect(7, 1, 1), vect(0, 0, 0),
            vect(-6.045, 1.881, 66.85), vect(7, 1, 1), vect(0, 0, 0),
            vect(7.874, -0.09, 43.955), vect(7, 1, 1), vect(0, 0, 0),
            vect(12.82, -5, 21.437), vect(0, 0, 1), vect(0, 0, 0),
            vect(9.84, 0, 21.521), vect(7, 1, 1), vect(0, 0, 0),
            vect(1.022, -4.1, -0.224), vect(0, 0, 1), vect(0, 0, 0),
            vect(0.301, 1.78, 4.124), vect(7, 1, 1), vect(0, 0, 0),
            vect(18.269, -0.847, -7), vect(7, 0, 1), vect(0, 0, 0),
            vect(18.598, -5.096, 7.558), vect(0, 0, 1), vect(0, 0, 0),
            vect(10.005, 0, 11.922), vect(7, 1, 1), vect(0, 0, 0),
            vect(-4.956, 0, 26.835), vect(7, 0, 1), vect(0, 0, 0),
            vect(-4.917, 0.008, 44.877), vect(0, 0, 1), vect(0, 0, 0),
            vect(-6.091, 6.097, 48.213), vect(7, 1, 1), vect(0, 0, 0),
            vect(23.501, 6, 61.909), vect(7, 1, 1), vect(0, 0, 0),
            vect(4.102, -0.971, 107.906), vect(0, 0, 1), vect(0, 0, 0),
            vect(16.166, -0.971, 96.608), vect(7, 1, 1), vect(0, 0, 0),
            vect(11.662, 6, 92.034), vect(0, 0, 1), vect(0, 0, 0),
            vect(11.113, 2, 81.002), vect(0, 0, 1), vect(0, 0, 0),
            vect(6.542, 6, 81.517), vect(0, 0, 1), vect(0, 0, 0),
            vect(3.238, 7.917, 79.977), vect(7, 1, 1), vect(0, 0, 0),
            vect(-46.083, -0.205, 64.609), vect(7, 1, 1), vect(0, 0, 0),
            vect(-56.83, 5.418, 82.844), vect(0, 0, 1), vect(0, 0, 0),
            vect(-40.117, -0.205, 82.926), vect(0, 0, 1), vect(0, 0, 0),
            vect(-42.545, 4.723, 89.936), vect(7, 1, 1), vect(0, 0, 0),
            vect(-37.447, -0.359, 122.8), vect(0, 0, 1), vect(0, 0, 0),
            vect(-41.957, -0.205, 133.756), vect(7, 1, 1), vect(0, 0, 0),
            vect(-61.432, 0.747, 126.449), vect(0, 0, 1), vect(0, 0, 0),
            vect(-57.78, -0.21, 128.12), vect(7, 1, 1), vect(0, 0, 0),
            vect(-78.123, 0.597, 127.947), vect(7, 1, 1), vect(0, 0, 0),
            vect(-108.472, 4.846, 138.498), vect(7, 1, 1), vect(0, 0, 0),
            vect(-97.142, -1.252, 101.891), vect(7, 1, 1), vect(0, 0, 0),
            vect(-97.889, 4.747, 143.351), vect(7, 1, 1), vect(0, 0, 0),
            vect(-76.435, 0.747, 139.58), vect(7, 1, 1), vect(0, 0, 0),
            vect(-81.98, 6.772, 104.388), vect(0, 0, 1), vect(0, 0, 0),
            vect(-71.238, 0.793, 114.628), vect(7, 0, 1), vect(-54.38, 4.39, 122.54),
            vect(-42.78, 3.797, 129.447), vect(7, 1, 1), vect(0, 0, 0),
            vect(-10.367, 1.9, 86.273), vect(0, 0, 1), vect(0, 0, 0),
            vect(-0.622, 6.034, 81.12), vect(0, 0, 1), vect(0, 0, 0),
            vect(8.636, 1.9, 74.911), vect(7, 0, 1), vect(-8.42, 5.49, 75.7),
            vect(-0.685, 6.504, 81.114), vect(7, 0, 1), vect(0, 0, 0),
            vect(-1.234, 1.173, 60.973), vect(7, 1, 1), vect(0, 0, 0),
            vect(3.214, -0.097, 30.035), vect(7, 1, 1), vect(0, 0, 0),
            vect(-7.198, -4, -16.403), vect(7, 0, 1), vect(2.18, -0.37, -7.37),
            vect(2.854, 0, 7.195), vect(0, 0, 1), vect(0, 0, 0),
            vect(2.966, -1.85, -6.891)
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
