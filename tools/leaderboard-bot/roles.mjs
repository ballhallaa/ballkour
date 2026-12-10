// Gives every rated player on the Discord server one role for their place in the player ratings: Top 0.1%, Top 1%,
// Top 5%, Top 10%, Top 20%, Top 30%, Top 40%, Top 50%, Top 60%, Top 70%, Top 80% or Top 90%, the best one they
// reach, or Rated for the bottom 10%, each with "(Unassisted)" after it: Top 0.1% (Unassisted) and so on. Everyone
// else on the server (not bots) gets Unrated (Unassisted). Their other rating roles are taken away, so nobody has two.
// Only runs with a Discord ID count toward someone's role. The ratings are worked out in ratings.mjs.
//
// The assisted boards (runs played in Assist Mode) have a rating of their own, with roles of their own, the same ones
// with "(Assisted)" after them: Top 0.1% (Assisted) to Top 90% (Assisted), Rated (Assisted), and Unrated (Assisted)
// for everyone else. Everyone has one of each set. And so do the legacy boards, from before May 2026 and the archives
// of community courses' runs from before their layout changed (see loadCourses in boards.mjs): Top 0.1% (Legacy
// Unassisted) to Top 90% (Legacy Unassisted) and Rated (Legacy Unassisted), only for the players on them (there's no
// Unrated (Legacy Unassisted)), and the assisted
// runs on those archives: Top 0.1% (Legacy Assisted) to Top 90% (Legacy Assisted) and Rated (Legacy Assisted), the same
// way. And so does the Global rating, the unassisted and assisted ratings put together (see combine() in ratings.mjs): Top 0.1%
// (Global) to Top 90% (Global), Rated (Global), and Unrated (Global).
//
// It also gives out Top-10 Run to anyone with a run on a course's top 10 right now, unassisted or assisted, and Former
// Top-10 Run once none of their runs is on one any more, and Top-10 Rating (Unassisted) to the unassisted rating's 10 best players, and Former Top-10 Rating
// (Unassisted) once they drop out of them (see "The Top-10 roles" below), the same with Top-10 Rating (Assisted) and
// Former Top-10 Rating (Assisted) for the assisted rating and Top-10 Rating (Global) and Former Top-10 Rating (Global)
// for the Global one, and Legacy Top-10 Rating to the Legacy rating's 10 best players, and Legacy Top-10 Rating
// (Assisted) to the Legacy Assisted rating's (see "Legacy Top-10 Rating" below). And the ratings heading, the empty role that heads the rating roles on a member's profile, to everyone with a
// rating role, Unrated (Unassisted) and Unrated (Assisted) included, which is every member (see "The ratings heading"
// below). And the badges heading, the empty role that heads the badges, to everyone with a Top 10 role or another
// badge, and nobody else (see "The badges heading" below).
//
// Run by .github/workflows/leaderboard-bot.yml after the boards are posted, and once a day. Someone who joins the
// server in between gets their roles from ball-bot the moment they join, from the list this saves (see "The join
// roles" below). Settings come from the environment:
//   DISCORD_BOT_TOKEN  the bot's token. Without it, the ratings are only printed.
//   DRY_RUN=1          print what would change, but don't create or give out any roles
//   RESET_TOP10=1      take every Top 10 role from everyone who shouldn't have it, given by hand or not. Without it,
//                      anyone who had Top-10 Rating keeps Former Top-10 Rating, and Legacy Top-10 Rating (and
//                      Legacy Top-10 Rating (Assisted)) is never taken away. For once, after the Top-10 roles went from runs on a top 10 to places in a rating
//                      (November 2026)
//
// The rating roles and Top-10 Rating (Global) are found by name, so keep the words of their names as they are. Emojis
// or symbols around them are fine ("🥇 Top 10%", "🌐 Top-10 Rating (Global)"), and so are their color and place in
// the list. Any that are missing are made, with no permissions. Legacy Top-10 Rating (Assisted) is found by its ID in
// courses.json (legacyTop10Assisted), or else by name. Top-10 Run and Former Top-10 Run, the unassisted and
// assisted Top-10 Rating roles, Former Top-10 Rating (Global) and Legacy Top-10 Rating are found by their IDs in
// courses.json instead, and so are the ratings
// heading (ratingsHeading), the badges heading (badgesHeading), and the other badges (badges). The bot needs Manage
// Roles, its own role has to be above the rating roles and the badges heading in Server Settings → Roles, and it needs
// the Server Members Intent (Developer Portal → Bot) to see who has a rating role now. Without the intent, it only
// checks the rated players, and nobody gets Unrated.
import fs from "node:fs";
import path from "node:path";
import { GUILD, ROLES, DATA_ROOT, JOIN_ROLES, loadCourses } from "./boards.mjs";
import { TOKEN, api } from "./discord.mjs";
import { sealIds } from "./refs.mjs";
import { TIERS, UNASSISTED_SUFFIX, ASSISTED_SUFFIX, LEGACY_SUFFIX, OLD_LEGACY_SUFFIX, LEGACY_ASSISTED_SUFFIX, GLOBAL_SUFFIX, roleName, rate, combine, everTop10, standings, sameRun } from "./ratings.mjs";

