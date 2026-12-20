// OverPy runs this on each compiled script (#!postCompileHook in each course's main file), as
// Overwatch freezes while it reads a pasted script in, for longer the more text it reads (WP:
// Gibraltar, 2026-11-20: 4.7 s as compiled, 3.7 s without comments, 3.4 s minified too). It
// only changes how the script is written, never an element:
// - Every build loses its comments, the "#" comments OverPy copies in above actions.
// - Builds also lose their indentation, and their variables and subroutines get the shortest
//   names, unless VERSION has +no-minify (declarations.opy), for reading them in the Workshop
//   editor or Inspector.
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

// The version's tags are in the description: "\n\nv2026.11.17-beta.00+editor+no-minify \n\n"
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

content = lines.join("\n");
content;
