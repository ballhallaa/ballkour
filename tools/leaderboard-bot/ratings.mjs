// The boards, the player ratings, and the Top X% tier each player reaches. The website works out the same boards and
// ratings (index.html in ballhallaa/ballkour.com, under "Every run, and the ratings"): keep the two in step.
//
// A course's board ranks every run in its file and in runs.json (the runs sent from the website, and runs that never
// made a top 10), once each per player with their best run, minus the runs taken off for good (runs.json's "removed").
// Its top 10 is what's posted on Discord. Below it come the players who dropped out of the top 10, from the boards in
// history.json, but only with runs slower than today's #10: a faster one that isn't on the board any more was taken
// off it (or the board was cleared), not pushed off.
//
// Every course is worth up to 1,000 points: 1000 × ln(1 + (e − 1) × record ÷ time)². The record gets all of them,
// and it's lucio.surf's curve for a player who has run every map, at a tenth of its 10,000 (it was 10,000 here too
// until November 2026). A rating is the average over every course that isn't
// broken (a remake whose latest code is broken still counts, as its Beta code works, but not one marked broken on
// ballkour.com, see BROKEN in boards.mjs), with 0 for the ones a player hasn't run (and for courses nobody has run yet), so a new or faster run never
// lowers it, and the first run on a course changes nobody else's rating. A player's tier is the share of rated
// players at their place or ahead of it: #4 of 40 (10%) is in the Top 10%, and so is #1 of 16 (6.25%), since the
// Top 0.1% needs 1,000 players. Everyone past
// the last tier (the bottom 10%) is just Rated.
//
// The assisted boards (runs played in Assist Mode) have a rating of their own, worked out the same way from those
// boards alone (loadCourses({ assisted: true }) in boards.mjs), over the courses with Assist Mode (the remakes), and so
// do the legacy boards, from before May 2026 (loadCourses({ legacy: true })), whose times were only to the second
// ("4:30.--", read as 4:30.00), and the assisted runs on the legacy boards (loadCourses({ legacy: true, assisted: true
// }): the Legacy Assisted rating).
//
// The Global rating puts each player's unassisted and assisted ratings together (combine), with each assisted course
// rating at half, and ranks and tiers the totals the same way. The Legacy rating stays out of it: its boards can't change any more.

// The tiers, best first: Top 0.1%, Top 1%, Top 5%, Top 10%, then every 10% from Top 20% to Top 90% (until November
// 2026, it was Top 25%, Top 50%, Top 75%, and Top 90% after Top 10%). The website and the Worker have the same list.
export const TIERS = [0.1, 1, 5, 10, 20, 30, 40, 50, 60, 70, 80, 90];
// The Discord role for a tier: "Top 10%", or "Rated" for the bottom 10% (tier null), with its rating's suffix:
// "Top 10% (Unassisted)", "Top 10% (Assisted)", "Rated (Legacy Unassisted)", "Top 5% (Legacy Assisted)", "Top 1% (Global)".
// The Legacy rating's were "(Legacy)" until December 2026 (see roleNamed in roles.mjs, which renames them).
export const UNASSISTED_SUFFIX = " (Unassisted)";
export const ASSISTED_SUFFIX = " (Assisted)";
export const LEGACY_SUFFIX = " (Legacy Unassisted)";
export const OLD_LEGACY_SUFFIX = " (Legacy)";
export const LEGACY_ASSISTED_SUFFIX = " (Legacy Assisted)";
export const GLOBAL_SUFFIX = " (Global)";
export const roleName = (tier, suffix = "") => (tier === null ? "Rated" : `Top ${tier}%`) + suffix;

const seconds = (t) => t.replace(/\.--$/, "").split(":").reduce((sum, part) => sum * 60 + Number(part), 0);
// What breaks a tie on time: a run's mistakes, or for a run played in Assist Mode, which has none, its time on the
// ground ("ground", in whole hundredths of a second). Each board only has one kind.
export const score = (r) => (Number.isInteger(r.ground) ? r.ground : r.mistakes);
const byTime = (a, b) => seconds(a.time) - seconds(b.time) || score(a) - score(b);

// A player is their Discord ID, or for a run without one, its in-game name. In-game names aren't unique (Overwatch
// hides the BattleTag number), so a name only stands for a player on runs with no ID.
export const playerKey = (r) => (r.discord ? "d:" + r.discord : "n:" + r.name.toUpperCase());
// The same run: same time, and the same player (their Discord ID when both have one, and their name otherwise)
export const sameRun = (a, b) => a.time === b.time && (a.discord && b.discord ? a.discord === b.discord : a.name.toUpperCase() === b.name.toUpperCase());
// One run per player, their fastest, fastest first. Ties keep the order the runs came in.
function bestEach(runs) {
  const best = new Map();
  for (const r of runs) {
    const key = playerKey(r);
    const had = best.get(key);
    if (!had || byTime(r, had) < 0) best.set(key, r);
  }
  return [...best.values()].sort(byTime);
}

// course: { file: [run, …], more: [run, …], removed: [run, …], boards: [[run, …], …] } → { top: [run, …], rest: [run, …] }
export function standings(course) {
  const kept = (r) => !course.removed.some((x) => sameRun(x, r));
  const live = [...course.file, ...course.more].filter(kept);
  const board = bestEach(live);
  const last = board.length >= 10 ? board[9] : null;
  const old = last ? course.boards.flat().filter((r) => kept(r) && byTime(r, last) >= 0) : [];
  const all = bestEach([...live, ...old]);
  return { top: all.slice(0, 10), rest: all.slice(10) };
}