const DRY = !!process.env.DRY_RUN;
const RESET = !!process.env.RESET_TOP10;

/* ---------- The ratings ---------- */
const courses = loadCourses();
// A course's file that can't be read would drop its runs from everyone's rating, so nothing changes until it's fixed
const unread = courses.filter((c) => !c.ok);
if (unread.length) {
  console.error(`Couldn't read ${unread.map((c) => c.course.file).join(", ")}, so no roles were changed.`);
  process.exit(1);
}
const assistedCourses = loadCourses({ assisted: true });
const legacyCourses = loadCourses({ legacy: true });
const legacyAssistedCourses = loadCourses({ legacy: true, assisted: true });
// The three ratings, each with its own set of roles (suffix: what's after their names): the regular (unassisted) one,
// the assisted one, and the Legacy one, which has no Unrated (unratedRole: false)
const ratings = [
  { suffix: UNASSISTED_SUFFIX, what: "", unratedRole: true, courses, ...rate(courses) },
  { suffix: ASSISTED_SUFFIX, what: "assisted ", unratedRole: true, courses: assistedCourses, ...rate(assistedCourses) },
  { suffix: LEGACY_SUFFIX, what: "legacy ", unratedRole: false, courses: legacyCourses, ...rate(legacyCourses) },
];
// And the Global one, from the unassisted and assisted ones, and the Legacy Assisted one, from the assisted runs on the
// legacy boards, which has no Unrated either
ratings.push({ suffix: GLOBAL_SUFFIX, what: "global ", unratedRole: true, ...combine(ratings.slice(0, 2)) });
ratings.push({ suffix: LEGACY_ASSISTED_SUFFIX, what: "legacy assisted ", unratedRole: false, courses: legacyAssistedCourses, ...rate(legacyAssistedCourses) });
for (const { suffix, what, counted, players } of ratings) {
  console.log(`${what ? "\n" : ""}${players.length} ${what}rated players over ${counted.length} courses (${counted.join(", ")})`);
  for (const p of players) {
    console.log(`  ${String(p.rank).padStart(3)}. ${p.name.padEnd(16)} ${Math.round(p.rating).toString().padStart(5)}  ${roleName(p.tier, suffix)}${p.discord ? "" : "  (no Discord ID)"}`);
  }
}
if (!TOKEN) {
  console.log("\nNo DISCORD_BOT_TOKEN, so no roles were checked.");
  process.exit(0);
}

