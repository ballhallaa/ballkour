// All of a course's packed data, hint routes (user, 2026-11-26: elements) and CP data
// (2026-11-27), denser than OverPy's compress(): 2 characters a number instead of 3, from an
// alphabet of HINT_BASE symbols, so a vector is 6 characters and a "0" between vectors,
// 7 in all instead of 10.
// Numbers keep 2 decimals, from -HINT_OFFSET to HINT_BASE² / 100 - HINT_OFFSET (±1230).
// Symbols only, like OverPy's own alphabet, which leaves out letters and digits: arrows
// (U+2190-21FF), mathematical operators (U+2200-22FF), and box drawing (U+2500-257F).
//
// hintPack([vect(...), ...]): the vectors as one string literal (Hints: Decompress Scratch)
// hintAlphabet(1): the alphabet, as a string literal (hintAlphabetText)
var HINT_ALPHABET = "";
[[0x2190, 0x21ff], [0x2200, 0x22ff], [0x2500, 0x257f]].forEach(function (range) {
  for (var code = range[0]; code <= range[1]; code++) {
    HINT_ALPHABET += String.fromCharCode(code);
  }
});
var HINT_BASE = HINT_ALPHABET.length;
var HINT_OFFSET = Math.floor((HINT_BASE * HINT_BASE) / 200);

function hintNumber(n) {
  var index = Math.round((n + HINT_OFFSET) * 100);
  if (!(index >= 0 && index < HINT_BASE * HINT_BASE)) {
    throw new Error("hintPack: " + n + " is out of range (±" + HINT_OFFSET + ")");
  }
  return HINT_ALPHABET[index % HINT_BASE] + HINT_ALPHABET[Math.floor(index / HINT_BASE)];
}

typeof alphabetOnly !== "undefined"
  ? JSON.stringify(HINT_ALPHABET)
  : JSON.stringify(
      data.map((v) => hintNumber(v.x) + hintNumber(v.y) + hintNumber(v.z)).join("0")
    );
