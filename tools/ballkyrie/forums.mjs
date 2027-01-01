// What forum-tags.mjs, general-posts.mjs, course-discord.mjs, and route-ideas.mjs share: courses.json's forumTags,
// by category, how a forum's tags should be, and each course forum's pinned general post.
import { readFileSync } from "node:fs";
import { api } from "./discord.mjs";

export const FORUM = 15; // GUILD_FORUM
export const CATEGORY = 4; // GUILD_CATEGORY
export const MAX_TAGS = 20; // Discord's limit for a forum
export const REQUIRE_TAG = 1 << 4; // a forum's flag: posts need a tag

export const COURSES_JSON = new URL("./courses.json", import.meta.url);
export const config = () => JSON.parse(readFileSync(COURSES_JSON, "utf8"));

// "🏆 Leaderboards" → "leaderboards": a category matches forumTags by its name without the emoji in front, in any case
export const bare = (name) => name.replace(/^[^\p{L}\p{N}]+/u, "").trim().toLowerCase();
export function tagLists(forumTags) {
  if (!forumTags || typeof forumTags !== "object" || !Object.keys(forumTags).length) throw new Error("courses.json has no forumTags");
  return new Map(Object.entries(forumTags).map(([category, tags]) => [bare(category), tags]));
}
// courses.json's forumRequireTag: the categories whose forums take no post without a tag ("courses"), matched like forumTags
export const requireTagIn = (forumRequireTag) => new Set((forumRequireTag || []).map(bare));

// "Clips" is the Clip tag, "Tips" the Tip tag
export const same = (a, b) => {
  const x = a.toLowerCase(), y = b.toLowerCase();
  return x === y || x === `${y}s` || `${x}s` === y;
};
// The forum for clips of routes people want in a course (courses.json's routeIdeas, made by route-ideas.mjs), by its name
// without the emoji in front. It's no course's, so the course forums' tags aren't for it.
export const isRouteIdeas = (channel) => {
  const { routeIdeas } = config();
  return !!routeIdeas && bare(channel.name) === bare(routeIdeas.name);
};
// What a deleted course's forums get on the end of their names (course-discord.mjs): "16│🇬🇮-gibby-test-retired"
export const RETIRED_SUFFIX = "-retired";
// A course's forum is named for it, starting with its number and a line: "16│🇬🇮-gibby-test". Until December 2026 it was
// a hyphen ("16-🇬🇮-gibby-test"), so that's still read as one, and so is a plain "|".
const NUMBERED = /^(\d+)[│|｜-]/u;
export const numberOf = (channel) => Number((NUMBERED.exec(channel.name) || [])[1]);
export const show = (t) => `${t.emoji_name ? `${t.emoji_name} ` : ""}${t.name}`;
export const tagKey = (t) => JSON.stringify([t.id || "", t.name, !!t.moderated, t.emoji_id || null, t.emoji_name || null]);

// A forum's tags as they should be: its category's first, each taking over the forum's own tag of the same name (or
// its plural, "Clips" for Clip), so posts keep it, then the forum's other tags, so no post loses one
export function tagsFor(have, tags) {
  const used = new Set();
  const ours = tags.map(({ name, emoji, moderated }) => {
    const old = have.find((t) => !used.has(t) && same(t.name, name));
    if (old) used.add(old);
    // A tag forumTags marks moderated (only people with Manage Threads can put it on a post) is always that way; for the
    // others, the forum's own setting stays
    const mod = moderated === undefined ? !!(old && old.moderated) : !!moderated;
    return { ...(old && old.id ? { id: old.id } : {}), moderated: mod, name, emoji_id: null, emoji_name: emoji || null };
  });
  return [...ours, ...have.filter((t) => !used.has(t))];
}

/* ---------- A course forum's general post ---------- */
const PINNED = 1 << 1; // a forum post's flag: pinned to the top of its forum

// The bot's own user id
let me;
const botId = async () => (me ??= (await api("GET", "/users/@me")).id);

// Every post in a forum, open or archived
export async function postsIn(guild, forum) {
  const open = (await api("GET", `/guilds/${guild}/threads/active`)).threads.filter((t) => t.parent_id === forum.id);
  const archived = [];
  for (let before; ;) {
    const page = await api("GET", `/channels/${forum.id}/threads/archived/public?limit=100${before ? `&before=${encodeURIComponent(before)}` : ""}`);
    archived.push(...page.threads);
    if (!page.has_more || !page.threads.length) break;
    before = page.threads[page.threads.length - 1].thread_metadata.archive_timestamp;
  }
  return [...open, ...archived];
}

