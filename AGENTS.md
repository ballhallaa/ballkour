# Ballkour: notes for contributors and coding agents

Ballkour is a Wrecking Ball parkour mode for the Overwatch Workshop, written in
[OverPy](https://github.com/Zezombye/overpy) (`.opy`, Python-like syntax that compiles to
Workshop script). Players get it as Workshop code from ballkour.com's Get code.

Most of what's below was learned in-game. OverPy compiles a lot of things that Overwatch
then rejects on paste or gets wrong at runtime, and models know little about either. When
this file and your instincts disagree, trust this file, and test in-game before you call
something fixed.

## Layout

- `src/ballkour.opy`: the engine's entry point, mostly `#!include`s of `src/engine/*.opy`
  (the course maker is in `src/engine/course-maker/`).
- `src/declarations.opy`: global/player variables, shared macros, and build tags.
- `src/courses/<n>-<name>/<n>-<name>.opy`: one main file per course. It includes VERSION,
  game settings, declarations, its leaderboard, `checkpoints.opy`, `hints.opy`, and then
  `ballkour.opy`. **Compile a course file, never an engine file.** The courses aren't in git
  here: they live on `live-data`, and `python3 tools/pull_courses.py` copies them into
  `src/courses/` and `leaderboards/` (both git-ignored). A change to a copy never reaches the
  game: courses are changed on ballkour.com (Edit).
- `src/courses/<n>-<name>/*.po`: symlinks to `src/translations/<lang>.po`, made by
  `tools/translations.py`. Writes go through the links.
- `src/VERSION`: `macro VERSION = "..."`, set for releases only.
- `src/minify.js`, `src/run-info.js`, `src/hint-pack.js`: OverPy post-compile hook and
  `__script__` macros. ballkour.com runs them in a browser as well, so keep them
  dependency-free.
- `leaderboards/*.opy`: each course's in-game top 10. **They're on the `live-data`
  branch**, where the bot rewrites them; here they're copies from `tools/pull_courses.py`.
- `tools/`: Python tooling (see below). `tools/ballkyrie/`: Ballkyrie, the
  Discord bot (Node). Its posts about runs and courses come from ballkour.com's Worker.
- `.github/workflows/`: the bot, run pictures, courses, version check, and loop check.
  **Every workflow checks out `main`**, so a bot change only runs after a release. Only the
  loop check, once a day, checks out `develop`.
- `my-courses/`: git-ignored output from `tools/course_maker.py`.

## Branches and releases

- Work goes in PRs into `develop`. `main` is the released code, and ballkour.com builds
  Get code from main.
- `live-data` is an orphan branch for live data (runs, history, in-game boards,
  the courses). It's protected against deletion and force-pushes. Don't route it
  through PRs.
- Releases go: merge main into a branch off develop (merge commit, keep develop's
  `src/VERSION`), bump VERSION, merge a develop → main PR with a merge commit, then tag a
  GitHub release.
- The date in VERSION is today's in UTC (`date -u +%Y.%m.%d`), not in your time zone. The
  number after it starts over at `00` with each new date (`2026.12.30-beta.00`).

## Commits and PRs

- Use Conventional Commits, with the code area as the scope: `feat(lobby): ...`,
  `fix(checkpoints): ...`, `feat(discord): ...`, `docs(readme): ...`. Leave the scope out when a
  change spans several areas. `(dev)` is never a scope, even though older history uses it.
- Scope bot changes by what they affect, never `(bot)` or `(ballkyrie)`: `(discord)` for
  anything seen on the Discord server (board posts, forums, roles, Onboarding), `(leaderboard)`
  for the in-game top 10s, and `(deps)` / `(ci)` for packages and workflows.
- Changes to the in-game course maker take `(course-maker)`: `feat(course-maker): ...`. Older
  commits have them under `(editor)`, its old name, so don't copy those.
- Changes to the lobby finder take `(lobby-finder)`: `feat(lobby-finder): ...`. `(lobby)` is for
  the lobby players see. Older commits have both under `(lobby)`, so don't copy those.
- Branches: `feat/<slug>` for features (not `feature/`), plus `fix/`, `chore/`, `docs/`,
  `style/`, and so on.
