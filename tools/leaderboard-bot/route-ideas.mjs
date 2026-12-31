// Makes the forum for clips of rollouts and routes people want to see in a course, as courses.json's routeIdeas says, with
// a post for each map a course can be on: "🇲🇦 Aatlis". Only the bot makes posts there, and everyone else replies in them, so
// no post is for a map that can't have a course. A Control map has one for each of its points ("🇬🇷 Ilios (Well)"), and
// a map's seasonal versions share its post, which its message says.
// The maps are tools/course.py's MAP_FLAGS, with their names in POSTS below: one that's in neither POSTS nor
// LEFT_OUT stops it before it does anything, so add a new map here too, and run it again. It's safe to run again: it
// keeps the forum (one made by hand too) and the posts that are there, makes the ones that are missing, and gives a post whose message
// has changed here the new one. It never deletes a post, so one for a map taken out of POSTS is only listed.
// The bot needs Manage Channels, Manage Roles, Manage Threads, Send Messages, and Send Messages in Threads.
//   DISCORD_BOT_TOKEN=… node route-ideas.mjs            dry run: says what it would do
//   DISCORD_BOT_TOKEN=… DRY_RUN= node route-ideas.mjs   does it
import { readFileSync } from "node:fs";
import { api, sleep, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, isRouteIdeas, postsIn } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const say = (text) => console.log(`${DRY_RUN ? "(dry run) " : ""}${text}`);

/* ---------- The posts ---------- */
// Each post's map, and its MAP_FLAGS keys: the map's own first, which its flag is from, then the ones that share the post,
// each with what it's called in the message
const POSTS = [
  ["Aatlis", "aatlis"],
  ...points("Antarctic Peninsula", "antarcticPeninsula", { Icebreaker: [], Labs: [], Sublevel: [] }),
  ["Black Forest", "blackForest", { blackForestWinter: "Winter" }],
  ["Blizzard World", "blizzWorld"],
  ...points("Busan", "busan", { Downtown: [], "MEKA Base": [], Sanctuary: [] }),
  ["Castillo", "castillo"],
  ["Château Guillard", "chateauGuillard", { chateauGuillardHalloween: "Halloween" }],
  ["Circuit Royal", "circuitRoyal"],
  ["Colosseo", "colosseo"],
  ["Dorado", "dorado"],
  ["Ecopoint: Antarctica", "ecopointAntarctica", { ecopointAntarcticaWinter: "Winter" }],
  ["Eichenwalde", "eichenwalde", { eichenwaldeHalloween: "Halloween" }],
  ["Esperança", "esperanca"],
  ["Grímsvötn", "grimsvotn"],
  ["Hanamura", "hanamura", { hanamuraWinter: "Winter" }],
  ["Hanaoka", "hanaoka"],
  ["Havana", "havana"],
  ["Hollywood", "hollywood", { hollywoodHalloween: "Halloween" }],
  ["Horizon Lunar Colony", "horizonLunarColony"],
  ...points("Ilios", "ilios", { Lighthouse: ["iliosLighthouse"], Ruins: ["iliosRuins"], Well: ["iliosWell"] }),
  ["Junkertown", "junkertown"],
  ["Kanezaka", "kanezaka"],
  ["King's Row", "kingsRow", { kingsRowWinter: "Winter" }],
  ...points("Lijiang Tower", "lijiangTower", {
    "Control Center": ["lijiangControlCenter", "lijiangControlCenterLny"],
    Garden: ["lijiangGarden", "lijiangGardenLny"],
    "Night Market": ["lijiangNightMarket", "lijiangNightMarketLny"],
  }, { lijiangTowerLny: "Lunar New Year" }),
  ["Malevento", "malevento"],
  ["Midtown", "midtown"],
  ["Necropolis", "necropolis"],
  ["Neon Junction", "neonJunction"],
  ...points("Nepal", "nepal", { Sanctum: ["nepalSanctum"], Shrine: ["nepalShrine"], Village: ["nepalVillage"] }),
  ["New Junk City", "newJunkCity"],
  ["New Queen Street", "newQueenStreet"],
  ["Numbani", "numbani"],
  ...points("Oasis", "oasis", { "City Center": ["oasisCityCenter"], Gardens: ["oasisGardens"], University: ["oasisUniversity"] }),
  ["Paraíso", "paraiso"],
  ["Paris", "paris"],
  ["Petra", "petra"],
  ["Practice Range", "practiceRange"],
  ["Rialto", "rialto"],
  ["Route 66", "route66"],
  ["Runasapi", "runasapi"],
  ...points("Samoa", "samoa", { Beach: [], Downtown: [], Volcano: [] }),
  ["Shambali Monastery", "shambaliMonastery"],
  ["Suravasa", "suravasa"],
  ["Temple of Anubis", "templeOfAnubis"],
  ["Throne of Anubis", "throneOfAnubis"],
  ["Volskaya Industries", "volskaya"],
  ["Watchpoint: Gibraltar", "watchpointGibraltar"],
];
// The Workshop's own maps have no rollouts of their own
const LEFT_OUT = ["workshopChamber", "workshopExpanse", "workshopExpanseNight", "workshopGreenScreen", "workshopIsland", "workshopIslandNight"];

