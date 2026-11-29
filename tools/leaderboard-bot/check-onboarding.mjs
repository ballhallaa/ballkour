// Checks every course answer in Onboarding ("Which Ball parkour maps do you play?"): each one should give its course's
// two forums (under Leaderboards and Courses, found by their number) and its role ("16 🇬🇮 …"), and no other course's,
// and credit who made it, as the game does: "Course by " and its credit in courses.json, or else its by ("Course by
// Spiz & ballhallaa", "Course by Senimar"; a community course's author).
// A course answer is one giving a course's role or titled "… (Course 16)". Anything else an answer gives (a channel
// that isn't a course forum, a role that isn't a course role) stays, but a channel that's been deleted goes. Lists each
// answer that's off and how; a run that isn't a dry run fixes them, leaving their titles and emoji, and every other
// question, as they are. It also lists the courses with a role or forums but no answer (course-discord.mjs
// <n> adds one). Run by leaderboard-bot.yml's check_onboarding. The bot needs Manage Server.
//   DISCORD_BOT_TOKEN=… DATA_ROOT=<leaderboard-data checkout> node check-onboarding.mjs            dry run
//   DISCORD_BOT_TOKEN=… DATA_ROOT=<leaderboard-data checkout> DRY_RUN= node check-onboarding.mjs   fixes them
import { COURSES, creditOf } from "./boards.mjs";
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, bare, config, numberOf } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const KINDS = ["leaderboards", "courses"];
const roleNumber = (role) => Number((/^(\d+)\s/.exec(role.name) || [])[1]);

if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const { guild } = config();
const [roles, channels, onboarding] = await Promise.all([
  api("GET", `/guilds/${guild}/roles`), api("GET", `/guilds/${guild}/channels`), api("GET", `/guilds/${guild}/onboarding`),
]);
const roleOf = new Map(roles.filter((r) => roleNumber(r) > 0).map((r) => [roleNumber(r), r]));
const courseRoleIds = new Map([...roleOf].map(([n, r]) => [r.id, n]));
const byId = new Map(channels.map((c) => [c.id, c]));
// Each course's forums, in the categories' order (Leaderboards, then Courses)
const forumsOf = new Map();
const courseForumIds = new Set();
for (const category of channels.filter((c) => c.type === CATEGORY && KINDS.includes(bare(c.name))).sort((a, b) => a.position - b.position)) {
  for (const f of channels.filter((c) => c.type === FORUM && c.parent_id === category.id && numberOf(c) > 0)) {
    forumsOf.set(numberOf(f), [...(forumsOf.get(numberOf(f)) || []), f.id]);
    courseForumIds.add(f.id);
  }
}
const label = (id) => (byId.has(id) ? `#${byId.get(id).name}` : `a deleted channel (${id})`);
const roleLabel = (id) => `@${(roles.find((r) => r.id === id) || { name: id }).name}`;

// Which course an answer is for: its title's "(Course 16)", or else the course role it gives
const courseOf = (o) => {
  const titled = /\(Course (\d+)\)\s*$/.exec(o.title || "");
  if (titled) return Number(titled[1]);
  const id = (o.role_ids || []).find((r) => courseRoleIds.has(r));
  return id ? courseRoleIds.get(id) : 0;
};
const answered = new Set();
let off = 0;
const prompts = onboarding.prompts.map((p) => ({
  ...p,
  options: p.options.map((o) => {
    // Discord hands answers' emoji back as an object, and takes them as these fields
    const { emoji, ...rest } = o;
    const sent = { ...rest, emoji_id: emoji && emoji.id ? emoji.id : null, emoji_name: emoji ? emoji.name || null : null, emoji_animated: !!(emoji && emoji.animated) };
    const n = courseOf(o);
    if (!n) return sent;
    answered.add(n);
    const forums = forumsOf.get(n) || [];
    const role = roleOf.get(n);
    const course = COURSES.find((c) => c.n === n);
    const description = course ? `Course by ${creditOf(course)}`.slice(0, 100) : o.description;
    const channelIds = [...forums, ...(o.channel_ids || []).filter((id) => byId.has(id) && !courseForumIds.has(id) && !forums.includes(id))];
    const roleIds = [...(role ? [role.id] : []), ...(o.role_ids || []).filter((id) => !courseRoleIds.has(id))];
    const problems = [
      ...forums.filter((id) => !(o.channel_ids || []).includes(id)).map((id) => `doesn't give ${label(id)}`),
      ...(o.channel_ids || []).filter((id) => !channelIds.includes(id)).map((id) => `gives ${label(id)}`),
      ...(role && !(o.role_ids || []).includes(role.id) ? [`doesn't give ${roleLabel(role.id)}`] : []),
      ...(o.role_ids || []).filter((id) => !roleIds.includes(id)).map((id) => `gives ${roleLabel(id)}`),
      ...(description !== (o.description || "") ? [`says ${JSON.stringify(o.description || "")}, not ${JSON.stringify(description)}`] : []),
      ...(!forums.length ? [`course ${n} has no forums`] : []),
      ...(!role ? [`course ${n} has no role`] : []),
    ];
    if (!problems.length) return sent;
    off++;
    console.log(`"${o.title}" (${p.title}): ${problems.join("; ")}`);
    return { ...sent, description, channel_ids: channelIds, role_ids: roleIds };
  }),
}));
const missing = [...new Set([...roleOf.keys(), ...forumsOf.keys()])].filter((n) => !answered.has(n)).sort((a, b) => a - b);
if (missing.length) console.log(`No answer for course${missing.length === 1 ? "" : "s"} ${missing.join(", ")} (course-discord.mjs <n> adds one)`);
console.log(off ? `${off} answer${off === 1 ? " is" : "s are"} off${DRY_RUN ? " (dry run: nothing changes)" : ", fixed"}` : `Every course answer gives its forums and role, and credits who made it (${answered.size} courses)`);
if (off && !DRY_RUN) {
  await api("PUT", `/guilds/${guild}/onboarding`, {
    prompts,
    default_channel_ids: onboarding.default_channel_ids,
    enabled: onboarding.enabled,
    mode: onboarding.mode,
  });
}