- Never commit a build tag in `src/VERSION` (below).
- When you branch off a remote branch, use `--no-track`, so VS Code's Sync doesn't push to
  `main`.

## Building

- **First:** `python3 tools/pull_courses.py` copies the courses from `live-data` (again for
  the newest).
- **In VS Code:** with the OverPy extension, open a course file
  (`src/courses/<n>-<name>/<n>-<name>.opy`) and run **"Compile (OverPy -> Workshop)"**.
  That copies the build to the clipboard. Paste it in Workshop Settings > Paste Settings.
  compileOnSave is off, so a build is a snapshot and won't pick up later edits.
- **Without VS Code:** `tools/overpy.py` finds the extension's compiler or installs OverPy
  from npm into `tools/.overpy` (needs Node.js). `python3 tools/hints.py status` compiles
  each course and prints its element count.
- **Scratch compiles:** compiling a scratch copy inside `src/courses/` makes OverPy write
  stray `.po` files there. Copy `src/` and `leaderboards/` (`cp -rL`) somewhere else and
  compile the copy.
- **Build tags:** add one or more to VERSION for test builds, for example
  `2026.11.29-beta.00+course-maker+inspector`. The tags are `+course-maker` (no
  lobby), `+inspector`, `+load` / `+server-load`, `+stats`, `+all-ctrls`, `+lobby-finder`,
  and `+no-minify`. Tagged code is folded out at compile time, so it costs release builds
  nothing.

### Limits that matter

- **Elements:** the cap is 32,768 per script. Courses sit around 24–26k, and 28k in course maker
  builds, so check the count after any engine change. Costs: a value or action node is 1, a
  number literal 2, `vect()` 7, a global read 2, a player var read 3, a custom string 5. A
  repeated subexpression is paid for at every use, so hoist it into a variable or
  subroutine. Store data as `compress([...])` strings (one `decompress*` call site, since
  each one inlines a ~50–100 element decoder). Add `#!debugElementCount` to a scratch copy
  for per-rule counts.
- **One huge rule** fails to paste ("CUSTOM GAME SETTINGS TOO LARGE") even under the
  element cap. Keep data rules around 1k elements.
- **Texts:** HUD, in-world, and progress bar in-world texts share **one cap of 128 per
  server**. A create past the cap silently does nothing. A full server uses 111 in play, 119
  with the HUD page open, and 124 with a run's info open too, or ~116 in the course maker with
  Show Nearby CPs on, so count them before adding any.
- **eachPlayer rules with conditions:** the server closes for "excessive Workshop script
  load" at around 62. Fold new per-player logic into an existing rule with the same
  trigger.
- **Server load:** work in a single tick adds up, in the match's first tick most of all:
  unpacking all of Rialto in it often closed the server. Spread big loops over ticks with
  `wait()` (e.g. 40 vectors or 10 CPs a tick when unpacking, one effect batch per tick).
  Creating ~100 effects in one tick closed the server.

## Formatting

- `.opy` sources are black-formatted. Run `python3 tools/format.py` after every edit and
  get it to 0 files. Course data in `src/courses/` and `src/game-settings.opy` are left out
  on purpose.
