// What forum-tags.mjs and course-discord.mjs share: courses.json's forumTags, by category, and how a forum's tags
// should be.
import { readFileSync } from "node:fs";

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
// A course's forum is named for it, starting with its number: "16-🇬🇮-gibby-test"
export const numberOf = (channel) => Number((/^(\d+)-/.exec(channel.name) || [])[1]);
export const show = (t) => `${t.emoji_name ? `${t.emoji_name} ` : ""}${t.name}`;
export const tagKey = (t) => JSON.stringify([t.id || "", t.name, !!t.moderated, t.emoji_id || null, t.emoji_name || null]);

// A forum's tags as they should be: its category's first, each taking over the forum's own tag of the same name (or
// its plural, "Clips" for Clip), so posts keep it, then the forum's other tags, so no post loses one
export function tagsFor(have, tags) {
  const used = new Set();
  const ours = tags.map(({ name, emoji }) => {
    const old = have.find((t) => !used.has(t) && same(t.name, name));
    if (old) used.add(old);
    return { ...(old && old.id ? { id: old.id } : {}), moderated: old ? !!old.moderated : false, name, emoji_id: null, emoji_name: emoji || null };
  });
  return [...ours, ...have.filter((t) => !used.has(t))];
}
