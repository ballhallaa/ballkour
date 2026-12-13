// Sets a course up on the server like the other courses, in three steps:
//   1. Its role, "16 🇬🇮 Gibby Test" (number, flag, name), with the same permissions and look as the newest course's
//      role, right under it.
//   2. Its two forums, one in each category forumTags in courses.json lists (Leaderboards and Courses), named like
//      theirs ("16│🇬🇮-gibby-test": number, the line after it the newest course's forum has, flag, the name from its
//      folder), with the same settings, permissions, tags,
//      and default reaction as the newest course's forum there. A permission the newest course's role has on its forum
//      is given to this course's role instead. A new one goes right under the forum of the course before it (placeAfter),
//      not at the bottom of its category under the other channels there (#new-courses, #new-runs). The bot finds them
//      by their number, like the others' (bot.mjs boardForums).
//      The one under Courses gets its pinned general post, "💬│general" (generalPost; forums.mjs ensureGeneralPost).
//   3. Its answer in Onboarding: "Gibby Test (Course 16)", "Course by <author>" (creditOf), its flag, giving the role (and
//      no channels). It goes in the last of the questions with the course answers ("Which Ball parkour maps do you play?
//      (Pt. 2)"), or in a new one like it ("… (Pt. 3)") once that has MAX_ANSWERS.
// Each step keeps what's already there (a role named "16 …", a forum named "16│…", an answer giving the role or
// saying "(Course 16)"), so running it twice is safe. community-course.yml runs it for each course published on
// ballkour.com, once its files are on live-data. With RENAME=1 (community-course.yml's update, after its name, maker or
// map changed there, and own-course.yml's, after one of Ballkour's own courses' name, Made by or map changed there),
// what's there already is renamed to match the course as it is now: its role, its forums (and their descriptions, and
// the general post's message, edited in place so its chat stays) and its Onboarding answer. A renamed course keeps its
// folder, so its forums' names come from its name then, not its folder's: always for a community course, and for one of
// Ballkour's own once its name isn't courses.json's (so King’s Row (Winter)'s forums stay "14│🇬🇧-kings-row"). With DELETE=1
// (community-course.yml's delete, after it was deleted on ballkour.com), its Onboarding answer comes out (and its
// question too, if that was its last answer), then its role is deleted. Its forums stay, with their posts, renamed with
// "-retired" on the end ("16│🇬🇮-gibby-test-retired"), still starting with its number.
// The bot needs Manage Roles (and its own role above the course
// roles), Manage Channels in both categories, Manage Threads and Send Messages under Courses, every permission the
// forums' overwrites give, and Manage Server for Onboarding.
//   DISCORD_BOT_TOKEN=… DATA_ROOT=<live-data checkout> node course-discord.mjs 16
//   … DRY_RUN=1 …   says what it would do, and does nothing
//   … RENAME=1 …    renames what's there to match the course (see above)
//   … DELETE=1 …    takes its role and Onboarding answer away and marks its forums retired, after it was deleted
//                   (see above)
import { COURSES, RETIRED, creditOf } from "./boards.mjs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, RETIRED_SUFFIX, REQUIRE_TAG, bare, config, ensureGeneralPost, numberOf, requireTagIn, separatorOf, tagLists, tagsFor } from "./forums.mjs";

const DRY_RUN = !!process.env.DRY_RUN;
const RENAME = !!process.env.RENAME;
const DELETE = !!process.env.DELETE;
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
const { guild, forumTags, generalPost, forumRequireTag } = config();
const lists = tagLists(forumTags);
const requireTag = requireTagIn(forumRequireTag);
const courses = COURSES;
const course = (DELETE ? RETIRED : courses).find((c) => c.n === n);
if (!course) throw new Error(DELETE ? `There's no deleted community course ${process.argv[2]}` : `There's no course ${process.argv[2]} (courses.json, or a published community course)`);
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");