/* ---------- The roles ---------- */
const PERMISSIONS_HINT = "Ballkyrie needs the Manage Roles permission, and its own role has to be above the rating roles in Server Settings → Roles.";
const existing = await api("GET", `/guilds/${GUILD}/roles`);
// A role's name without emojis or symbols around it: "🥇 Top 10%" is the Top 10% role. A name is compared after the
// same is done to it, which also drops the closing ")" of "(Assisted)" from both.
const bare = (s) => s.replace(/^[^\p{L}\p{N}]+|(?<=%|[\p{L}\p{N}])[^\p{L}\p{N}%]+$/gu, "");
// The ID of the role with this name, which is made if there's none. A hyphen counts as a space, so a role renamed
// from "Top 10 Rating (Global)" to "Top-10 Rating (Global)" (November 2026) is found by either name, and the bot and
// the server can change over in any order.
const sameName = (a, b) => bare(a).replace(/-/g, " ") === bare(b).replace(/-/g, " ");
// A Legacy rating role still named the old way ("👑 Top 0.1% (Legacy)", until December 2026) is renamed on Discord to
// the new name ("👑 Top 0.1% (Legacy Unassisted)"), keeping whatever's around it, so it keeps its players and its place
// in the list
const oldName = (name) => (name.endsWith(LEGACY_SUFFIX) ? name.slice(0, -LEGACY_SUFFIX.length) + OLD_LEGACY_SUFFIX : null);
async function roleNamed(name) {
  const found = existing.find((r) => sameName(r.name, name));
  if (found) return found.id;
  const was = oldName(name);
  const old = was && existing.find((r) => sameName(r.name, was));
  if (old) {
    const to = old.name.includes(OLD_LEGACY_SUFFIX.trim()) ? old.name.replace(OLD_LEGACY_SUFFIX.trim(), LEGACY_SUFFIX.trim()) : name;
    if (DRY) { console.log(`Would rename the ${old.name} role to ${to}`); return old.id; }
    try {
      await api("PATCH", `/guilds/${GUILD}/roles/${old.id}`, { name: to });
      console.log(`Renamed the ${old.name} role to ${to}`);
      old.name = to;
      return old.id;
    } catch (e) {
      console.error(`Couldn't rename the ${old.name} role. ${PERMISSIONS_HINT}\n  ${e.message}`);
      process.exit(1);
    }
  }
  if (DRY) { console.log(`Would make the ${name} role`); return `new ${name}`; }
  try {
    const made = await api("POST", `/guilds/${GUILD}/roles`, { name, permissions: "0", hoist: false, mentionable: false });
    console.log(`Made the ${name} role`);
    return made.id;
  } catch (e) {
    console.error(`Couldn't make the ${name} role. ${PERMISSIONS_HINT}\n  ${e.message}`);
    process.exit(1);
  }
}
const UNRATED = "unrated";
const label = (key, suffix) => (key === UNRATED ? "Unrated" + suffix : roleName(key, suffix));
for (const set of ratings) {
  set.roleOf = new Map(); // tier (null for Rated, UNRATED for everyone else) → role ID
  for (const tier of [...TIERS, null, ...(set.unratedRole ? [UNRATED] : [])]) set.roleOf.set(tier, await roleNamed(label(tier, set.suffix)));
  set.ids = new Set(set.roleOf.values());
  set.tierOfRole = new Map([...set.roleOf].map(([tier, id]) => [id, tier]));
  // The role each rated player with a Discord ID should have
  set.want = new Map();
  for (const p of set.players) if (p.discord) set.want.set(p.discord, set.roleOf.get(p.tier));
  set.unrated = { gave: 0, took: 0 }; // counted, not listed: on the first run, that's most of the server
}
const roleLabel = (set, role) => label(set.tierOfRole.get(role), set.suffix);
// Each player's name as on their newest run, from the regular rating first
const nameOf = new Map();
for (const { players } of ratings) for (const p of players) if (p.discord && !nameOf.has(p.discord)) nameOf.set(p.discord, p.name);

