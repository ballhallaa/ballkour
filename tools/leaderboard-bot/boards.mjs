// Reading the leaderboards: the course list, each course's file (.opy or .json), history.json and runs.json. Shared by
// bot.mjs (posts the boards) and roles.mjs (gives out the rating roles); ratings.mjs turns them into the boards.
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { openIds } from "./refs.mjs";

export const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO = process.env.REPO_ROOT ? path.resolve(process.env.REPO_ROOT) : path.resolve(HERE, "../..");
// history.json, runs.json and the rest of the live data (the in-game top 10s, the community courses) live on the
// live-data branch, not here, so the commits ballkour.com and the bot make for every run stay off the code.
// DATA_ROOT is a checkout of that branch (the workflow makes one, and the bot saves history.json and the in-game top
// 10s there). Without it, they're read from the branch as GitHub has it now, which is all the tools
// run by hand need.
export const DATA_BRANCH = "live-data";
export const DATA_ROOT = process.env.DATA_ROOT ? path.resolve(process.env.DATA_ROOT) : null;
// Every board posted to Discord, by course number
export const HISTORY = "leaderboards/history.json";
// Runs that aren't in a course's own file (the runs sent from the website, and runs that never made a top 10), and
// runs taken off the boards for good, by course number:
//   { "runs": { "1": [run, …], … }, "removed": { "1": [{ "name", "discord", "time" }, …], … } }
// Runs are like the .json files'. A removed run never comes back, even from an old board in history.json.
// A run played in Assist Mode has "mode": "assisted", and is only on the course's assisted board (and a removed one
// only comes off that board). Every other run is on its regular board.
export const RUNS = "leaderboards/runs.json";
// The roles ball-bot gives someone the moment they join the server, saved by roles.mjs after each run (see there):
//   { "everyone": [role ID, …], "members": { "Discord ID": [role ID, …], … } }
export const JOIN_ROLES = "leaderboards/join-roles.json";
export const ASSISTED = "assisted";
// The courses published from ballkour.com: each one with "approved" as its status is one of the courses (see
// communityCourses)
export const COMMUNITY = "community/courses.json";
// The courses marked broken on ballkour.com (see "Marking a course broken" in its Worker), by course number:
//   { "courses": { "16": { "reason", "at", "by": "sender" or "admin" }, … } }
// A course in it isn't rated (see loadCourses), like a broken one in courses.json, remakes too, and its runs can
// still be sent. Marking it fixed takes it out.
export const BROKEN = "leaderboards/broken.json";
// What admins changed about Ballkour's own courses (1–15) on ballkour.com (see "Changing Ballkour's own courses" in its
// Worker), by course number: { "courses": { "9": { "name", "author", … }, … } }. Their board pictures and posts go by the
// name, Made by, and flag (from a new map) there, like the website and the game (community_course.py own), and so do
// their roles, forums, and Onboarding answers (own-course.yml runs course-discord.mjs with RENAME=1).
export const OWN = "own-courses.json";
let fetched = false;
// One of the files above, as text, with Discord IDs where it has refs (refs.mjs)
export function readData(file) {
  return openIds(readRaw(file));
}
function readRaw(file) {
  if (DATA_ROOT) return fs.readFileSync(path.join(DATA_ROOT, file), "utf8");
  if (!fetched) {
    execFileSync("git", ["fetch", "--quiet", "origin", `+${DATA_BRANCH}:refs/remotes/origin/${DATA_BRANCH}`], { cwd: REPO, stdio: "inherit" });
    fetched = true;
  }
  return execFileSync("git", ["show", `origin/${DATA_BRANCH}:${file}`], { cwd: REPO, encoding: "utf8", maxBuffer: 64 * 1024 * 1024, stdio: ["ignore", "pipe", "ignore"] });
}
// The live copy of one of the courses' files: the in-game top 10s (leaderboards/*.opy), which the bot keeps up to date,
// and the community courses' files are on the live-data branch, at the same paths as here. A file that isn't
// there is read from here (main), or null if neither has it.
export function liveFile(file) {
  try { return readData(file); } catch { /* not on live-data */ }
  const here = path.join(REPO, file);
  return fs.existsSync(here) ? openIds(fs.readFileSync(here, "utf8")) : null;
}
// The server, the Top-10 Run, Former Top-10 Run, Top-10 Rating (Unassisted), Former Top-10 Rating (Unassisted), Top-10
// Rating (Assisted), Former Top-10 Rating (Assisted), Former Top-10 Rating (Global), Legacy Top-10 Rating, ratings
// heading, and badges heading roles' IDs (roles.mjs gives them out), the other badges' IDs, and the courses
const listed = JSON.parse(fs.readFileSync(path.join(HERE, "courses.json"), "utf8"));
export const { guild: GUILD, roles: ROLES = {} } = listed;
// Each published community course (community/courses.json on live-data), as a line like courses.json's. They're
// made on Ballkour's engine, so they're remakes for everything else (remaker: their author): Assist Mode, an assisted
// board, and the ratings. One is a course as soon as it's published, like on ballkour.com, before
// community-course.yml has added its files (an empty board until then, see courseText). status: "deleted" for the ones
// deleted on ballkour.com instead (see RETIRED).
function communityCourses(taken, status = "approved") {
  let data;
  try { data = JSON.parse(readData(COMMUNITY)); } catch { return []; }
  return (Array.isArray(data && data.courses) ? data.courses : [])
    .filter((c) => c && c.status === status && Number.isInteger(c.n) && !taken.has(c.n) && /^\d+-[^\s/\\.]+$/u.test(c.slug || ""))
    .sort((a, b) => a.n - b.n)
    .map((c) => ({
      n: c.n, name: String(c.name || `Course ${c.n}`), flag: c.flag || "🏁", by: String(c.author || "Anonymous"),
      remaker: String(c.author || "Anonymous"), file: `leaderboards/${c.slug}.opy`, community: String(c.id),
      ...(c.difficulty ? { difficulty: c.difficulty } : {}),
    }));
}
// Who made a course, as the game credits it (its COURSE_AUTHOR): courses.json's credit, where it isn't just its by
// ("Spiz & ballhallaa"), or else its by (a community course's author)
export const creditOf = (course) => course.credit || course.by;
// The courses marked broken on ballkour.com (BROKEN), by number: { reason, at }. None when there's no file yet.
function brokenMarks() {
  let data;
  try { data = JSON.parse(readData(BROKEN)); } catch { return {}; }
  const list = data && data.courses && typeof data.courses === "object" && !Array.isArray(data.courses) ? data.courses : {};
  return Object.fromEntries(Object.entries(list).filter(([n, m]) => /^\d+$/.test(n) && m && typeof m.reason === "string")
    .map(([n, m]) => [n, { reason: m.reason, at: String(m.at || "") }]));
}
const marks = brokenMarks();
// The name, Made by, and flag of Ballkour's own courses changed on ballkour.com (OWN), by number: { name, credit, flag }
// (what's set; a flag only comes with a new map). None when there's no file yet.
function ownChanges() {
  let data;
  try { data = JSON.parse(readData(OWN)); } catch { return {}; }
  const list = data && data.courses && typeof data.courses === "object" && !Array.isArray(data.courses) ? data.courses : {};
  return Object.fromEntries(Object.entries(list).filter(([n, x]) => /^\d+$/.test(n) && x && typeof x === "object").map(([n, x]) => [n, {
    ...(typeof x.name === "string" && x.name.trim() ? { name: x.name.trim() } : {}),
    ...(typeof x.author === "string" && x.author.trim() ? { credit: x.author.trim() } : {}),
    ...(x.map && typeof x.flag === "string" && x.flag.trim() ? { flag: x.flag.trim() } : {}),
  }]));
}
const changes = ownChanges();
// The courses: courses.json's, with what was changed on ballkour.com (listedName: the name courses.json gives it), then
// the community courses, each marked broken on ballkour.com with its brokenMark. A legacy board still credits its by
// (card.mjs).
export const COURSES = [...listed.courses.map((c) => ({ ...c, listedName: c.name, ...(changes[c.n] || {}) })), ...communityCourses(new Set(listed.courses.map((c) => c.n)))]
  .map((c) => (marks[c.n] ? { ...c, brokenMark: marks[c.n] } : c));
