// Deletes categories on the server, with every channel in them: the old per-course categories, now that each course
// has its forums under Leaderboards and Courses (their messages copied by archive-channels.mjs). CATEGORIES is their
// ids. Run by leaderboard-bot.yml's delete_categories; a dry run lists each category and its channels by name. A
// category is left as it is, and the run fails, if it's one forumTags lists (Leaderboards, Courses), has a forum in
// it, or has one of the channels ballkour.com posts in (KEEP). The bot needs Manage Channels on them.
//   DISCORD_BOT_TOKEN=… CATEGORIES="1 2 3" node delete-categories.mjs            dry run
//   DISCORD_BOT_TOKEN=… CATEGORIES="1 2 3" DRY_RUN= node delete-categories.mjs   deletes them
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
// The channels ballkour.com's Worker posts in (RUNS_CHANNEL, ASSISTED_RUNS_CHANNEL, CLAIMS_CHANNEL, and
// COURSES_CHANNEL in its wrangler.toml)
const KEEP = new Set(["1569040889756655658", "1569881952658399394", "1569164212901773453"]);
const TYPES = { 0: "#", 2: "🔊", 5: "📢", 13: "🎤", 15: "💬" };

if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const ids = [...new Set(String(process.env.CATEGORIES || "").split(/[\s,]+/).filter(Boolean))];
if (!ids.length || ids.some((id) => !/^\d{17,20}$/.test(id))) throw new Error(`CATEGORIES isn't a list of ids: ${JSON.stringify(process.env.CATEGORIES)}`);
const { guild, forumTags } = config();
const ours = new Set(Object.keys(forumTags || {}).map(bare));
const channels = await api("GET", `/guilds/${guild}/channels`);
console.log(`${ids.length} categor${ids.length === 1 ? "y" : "ies"}${DRY_RUN ? " (dry run: nothing is deleted)" : ""}`);
let failed = 0;
for (const id of ids) {
  const category = channels.find((c) => c.id === id);
  if (!category || category.type !== CATEGORY) {
    console.log(`${id}: not a category on the server${category ? ` (it's ${TYPES[category.type] || "a channel"}${category.name})` : ""}, so it's skipped`);
    if (category) failed++;
    continue;
  }
  const inside = channels.filter((c) => c.parent_id === id).sort((a, b) => a.position - b.position);
  const why = ours.has(bare(category.name)) ? "it's one of the forum categories"
    : inside.some((c) => c.type === FORUM) ? "it has a forum in it"
    : inside.some((c) => KEEP.has(c.id)) ? "it has a channel ballkour.com posts in"
    : "";
  console.log(`${category.name} (${id}): ${inside.map((c) => `${TYPES[c.type] || "?"}${c.name}`).join(", ") || "no channels"}`);
  if (why) {
    console.log(`  Left as it is: ${why}`);
    failed++;
    continue;
  }
  if (DRY_RUN) continue;
  for (const c of [...inside, category]) {
    try {
      await api("DELETE", `/channels/${c.id}`);
    } catch (e) {
      console.log(`  Couldn't delete ${c.name}: ${e.message}`);
      failed++;
    }
  }
  console.log(`  Deleted, with its ${inside.length} channel${inside.length === 1 ? "" : "s"}`);
}
if (failed) process.exitCode = 1;