/* The Top-10 roles: Top-10 Rating for a rating's 10 best players right now (and anyone tied with #10), and Former
   Top-10 Rating for who has been in them (see everTop10 in ratings.mjs, worked out again from the runs each time). The
   unassisted and assisted ones, and Former Top-10 Rating (Global), are found by their IDs in courses.json (or else by
   name), and Top-10 Rating (Global) by name, like the rating roles. */
// Each Former role is named "Former " and its pair's name: Former Top-10 Rating (Assisted)
const TOP10 = "Top-10 Rating";
const top10Of = (set) => new Set(set.players.filter((p) => p.discord && p.rank <= 10).map((p) => p.discord));
const top10Sets = [
  { name: TOP10 + UNASSISTED_SUFFIX, top: ROLES.top10, former: ROLES.formerTop10, now: () => top10Of(ratings[0]), was: () => everTop10([courses]) },
  { name: TOP10 + ASSISTED_SUFFIX, top: ROLES.top10Assisted, former: ROLES.formerTop10Assisted, now: () => top10Of(ratings[1]), was: () => everTop10([assistedCourses]) },
  { name: TOP10 + GLOBAL_SUFFIX, top: "", former: ROLES.formerTop10Global, now: () => top10Of(ratings[3]), was: () => everTop10([courses, assistedCourses]) },
];
/* Top-10 Run: who has a run on a course's top 10 right now, unassisted or assisted, broken courses too, and Former
   Top-10 Run: who has been on a posted board (history.json), and isn't on a top 10 now. Runs taken off for good (runs.json's
   "removed") count for neither. Both are found by their IDs in courses.json (top10Run and formerTop10Run). */
if (ROLES.top10Run && ROLES.formerTop10Run) {
  const both = [...courses, ...assistedCourses];
  top10Sets.unshift({
    name: "Top-10 Run",
    top: ROLES.top10Run,
    former: ROLES.formerTop10Run,
    now: () => new Set(both.flatMap((c) => standings(c).top).map((r) => r.discord).filter(Boolean)),
    was: () => new Set(both.flatMap((c) => c.boards.flat().filter((r) => r.discord && !c.removed.some((x) => sameRun(x, r)))).map((r) => r.discord)),
  });
}
for (const set of top10Sets) {
  set.top = set.top || (await roleNamed(set.name));
  set.former = set.former || (await roleNamed("Former " + set.name));
  set.now = set.now();
  set.was = set.was();
}

/* Legacy Top-10 Rating: the Legacy rating's 10 best players (and anyone tied with #10), from the legacy boards
   (history.json's "legacy", from before May 2026, and the archives: see loadCourses in boards.mjs). Only players with a
   Discord ID count, and most legacy runs from before May 2026 have none until their player claims them on ballkour.com
   and a moderator links them. Legacy Top-10 Rating (Assisted) is the same for the Legacy Assisted rating. */
const legacyTop10s = [
  { name: "Legacy " + TOP10, role: ROLES.legacyTop10 || "", on: top10Of(ratings[2]) },
  { name: "Legacy " + TOP10 + ASSISTED_SUFFIX, role: ROLES.legacyTop10Assisted || (await roleNamed("Legacy " + TOP10 + ASSISTED_SUFFIX)), on: top10Of(ratings[4]) },
].filter((x) => x.role);
const onLegacyTop10 = new Set(legacyTop10s.flatMap((x) => [...x.on]));

// Who has which rating roles now: every member of the server, or, without the Server Members Intent, the rated players
async function everyMember() {
  const all = [];
  for (let after = "0"; ;) {
    const page = await api("GET", `/guilds/${GUILD}/members?limit=1000&after=${after}`);
    all.push(...page);
    if (page.length < 1000) return all;
    after = page[page.length - 1].user.id;
  }
}
let members, everyone = true;
try {
  members = await everyMember();
} catch (e) {
  everyone = false;
  console.warn(`Couldn't list the server's members, so only the rated players are checked, and nobody gets Unrated. Turn on the Server Members Intent to give Unrated to everyone else and take rating roles away from anyone who isn't rated any more.\n  ${e.message}`);
  members = [];
  for (const id of new Set([...nameOf.keys(), ...top10Sets.flatMap((s) => [...s.now, ...s.was]), ...onLegacyTop10])) {
    try {
      members.push(await api("GET", `/guilds/${GUILD}/members/${id}`));
    } catch (err) {
      if (err.status !== 404) throw err; // 404: not on the server, so no role to give
    }
  }
}