// courses: [{ n, broken, file, more, removed, boards }] as standings() takes them, runs { name, discord, time,
// mistakes (or ground), date } with dates as YYYY-MM-DD
// → { counted: [course numbers], players: [{ key, name, discord, rating, points: { n: points }, courses, rank, tier }] }
export function rate(courses) {
  const counted = [];
  const players = new Map();
  for (const c of courses) {
    if (c.broken) continue;
    counted.push(c.n);
    const { top, rest } = standings(c);
    const all = [...top, ...rest];
    if (!all.length) continue; // nobody has run it yet: 0 for everyone
    const record = seconds(all[0].time);
    for (const r of all) {
      const key = playerKey(r);
      if (!players.has(key)) players.set(key, { key, name: r.name, discord: r.discord || "", date: "", points: {} });
      const p = players.get(key);
      // Named as on their newest run
      if ((r.date || "") > p.date) { p.date = r.date; p.name = r.name; }
      p.points[c.n] = 1000 * Math.log(1 + (Math.E - 1) * record / seconds(r.time)) ** 2;
    }
  }
  const list = [...players.values()].map((p) => {
    const pts = Object.values(p.points);
    return { ...p, courses: pts.length, rating: pts.reduce((a, b) => a + b, 0) / (counted.length || 1) };
  });
  return { counted, players: ranked(list) };
}

// Where a place puts a player among how many are rated: their actual Top %, which the boards' pictures show after
// their names (#1 of 16 is the Top 6.3%, where their tier, and role, is Top 10%). It's rounded up to a tenth, so it
// never reads better than it is. The website (topShare in index.html) works it out the same way.
export const topShare = (rank, total) => Math.ceil((rank / total) * 1000 - 1e-9) / 10;

// Rated players, best first (then whoever has run more courses, then by name), each with their place and tier.
// Players with the same rating share the better place.
function ranked(list) {
  list.sort((a, b) => b.rating - a.rating || b.courses - a.courses || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
  const same = (a, b) => Math.round(a.rating * 100) === Math.round(b.rating * 100);
  list.forEach((p, i) => {
    p.rank = i > 0 && same(list[i - 1], p) ? list[i - 1].rank : i + 1;
    p.tier = TIERS.find((tier) => (p.rank / list.length) * 100 <= tier + 1e-9) ?? null;
  });
  return list;
}

// The Global rating: rate()'s results for the unassisted and the assisted boards, put together per player (courses:
// the courses they've run either way). Each assisted course rating counts half as much as an unassisted one
// (ASSISTED_WEIGHT), and both kinds are spread over the courses the unassisted rating counts: an assisted record on
// one of 11 courses adds 45 (half of 1,000, over 11), where an unassisted one adds 91. The website's
// ratings(then, "global") (index.html) and the Worker's combine() (cloudflare/ratings.js in ballhallaa/ballkour.com)
// work it out the same way: keep them in step.
// → { counted: [course numbers], players: [{ key, name, discord, rating, courses, rank, tier }] }
export const ASSISTED_WEIGHT = 0.5;
export function combine([unassisted, assisted]) {
  // The assisted rating is an average over the remakes alone: this turns it into its share of the Global rating
  const scale = (ASSISTED_WEIGHT * assisted.counted.length) / (unassisted.counted.length || 1);
  const players = new Map();
  for (const [r, weight] of [[unassisted, 1], [assisted, scale]]) for (const p of r.players) {
    if (!players.has(p.key)) players.set(p.key, { key: p.key, name: p.name, discord: p.discord, date: p.date, rating: 0, ran: new Set() });
    const g = players.get(p.key);
    g.rating += p.rating * weight;
    for (const n of Object.keys(p.points)) g.ran.add(n);
    // Named as on their newest run
    if ((p.date || "") > g.date) { g.date = p.date; g.name = p.name; }
  }
  const counted = [...new Set([unassisted, assisted].flatMap((r) => r.counted))].sort((a, b) => a - b);
  return { counted, players: ranked([...players.values()].map(({ ran, ...p }) => ({ ...p, courses: ran.size }))) };
}

// Everyone (their Discord IDs) who has been in a rating's top 10 at some point: the rating as it stood at the end of
// each day with a run, from the runs dated up to then (with today's courses and removed runs). With one set of courses,
// it's that set's rating (the unassisted or the assisted one), and with two, the Global rating (see combine).
// roles.mjs gives Former Top-10 Rating by it, so it isn't lost to someone who leaves the server and comes back, or
// whose Top-10 Rating was taken away by hand.
// sets: [courses], or [unassisted, assisted] for the Global rating, each as loadCourses() gives them
export function everTop10(sets) {
  const upTo = (day) => (r) => (r.date || "") <= day;
  const asOf = (courses, day) => courses.map((c) => ({ ...c, file: c.file.filter(upTo(day)), more: c.more.filter(upTo(day)), boards: c.boards.map((b) => b.filter(upTo(day))) }));
  const days = new Set(sets.flat().flatMap((c) => [...c.file, ...c.more]).map((r) => r.date).filter(Boolean));
  const ever = new Set();
  for (const day of days) {
    const rated = sets.map((courses) => rate(asOf(courses, day)));
    for (const p of (rated.length > 1 ? combine(rated) : rated[0]).players) if (p.discord && p.rank <= 10) ever.add(p.discord);
  }
  return ever;
}
