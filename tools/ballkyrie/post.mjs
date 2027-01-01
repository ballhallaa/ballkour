// What posting a board (bot.mjs) and changing one that's posted (redact.mjs) share: comparing boards, writing
// history.json, looking up players and forums on Discord, and a board's message.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { HERE, GUILD, COURSES, DISCORD_ID, ASSISTED, groundText, offText } from "./boards.mjs";
import { TOKEN, api } from "./discord.mjs";
import { CATEGORY, FORUM, bare, numberOf } from "./forums.mjs";

/* ---------- History ---------- */
// The player is their Discord ID when both runs have one, and their name otherwise
const samePlayer = (a, b) => (a.discord && b.discord ? a.discord === b.discord : a.name.toUpperCase() === b.name.toUpperCase());
// The runs that weren't on the board before: each old run matches one new run with the same player, time, and
// mistakes (or ground time, on an assisted board), so a new run that ties an old one exactly still counts
export function freshRuns(runs, before) {
  const left = [...before];
  return new Set(runs.filter((r) => {
    const i = left.findIndex((b) => b.time === r.time && b.mistakes === r.mistakes && b.ground === r.ground && samePlayer(b, r));
    if (i >= 0) left.splice(i, 1);
    return i < 0;
  }));
}
export const sameBoard = (a, b) => a.length === b.length && !freshRuns(a, b).size;
export const boardDate = (runs) => runs.map((r) => r.date).filter(Boolean).sort().pop() || "";
// One run per line, so boards stay easy to read and edit by hand
export function dumpHistory(data) {
  const run = (r) => "{" + Object.entries(r).filter(([, v]) => v !== "" && v !== undefined)
    .map(([k, v]) => `${JSON.stringify(k)}: ${JSON.stringify(v)}`).join(", ") + "}";
  const entry = (e) => Object.entries(e).map(([k, v]) => {
    if (k === "legacy" && Array.isArray(v)) return `    "legacy": [\n${v.map((r) => "      " + run(r)).join(",\n")}\n    ]`;
    if ((k === "boards" || k === ASSISTED) && Array.isArray(v)) return `    ${JSON.stringify(k)}: [\n${v.map((b) => `      [\n${b.map((r) => "        " + run(r)).join(",\n")}\n      ]`).join(",\n")}\n    ]`;
    // Each archive of a course's runs (see loadCourses) on a line, then its boards, one run per line, as ballkour.com's
    // Worker writes it (dumpHistory in its cloudflare/worker.js): keep the two in step
    if (k === "archives" && Array.isArray(v)) return `    "archives": [\n${v.map((a) => {
      const { boards = [], [ASSISTED]: assisted = [], ...meta } = a;
      const list = (b) => `[${b.length ? `\n${b.map((x) => `          [\n${x.map((r) => "            " + run(r)).join(",\n")}\n          ]`).join(",\n")}\n        ` : ""}]`;
      return `      {\n${Object.entries(meta).map(([mk, mv]) => `        ${JSON.stringify(mk)}: ${JSON.stringify(mv)}`).join(",\n")},\n        "boards": ${list(boards)},\n        ${JSON.stringify(ASSISTED)}: ${list(assisted)}\n      }`;
    }).join(",\n")}\n    ]`;
    return `    ${JSON.stringify(k)}: ${JSON.stringify(v)}`;
  }).join(",\n");
  return `{\n${Object.entries(data).map(([k, e]) => `  ${JSON.stringify(k)}: {\n${entry(e)}\n  }`).join(",\n")}\n}\n`;
}

/* ---------- Discord ---------- */
export async function dataUri(url) {
  try {
    const res = await fetch(url);
    if (!res.ok) return "";
    return `data:${res.headers.get("content-type") || "image/png"};base64,${Buffer.from(await res.arrayBuffer()).toString("base64")}`;
  } catch {
    return "";
  }
}
// The name people see in the server (server nickname, then Discord display name, then username) and their picture
const personCache = new Map();
export async function person(id) {
  if (!TOKEN || !id) return null;
  if (personCache.has(id)) return personCache.get(id);
  let member = null, user = null;
  try {
    member = await api("GET", `/guilds/${GUILD}/members/${id}`);
    user = member.user;
  } catch (e) {
    try { user = await api("GET", `/users/${id}`); } catch (e2) { // left the server, or Discord refused both lookups
      user = null;
      console.warn(`Couldn't look up Discord user ${id}, so their name and picture are left out:\n  ${e.message}\n  ${e2.message}`);
    }
  }
  let found = null;
  if (user) {
    const avatar = member && member.avatar ? `https://cdn.discordapp.com/guilds/${GUILD}/users/${id}/avatars/${member.avatar}.png?size=64`
      : user.avatar ? `https://cdn.discordapp.com/avatars/${id}/${user.avatar}.png?size=64`
      : `https://cdn.discordapp.com/embed/avatars/${Number((BigInt(id) >> 22n) % 6n)}.png`;
    found = { name: (member && member.nick) || user.global_name || user.username, avatar: await dataUri(avatar) };
  }
  personCache.set(id, found);
  return found;
}