// Whether a course is broken now, as its board's picture and post say: marked broken on ballkour.com, or broken in
// courses.json with no beta code that still works
export const isBroken = (course) => !!course.brokenMark || (!!course.broken && !course.beta);
// The community courses deleted on ballkour.com (see "Deleting a course" in its Worker): out of the game, so not
// courses any more (no board posted, no rating), but the legacy board their runs went to counts in the Legacy rating
// (see loadCourses), like on the website, where they stay on the list as retired
export const RETIRED = communityCourses(new Set(listed.courses.map((c) => c.n)), "deleted").map((c) => ({ ...c, retired: true }));

export const TIME = /^(\d{1,2}:)?\d{1,2}:\d{2}\.\d{2}$/;
export const DISCORD_ID = /^\d{17,20}$/;
const MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
// "YYYY-MM-DD" stays as it is; "Mon D, YYYY" becomes YYYY-MM-DD
export function isoDate(s) {
  const str = String(s || "").trim();
  if (/^\d{4}-\d{2}-\d{2}$/.test(str)) return str;
  const m = /^([A-Za-z]{3})[a-z]*\.?\s+(\d{1,2}),\s*(\d{4})$/.exec(str);
  const mi = m ? MONTHS.indexOf(m[1].toLowerCase()) : -1;
  return mi >= 0 ? `${m[3]}-${String(mi + 1).padStart(2, "0")}-${m[2].padStart(2, "0")}` : "";
}
export const toSeconds = (t) => t.split(":").reduce((sum, part) => sum * 60 + Number(part), 0);
// A run played in Assist Mode has no mistakes: the game times how long it's on the ground where landing would be one
// ("ground" in runs.json, in whole hundredths of a second), and that breaks ties on its board instead (score()).
// groundText writes it like a time, the way the game and the website show it: "12.34", or "1:05.20".
const score = (r) => (Number.isInteger(r.ground) ? r.ground : r.mistakes);
export function groundText(cs) {
  const m = Math.floor(cs / 6000), s = ((cs % 6000) / 100).toFixed(2);
  return m ? `${m}:${s.padStart(5, "0")}` : s;
}
const byTime = (a, b) => toSeconds(a.time) - toSeconds(b.time) || score(a) - score(b);