// Gives a course's forum in generalPost's category (Courses) its general post, as courses.json's generalPost says:
// named "💬│general", with its tags (📌 Pinned and 💬 Discussion), pinned, and starting with its message ("General chat
// for Course 9 🇪🇬 Temple of Anubis": {course} is the course's number, flag, and name). A post already named
// general ("💬│general", "general", in any case) is kept, and given the name, tags, and pin it's missing, so running it
// twice is safe. One the bot made whose message isn't generalPost's any more is deleted and made again, so changing the
// message and running it again changes every post. The forum gets the tags first if it doesn't have them. Discord lets
// a forum pin only one post, so another pinned post there stops it. The bot needs Manage Channels, Manage Threads,
// Send Messages, and Send Messages in Threads on the forum.
// editInPlace (after a course is renamed, see course-discord.mjs): the bot's own post with an old message gets the new
// one, so its chat stays, instead of being made again
export async function ensureGeneralPost(forum, { course, dryRun = false, say = console.log, editInPlace = false } = {}) {
  const { guild, generalPost, forumTags } = config();
  if (!generalPost) return;
  const n = numberOf(forum);
  const message = generalPost.message
    .replaceAll("{course}", course ? `Course ${course.n} ${course.flag} ${course.name}` : `Course ${n}`)
    .replaceAll("{n}", String(n));
  const where = `#${forum.name}`;
  // The tags it needs: the forum's own, once it has its category's tags from forumTags
  let have = forum.available_tags || [];
  const missing = generalPost.tags.filter((name) => !have.some((t) => same(t.name, name)));
  if (missing.length) {
    const want = tagsFor(have, tagLists(forumTags).get(bare(generalPost.category)) || []);
    if (!generalPost.tags.every((name) => want.some((t) => same(t.name, name)))) {
      throw new Error(`forumTags has no ${generalPost.tags.join(" or ")} tag for ${generalPost.category}`);
    }
    say(`${where}: giving it the ${missing.join(" and ")} tag${missing.length === 1 ? "" : "s"}`);
    if (dryRun) have = want;
    else have = (await api("PATCH", `/channels/${forum.id}`, { available_tags: want })).available_tags;
  }
  const tagIds = generalPost.tags.map((name) => (have.find((t) => same(t.name, name)) || {}).id).filter(Boolean);

  let post = (await postsIn(guild, forum)).find((t) => bare(t.name) === "general");
  // The bot's own post with an old message: deleted, to be made again. A post's first message has the post's id.
  if (post && post.owner_id === (await botId())) {
    const first = await api("GET", `/channels/${post.id}/messages/${post.id}`).catch((e) => (e.status === 404 ? null : Promise.reject(e)));
    if (first && first.content !== message && editInPlace) {
      say(`${where}: changing #${post.name}'s message from "${first.content}" to "${message}"`);
      if (!dryRun) await api("PATCH", `/channels/${post.id}/messages/${post.id}`, { content: message, allowed_mentions: { parse: [] } });
    } else if (first && first.content !== message) {
      say(`${where}: deleting #${post.name}, whose message is "${first.content}", to make it again`);
      if (!dryRun) await api("DELETE", `/channels/${post.id}`);
      post = null;
    }
  }
  if (!post) {
    say(`${where}: making the ${generalPost.name} post, pinned: "${message}"`);
    if (dryRun) return;
    const made = await api("POST", `/channels/${forum.id}/threads`, {
      name: generalPost.name,
      applied_tags: tagIds,
      message: { content: message, allowed_mentions: { parse: [] } },
    });
    await api("PATCH", `/channels/${made.id}`, { flags: PINNED });
    return;
  }
  const tags = [...new Set([...tagIds, ...(post.applied_tags || [])])].slice(0, 5); // Discord's limit for a post
  const changes = {
    ...(post.name !== generalPost.name ? { name: generalPost.name } : {}),
    ...(tagIds.some((id) => !(post.applied_tags || []).includes(id)) ? { applied_tags: tags } : {}),
    ...(post.thread_metadata && post.thread_metadata.archived ? { archived: false } : {}),
    ...(!(post.flags & PINNED) ? { flags: (post.flags || 0) | PINNED } : {}),
  };
  if (!Object.keys(changes).length) {
    say(`${where}: already has #${post.name}, pinned`);
    return;
  }
  const what = [changes.name && `renaming it from ${post.name}`, changes.applied_tags && "giving it its tags",
    "archived" in changes && "opening it", changes.flags && "pinning it"].filter(Boolean);
  say(`${where}: already has #${post.name}; ${what.join(", ")}`);
  if (!dryRun) await api("PATCH", `/channels/${post.id}`, changes);
}
