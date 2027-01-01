// OverPy runs this on each compiled script (#!postCompileHook in each course's main file), as
// Overwatch freezes while it reads a pasted script in, for longer the more text it reads (WP:
// Gibraltar, 2026-11-20: 4.7 s as compiled, 3.7 s without comments, 3.4 s minified too). It
// only changes how the script is written, never an element:
// - Every build loses its comments, the "#" comments OverPy copies in above actions.
// - Builds also lose their indentation, and their variables and subroutines get the shortest
//   names, unless VERSION has +no-minify (declarations.opy), for reading them in the Workshop
//   editor or Inspector.
// - Texts are kept off the edges Overwatch can break them at (offEdges).
// ballkour.com/make-course runs this file itself, in a browser, so it must end on content.

var STRING_OR_NAME = /"(?:[^"\\]|\\.)*"|[A-Za-z_][A-Za-z0-9_]*/g;
var COMMENT = /^\s*(?:"(?:[^"\\]|\\.)*"|\/\/.*)\s*$/;
var DECLARATION = /^\s*\d+: (\S+)\s*$/;
// The Workshop's own lowercase words, which a renamed variable or subroutine would take with it
var WORKSHOP_WORDS = ["rule", "disabled", "event", "conditions", "actions", "and", "of"];

var lines = content.split("\n");
// The settings above the variables keep everything
var variablesStart = lines.indexOf("variables {");
lines = lines.filter(function (line, i) {
    return i <= variablesStart || !COMMENT.test(line);
});

// The version's tags are in the description: "\n\nv2026.11.17-beta.00+course-maker+no-minify \n\n"
if (variablesStart >= 0 && !/\\n\\nv\S*\+no-minify[+ ]/.test(content)) {
    var subroutinesStart = lines.indexOf("subroutines {");
    var declarationsEnd = lines.indexOf("}", subroutinesStart >= 0 ? subroutinesStart : variablesStart);

    var uses = new Map();
    lines.slice(declarationsEnd).forEach(function (line) {
        (line.match(STRING_OR_NAME) || []).forEach(function (token) {
            uses.set(token, (uses.get(token) || 0) + 1);
        });
    });
    // Variables and subroutines, the most used first. A name both a global and a player variable
    // has (index) gets one short name for both.
    var names = [];
    lines.slice(variablesStart, declarationsEnd).forEach(function (line) {
        var declared = DECLARATION.exec(line);
        if (declared && names.indexOf(declared[1]) < 0) {
            names.push(declared[1]);
        }
    });
    names.sort(function (a, b) {
        return (uses.get(b) || 0) - (uses.get(a) || 0);
    });

    // A-Z, then AA, AB..., the names Overwatch gives variables itself
    var shortNames = new Map();
    names.forEach(function (name) {
        if (WORKSHOP_WORDS.indexOf(name) >= 0) {
            throw new Error("minify.js can't rename '" + name + "', a word the Workshop uses too");
        }
        var n = shortNames.size;
        var letter = function (i) {
            return String.fromCharCode(65 + i);
        };
        shortNames.set(name, n < 26 ? letter(n) : letter(Math.floor(n / 26) - 1) + letter(n % 26));
    });

    lines = lines.slice(0, variablesStart).concat(
        lines
            .slice(variablesStart)
            .map(function (line) {
                return line.trim().replace(STRING_OR_NAME, function (token) {
                    return shortNames.get(token) || token;
                });
            })
            .filter(function (line) {
                return line !== "";
            })
    );
}

/* Overwatch reads a pasted script in blocks of 2,048 bytes, and the rest of a text across an edge
   between two of them came out as another part of the script in-game: "5 + R: Done" as "5 +
   <fgFFFFF Collision With Players(Event Player);…" (user, 2026-12-29), from an earlier block's same
   place. So spaces go before its quote, which cost no elements, until it's past the edge, with each
   line's end as one byte or as two (Windows). A rule's go before the whole line, as OverPy can't
   read rule (  "Name") back, and the settings on top are left alone. ballkour.com does it itself (the
   same function in its index.html), as it puts the host's settings in later, which moves everything
   after them: it runs this with importScripts, which OverPy doesn't have. */
function offEdges(code) {
    var EDGE = 2048, CODE_STRING = /"(?:[^"\\]|\\.)*"/g;
    var bytes = function (s) {
        var n = 0;
        for (var i = 0; i < s.length; i++) {
            var c = s.charCodeAt(i);
            // Half of a pair (an emoji's) is 2 of its 4
            n += c < 0x80 ? 1 : c < 0x800 || (c >= 0xd800 && c < 0xe000) ? 2 : 3;
        }
        return n;
    };
    var out = "", done = 0, at = 0, breaks = 0, from = code.indexOf("\nvariables {"), m;
    while ((m = CODE_STRING.exec(code))) {
        var before = code.slice(done, m.index), size = bytes(m[0]), spaces = 0;
        var rule = /(?:^|\n)((?:disabled )?rule ?\()$/.exec(before), head = rule ? rule[1].length : 0;
        at += bytes(before);
        breaks += before.split("\n").length - 1;
        var crosses = function (start) {
            return Math.floor(start / EDGE) !== Math.floor((start + size - 1) / EDGE);
        };
        while (m.index > from && size < EDGE / 2 && (crosses(at + spaces) || crosses(at + breaks + spaces))) {
            spaces++;
        }
        out += before.slice(0, before.length - head) + " ".repeat(spaces) + before.slice(before.length - head) + m[0];
        at += spaces + size;
        done = m.index + m[0].length;
    }
    return out + code.slice(done);
}

content = lines.join("\n");
if (typeof importScripts === "undefined") {
    content = offEdges(content);
}
content;
