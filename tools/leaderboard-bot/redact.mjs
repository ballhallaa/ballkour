// Blanks runs out of the boards already on Discord. When a run is taken back or fixed by its player, or taken off by a
// moderator (on its page on ballkour.com, see "Taking a run back" in its Worker), every board it was on is drawn again
// with "Taken back", "Fixed since", or "Taken off" in its row instead of the player and their time, and its player goes
// from the "Congrats …" line and the picture's description. The post stays where it is, and nobody is pinged. A run
// that's put back is drawn again too.
//
// history.json remembers it, with "off" on the run (see offText in boards.mjs), so a board is only drawn again when
// something on it changed. Only the runs in runs.json's "removed" with "at" (when it was done on ballkour.com) count,
// so the ones taken off by hand before then stay in the old pictures.
//
// The picture has today's names and avatars, and no ratings or Top %: those were from the day it was posted.
//
// Run by .github/workflows/leaderboard-bot.yml after bot.mjs, with the same settings (DATA_ROOT, DISCORD_BOT_TOKEN,
// REF_SECRET, DATA_REFS, DRY_RUN).
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { chromium } from "playwright";
import { cardHtml } from "./card.mjs";
import { HERE, HISTORY, RUNS, DATA_ROOT, readData, GUILD, COURSES, DISCORD_ID, ASSISTED, offText } from "./boards.mjs";
import { TOKEN, api } from "./discord.mjs";
import { sealIds } from "./refs.mjs";
import { sameRun } from "./ratings.mjs";
import { altText, boardDate, boardForums, dataUri, dumpHistory, fonts, freshRuns, message, person, postTitles } from "./post.mjs";

const OUT = path.join(HERE, "out");
const DRY = !!process.env.DRY_RUN;
if (!DRY && (!DATA_ROOT || !TOKEN)) {
  console.error("Set DATA_ROOT (a checkout of the live-data branch) and DISCORD_BOT_TOKEN, or DRY_RUN=1");
  process.exit(1);
}

/* ---------- Which boards ---------- */
const history = JSON.parse(readData(HISTORY));
const removed = JSON.parse(readData(RUNS)).removed || {};
const howOff = (r) => (r.takenBack ? "back" : r.fixed ? "fixed" : "off");
const jobs = [];
for (const course of COURSES) {
  const e = history[course.n];
  if (!e) continue;
  const gone = (Array.isArray(removed[course.n]) ? removed[course.n] : []).filter((r) => r && r.at && typeof r.name === "string" && typeof r.time === "string");
  // The boards since its last archive, and the ones each archive has, with the runs taken off that archive
  const sets = [{ of: e, archive: undefined }, ...(Array.isArray(e.archives) ? e.archives : []).map((a) => ({ of: a, archive: a.i }))];
  for (const { of, archive } of sets) for (const [key, assisted] of [["boards", false], [ASSISTED, true]]) {
    const list = Array.isArray(of[key]) ? of[key] : [];
    const off = gone.filter((r) => r.archive === archive && (r.mode === ASSISTED) === assisted);
    list.forEach((runs, at) => {
      // Taken off with sameRun, like on the website: the player and the time
      const want = runs.map((r) => { const x = off.find((o) => sameRun({ name: o.name, discord: o.discord || "", time: o.time }, r)); return x ? howOff(x) : ""; });
      if (runs.every((r, i) => (r.off || "") === want[i])) return;
      jobs.push({ course, assisted, list, at, want });
    });
  }
}
if (!jobs.length) {
  console.log("No posted board has a run that was taken off (or put back) since.");
  process.exit(0);
}

/* ---------- Finding a board's posts ---------- */
// Every post in a forum, or every message in a channel (newest first, up to 2,000), once each
const cache = new Map();
const once = (key, get) => { if (!cache.has(key)) cache.set(key, get()); return cache.get(key); };
const threadsIn = (forum) => once(forum, async () => {
  const active = ((await once("active", () => api("GET", `/guilds/${GUILD}/threads/active`))).threads || []).filter((t) => t.parent_id === forum);
  const all = new Map(active.map((t) => [t.id, t]));
  for (let before = ""; ;) {
    const page = await api("GET", `/channels/${forum}/threads/archived/public?limit=100${before ? `&before=${encodeURIComponent(before)}` : ""}`);
    (page.threads || []).forEach((t) => all.set(t.id, t));
    if (!page.has_more || !page.threads.length) return [...all.values()];
    before = page.threads[page.threads.length - 1].thread_metadata.archive_timestamp;
  }
});
const messagesIn = (channel) => once(channel, async () => {
  const all = [];
  for (let i = 0; i < 20; i++) {
    const page = await api("GET", `/channels/${channel}/messages?limit=100${all.length ? `&before=${all[all.length - 1].id}` : ""}`);
    all.push(...page);
    if (page.length < 100) break;
  }
  return all;
});
// A channel or post that's gone, or that the bot can't see, has nothing to change
const orNone = (ask) => ask.catch((e) => { if (e.status === 403 || e.status === 404) { console.warn(`  ${e.message}`); return []; } throw e; });
// The board's posts: the picture's name has its number (<slug>-board-12.png), and its description has the runs, which
// tells it from a board with the same number from before the course's runs were archived. A board can have more than
// one, when it was posted again.
async function postsOf({ course, assisted, runs, filename }, forum, me) {
  const isIt = (m) => m && m.author && m.author.id === me && (m.attachments || []).some((a) => a.filename === filename &&
    runs.filter((r) => !offText(r)).every((r) => String(a.description || "").includes(` ${r.time}, `)));
  const found = [];
  if (forum) {
    for (const thread of (await threadsIn(forum.id)).filter((t) => postTitles(runs).includes(t.name))) {
      const [first] = [].concat(await orNone(api("GET", `/channels/${thread.id}/messages/${thread.id}`)));
      if (isIt(first)) found.push({ message: first, thread });
    }
  }
  const channel = assisted ? course.assistedChannel : course.channel;
  if (channel) found.push(...(await orNone(messagesIn(channel))).filter(isIt).map((m) => ({ message: m })));
  return found;
}

