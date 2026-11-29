// Makes a course its two forums on the server, like the other courses': one in each category forumTags in courses.json
// lists (Leaderboards and Courses), named like theirs ("16-🇬🇮-gibby-test": number, flag, the name from its folder),
// with the same settings, permissions, tags, and default reaction as the newest course's forum there. The bot finds
// them by their number, like the others' (bot.mjs boardForums). A forum there already named for the course ("16-…") is
// kept, not made again, so running it twice is safe. community-course.yml runs it for each course approved on
// ballkour.com, once its files are on leaderboard-data. The bot needs Manage Channels in both categories, and every
// permission the forums' overwrites give.
//   DISCORD_BOT_TOKEN=… DATA_ROOT=<leaderboard-data checkout> node course-forums.mjs 16
import { COURSES } from "./boards.mjs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, numberOf, tagLists, tagsFor } from "./forums.mjs";

const REQUIRE_TAG = 1 << 4; // a forum's flag: posts need a tag
// The categories a course has a forum in
const KINDS = ["leaderboards", "courses"];

const n = Number(process.argv[2]);
const { guild, forumTags } = config();
const lists = tagLists(forumTags);
const courses = COURSES;
const course = courses.find((c) => c.n === n);
if (!course) throw new Error(`There's no course ${process.argv[2]} (courses.json, or an approved community course)`);
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const slug = String(course.file || "").replace(/^leaderboards\//, "").replace(/\.[a-z]+$/, "").replace(/^\d+-/, "");
const name = `${n}-${course.flag}-${slug}`.toLowerCase().slice(0, 100);

const channels = await api("GET", `/guilds/${guild}/channels`);
const made = [];
for (const category of channels.filter((c) => c.type === CATEGORY)) {
  const key = bare(category.name);
  const tags = lists.get(key);
  if (!tags || !KINDS.includes(key)) continue;
  const forums = channels.filter((c) => c.type === FORUM && c.parent_id === category.id);
  const have = forums.find((c) => numberOf(c) === n);
  if (have) {
    console.log(`${category.name}: already has #${have.name}`);
    made.push(have.id);
    continue;
  }
  // The newest course's forum there: the one with the highest number
  const like = forums.filter((c) => numberOf(c) > 0).sort((a, b) => numberOf(b) - numberOf(a))[0];
  const likeCourse = like && courses.find((c) => c.n === numberOf(like));
  const settings = like ? {
    // Its description, with the other course's name swapped for this one's
    topic: like.topic && likeCourse ? like.topic.split(likeCourse.name).join(course.name) : like.topic,
    nsfw: like.nsfw,
    rate_limit_per_user: like.rate_limit_per_user,
    permission_overwrites: like.permission_overwrites,
    default_auto_archive_duration: like.default_auto_archive_duration,
    default_reaction_emoji: like.default_reaction_emoji && (like.default_reaction_emoji.emoji_id || like.default_reaction_emoji.emoji_name)
      ? like.default_reaction_emoji : undefined,
    default_sort_order: like.default_sort_order,
    default_forum_layout: like.default_forum_layout,
    default_thread_rate_limit_per_user: like.default_thread_rate_limit_per_user,
  } : {};
  const forum = await api("POST", `/guilds/${guild}/channels`, {
    ...Object.fromEntries(Object.entries(settings).filter(([, v]) => v !== undefined && v !== null)),
    name,
    type: FORUM,
    parent_id: category.id,
    available_tags: tagsFor(like ? like.available_tags.map(({ id, ...t }) => t) : [], tags),
  });
  // Flags can't be given as it's made
  if (like && like.flags & REQUIRE_TAG) await api("PATCH", `/channels/${forum.id}`, { flags: REQUIRE_TAG });
  console.log(`${category.name}: made #${forum.name}${like ? `, like #${like.name}` : ""}`);
  made.push(forum.id);
}
if (!made.length) throw new Error(`No category named ${Object.keys(forumTags).join(" or ")} on the server`);
