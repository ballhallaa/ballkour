// Makes the forum for clips of rollouts and routes people want to see in a course, as courses.json's routeIdeas says, with
// a post for each map a course can be on: "🇲🇦 Aatlis". Only the bot makes posts there, and everyone else replies in them, so
// no post is for a map that can't have a course. A Control map has one for each of its points ("🇬🇷 Ilios (Point 2: Well)"), and
// a map's seasonal versions share its post, which its message says. Each post's first message has a picture of the map,
// route-ideas/<its name>.jpg (route-ideas/ilios-well.jpg), which the forum shows beside its title too.
// The maps are tools/course.py's MAP_FLAGS, with their names in POSTS below: one that's in neither POSTS nor
// LEFT_OUT stops it before it does anything, so add a new map here too, with its picture, and run it again. It's safe to
// run again: it keeps the forum (one made by hand too) and the posts that are there, makes the ones that are missing,
// gives a post whose message or picture has changed here the new one, and adds a picture to one without it. It never
// deletes a post, so one for a map taken out of POSTS is only listed.
// The bot needs Manage Channels, Manage Roles, Manage Threads, Send Messages, and Send Messages in Threads.
//   DISCORD_BOT_TOKEN=… node route-ideas.mjs            dry run: says what it would do
//   DISCORD_BOT_TOKEN=… DRY_RUN= node route-ideas.mjs   does it
import { existsSync, readFileSync, statSync } from "node:fs";
import { api, sleep, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, isRouteIdeas, postsIn } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const say = (text) => console.log(`${DRY_RUN ? "(dry run) " : ""}${text}`);