/* ---------- Drawing them again ---------- */
fs.mkdirSync(OUT, { recursive: true });
const forums = await boardForums();
const me = TOKEN ? (await api("GET", "/users/@me")).id : "";
const logo = await dataUri("https://ballkour.com/assets/logo.webp");
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1100, height: 900 }, deviceScaleFactor: 2 });
const changed = [];
let failed = false;
for (const { course, assisted, list, at, want } of jobs) {
  const runs = list[at];
  const label = `${course.n} ${course.name}, ${assisted ? "assisted " : ""}board ${at + 1}`;
  const slug = path.basename(course.file).replace(/\.[^.]+$/, "").normalize("NFD").replace(/[^\w-]+/g, "");
  const base = `${slug}-${assisted ? "assisted-" : ""}board-${at + 1}`, filename = `${base}.png`;
  const had = runs.map((r) => r.off);
  const mark = (to) => runs.forEach((r, i) => { if (to[i]) r.off = to[i]; else delete r.off; });
  try {
    const posts = me ? await postsOf({ course, assisted, runs, filename }, forums.get(course.n), me) : [];
    mark(want);
    console.log(`${label}: ${runs.map((r, i) => offText(r) && `#${i + 1} ${offText(r).toLowerCase()}`).filter(Boolean).join(", ") || "every run is back"}, ${posts.length} post${posts.length === 1 ? "" : "s"} to change`);
    if (posts.length || DRY) {
      const fresh = freshRuns(runs, at > 0 ? list[at - 1] : []), people = new Map();
      for (const r of runs) {
        const who = !offText(r) && DISCORD_ID.test(r.discord) ? await person(r.discord) : null;
        if (who) people.set(r, who);
      }
      const htmlFile = path.join(OUT, `${base}-redrawn.html`);
      fs.writeFileSync(htmlFile, cardHtml({ course, board: at + 1, date: boardDate(runs), runs, fresh, people, logo, fonts: fonts(), assisted }));
      await page.goto(pathToFileURL(htmlFile).href, { waitUntil: "load" });
      await page.evaluate(() => document.fonts.ready);
      const png = await page.locator(".card").screenshot({ path: path.join(OUT, `${base}-redrawn.png`) });
      if (DRY) continue;
      for (const { message: was, thread } of posts) {
        const form = new FormData();
        form.append("payload_json", JSON.stringify({
          content: message(course, runs, fresh, assisted, /^Congrats /.test(was.content || "")).content,
          allowed_mentions: { parse: [] },
          attachments: [{ id: 0, filename, description: altText(course, at + 1, runs, false, assisted).slice(0, 1024) }], // the old picture goes
        }));
        form.append("files[0]", new Blob([png], { type: "image/png" }), filename);
        // A post Discord has archived has to be opened to change it, and is closed again after
        const closed = thread && thread.thread_metadata && thread.thread_metadata.archived;
        if (closed) await api("PATCH", `/channels/${thread.id}`, { archived: false });
        try {
          await api("PATCH", `/channels/${thread ? thread.id : was.channel_id}/messages/${was.id}`, form);
        } finally {
          if (closed) await api("PATCH", `/channels/${thread.id}`, { archived: true }).catch((e) => console.warn(`  Couldn't close its post again: ${e.message}`));
        }
      }
    }
    if (DRY) continue;
    // Saved after each board, so one that fails is the only one tried again next time. One with no post to change (it was
    // deleted, or is only in an Archived copy) is done too.
    fs.writeFileSync(path.join(DATA_ROOT, HISTORY), sealIds(dumpHistory(history)));
    changed.push(`- ${course.name}: ${assisted ? "assisted " : ""}board ${at + 1}`);
  } catch (e) {
    failed = true;
    console.error(`Failed on ${label}: ${e.message}`);
    // As it was, so a later board's save doesn't have it as done
    mark(had);
  }
}
await browser.close();

if (changed.length) {
  const file = path.join(OUT, "commit-message.txt"), had = fs.existsSync(file) ? fs.readFileSync(file, "utf8") : "";
  fs.writeFileSync(file, `${had || "chore(leaderboard): change posted boards\n"}\nWith runs taken off or put back:\n${changed.join("\n")}\n`);
}
if (failed) process.exit(1);