- `--fix` compiles every course twice and takes minutes with no output. For a small diff,
  apply what check mode prints (it's a unified diff, so `patch -p0` works) and run check
  mode again.
- Multi-line text gets one source line per rendered row, with implicit concatenation and
  the `\n` at the start of each later row:

  ```python
  (
      "\n\nCP {}"
      "\nAttempt: {}"
  ).format(...)
  ```

  The exception is `settings {}` strings: OverPy's settings parser rejects split strings
  there.

## OverPy gotchas

- **Include order:** a function macro resolves names where it's defined, and a subroutine
  must be defined or declared (`subroutine name`) before any call. An `#!include` must hold
  whole rules.
- **Macro parameters:** `#!define` parameters are swapped in as raw text, even inside
  strings. Never give a macro parameter a 1–2 letter name: Workshop's default global names
  (A–Z, AA–DX) count as variables, so `K` can silently read a global, or fail with "More
  than 128 global variables". Also avoid names a declared variable already uses.
- **Lambda nesting:** an array function with a lambda (filter, map, sorted, all, any)
  inside another one's lambda compiles, but the paste fails ("Cannot nest more than 1
  level"). In viewer filters, spell the checks out.
- **Local values:** `localPlayer` and `inputBindingString()` are only allowed in visual and
  HUD actions (texts, messages, effects, icons). OverPy won't warn. Overwatch rejects the
  paste.
- **Numbers in `.replace()`:** a raw number shows as -2147483648. Use
  `.replace(mark, "{}".format(n))`.
- **Big numbers:** Overwatch caps a number in the script at 10,000,000, with no warning. A color
  packed into one number goes past it from `0x989681` up.
- **Compressed strings:** these contain raw control characters, so parse compiled output
  with `split("\n")`, not `splitlines()`.

## Workshop gotchas

- **Rules are edge-triggered:** they fire when the condition goes false → true. A "mirror
  this value" rule misses a second change in the same tick and stays stale. Add `wait()` +
  `if RULE_CONDITION: loop()`.
- **Loops need a wait:** a `loop()` or `while` that can go around with no `wait()` closes the
  server for "excessive Workshop script load". A `waitUntil` doesn't count, as it can pass at
  once, and conditions read positions only every 0.08 s, so `RULE_CONDITION` can still be true
  just after what it checks has changed. Run `python3 tools/loops.py` after adding or changing
  one: it finds them in every course's build. Add a `6` to check only course 6, which has
  every loop there is (2026-12-31), in a few seconds while you work.
- **Null and booleans:** `x == null` is true for 0. Use -1 sentinels for indexes, CPs, and
  spots. A stored `true` equals any nonzero number.
- **Unset arrays:** an unset variable acts like `[0]` in `.any()` / `.filter()`, so guard
  it first. Appending to a never-set variable gives `[0, x]`, so declare array vars with
  `= []`. `.index()` of an array inside an array of arrays returns -1, so carry the index
  along with `.map(lambda x, i: ...)`.
- **Timing:** code after a `waitUntil` runs in the tick the wait passed. `while` loops
  don't reliably run every tick, so time holds and cooldowns with `getTotalTimeElapsed()`,
  never by counting passes. `updateEveryFrame()` means once per tick, on the server.
- **Effects created a few ticks after start** may never show. Create data-free effects at
  tick 0, and the rest after `hostPlayer.hasSpawned()` plus a tick.
- **Bots:** a dummy created into a slot a loading player holds gets kicked when they
  arrive. Wait for `hostPlayer.hasSpawned()` and fill slots from the top.
- **No per-viewer player invisibility:** `setInvisibility` only takes All / Enemies /
  None. Texts, effects, outlines, and nameplates can be per-viewer.
- **Teleport:** Overwatch allows teleports outside the map. If something pulls a player
  back in, look for `nearestWalkablePosition()`.
- **Rooted** makes the throttle read 0. To hold a player and still read their keys, use
  `startForcingPosition`.
- **Effect radius changes** animate over ~1 s. Color changes reach clients only about once
  a second, so don't promise smooth color animation on effects (icons are fine).
- **Server load readouts:** `getAverageServerLoad()` / `getPeakServerLoad()` can read 255
  for no reason. Sample `getServerLoad()` yourself.

### Performance (server load and client FPS)

- **Load comes from what re-evaluates, not from variable size.** Writing a big global that
  many effects read is expensive. Writing one slot of a shared array re-evaluates
  everything that reads any slot of it. Give a hot value its own variable, or a small
  per-player copy.
- **Keep translated text out of HUD definitions.** Overwatch reprocesses every HUD
  definition every 5 s, so store the text in a variable first (below).
- **Facing or aim math inside a text string** re-evaluates every frame and costs a lot of
  FPS. Compute it in a rule into a player var and have the text read the var. Literal
  arrays in texts evaluate every entry each frame, and If-Then-Else isn't short-circuited
  there.
- **Hidden effects still cost client FPS.** Create them on demand, never "just in case".

## Text

- Formatting is only `<fgRRGGBBAA>…</fg>` (color) and `<tx…>` (icons). There's no bold or
  strikethrough, and combining characters don't overlay.
- A string draws only its first 4 icons. The rest vanish with no gap.
- `.replace()` cuts strings past ~511 bytes, `.format()` doesn't. Each translated string is
  capped at 511 UTF-8 bytes (Cyrillic is 2 bytes a character, Thai and CJK 3).
- HUD and in-world text render UPPERCASE (Small Messages always do). Lowercase needs
  `run-info.js`-style cased progress bar layers (in-world only).
- One CJK character, or any glyph the base font lacks (most stars and dingbats), switches
  the whole text to a fallback font. Test a new symbol in-game first. `•` and `*` are safe.
- HUD sizes: **header > text > subheader**. Subheader is the smallest. A header draws a
  dark box, and blank lines inside it grow the box.
- A multi-line in-world text is anchored at its last line and left-aligns at its widest
  line. It draws ~1° up the screen from its anchor.

## Translations

- Mark strings `_("...")`, never `t"..."` (black can't parse t-strings with `{}`).
- Store the text first, then display it: `xHudText[i] = _("Label @0")`, shown as
  `_(xHudText[i]).replace("@0", value)`. Stored strings can't use `{}`. A translated
  string inside a HUD definition costs server load for every language.
- `.format()` needs a literal: `_("A {}").format(x) if c else _("B {}").format(x)`.
- A translation must have exactly as many lines as its English. OverPy keeps the English
  line's leading and trailing spaces, so translators can only add padding.
- After adding a course or language, or changing an English line's spacing, run
  `python3 tools/translations.py`.
- Translate new and reworded English into every `src/translations/*.po` in the same branch,
  matching how each language already words things. Don't leave it for a separate branch. Only
  changes to the translations themselves, and Weblate's own pull requests, get their own.
- Translations are on [Weblate](https://hosted.weblate.org/projects/ballkour/), which opens
  PRs into develop. A new language also needs adding to `#!translations` in
  `src/ballkour.opy`.
- English lists of three or more take the Oxford comma ("CPs, orbs, and hints"), everywhere:
  UI text, code comments, docstrings, tool and bot messages, docs, commits, and PRs. Other
  languages follow their own rules.

## Courses and the course maker

- Courses are made in-game with the `+course-maker` build. It logs the whole course to the
  Workshop Inspector log file as the match starts, then each edit (Options > Gameplay >
  General > Enable Workshop Inspector and Enable Workshop Inspector Log File).
  `python3 tools/course_maker.py import` plays the edits onto the course and turns it into
  course files. See `tools/course_maker.py`'s docstring for the whole workflow, and
  `python3 tools/course_maker.py -h`.
- In the code, `editor` names (`isEditorOn`, `editorPage`) are the course maker's, kept as
  they're shorter. In comments, "the editor" is the player using it (`editorPlayer`).
- Every course is on one list, `courses.json` on `live-data`, with its folder there
  too: 1–15 as well as the ones published on ballkour.com. New ones are added by
  `course.yml` / `tools/course.py`, and every course is written again
  (`update`) or taken off (`delete`) the same way once it's changed or deleted there. 1–15
  keep the layout they were made with in `original/`, for an undo back to it.
- `src/courses/*/checkpoints.opy` and `hints.opy` are generated or laid out by hand, so
  don't reformat them.

## The website (separate repo)

- ballkour.com reads `src/engine/faq.opy` from main and parses it live. Questions are found
  by their color tag and labels by the orange tag, so changing the FAQ's markup quietly
  turns off live sync on the site.
- The README mirrors the website's wording and sections. Copy text from the site rather
  than rewording it.

## Testing

- Nothing here has automated tests. The only proof is a build pasted into Overwatch and
  played, and you can't do that yourself, so hand over a build and say what to check.
- For a suspected Workshop behavior, build a small standalone lab script that logs to the
  Inspector, rather than editing the real engine until it seems to work.
- Before saying something is fixed, check the compiled output where you can: element
  count, a text count under 128, no nested lambdas, no `Local Player` outside visual
  actions.