// A Control map's posts, one for each point, with the keys of the point's own (Team Deathmatch) maps. seasonal: the
// map's versions, which every point has.
function points(name, key, each, seasonal = {}) {
  return Object.entries(each).map(([point, own]) => [`${name} (${point})`, key, seasonal, own]);
}

// MAP_FLAGS in tools/course.py: { key: flag }
function mapFlags() {
  const text = readFileSync(new URL("../course.py", import.meta.url), "utf8");
  const table = /^MAP_FLAGS = \{\n([\s\S]*?)^\}/m.exec(text);
  if (!table) throw new Error("tools/course.py has no MAP_FLAGS");
  return Object.fromEntries([...table[1].matchAll(/^\s+"(\w+)": "([^"]+)",$/gm)].map(([, key, flag]) => [key, flag]));
}

const { guild, routeIdeas, forumReaction } = config();
if (!routeIdeas) throw new Error("courses.json has no routeIdeas");
const flags = mapFlags();
const used = new Set([...LEFT_OUT, ...POSTS.flatMap(([, key, seasonal = {}, own = []]) => [key, ...Object.keys(seasonal), ...own])]);
const forgotten = Object.keys(flags).filter((key) => !used.has(key));
const unknown = [...used].filter((key) => !flags[key]);
if (forgotten.length) throw new Error(`tools/course.py's MAP_FLAGS has maps that route-ideas.mjs doesn't: ${forgotten.join(", ")}`);
if (unknown.length) throw new Error(`route-ideas.mjs has maps that tools/course.py's MAP_FLAGS doesn't: ${unknown.join(", ")}`);
const posts = POSTS.map(([map, key, seasonal = {}]) => {
  const title = `${flags[key]} ${map}`;
  const also = Object.values(seasonal);
  return {
    title,
    message: routeIdeas.message.replaceAll("{map}", title) + (also.length ? `\n${routeIdeas.seasonal.replaceAll("{season}", also.join(" and "))}` : ""),
  };
});

/* ---------- The forum ---------- */
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const channels = await api("GET", `/guilds/${guild}/channels`);
const category = channels.find((c) => c.type === CATEGORY && bare(c.name) === bare(routeIdeas.category));
if (!category) throw new Error(`No category named ${routeIdeas.category} on the server`);
const me = (await api("GET", "/users/@me")).id;

// What its roles let the bot do on the server, checked in a dry run too, before anything's made
const NEEDS = { "Manage Channels": 1n << 4n, "View Channels": 1n << 10n, "Send Messages": 1n << 11n, "Manage Roles": 1n << 28n, "Manage Threads": 1n << 34n, "Send Messages in Threads": 1n << 38n };
const ADMINISTRATOR = 1n << 3n;
const [roles, member] = await Promise.all([api("GET", `/guilds/${guild}/roles`), api("GET", `/guilds/${guild}/members/${me}`)]);
const can = roles.filter((r) => r.id === guild || member.roles.includes(r.id)).reduce((all, r) => all | BigInt(r.permissions), 0n);
const missing = can & ADMINISTRATOR ? [] : Object.keys(NEEDS).filter((name) => !(can & NEEDS[name]));
if (missing.length) throw new Error(`The bot doesn't have ${missing.join(", ")} on the server`);
say("The bot has the permissions it needs");

// Who can do what there: what the forum (or the category, for a new one) says, but only the bot can make a post (Send
// Messages, in a forum). Replying in one is Send Messages in Threads, which stays as it is. An administrator still can.
const VIEW_CHANNEL = 1n << 10n, SEND_MESSAGES = 1n << 11n, SEND_IN_THREADS = 1n << 38n;
const asSent = (overwrites) => (overwrites || []).map(({ id, type, allow, deny }) => ({ id, type, allow: String(allow), deny: String(deny) }));
function permissions(overwrites) {
  const all = asSent(overwrites).map((o) => ({ ...o, allow: BigInt(o.allow) & ~SEND_MESSAGES, deny: BigInt(o.deny) }));
  const of = (id, type) => {
    if (!all.some((o) => o.id === id)) all.push({ id, type, allow: 0n, deny: 0n });
    return all.find((o) => o.id === id);
  };
  of(guild, 0).deny |= SEND_MESSAGES; // @everyone, whose role has the server's id
  const bot = of(me, 1);
  const needs = VIEW_CHANNEL | SEND_MESSAGES | SEND_IN_THREADS;
  bot.allow |= needs;
  bot.deny &= ~needs;
  return asSent(all);
}

let forum = channels.find((c) => c.type === FORUM && isRouteIdeas(c));
if (forum) {
  // One made by hand keeps its settings, but only the bot can make posts there, and it gets a description if it has none
  const wanted = permissions(forum.permission_overwrites);
  const changes = {
    ...(JSON.stringify(wanted) !== JSON.stringify(asSent(forum.permission_overwrites)) ? { permission_overwrites: wanted } : {}),
    ...(!forum.topic ? { topic: routeIdeas.topic } : {}),
  };
  const what = [changes.permission_overwrites && "letting only the bot make posts", changes.topic && `giving it its description, ${JSON.stringify(changes.topic)}`].filter(Boolean);
  say(`#${forum.name}: already there${what.length ? `; ${what.join(", and ")}` : ""}`);
  if (what.length && !DRY_RUN) await api("PATCH", `/channels/${forum.id}`, changes);
} else {
  say(`Making #${routeIdeas.name} in ${category.name}: "${routeIdeas.topic}"`);
  if (!DRY_RUN) {
    forum = await api("POST", `/guilds/${guild}/channels`, {
      name: routeIdeas.name,
      type: FORUM,
      parent_id: category.id,
      topic: routeIdeas.topic,
      permission_overwrites: permissions(category.permission_overwrites),
      default_auto_archive_duration: 10080, // a week, the longest. A reply opens a post again.
      default_sort_order: 0, // the newest reply first
      default_forum_layout: 1, // a list
      ...(forumReaction ? { default_reaction_emoji: { emoji_id: null, emoji_name: forumReaction } } : {}),
    });
  }
}

/* ---------- Its posts ---------- */
const have = forum ? await postsIn(guild, forum) : [];
const ours = have.filter((t) => t.owner_id === me);
const QUIET = 1 << 12; // a message's flag: no notification
let made = 0, changed = 0, kept = 0;
// From the last map to the first, as a forum has its newest post on top
for (const { title, message } of [...posts].reverse()) {
  const post = ours.find((t) => t.name === title);
  if (!post) {
    say(`Making "${title}": ${JSON.stringify(message)}`);
    made++;
    if (DRY_RUN) continue;
    await api("POST", `/channels/${forum.id}/threads`, { name: title, message: { content: message, flags: QUIET, allowed_mentions: { parse: [] } } });
    await sleep(1500); // Discord slows down a bot that makes many at once
    continue;
  }
  // A post's first message has the post's id
  const first = await api("GET", `/channels/${post.id}/messages/${post.id}`).catch((e) => (e.status === 404 ? null : Promise.reject(e)));
  if (!first || first.content === message) { kept++; continue; }
  say(`Changing the message of "${title}" to ${JSON.stringify(message)}`);
  changed++;
  if (!DRY_RUN) {
    // Discord doesn't take a change in a closed post
    if (post.thread_metadata && post.thread_metadata.archived) await api("PATCH", `/channels/${post.id}`, { archived: false });
    await api("PATCH", `/channels/${post.id}/messages/${post.id}`, { content: message, allowed_mentions: { parse: [] } });
  }
}
const extra = ours.filter((t) => !posts.some((p) => p.title === t.name));
for (const t of extra) say(`"${t.name}" isn't one of the maps here, so it's left as it is`);
say(`${posts.length} maps: ${made} post${made === 1 ? "" : "s"} to make, ${changed} to change, and ${kept} left as ${kept === 1 ? "it is" : "they are"}`);