// Each course's leaderboard forum, by its number: its leaderboardForum in courses.json, or the forum under the
// Leaderboards category named for it. Without the bot's token (a dry run), none are known.
export async function boardForums() {
  const found = new Map();
  if (!TOKEN) return found;
  const channels = await api("GET", `/guilds/${GUILD}/channels`);
  const boardsCategory = channels.find((c) => c.type === CATEGORY && bare(c.name) === "leaderboards");
  for (const course of COURSES) {
    const forum = channels.find((c) => c.type === FORUM && (course.leaderboardForum
      ? c.id === course.leaderboardForum : boardsCategory && c.parent_id === boardsCategory.id && numberOf(c) === course.n));
    if (forum) found.set(course.n, forum);
  }
  return found;
}
// A board's post title: the day of its newest run (today for a board with none), first, as it's the only part that
// differs from post to post in a forum
const postDay = (runs) => boardDate(runs).slice(0, 10) || new Date().toISOString().slice(0, 10);
export const postTitle = (runs) => `${postDay(runs)} · Top 10`;
// Every title a board's post can have: the ones from before the date went first (December 2026) keep it last
export const postTitles = (runs) => [postTitle(runs), `Top 10 · ${postDay(runs)}`];

/* ---------- The message ---------- */
const mdEscape = (s) => String(s).replace(/([\\*_~`|>#-])/g, "\\$1");
// The course's board on the website: ballkour.com/courses/1/leaderboard opens Watchpoint: Gibraltar's top 10, and
// ballkour.com/courses/1/leaderboard/assisted its assisted top 10
const boardLink = (course, assisted = false) => `ballkour.com/courses/${course.n}/leaderboard${assisted ? "/assisted" : ""}`;
// assisted: an assisted board, congrats: false leaves out the "Congrats …" line
export function message(course, runs, fresh, assisted = false, congrats = true) {
  const newRuns = !congrats ? [] : runs.filter((r) => fresh.has(r) && !offText(r));
  const users = [];
  const names = newRuns.map((r) => {
    const id = DISCORD_ID.test(r.discord) ? r.discord : "";
    if (!id) return `**${mdEscape(r.name)}**`;
    if (!users.includes(id)) users.push(id);
    return `<@${id}>`;
  });
  const lines = [];
  if (names.length) {
    const list = new Intl.ListFormat("en", { style: "long", type: "conjunction" }).format(names);
    lines.push(`Congrats ${list} for the new ${assisted ? "assisted " : ""}top-10 time${names.length > 1 ? "s" : ""}!`);
  }
  lines.push(`-# Watch every run: [${boardLink(course, assisted)}](https://${boardLink(course, assisted)})`);
  return { content: lines.join("\n"), users };
}
// Text for screen readers (Discord's image description)
export const altText = (course, board, runs, legacy, assisted) => runs.length
  ? `Course ${course.n} ${course.name} ${legacy ? "legacy top 10, before May 2026" : `${assisted ? "assisted " : ""}top 10, board ${board}`}: ` + runs.map((r, i) => offText(r) ? `${i + 1}. ${offText(r)}` : `${i + 1}. ${r.name} ${r.time}, ${Number.isInteger(r.ground) ? `${groundText(r.ground)} on the ground` : `${r.mistakes} mistakes`}`).join("; ")
  : `Course ${course.n} ${course.name} top 10: no times yet`;

/* ---------- Fonts for the picture ---------- */
export function fonts() {
  const file = (pkg, name) => {
    const p = path.join(HERE, "node_modules", pkg, "files", name);
    return fs.existsSync(p) ? pathToFileURL(p).href : "";
  };
  return {
    "Barlow-500-normal": file("@fontsource/barlow", "barlow-latin-500-normal.woff2"),
    "Barlow-600-normal": file("@fontsource/barlow", "barlow-latin-600-normal.woff2"),
    "Barlow-700-normal": file("@fontsource/barlow", "barlow-latin-700-normal.woff2"),
    "Barlow Condensed-800-italic": file("@fontsource/barlow-condensed", "barlow-condensed-latin-800-italic.woff2"),
    "JetBrains Mono-400-normal": file("@fontsource/jetbrains-mono", "jetbrains-mono-latin-400-normal.woff2"),
    "JetBrains Mono-600-normal": file("@fontsource/jetbrains-mono", "jetbrains-mono-latin-600-normal.woff2"),
    "JetBrains Mono-700-normal": file("@fontsource/jetbrains-mono", "jetbrains-mono-latin-700-normal.woff2"),
  };
}