// lb[i] = "NAME, M:SS.cc, MISTAKES"  # discord: ID
// and lbRunInfo(rank, "YYYY-MM-DD", "host/path"), the same as the website reads. With board "assistedLb", the
// in-game assisted top 10 instead (assistedLb[i] and assistedLbRunInfo), which only game-boards.mjs reads: the
// assisted boards are made from runs.json alone. Its third field is the ground time ("12.34", see score).
export function parseOpy(text, board = "lb") {
  const at = `(?<![A-Za-z0-9_])${board}`;
  if (!new RegExp(`${at}\\s*=\\s*\\[\\s*\\]`).test(text)) return null; // file layout changed: don't guess
  const rows = [];
  for (const m of text.matchAll(new RegExp(`${at}\\[(\\d+)\\]\\s*=\\s*"([^"]*)"(?:[ \\t]*#[ \\t]*discord:[ \\t]*(\\d{17,20})\\b)?`, "g"))) {
    const [name, time, miss] = m[2].split(",").map((s) => s.trim());
    const ground = board === "assistedLb" ? /^(?:(\d{1,2}):)?(\d{1,2})\.(\d{2})$/.exec(miss) : null;
    const tie = ground ? { ground: (Number(ground[1] || 0) * 60 + Number(ground[2])) * 100 + Number(ground[3]) }
      : board !== "assistedLb" && /^\d+$/.test(miss) ? { mistakes: Number(miss) } : null;
    if (name && TIME.test(time) && tie) rows[Number(m[1])] = { name, discord: m[3] || "", time, ...tie, date: "", video: "" };
  }
  for (const m of text.matchAll(new RegExp(`${at}RunInfo\\(\\s*(\\d+)\\s*,\\s*"([^"]*)"\\s*,\\s*"([^"]*)"\\s*\\)`, "g"))) {
    const r = rows[Number(m[1])];
    if (!r) continue;
    r.date = isoDate(m[2]);
    if (/^[a-z0-9.-]+\.[a-z]{2,}(\/[^\s"'<>]*)?$/i.test(m[3])) r.video = "https://" + m[3];
  }
  return rows.filter(Boolean).slice(0, 10);
}
// { "name", "discord", "time", "mistakes", "date", "video" }, as in the classic courses' files, or an assisted run with
// "ground" instead of "mistakes" (see score) → a clean run, or null
// A legacy run, timed to the second ("4:30.--") with no date or video → a clean run, or null
const LEGACY_TIME = /^(\d{1,2}:)?\d{1,2}:\d{2}(\.--|\.\d{2})?$/;
function cleanLegacy(r) {
  if (!r || typeof r.name !== "string" || !r.name.trim() || !LEGACY_TIME.test(r.time) || !Number.isInteger(r.mistakes) || r.mistakes < 0) return null;
  return { name: r.name.trim(), discord: DISCORD_ID.test(r.discord) ? r.discord : "", time: r.time, mistakes: r.mistakes, date: "", video: "" };
}
export function cleanRun(r) {
  if (!r || typeof r.name !== "string" || !r.name.trim() || !TIME.test(r.time) || !Number.isInteger(score(r)) || score(r) < 0) return null;
  return {
    name: r.name.trim(),
    discord: DISCORD_ID.test(r.discord) ? r.discord : "",
    time: r.time,
    ...(Number.isInteger(r.ground) ? { ground: r.ground } : { mistakes: r.mistakes }),
    date: isoDate(r.date),
    video: typeof r.video === "string" && /^https:\/\/[^\s"'<>]+$/.test(r.video) ? r.video : "",
  };
}
// Every run in a classic course's file, fastest first
function jsonRuns(text) {
  let runs;
  try { runs = JSON.parse(text); } catch { return null; }
  if (!Array.isArray(runs)) return null;
  return runs.map(cleanRun).filter(Boolean).sort(byTime);
}
// A course's file, live (see liveFile). A community course whose files aren't added yet has an empty top 10, the same
// as ballkour.com's (boardStub in its Worker).
function courseText(course) {
  const text = liveFile(course.file);
  if (text !== null || !course.community) return text;
  const slug = path.basename(course.file, ".opy");
  return `#!mainFile "../src/courses/${slug}/${slug}.opy"\n\nrule "Leaderboard":\n    @Condition isEditorOn == false\n    lb = []\n    assistedLb = []\n`;
}
// A removed run: its player (name, and Discord ID if it has one) and time are enough to find it
function cleanRemoved(r) {
  if (!r || typeof r.name !== "string" || !r.name.trim() || !TIME.test(r.time)) return null;
  return { name: r.name.trim(), discord: DISCORD_ID.test(r.discord) ? r.discord : "", time: r.time };
}
// runs.json → { runs: { n: [run, …] }, removed: { n: [run, …] } }, with either the assisted runs or the rest
function extraData(assisted) {
  const data = JSON.parse(readData(RUNS));
  const byCourse = (obj, clean) => Object.fromEntries(Object.entries(obj && typeof obj === "object" ? obj : {})
    .filter(([, list]) => Array.isArray(list))
    .map(([n, list]) => [n, list.filter((r) => !!r && (r.mode === ASSISTED) === assisted).map(clean).filter(Boolean)]));
  return { runs: byCourse(data && data.runs, cleanRun), removed: byCourse(data && data.removed, cleanRemoved) };
}
// Every course with what its board is made of, for ratings.mjs:
//   { course, n, broken, ok, file: [run, …], more: [run, …], removed: [run, …], boards: [[run, …], …] }
// ok is false when the course's file is missing or its layout changed, so nothing is guessed from it.
// assisted: the assisted boards instead, from the assisted runs in runs.json alone (the courses' own files only have
// regular runs) and the assisted boards posted before (history.json's "assisted"). legacy: the legacy boards instead
// (history.json's "legacy", from before May 2026), for the Legacy rating: only the courses with one, each made of its
// legacy board alone, and counted whether or not the course works now, as its board can't change any more. It's the
// same as the website's (legacyOf in index.html). And each archive of a community course's runs, from before its
// layout or map changed (history.json's "archives", with its runs in runs.json's "archived", each with the "archive"
// it's on: see "Archiving a course's runs" in ballkour.com's Worker), as a legacy board of its own, keyed "<n>.<i>"
// (n), with its regular runs, like the website's archiveTwin. A deleted community course's archives count too
// (RETIRED: the last one has the runs it had when it was deleted). legacy and assisted both: each archive's assisted
// runs instead, as a board of its own keyed "<n>.<i>", for the Legacy Assisted rating, like the website's
// archiveAssisted (the boards from before May 2026 have none).
export function loadCourses({ assisted = false, legacy = false } = {}) {
  const history = JSON.parse(readData(HISTORY));
  if (legacy) {
    const archived = JSON.parse(readData(RUNS)).archived || {};
    return [...COURSES, ...RETIRED].flatMap((course) => {
      const e = history[course.n] || {};
      const list = Array.isArray(e.legacy) && !assisted ? e.legacy : [];
      const runs = Array.isArray(archived[course.n]) ? archived[course.n].filter((r) => r && (r.mode === ASSISTED) === assisted) : [];
      return [
        { course, n: course.n, broken: false, ok: true, file: list.map(cleanLegacy).filter(Boolean), more: [], removed: [], boards: [] },
        ...(Array.isArray(e.archives) ? e.archives : []).filter((a) => a && Number.isInteger(a.i)).map((a) => ({
          course, n: `${course.n}.${a.i}`, archive: a, broken: false, ok: true,
          file: runs.filter((r) => r.archive === a.i).map(cleanRun).filter(Boolean), more: [], removed: [], boards: [],
        })),
      ];
    }).filter((c) => c.file.length);
  }
  const { runs, removed } = extraData(assisted);
  const posted = assisted ? ASSISTED : "boards";
  // Only the remakes (remaker in courses.json) have Assist Mode, as it's part of their Workshop script (src/engine), so
  // only they have assisted boards, and the assisted rating is over them alone
  return COURSES.filter((course) => !assisted || course.remaker).map((course) => {
    const text = assisted ? "" : courseText(course);
    const file = assisted ? [] : text === null ? null : course.file.endsWith(".opy") ? parseOpy(text) : jsonRuns(text);
    return {
      course,
      n: course.n,
      // For rate(): a remake's broken in courses.json is only its latest code, but one marked broken on ballkour.com
      // isn't rated, whatever it is
      broken: (!!course.broken && !course.remaker) || !!course.brokenMark,
      ok: !!file,
      file: file || [],
      more: runs[course.n] || [],
      removed: removed[course.n] || [],
      boards: ((history[course.n] && history[course.n][posted]) || []).map((b) => b.map(cleanRun).filter(Boolean)),
    };
  });
}