/* ---------- The posts ---------- */
// Each post's map, and its MAP_FLAGS keys: the map's own first, which its flag is from, then the ones that share the post,
// each with what it's called in the message
const POSTS = [
  ["Aatlis", "aatlis"],
  ...points("Antarctic Peninsula", "antarcticPeninsula", { "Drilling Rig": [], Icebreaker: [], Anomaly: [] }),
  ["Black Forest", "blackForest", { blackForestWinter: "Winter" }],
  ["Blizzard World", "blizzWorld"],
  ...points("Busan", "busan", { Downtown: [], Sanctuary: [], "MEKA Base": [] }),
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
  ...points("Ilios", "ilios", { Lighthouse: ["iliosLighthouse"], Well: ["iliosWell"], Ruins: ["iliosRuins"] }),
  ["Junkertown", "junkertown"],
  ["Kanezaka", "kanezaka"],
  ["King's Row", "kingsRow", { kingsRowWinter: "Winter" }],
  ...points("Lijiang Tower", "lijiangTower", {
    "Night Market": ["lijiangNightMarket", "lijiangNightMarketLny"],
    Garden: ["lijiangGarden", "lijiangGardenLny"],
    "Control Center": ["lijiangControlCenter", "lijiangControlCenterLny"],
  }, { lijiangTowerLny: "Lunar New Year" }),
  ["Malevento", "malevento"],
  ["Midtown", "midtown"],
  ["Necropolis", "necropolis"],
  ["Neon Junction", "neonJunction"],
  ...points("Nepal", "nepal", { Village: ["nepalVillage"], Shrine: ["nepalShrine"], Sanctum: ["nepalSanctum"] }),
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
  // It isn't in Skirmish (2026-12-31), so its order is from Control: Beach was First in-game, and the other two are in
  // the Overwatch wiki's order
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

// A Control map's posts, one for each point, in the order of the lobby's Limit Valid Control Points (First, Second, and
// Third), which is the number they have, with the keys of the point's own (Team Deathmatch) maps. seasonal: the
// map's versions, which every point has.
function points(name, key, each, seasonal = {}) {
  return Object.entries(each).map(([point, own], i) => [`${name} (Point ${i + 1}: ${point})`, key, seasonal, own]);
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
// A map's name without its point's number, "Ilios (Well)", which its picture has, as its post did at first
const unnumbered = (map) => map.replace(/\(Point \d: /, "(");
// A map's picture: "King's Row" → kings-row.jpg. They're Blizzard's own pictures of its maps, and our own screenshots.
const pictureOf = (map) => `${unnumbered(map).normalize("NFKD").replace(/[\u0300-\u036f']/g, "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")}.jpg`;
const pictureFile = (picture) => new URL(`./route-ideas/${picture}`, import.meta.url);
const posts = POSTS.map(([map, key, seasonal = {}]) => {
  const title = `${flags[key]} ${map}`;
  const also = Object.values(seasonal);
  return {
    title,
    was: `${flags[key]} ${unnumbered(map)}`, // renamed, not made again
    map,
    picture: pictureOf(map),
    message: routeIdeas.message.replaceAll("{map}", title) + (also.length ? `\n${routeIdeas.seasonal.replaceAll("{season}", also.join(" and "))}` : ""),
  };
});
const noPicture = posts.filter((p) => !existsSync(pictureFile(p.picture)));
if (noPicture.length) throw new Error(`route-ideas/ has no ${noPicture.map((p) => p.picture).join(", ")}`);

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
// A message's body with the map's picture as its file. wrap: the rest of the request around the message.
function withPicture({ map, picture }, message, wrap = (m) => m) {
  const form = new FormData();
  form.append("payload_json", JSON.stringify(wrap({ ...message, attachments: [{ id: 0, filename: picture, description: map }] })));
  form.append("files[0]", new Blob([readFileSync(pictureFile(picture))], { type: "image/jpeg" }), picture);
  return form;
}
// From the last map to the first, as a forum has its newest post on top
for (const post of [...posts].reverse()) {
  const { title, was, message, picture } = post;
  const there = ours.find((t) => t.name === title) || ours.find((t) => t.name === was);
  if (!there) {
    say(`Making "${title}", with ${picture}: ${JSON.stringify(message)}`);
    made++;
    if (DRY_RUN) continue;
    const first = { content: message, flags: QUIET, allowed_mentions: { parse: [] } };
    await api("POST", `/channels/${forum.id}/threads`, withPicture(post, first, (m) => ({ name: title, message: m })));
    await sleep(1500); // Discord slows down a bot that makes many at once
    continue;
  }
  // A post's first message has the post's id
  const first = await api("GET", `/channels/${there.id}/messages/${there.id}`).catch((e) => (e.status === 404 ? null : Promise.reject(e)));
  const rename = there.name !== title;
  const reword = !!first && first.content !== message;
  // One that's changed here has another size: Discord keeps a file as it was sent
  const has = first && (first.attachments || []).find((a) => a.filename === picture);
  const addPicture = !!first && (!has || has.size !== statSync(pictureFile(picture)).size);
  if (!rename && !reword && !addPicture) { kept++; continue; }
  const what = [rename && `renaming it to "${title}"`, reword && `changing its message to ${JSON.stringify(message)}`, addPicture && `${has ? "replacing" : "adding"} ${picture}`].filter(Boolean);
  say(`"${there.name}": ${what.join(", ")}`);
  changed++;
  if (DRY_RUN) continue;
  // Discord doesn't take a change in a closed post
  const open = there.thread_metadata && there.thread_metadata.archived ? { archived: false } : {};
  if (rename || "archived" in open) await api("PATCH", `/channels/${there.id}`, { ...open, ...(rename ? { name: title } : {}) });
  const edit = { content: message, allowed_mentions: { parse: [] } };
  if (addPicture) await api("PATCH", `/channels/${there.id}/messages/${there.id}`, withPicture(post, edit));
  else if (reword) await api("PATCH", `/channels/${there.id}/messages/${there.id}`, edit);
  await sleep(500);
}
const extra = ours.filter((t) => !posts.some((p) => p.title === t.name || p.was === t.name));
for (const t of extra) say(`"${t.name}" isn't one of the maps here, so it's left as it is`);
say(`${posts.length} maps: ${made} post${made === 1 ? "" : "s"} to make, ${changed} to change, and ${kept} left as ${kept === 1 ? "it is" : "they are"}`);