// Its folder's name without the number, or after a rename (one of Ballkour's own: to a name that isn't courses.json's),
// its name the way the website makes a folder's (courseSlug)
const nameSlug = (name) => String(name).toLowerCase().replace(/[^\p{L}\p{N}_]+/gu, "-").replace(/^-+|-+$/g, "").slice(0, 40).replace(/-+$/, "") || "course";
const renamed = RENAME && (course.listedName === undefined || course.name !== course.listedName);
const slug = renamed ? nameSlug(course.name) : String(course.file || "").replace(/^leaderboards\//, "").replace(/\.[a-z]+$/, "").replace(/^\d+-/, "");
const say = (text) => console.log(`${DRY_RUN ? "(dry run) " : ""}${text}`);

/* ---------- Deleted: its Onboarding answer, then its role, then its forums' names ---------- */
if (DELETE) {
  const roles = await api("GET", `/guilds/${guild}/roles`);
  const role = roles.find((r) => roleNumber(r) === n);
  const onboarding = await api("GET", `/guilds/${guild}/onboarding`);
  const gives = (o) => (role && (o.role_ids || []).includes(role.id)) || (o.title || "").includes(`(Course ${n})`);
  if (onboarding.prompts.some((p) => (p.options || []).some(gives))) {
    // Discord hands answers' emoji back as an object, and takes them as these fields
    const asSent = ({ emoji, ...rest }) => ({ ...rest, emoji_id: emoji && emoji.id ? emoji.id : null, emoji_name: emoji ? emoji.name || null : null, emoji_animated: !!(emoji && emoji.animated) });
    const prompts = onboarding.prompts
      .map((p) => {
        const gone = (p.options || []).filter(gives);
        gone.forEach((o) => say(`Onboarding: taking "${o.title}" out of "${p.title}"`));
        return { ...p, options: (p.options || []).filter((o) => !gives(o)).map(asSent), emptied: gone.length > 0 };
      })
      // A question with no answers left can't stay
      .filter((p) => { if (p.emptied && !p.options.length) say(`Onboarding: "${p.title}" has no answers left, so it goes too`); return p.options.length; })
      .map(({ emptied, ...p }) => p);
    if (!DRY_RUN) await api("PUT", `/guilds/${guild}/onboarding`, { prompts, default_channel_ids: onboarding.default_channel_ids, enabled: onboarding.enabled, mode: onboarding.mode });
  } else say("Onboarding: no answer for it");
  if (role) {
    say(`Role: deleting @${role.name}`);
    if (!DRY_RUN) await api("DELETE", `/guilds/${guild}/roles/${role.id}`);
  } else say(`Role: no role for course ${n}`);
  // Its forums stay, with their posts, but their names say it's retired: "-retired" on the end (cut to fit Discord's
  // 100 characters). Whatever they're called now is kept before it, and the number still starts it, so the bot finds them.
  const channels = await api("GET", `/guilds/${guild}/channels`);
  const kinds = new Set(channels.filter((c) => c.type === CATEGORY && KINDS.includes(bare(c.name))).map((c) => c.id));
  const forums = channels.filter((c) => c.type === FORUM && kinds.has(c.parent_id) && numberOf(c) === n);
  for (const forum of forums) {
    if (forum.name.endsWith(RETIRED_SUFFIX)) { say(`Forums: #${forum.name} is already marked retired`); continue; }
    const name = `${forum.name.slice(0, 100 - RETIRED_SUFFIX.length).replace(/-+$/, "")}${RETIRED_SUFFIX}`;
    say(`Forums: renaming #${forum.name} to #${name}, keeping its posts`);
    if (!DRY_RUN) await api("PATCH", `/channels/${forum.id}`, { name });
  }
  if (!forums.length) say(`Forums: none for course ${n}`);
  process.exit(0);
}

/* ---------- 1. The role ---------- */
const roles = await api("GET", `/guilds/${guild}/roles`);
const courseRoles = roles.filter((r) => roleNumber(r) > 0);
let role = courseRoles.find((r) => roleNumber(r) === n);
// The newest course's role before this one: the one with the highest number
const likeRole = courseRoles.filter((r) => roleNumber(r) < n).sort((a, b) => roleNumber(b) - roleNumber(a))[0];
const roleName = `${n} ${course.flag} ${course.name}`.slice(0, 100);
if (role && RENAME && role.name !== roleName) {
  say(`Role: renaming @${role.name} to @${roleName}`);
  if (!DRY_RUN) role = await api("PATCH", `/guilds/${guild}/roles/${role.id}`, { name: roleName });
} else if (role) say(`Role: already has @${role.name}`);
else {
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
// Text, announcement, forum and media channels: in a category they're listed together, by position (then by when they
// were made), and voice and stage channels come after them
const LISTED_TOGETHER = new Set([0, 5, FORUM, 16]);
const byPlace = (a, b) => a.position - b.position || (BigInt(a.id) < BigInt(b.id) ? -1 : 1);
// Discord puts a new channel at the bottom of its category, so this moves the new forum up to right after `before`, the
// forum of the course before it: under 15's forum, above #new-courses, for course 16. It numbers the category's channels
// again in that order, all in one request.
const placeAfter = async (forum, before, category) => {
  const order = channels.filter((c) => c.parent_id === category.id && LISTED_TOGETHER.has(c.type) && c.id !== forum.id).sort(byPlace);
  order.splice(order.findIndex((c) => c.id === before.id) + 1, 0, forum);
  const moves = order.map((c, position) => ({ id: c.id, position })).filter((m, i) => order[i].position !== m.position);
  if (moves.length) await api("PATCH", `/guilds/${guild}/channels`, moves);
};
const forums = [];
for (const category of channels.filter((c) => c.type === CATEGORY).sort((a, b) => a.position - b.position)) {
  const key = bare(category.name);
  const tags = lists.get(key);
  if (!tags || !KINDS.includes(key)) continue;
  const inside = channels.filter((c) => c.type === FORUM && c.parent_id === category.id);
  const have = inside.find((c) => numberOf(c) === n);
  // The newest other course's forum there: the one with the highest number
  const like = inside.filter((c) => numberOf(c) > 0 && numberOf(c) !== n).sort((a, b) => numberOf(b) - numberOf(a))[0];
  // The forum of the course before it there (the highest number below its own), for a new one to go right after
  const before = inside.filter((c) => numberOf(c) > 0 && numberOf(c) < n).sort((a, b) => numberOf(b) - numberOf(a))[0];
  // Named like the newest other course's forum there ("│" after the number), or else like its own, or with a hyphen
  const forumName = `${n}${separatorOf(like) || separatorOf(have) || "-"}${course.flag}-${slug}`.toLowerCase().slice(0, 100);
  const likeCourse = like && courses.find((c) => c.n === numberOf(like));
  // Its description, with the other course's name swapped for this one's
  const topic = like && like.topic && likeCourse ? like.topic.split(likeCourse.name).join(course.name) : like && like.topic;
  if (have) {
    const changes = RENAME ? {
      ...(have.name !== forumName ? { name: forumName } : {}),
      ...(topic && have.topic !== topic ? { topic } : {}),
    } : {};
    if (Object.keys(changes).length) {
      say(`${category.name}: ${changes.name ? `renaming #${have.name} to #${forumName}` : `#${have.name}`}${changes.topic ? ", with its description for the new name" : ""}`);
      if (!DRY_RUN) Object.assign(have, await api("PATCH", `/channels/${have.id}`, changes));
    } else say(`${category.name}: already has #${have.name}`);
    forums.push(have.id);
    if (generalPost && key === bare(generalPost.category)) await ensureGeneralPost(have, { course, dryRun: DRY_RUN, say, editInPlace: RENAME });
    continue;
  }
  // Its permissions, with what the newest course's role could do there given to this course's role instead
  const likeCourseRole = like && courseRoles.find((r) => roleNumber(r) === numberOf(like));
  const overwrites = like && (like.permission_overwrites || []).map((o) => (likeCourseRole && role && o.id === likeCourseRole.id ? { ...o, id: role.id } : o));
  const settings = like ? {
    topic,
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
  say(`${category.name}: making #${forumName}${like ? `, like #${like.name}` : ""}${before ? `, right after #${before.name}` : ""}`);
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
  // Flags can't be given as it's made. Require Tags if forumRequireTag lists its category, or the newest course's has it.
  if (requireTag.has(key) || (like && like.flags & REQUIRE_TAG)) await api("PATCH", `/channels/${forum.id}`, { flags: REQUIRE_TAG });
  if (before) await placeAfter(forum, before, category);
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
const answerTitle = `${course.name} (Course ${n})`.slice(0, 50);
const answerDescription = `Course by ${creditOf(course)}`.slice(0, 100);
// Discord hands answers' emoji back as an object, and takes them as these fields
const asSent = (o) => {
  const { emoji, ...rest } = o;
  return { ...rest, emoji_id: emoji && emoji.id ? emoji.id : null, emoji_name: emoji ? emoji.name || null : null, emoji_animated: !!(emoji && emoji.animated) };
};
const putOnboarding = (prompts) => api("PUT", `/guilds/${guild}/onboarding`, {
  prompts,
  default_channel_ids: onboarding.default_channel_ids,
  enabled: onboarding.enabled,
  mode: onboarding.mode,
});
const stale = answered && RENAME && (answered.title !== answerTitle || answered.description !== answerDescription || !answered.emoji || answered.emoji.name !== course.flag);
if (stale) {
  say(`Onboarding: renaming "${answered.title}" to "${answerTitle}", "${answerDescription}"`);
  const prompts = onboarding.prompts.map((p) => ({
    ...p,
    options: p.options.map(asSent).map((o) => (o.id === answered.id ? { ...o, title: answerTitle, description: answerDescription, emoji_id: null, emoji_name: course.flag, emoji_animated: false } : o)),
  }));
  if (!DRY_RUN) await putOnboarding(prompts);
} else if (answered) say(`Onboarding: already has "${answered.title}"`);
else if (!coursePrompts.length) say("Onboarding: no question has the course answers, so none is added");
else {
  const answer = {
    id: newId(),
    title: answerTitle,
    description: answerDescription,
    emoji_id: null, emoji_name: course.flag, emoji_animated: false,
    channel_ids: [],
    role_ids: role ? [role.id] : [],
  };
  const last = coursePrompts[coursePrompts.length - 1];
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
  if (!DRY_RUN) await putOnboarding(prompts);
}
