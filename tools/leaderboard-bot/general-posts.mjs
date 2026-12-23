// Gives every course's forum under Courses its pinned general post, as courses.json's generalPost says: "💬│general",
// tagged 📌 Pinned and 💬 Discussion, starting with "General chat for Course 9 🇪🇬 Temple of
// Anubis" (forums.mjs ensureGeneralPost). A
// forum that already has one is only given what it's missing, so it's safe to run again. Forums in other categories
// (Leaderboards) are left alone. course-discord.mjs does the same for a new course's forum as it makes it.
//   DISCORD_BOT_TOKEN=… node general-posts.mjs            dry run: says what it would do
//   DISCORD_BOT_TOKEN=… DRY_RUN= node general-posts.mjs   does it
import { COURSES } from "./boards.mjs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, ensureGeneralPost, numberOf } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const { guild, generalPost } = config();
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
if (!generalPost) throw new Error("courses.json has no generalPost");
const say = (text) => console.log(`${DRY_RUN ? "(dry run) " : ""}${text}`);

const channels = await api("GET", `/guilds/${guild}/channels`);
const categories = channels.filter((c) => c.type === CATEGORY && bare(c.name) === bare(generalPost.category));
if (!categories.length) throw new Error(`No category named ${generalPost.category} on the server`);
const ids = new Set(categories.map((c) => c.id));
const forums = channels.filter((c) => c.type === FORUM && ids.has(c.parent_id) && numberOf(c) > 0)
  .sort((a, b) => numberOf(a) - numberOf(b));
say(`${forums.length} course forum${forums.length === 1 ? "" : "s"} in ${categories.map((c) => c.name).join(", ")}`);
let failed = 0;
for (const forum of forums) {
  try {
    await ensureGeneralPost(forum, { course: COURSES.find((c) => c.n === numberOf(forum)), dryRun: DRY_RUN, say });
  } catch (e) {
    console.log(`#${forum.name}: couldn't do it: ${e.message}`);
    failed++;
  }
}
if (failed) process.exitCode = 1;