// A heading's name for the log, without the blank characters that pad it out on the server ("𝗥𝗔𝗧𝗜𝗡𝗚⠀⠀⠀⠀" is 𝗥𝗔𝗧𝗜𝗡𝗚)
const headingNamed = (id, fallback) => bare(((id && existing.find((r) => r.id === id)) || {}).name || "") || fallback;
/* The ratings heading: an empty role whose name heads the rating roles on a member's profile (like "──── Ratings ────").
   Everyone with a rating role has it: a Top % or Rated role, unassisted, assisted, global, legacy, or legacy assisted, or Unrated
   (Unassisted), Unrated (Assisted) or Unrated (Global), which everyone else gets, so that's every member but bots. Discord's onboarding can take it away when someone changes their Channels & Roles picks, so it's
   given back on the next run (after a board is posted, and once a day). It used to be ball-bot's sticky role rule,
   which only knew the regular rating roles. */
const heading = ROLES.ratingsHeading || "";
const headingName = headingNamed(heading, "the ratings heading");

/* The join roles (leaderboards/join-roles.json on the live-data branch): the roles this run would give someone
   who joins the server, so ball-bot can give them the moment they join instead of at the next run. "members" has
   every Discord ID on a rating or a top 10, with their roles, and "everyone" the roles for anyone else (the Unrated
   roles and the ratings heading). They're what a member with no roles at all gets, which is everyone who joins, as
   Discord takes all of a member's roles away when they leave. Saved before any role is changed, so a role that can't
   be given doesn't stop it, and not on a dry run, whose new roles have no IDs yet. */
function joinRoles(id) {
  const roles = [];
  for (const set of ratings) {
    const role = set.want.get(id) || (set.unratedRole ? set.roleOf.get(UNRATED) : undefined);
    if (role) roles.push(role);
  }
  if (heading) roles.push(heading);
  let badge = false;
  for (const set of top10Sets) {
    if (set.now.has(id)) roles.push(set.top);
    else if (set.was.has(id)) roles.push(set.former);
    else continue;
    badge = true;
  }
  for (const x of legacyTop10s) if (x.on.has(id)) { roles.push(x.role); badge = true; }
  if (ROLES.badgesHeading && badge) roles.push(ROLES.badgesHeading);
  return roles;
}
if (DATA_ROOT && !DRY) {
  const ids = new Set([...nameOf.keys(), ...top10Sets.flatMap((s) => [...s.now, ...s.was]), ...onLegacyTop10]);
  const join = { everyone: joinRoles(""), members: {} };
  for (const id of [...ids].sort()) join.members[id] = joinRoles(id);
  fs.writeFileSync(path.join(DATA_ROOT, JOIN_ROLES), sealIds(JSON.stringify(join, null, 1) + "\n"));
}

