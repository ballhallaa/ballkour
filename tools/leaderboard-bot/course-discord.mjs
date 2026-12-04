// Sets a course up on the server like the other courses, in three steps:
//   1. Its role, "16 🇬🇮 Gibby Test" (number, flag, name), with the same permissions and look as the newest course's
//      role, right under it.
//   2. Its two forums, one in each category forumTags in courses.json lists (Leaderboards and Courses), named like
//      theirs ("16-🇬🇮-gibby-test": number, flag, the name from its folder), with the same settings, permissions, tags,
//      and default reaction as the newest course's forum there. A permission the newest course's role has on its forum
//      is given to this course's role instead. The bot finds them by their number, like the others' (bot.mjs boardForums).
//      The one under Courses gets its pinned general post, "💬│general" (generalPost; forums.mjs ensureGeneralPost).
//   3. Its answer in Onboarding: "Gibby Test (Course 16)", "Course by <author>" (creditOf), its flag, giving the role (and
//      no channels). It goes in the last of the questions with the course answers ("Which Ball parkour maps do you play?
//      (Pt. 2)"), or in a new one like it ("… (Pt. 3)") once that has MAX_ANSWERS.
// Each step keeps what's already there (a role named "16 …", a forum named "16-…", an answer giving the role or
// saying "(Course 16)"), so running it twice is safe. community-course.yml runs it for each course approved on
// ballkour.com, once its files are on leaderboard-data. The bot needs Manage Roles (and its own role above the course
// roles), Manage Channels in both categories, Manage Threads and Send Messages under Courses, every permission the
// forums' overwrites give, and Manage Server for Onboarding.
//   DISCORD_BOT_TOKEN=… DATA_ROOT=<leaderboard-data checkout> node course-discord.mjs 16
//   … DRY_RUN=1 …   says what it would do, and does nothing
import { COURSES, creditOf } from "./boards.mjs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, ensureGeneralPost, numberOf, tagLists, tagsFor } from "./forums.mjs";

const DRY_RUN = !!process.env.DRY_RUN;
const REQUIRE_TAG = 1 << 4; // a forum's flag: posts need a tag
// The categories a course has a forum in
const KINDS = ["leaderboards", "courses"];
// The most course answers in one Onboarding question
const MAX_ANSWERS = 13;
// A course's role: its number, a space, then its flag and name ("1 🇬🇮 Watchpoint: Gibraltar")
const roleNumber = (role) => Number((/^(\d+)\s/.exec(role.name) || [])[1]);
// A Discord id for something new in Onboarding (it takes the ids it's given, like the app does)
let lastId = 0n;
const newId = () => {
  const id = (BigInt(Date.now()) - 1420070400000n) << 22n;
  lastId = id > lastId ? id : lastId + 1n;
  return String(lastId);
};

