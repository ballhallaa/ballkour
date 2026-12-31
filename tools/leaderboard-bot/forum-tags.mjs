// Gives the forum channels on the server their tags, in order: forumTags in courses.json, by the category they're in
// ("Leaderboards": Unassisted and Assisted for every course's leaderboard forum, "Courses": Tip, Route, … for every
// course's forum). A category matches by its name without the emoji in front, in any case; forums in other categories
// are left alone, and so is the route ideas one (route-ideas.mjs). A forum's own tag with the same name, or the plural of
// it ("Clips" for Clip), keeps its id, so its posts keep it, and takes the name, emoji, and place of the one in forumTags. Tags a forum has that aren't in forumTags
// stay, after them, so no post loses a tag. Run it again after adding a forum or changing forumTags (leaderboard-bot.yml's
// forum_tags). It gives them forumReaction too, the emoji a post's react button starts with (⭐), and turns on Require
// Tags (no post without a tag) for the forums in the categories forumRequireTag lists (Courses); it never turns it off.
// The bot needs Manage Channels on the forums.
//   DISCORD_BOT_TOKEN=… node forum-tags.mjs            dry run: says what it would change
//   DISCORD_BOT_TOKEN=… DRY_RUN= node forum-tags.mjs   changes them
import { api, TOKEN } from "./discord.mjs";
import { CATEGORY, FORUM, MAX_TAGS, REQUIRE_TAG, bare, config, isRouteIdeas, requireTagIn, show, tagKey, tagLists, tagsFor } from "./forums.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const { guild, forumTags, forumReaction, forumRequireTag } = config();
const lists = tagLists(forumTags);
const requireTag = requireTagIn(forumRequireTag);
if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");

const channels = await api("GET", `/guilds/${guild}/channels`);
const categories = new Map(channels.filter((c) => c.type === CATEGORY).map((c) => [c.id, c]));
const forums = channels.filter((c) => c.type === FORUM)
  .sort((a, b) => ((categories.get(a.parent_id) || {}).position ?? -1) - ((categories.get(b.parent_id) || {}).position ?? -1) || a.position - b.position);
console.log(`${forums.length} forum${forums.length === 1 ? "" : "s"}${DRY_RUN ? " (dry run: nothing changes)" : ""}`);
let failed = 0;
for (const f of forums) {
  const category = categories.get(f.parent_id);
  const tags = category && lists.get(bare(category.name));
  if (!tags) {
    console.log(`#${f.name}: in ${category ? `"${category.name}"` : "no category"}, which forumTags doesn't list, so it's left as it is`);
    continue;
  }
  if (isRouteIdeas(f)) {
    console.log(`#${f.name}: for route ideas, not a course's, so it's left as it is`);
    continue;
  }
  const have = f.available_tags || [];
  const want = tagsFor(have, tags);
  const sameTags = want.length === have.length && want.every((t, i) => tagKey(t) === tagKey(have[i]));
  const reaction = f.default_reaction_emoji || {};
  const sameReaction = !forumReaction || (!reaction.emoji_id && reaction.emoji_name === forumReaction);
  const sameFlags = !requireTag.has(bare(category.name)) || !!(f.flags & REQUIRE_TAG);
  if (sameTags && sameReaction && sameFlags) {
    console.log(`#${f.name} (${category.name}): already has them`);
    continue;
  }
  if (want.length > MAX_TAGS) {
    console.log(`#${f.name}: would have ${want.length} tags, more than Discord's ${MAX_TAGS}, so it's left as it is`);
    failed++;
    continue;
  }
  const changes = [
    !sameTags && `${have.map(show).join(", ") || "no tags"} → ${want.map(show).join(", ")}`,
    !sameReaction && `react ${reaction.emoji_name || (reaction.emoji_id ? "a server emoji" : "none")} → ${forumReaction}`,
    !sameFlags && "Require Tags on",
  ].filter(Boolean);
  console.log(`#${f.name} (${category.name}): ${changes.join("; ")}`);
  if (DRY_RUN) continue;
  try {
    await api("PATCH", `/channels/${f.id}`, {
      ...(sameTags ? {} : { available_tags: want }),
      ...(sameReaction ? {} : { default_reaction_emoji: { emoji_id: null, emoji_name: forumReaction } }),
      ...(sameFlags ? {} : { flags: (f.flags || 0) | REQUIRE_TAG }),
    });
  } catch (e) {
    console.log(`  Couldn't change it: ${e.message}`);
    failed++;
  }
}
if (failed) process.exitCode = 1;