let changes = 0, failed = false;
for (const m of members) {
  const id = m.user.id;
  const who = nameOf.get(id) || m.nick || m.user.global_name || m.user.username;
  if (heading && !m.user.bot) {
    // A rating role from any set: their tier, or Unrated where the set has it (and the members could be listed)
    const hasRating = ratings.some((set) => set.want.has(id) || (set.unratedRole && everyone));
    const has = m.roles.includes(heading);
    if (hasRating !== has) {
      changes++;
      const [method, plan, done] = hasRating ? ["PUT", "give", "Gave"] : ["DELETE", "take", "Took"];
      const what = `${headingName} ${hasRating ? "to" : "from"} ${who}`;
      if (DRY) console.log(`Would ${plan} ${what}`);
      else {
        try {
          await api(method, `/guilds/${GUILD}/members/${id}/roles/${heading}`);
          console.log(`${done} ${what}`);
        } catch (e) {
          failed = true;
          console.error(`Couldn't change ${who}'s roles. Ballkyrie's own role has to be above ${headingName} too.\n  ${e.message}`);
        }
      }
    }
  }
  for (const set of ratings) {
    // Rated players get their tier, and everyone else Unrated, where the rating has it (bots get nothing)
    const target = set.want.get(id) || (set.unratedRole && everyone && !m.user.bot ? set.roleOf.get(UNRATED) : undefined);
    const has = m.roles.filter((r) => set.ids.has(r));
    // [method, role, what a dry run says, what a real run says]
    const steps = [
      ...has.filter((r) => r !== target).map((r) => ["DELETE", r, `take ${roleLabel(set, r)} from`, `Took ${roleLabel(set, r)} from`]),
      ...(target && !has.includes(target) ? [["PUT", target, `give ${roleLabel(set, target)} to`, `Gave ${roleLabel(set, target)} to`]] : []),
    ];
    for (const [method, role, plan, done] of steps) {
      changes++;
      const quiet = set.tierOfRole.get(role) === UNRATED;
      if (quiet) set.unrated[method === "PUT" ? "gave" : "took"]++;
      if (DRY) { if (!quiet) console.log(`Would ${plan} ${who}`); continue; }
      try {
        await api(method, `/guilds/${GUILD}/members/${id}/roles/${role}`);
        if (!quiet) console.log(`${done} ${who}`);
      } catch (e) {
        failed = true;
        console.error(`Couldn't change ${who}'s roles. ${PERMISSIONS_HINT}\n  ${e.message}`);
      }
    }
  }
}
// Each member's roles as they are once a change is made (or would be, on a dry run), for the badges heading after them
const change = (m, method, role) => { m.roles = method === "PUT" ? [...m.roles, role] : m.roles.filter((r) => r !== role); };
/* Top-10 Rating for a place in a rating's top 10 now, Former Top-10 Rating once they drop out, and the same with Top-10
   Run and Former Top-10 Run for a run on a top 10. Former is only ever taken away from someone back in the top 10, so
   one given by hand stays, and anyone who had the Top 10 role gets it (unless RESET_TOP10 is set: then it's only for
   who has been in the top 10, and taken from everyone else). */
for (const set of top10Sets) {
  const former = "Former " + set.name;
  for (const m of members) {
    if (m.user.bot) continue;
    const id = m.user.id;
    const who = nameOf.get(id) || m.nick || m.user.global_name || m.user.username;
    const now = set.now.has(id);
    const was = set.was.has(id) || (!RESET && m.roles.includes(set.top));
    const steps = [];
    if (now && !m.roles.includes(set.top)) steps.push(["PUT", set.top, `give ${set.name} to`, `Gave ${set.name} to`]);
    if (now && m.roles.includes(set.former)) steps.push(["DELETE", set.former, `take ${former} from`, `Took ${former} from`]);
    if (!now && m.roles.includes(set.top)) steps.push(["DELETE", set.top, `take ${set.name} from`, `Took ${set.name} from`]);
    if (!now && was && !m.roles.includes(set.former)) steps.push(["PUT", set.former, `give ${former} to`, `Gave ${former} to`]);
    if (RESET && !now && !was && m.roles.includes(set.former)) steps.push(["DELETE", set.former, `take ${former} from`, `Took ${former} from`]);
    for (const [method, role, plan, done] of steps) {
      changes++;
      if (DRY) { console.log(`Would ${plan} ${who}`); change(m, method, role); continue; }
      try {
        await api(method, `/guilds/${GUILD}/members/${id}/roles/${role}`);
        console.log(`${done} ${who}`);
        change(m, method, role);
      } catch (e) {
        failed = true;
        console.error(`Couldn't change ${who}'s roles. Ballkyrie's own role has to be above ${set.name} and ${former} too.\n  ${e.message}`);
      }
    }
  }
}
/* Legacy Top-10 Rating for a place in the Legacy rating's top 10, and Legacy Top-10 Rating (Assisted) for the Legacy
   Assisted rating's. They're only ever given, never taken away, so one given by hand stays (and a link undone by hand
   means taking it away by hand too), unless RESET_TOP10 is set: then they're taken from everyone outside the top 10. */