const n = Number(process.argv[2]);
const { guild, forumTags, generalPost } = config();
const lists = tagLists(forumTags);
const courses = COURSES;
const course = courses.find((c) => c.n === n);
if (!course) throw new Error(`There's no course ${process.argv[2]} (courses.json, or an approved community course)`);
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const slug = String(course.file || "").replace(/^leaderboards\//, "").replace(/\.[a-z]+$/, "").replace(/^\d+-/, "");
const say = (text) => console.log(`${DRY_RUN ? "(dry run) " : ""}${text}`);

/* ---------- 1. The role ---------- */
const roles = await api("GET", `/guilds/${guild}/roles`);
const courseRoles = roles.filter((r) => roleNumber(r) > 0);
let role = courseRoles.find((r) => roleNumber(r) === n);
// The newest course's role before this one: the one with the highest number
const likeRole = courseRoles.filter((r) => roleNumber(r) < n).sort((a, b) => roleNumber(b) - roleNumber(a))[0];
if (role) say(`Role: already has @${role.name}`);
else {
  const roleName = `${n} ${course.flag} ${course.name}`.slice(0, 100);
  say(`Role: making @${roleName}${likeRole ? `, like @${likeRole.name}, under it` : ""}`);
  if (!DRY_RUN) {
    role = await api("POST", `/guilds/${guild}/roles`, {
      name: roleName,
      ...(likeRole ? { permissions: likeRole.permissions, hoist: likeRole.hoist, mentionable: likeRole.mentionable } : { permissions: "0" }),
    });
    // Moving a role up from the bottom to just under another: the place under it, as the roles in between move down
    if (likeRole) await api("PATCH", `/guilds/${guild}/roles`, [{ id: role.id, position: Math.max(1, likeRole.position - 1) }]);
  }
}

/* ---------- 2. The forums ---------- */
const channels = await api("GET", `/guilds/${guild}/channels`);
const forumName = `${n}-${course.flag}-${slug}`.toLowerCase().slice(0, 100);
const forums = [];
for (const category of channels.filter((c) => c.type === CATEGORY).sort((a, b) => a.position - b.position)) {
  const key = bare(category.name);
  const tags = lists.get(key);
  if (!tags || !KINDS.includes(key)) continue;
  const inside = channels.filter((c) => c.type === FORUM && c.parent_id === category.id);
  const have = inside.find((c) => numberOf(c) === n);
  if (have) {
    say(`${category.name}: already has #${have.name}`);
    forums.push(have.id);
    if (generalPost && key === bare(generalPost.category)) await ensureGeneralPost(have, { course, dryRun: DRY_RUN, say });
    continue;
  }
  // The newest course's forum there: the one with the highest number
  const like = inside.filter((c) => numberOf(c) > 0).sort((a, b) => numberOf(b) - numberOf(a))[0];
  const likeCourse = like && courses.find((c) => c.n === numberOf(like));
  // Its permissions, with what the newest course's role could do there given to this course's role instead
  const likeCourseRole = like && courseRoles.find((r) => roleNumber(r) === numberOf(like));
  const overwrites = like && (like.permission_overwrites || []).map((o) => (likeCourseRole && role && o.id === likeCourseRole.id ? { ...o, id: role.id } : o));
  const settings = like ? {
    // Its description, with the other course's name swapped for this one's
    topic: like.topic && likeCourse ? like.topic.split(likeCourse.name).join(course.name) : like.topic,
    nsfw: like.nsfw,
    rate_limit_per_user: like.rate_limit_per_user,
    permission_overwrites: overwrites,
    default_auto_archive_duration: like.default_auto_archive_duration,
    default_reaction_emoji: like.default_reaction_emoji && (like.default_reaction_emoji.emoji_id || like.default_reaction_emoji.emoji_name)
      ? like.default_reaction_emoji : undefined,
    default_sort_order: like.default_sort_order,
    default_forum_layout: like.default_forum_layout,
    default_thread_rate_limit_per_user: like.default_thread_rate_limit_per_user,
  } : {};
  say(`${category.name}: making #${forumName}${like ? `, like #${like.name}` : ""}`);
  if (DRY_RUN) {
    if (generalPost && key === bare(generalPost.category)) say(`#${forumName}: making the ${generalPost.name} post, pinned`);
    continue;
  }
  const forum = await api("POST", `/guilds/${guild}/channels`, {
    ...Object.fromEntries(Object.entries(settings).filter(([, v]) => v !== undefined && v !== null)),
    name: forumName,
    type: FORUM,
    parent_id: category.id,
    available_tags: tagsFor(like ? like.available_tags.map(({ id, ...t }) => t) : [], tags),
  });
  // Flags can't be given as it's made
  if (like && like.flags & REQUIRE_TAG) await api("PATCH", `/channels/${forum.id}`, { flags: REQUIRE_TAG });
  forums.push(forum.id);
  if (generalPost && key === bare(generalPost.category)) await ensureGeneralPost(forum, { course, say });
}
if (!forums.length && !DRY_RUN) throw new Error(`No category named ${Object.keys(forumTags).join(" or ")} on the server`);

/* ---------- 3. Its answer in Onboarding ---------- */
const onboarding = await api("GET", `/guilds/${guild}/onboarding`);
const courseRoleIds = new Set(courseRoles.map((r) => r.id));
// The questions with the course answers: each answer gives a course's role
const isCourseQuestion = (p) => (p.options || []).some((o) => (o.role_ids || []).some((id) => courseRoleIds.has(id)));
const coursePrompts = onboarding.prompts.filter(isCourseQuestion);
const answered = coursePrompts.flatMap((p) => p.options)
  .find((o) => (role && (o.role_ids || []).includes(role.id)) || o.title.includes(`(Course ${n})`));
if (answered) say(`Onboarding: already has "${answered.title}"`);
else if (!coursePrompts.length) say("Onboarding: no question has the course answers, so none is added");
else {
  const answer = {
    id: newId(),
    title: `${course.name} (Course ${n})`.slice(0, 50),
    description: `Course by ${creditOf(course)}`.slice(0, 100),
    emoji_id: null, emoji_name: course.flag, emoji_animated: false,
    channel_ids: [],
    role_ids: role ? [role.id] : [],
  };
  const last = coursePrompts[coursePrompts.length - 1];
  // Discord hands answers' emoji back as an object, and takes them as these fields
  const asSent = (o) => {
    const { emoji, ...rest } = o;
    return { ...rest, emoji_id: emoji && emoji.id ? emoji.id : null, emoji_name: emoji ? emoji.name || null : null, emoji_animated: !!(emoji && emoji.animated) };
  };
  const prompts = onboarding.prompts.map((p) => ({ ...p, options: p.options.map(asSent) }));
  if (last.options.length < MAX_ANSWERS) {
    say(`Onboarding: adding "${answer.title}" to "${last.title}"`);
    prompts.find((p) => p.id === last.id).options.push(answer);
  } else {
    // "… (Pt. 2)" → "… (Pt. 3)"; a question with no part number becomes part 1 of 2
    const part = /\(Pt\. (\d+)\)\s*$/.exec(last.title);
    const title = part ? last.title.replace(/\(Pt\. \d+\)\s*$/, `(Pt. ${Number(part[1]) + 1})`) : `${last.title} (Pt. 2)`;
    say(`Onboarding: "${last.title}" is full, so adding "${answer.title}" to a new question, "${title}"`);
    const { id, options, title: _, ...like } = last;
    prompts.splice(prompts.findIndex((p) => p.id === last.id) + 1, 0, { ...like, id: newId(), title, options: [answer] });
  }
  if (!DRY_RUN) {
    await api("PUT", `/guilds/${guild}/onboarding`, {
      prompts,
      default_channel_ids: onboarding.default_channel_ids,
      enabled: onboarding.enabled,
      mode: onboarding.mode,
    });
  }
}
