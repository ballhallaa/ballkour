rule "Hint Routes":
    # Written by tools/editor.py import: record routes with the course editor instead of editing by hand.
    # hintData[b]: the routes from cps[10b] to cps[10b + 10] as one vector array, which
    # hintPack (src/hint-pack.js) packs into one string, 2 symbols a number, and Hints:
    # Decompress Routes unpacks. One line per CP, its number in a /* */ comment, as
    # the script reads what's inside hintPack's brackets as JavaScript, which a # comment
    # breaks. Per CP, the route to the next one: vect(keyframe count,
    # action count, anchor count), then its keyframe positions, interpolated in time during
    # playback; seconds into the route of each keyframe, three to a vector; vect(startTime,
    # endTime, action) in seconds into the route, action indexing hintColors; and where each
    # action grappled to, or vect(0, 0, 0) if it isn't a grapple (none if nothing grapples).
    # A CP without a hint is vect(0, 0, 0).
    hintData = []