for (const { name, role, on } of legacyTop10s) {
  for (const m of members) {
    const id = m.user.id;
    const want = on.has(id), has = m.roles.includes(role);
    if (m.user.bot || want === has || (!want && !RESET)) continue;
    const who = nameOf.get(id) || m.nick || m.user.global_name || m.user.username;
    const [method, plan, done] = want ? ["PUT", "give", "Gave"] : ["DELETE", "take", "Took"];
    const what = `${name} ${want ? "to" : "from"} ${who}`;
    changes++;
    if (DRY) { console.log(`Would ${plan} ${what}`); change(m, method, role); continue; }
    try {
      await api(method, `/guilds/${GUILD}/members/${id}/roles/${role}`);
      console.log(`${done} ${what}`);
      change(m, method, role);
    } catch (e) {
      failed = true;
      console.error(`Couldn't change ${who}'s roles. Ballkyrie's own role has to be above ${name} too.\n  ${e.message}`);
    }
  }
}
/* The badges heading: an empty role whose name heads the badges on a member's profile (badgesHeading in courses.json).
   Everyone with a badge has it, and nobody else. The badges are the Top-10 roles (Top-10 Run or Former Top-10 Run,
   Top-10 Rating or Former Top-10 Rating, unassisted, assisted or global, and Legacy Top-10 Rating and its assisted one),
   as they are once this
   run is done, and the other
   roles listed in courses.json's badges (Helper, Bug Hunter, and the rest).
   Someone who gets or loses one of those others gets or loses the heading on the next run (after a board is posted,
   and once a day). */
if (ROLES.badgesHeading) {
  const name = headingNamed(ROLES.badgesHeading, "the badges heading");
  const badges = ROLES.badges || [];
  // Has a Top 10 role once this run is done (their roles are kept up to date above)
  const hasTop10Role = (m) =>
    top10Sets.some((set) => m.roles.includes(set.top) || m.roles.includes(set.former)) || legacyTop10s.some((x) => m.roles.includes(x.role));
  for (const m of members) {
    if (m.user.bot) continue;
    const want = hasTop10Role(m) || badges.some((r) => m.roles.includes(r));
    if (want === m.roles.includes(ROLES.badgesHeading)) continue;
    const who = nameOf.get(m.user.id) || m.nick || m.user.global_name || m.user.username;
    const [method, plan, done] = want ? ["PUT", "give", "Gave"] : ["DELETE", "take", "Took"];
    const what = `${name} ${want ? "to" : "from"} ${who}`;
    changes++;
    if (DRY) { console.log(`Would ${plan} ${what}`); continue; }
    try {
      await api(method, `/guilds/${GUILD}/members/${m.user.id}/roles/${ROLES.badgesHeading}`);
      console.log(`${done} ${what}`);
    } catch (e) {
      failed = true;
      console.error(`Couldn't change ${who}'s roles. Ballkyrie's own role has to be above ${name} too.\n  ${e.message}`);
    }
  }
}
for (const set of ratings) {
  const name = label(UNRATED, set.suffix);
  const { gave, took } = set.unrated;
  if (gave) console.log(`${DRY ? "Would give" : "Gave"} ${name} to ${gave} member${gave === 1 ? "" : "s"}`);
  if (took) console.log(`${DRY ? "Would take" : "Took"} ${name} from ${took} member${took === 1 ? "" : "s"} who got rated`);
}
console.log(changes ? `\n${DRY ? "Would make" : "Made"} ${changes} role change${changes === 1 ? "" : "s"}.` : "\nEveryone already has the right role.");
if (failed) process.exit(1);
