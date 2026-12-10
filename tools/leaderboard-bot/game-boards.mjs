// The remakes' in-game top 10s, their .opy files in leaderboards/, kept the same as their boards: the regular top 10
// (lb) and the assisted one (assistedLb), which the lobby shows under its Assisted tab, each with its runs' dates and
// links (lbRunInfo and assistedLbRunInfo, in loadRunInfo). They're live data, so they're kept on the live-data
// branch (DATA_ROOT, a checkout of it), at the same paths as in the code: ballkour.com's Get code and the bot read them
// from there first (boards.mjs liveFile), so a run sent from the website is in the game's code once its board is,
// with no release. The copies on main are only where each started.
//   DATA_ROOT=… node game-boards.mjs    rewrites every file whose top 10s aren't their boards', and lists them
// The leaderboard bot runs it after posting the boards, and commits what it changed to live-data
// (.github/workflows/leaderboard-bot.yml).
// A file is written whole from its top 10s, so its lines are always laid out the same way, and a file that's already
// up to date comes out unchanged.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { DATA_ROOT, loadCourses, liveFile, parseOpy, groundText } from "./boards.mjs";
import { standings } from "./ratings.mjs";
import { sealIds } from "./refs.mjs";

// The third field of a board's line: a run's mistakes, or on the assisted board, its ground time, written the way the
// lobby shows it ("12.34", under the Piledriver's icon), which parseOpy() reads back as ground
const third = (r) => (Number.isInteger(r.ground) ? groundText(r.ground) : r.mistakes);
// A name the lobby can't show: one that would end its string ("), split its fields (,), escape the next character (\),
// or start a placeholder in the Workshop's text ({ }). ballkour.com only takes the first three from moderators, and
// in-game names can't have any of them, so a file with one is left for a person to fix rather than changed
const BAD_NAME = /["\\,{}]/;

// A course's .opy file with these top 10s (runs as parseOpy() and standings() give them)
function opyText(mainFile, lb, assistedLb) {
  const rows = (board, top) => top.map((r, i) =>
    `    ${board}[${i + 1}] = "${r.name.toUpperCase()}, ${r.time}, ${third(r)}"${r.discord ? `  # discord: ${r.discord}` : ""}\n`).join("");
  const info = (board, top) => top.map((r, i) =>
    `    ${board}RunInfo(${i + 1}, "${r.date}", "${r.video.replace(/^https:\/\//, "")}")\n`).join("");
  let text = `${mainFile}

rule "Leaderboard":
    # Not in editor builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
${rows("lb", lb)}    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
${rows("assistedLb", assistedLb)}`;
  // Only a course with runs has run info, as the lobby only loads it then
  if (lb.length || assistedLb.length) {
    text += `

def loadRunInfo():
    @Name "Leaderboard Run Info"

    # lbRunInfo(rank, submission date (UTC, YYYY-MM-DD), video link without https://)
${info("lb", lb)}${info("assistedLb", assistedLb)}`;
  }
  return text;
}

// Rewrites every .opy file that isn't up to date → [{ course, file, boards: ["lb" and/or "assistedLb"] }, …], in
// course order. A file whose layout changed (parseOpy() can't read it) is left alone and reported.
export function writeBoards() {
  const assisted = new Map(loadCourses({ assisted: true }).map((c) => [c.n, c]));
  const changed = [];
  if (!DATA_ROOT) throw new Error("DATA_ROOT isn't set: point it at a checkout of the live-data branch");
  for (const c of loadCourses()) {
    if (!c.course.file.endsWith(".opy")) continue;
    // A community course whose files aren't added yet gets its top 10 with them (community-course.yml)
    const live = liveFile(c.course.file);
    if (live === null && c.course.community) continue;
    const file = path.join(DATA_ROOT, c.course.file);
    const text = live || "";
    const mainFile = /^#!mainFile "[^"]*"/.exec(text);
    const inGame = { lb: parseOpy(text), assistedLb: parseOpy(text, "assistedLb") };
    if (!c.ok || !mainFile || !inGame.lb || !inGame.assistedLb) {
      console.error(`Couldn't read ${c.course.file}, so it's left as it is`);
      process.exitCode = 1;
      continue;
    }
    const top = { lb: standings(c).top, assistedLb: assisted.has(c.n) ? standings(assisted.get(c.n)).top : [] };
    const bad = [...top.lb, ...top.assistedLb].find((r) => BAD_NAME.test(r.name));
    if (bad) {
      console.error(`${c.course.file}: ${bad.name} has a character the lobby can't show, so the file is left as it is`);
      process.exitCode = 1;
      continue;
    }
    const next = opyText(mainFile[0], top.lb, top.assistedLb);
    if (next === text) continue;
    // Which top 10s changed, for the commit message (none, when only the layout did)
    const boards = ["lb", "assistedLb"].filter((b) => opyText("", inGame[b], []) !== opyText("", top[b], []));
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, sealIds(next));
    changed.push({ course: c.course, file: c.course.file, boards });
  }
  return changed;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const changed = writeBoards();
  for (const { course, file, boards } of changed) {
    const which = boards.map((b) => (b === "lb" ? "Unassisted" : "Assisted")).join(" and ") || "layout";
    console.log(`${file}: ${course.n} ${course.name} (${which})`);
  }
  if (!changed.length) console.log("Every in-game top 10 is up to date.");
}
