// Makes a course its two forums on the server, like the other courses': one in each category forumTags in courses.json
// lists (Leaderboards and Courses), named like theirs ("16-🇬🇮-gibby-test": number, flag, the name from its folder),
// with the same settings, permissions, and tags as the newest course's forum there. Then it writes their ids on the
// course's line in courses.json (leaderboardForum, courseForum). A forum there already named for the course ("16-…") is
// kept, not made again, so running it twice is safe. community-course.yml runs it for each course approved on
// ballkour.com. The bot needs Manage Channels in both categories, and every permission the forums' overwrites give.
//   DISCORD_BOT_TOKEN=… node course-forums.mjs 16
import { readFileSync, writeFileSync } from "node:fs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, COURSES_JSON, FORUM, bare, config, tagLists, tagsFor } from "./forums.mjs";

const REQUIRE_TAG = 1 << 4; // a forum's flag: posts need a tag
// The id each category's forum is saved under on the course's line
const SAVED_AS = { leaderboards: "leaderboardForum", courses: "courseForum" };

const n = Number(process.argv[2]);
const { guild, forumTags, courses } = config();
const lists = tagLists(forumTags);
const course = courses.find((c) => c.n === n);
if (!course) throw new Error(`courses.json has no course ${process.argv[2]}`);
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const slug = String(course.file || "").replace(/^leaderboards\//, "").replace(/\.[a-z]+$/, "").replace(/^\d+-/, "");
const name = `${n}-${course.flag}-${slug}`.toLowerCase().slice(0, 100);
const numberOf = (c) => Number((/^(\d+)-/.exec(c.name) || [])[1]);

const channels = await api("GET", `/guilds/${guild}/channels`);
const made = {};
for (const category of channels.filter((c) => c.type === CATEGORY)) {
  const key = bare(category.name);
  const tags = lists.get(key);
  if (!tags || !SAVED_AS[key]) continue;
  const forums = channels.filter((c) => c.type === FORUM && c.parent_id === category.id);
  const have = forums.find((c) => numberOf(c) === n);
  if (have) {
    console.log(`${category.name}: already has #${have.name}`);
    made[SAVED_AS[key]] = have.id;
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
    default_reaction_emoji: like.default_reaction_emoji,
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
  made[SAVED_AS[key]] = forum.id;
}
if (!Object.keys(made).length) throw new Error(`No category named ${Object.keys(forumTags).join(" or ")} on the server`);

// Onto the course's own line, which stays one line like the others
const text = readFileSync(COURSES_JSON, "utf8");
const lines = text.split("\n");
const at = lines.findIndex((l) => new RegExp(`^\\s*\\{ "n": ${n},`).test(l));
if (at < 0) throw new Error(`Couldn't find course ${n}'s line in courses.json`);
const line = JSON.parse(lines[at].trim().replace(/,$/, ""));
Object.assign(line, made);
lines[at] = lines[at].replace(/\{.*\}/, `{ ${Object.entries(line).map(([k, v]) => `${JSON.stringify(k)}: ${JSON.stringify(v)}`).join(", ")} }`);
JSON.parse(lines.join("\n")); // still valid
writeFileSync(COURSES_JSON, lines.join("\n"));
console.log(`Saved on course ${n}'s line: ${Object.entries(made).map(([k, v]) => `${k} ${v}`).join(", ")}`);
