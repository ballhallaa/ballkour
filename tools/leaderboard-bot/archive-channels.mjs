// Copies old text channels into forum posts (archive-channels.json: from a channel, to a forum, with a tag), each as
// one post named Archived, which its tag tells apart from the forum's other Archived posts. Every message is posted again through a
// webhook on the forum, with its author's name and avatar, its text, files, the bots' embeds and link buttons, a
// "↪ Name: …" line for a reply, and the time it was first sent at the top of each group of messages (Discord shows the
// copy's own time). Nobody is pinged. One copy a message, so a run that stopped picks up where it left off: it finds
// the post by its name and tag and skips as many messages as the webhook already posted there. Needs Read Message History on the
// channels, and Manage Webhooks on the forums.
//   DISCORD_BOT_TOKEN=… node archive-channels.mjs            dry run: counts the messages and checks the tags
//   DISCORD_BOT_TOKEN=… DRY_RUN= node archive-channels.mjs   copies them
import { readFileSync } from "node:fs";
import { api, TOKEN } from "./discord.mjs";

const DRY_RUN = process.env.DRY_RUN !== "";
const WEBHOOK_NAME = "Ballkour archive";
const COPIED = new Set([0, 19, 20, 23]); // default, reply, slash command, and context menu answers (not joins, pins, …)
const GROUP_GAP = 10 * 60 * 1000; // a new group (with its time) after 10 minutes, as Discord does

if (!TOKEN) throw new Error("No DISCORD_BOT_TOKEN");
const pairs = JSON.parse(readFileSync(new URL("./archive-channels.json", import.meta.url), "utf8"));
const { guild } = JSON.parse(readFileSync(new URL("./courses.json", import.meta.url), "utf8"));
const { premium_tier: tier } = await api("GET", `/guilds/${guild}`);
const MAX_FILE = [10, 10, 50, 100][tier || 0] * 1024 * 1024; // what the server's boost level lets a file be

const time = (id) => Number((BigInt(id) >> 22n) + 1420070400000n);
const POST_NAME = "Archived";
const same = (a, b) => {
  const x = a.toLowerCase(), y = b.toLowerCase();
  return x === y || x === `${y}s` || `${x}s` === y;
};
const nameOf = (u) => (u.global_name || u.username || "Someone").replace(/discord|clyde/gi, (w) => `${w[0]}​${w.slice(1)}`).slice(0, 80);
const avatarOf = (u) => (u.avatar
  ? `https://cdn.discordapp.com/avatars/${u.id}/${u.avatar}.${u.avatar.startsWith("a_") ? "gif" : "png"}?size=128`
  : `https://cdn.discordapp.com/embed/avatars/${u.discriminator && u.discriminator !== "0" ? Number(u.discriminator) % 5 : Number((BigInt(u.id) >> 22n) % 6n)}.png`);

// Every message in a channel, oldest first, without joins, pins, and the like
async function messagesIn(channel) {
  const all = [];
  for (let before = ""; ;) {
    const page = await api("GET", `/channels/${channel}/messages?limit=100${before ? `&before=${before}` : ""}`);
    all.push(...page);
    if (page.length < 100) break;
    before = page[page.length - 1].id;
  }
  return all.reverse().filter((m) => COPIED.has(m.type));
}

// A post in the forum, open or archived, by its name and tag
async function postNamed(forum, name, tag) {
  const is = (t) => t.name === name && (t.applied_tags || []).includes(tag);
  const { threads } = await api("GET", `/guilds/${guild}/threads/active`);
  const open = threads.find((t) => t.parent_id === forum && is(t));
  if (open) return open;
  for (let before = ""; ;) {
    const page = await api("GET", `/channels/${forum}/threads/archived/public?limit=100${before ? `&before=${encodeURIComponent(before)}` : ""}`);
    const found = page.threads.find(is);
    if (found) return found;
    if (!page.has_more || !page.threads.length) return null;
    before = page.threads[page.threads.length - 1].thread_metadata.archive_timestamp;
  }
}

async function webhookOn(forum) {
  const hooks = await api("GET", `/channels/${forum}/webhooks`);
  return hooks.find((h) => h.name === WEBHOOK_NAME && h.token) || api("POST", `/channels/${forum}/webhooks`, { name: WEBHOOK_NAME });
}

// What's said in the copy: the group's time and the reply line, then the message, which goes on in an embed past
// Discord's 2,000 characters (Nitro messages can be 4,000)
function body(m, startsGroup, byId) {
  const head = [];
  if (startsGroup) head.push(`-# <t:${Math.floor(time(m.id) / 1000)}:f>`);
  const ref = m.referenced_message || (m.message_reference && byId.get(m.message_reference.message_id));
  if (m.type === 19 && ref) {
    const said = (ref.content || (ref.attachments && ref.attachments.length ? "a file" : "…")).replace(/\s+/g, " ");
    head.push(`-# ↪ ${nameOf(ref.author)}: ${said.length > 60 ? `${said.slice(0, 60)}…` : said}`);
  }
  const extra = [];
  for (const s of m.sticker_items || []) extra.push(`-# (sticker: ${s.name})`);
  if (m.poll) extra.push(`-# (poll: ${m.poll.question.text})`);
  const text = [...head, m.content || "", ...extra].filter(Boolean).join("\n");
  return { text: text.slice(0, 2000), rest: text.slice(2000) };
}

// The bots' embeds, as they can be sent again, their pictures pointing at the copy's own files
function embedsOf(m, files) {
  const own = (img) => {
    if (!img || !img.url) return undefined;
    const f = files.find((a) => a.url === img.url || a.proxy_url === img.proxy_url || img.url.split("?")[0].endsWith(`/${a.filename}`));
    return { url: f ? `attachment://${f.filename}` : img.url };
  };
  return (m.embeds || []).filter((e) => e.type === "rich").slice(0, 10).map((e) => ({
    title: e.title, description: e.description, url: e.url, color: e.color, timestamp: e.timestamp,
    footer: e.footer && { text: e.footer.text, icon_url: e.footer.icon_url },
    author: e.author && { name: e.author.name, url: e.author.url, icon_url: e.author.icon_url },
    fields: e.fields, image: own(e.image), thumbnail: own(e.thumbnail),
  }));
}

const linkButtons = (m) => (m.components || []).map((row) => ({
  type: 1,
  components: (row.components || []).filter((c) => c.type === 2 && c.style === 5)
    .map(({ label, url, emoji }) => ({ type: 2, style: 5, label, url, ...(emoji ? { emoji } : {}) })),
})).filter((row) => row.components.length);

async function copy(m, startsGroup, byId, hook, where) {
  const { text, rest } = body(m, startsGroup, byId);
  const fits = (m.attachments || []).filter((a) => a.size <= MAX_FILE);
  const tooBig = (m.attachments || []).filter((a) => a.size > MAX_FILE);
  const embeds = embedsOf(m, fits);
  if (rest) embeds.unshift({ description: rest.slice(0, 4096) });
  const notes = tooBig.map((a) => `-# (${a.filename}, ${Math.round(a.size / 1048576)} MB, was too big to copy)`);
  const content = [text, ...notes].filter(Boolean).join("\n").slice(0, 2000) || (fits.length || embeds.length ? "" : "-# (empty message)");
  const payload = {
    content, username: nameOf(m.author), avatar_url: avatarOf(m.author),
    allowed_mentions: { parse: [] }, embeds: embeds.slice(0, 10), components: linkButtons(m),
    ...(m.flags & 4 ? { flags: 4 } : {}), // its link previews hidden, if they were
    ...where.body,
  };
  const form = new FormData();
  payload.attachments = fits.map((a, i) => ({ id: i, filename: a.filename, ...(a.description ? { description: a.description } : {}) }));
  for (const [i, a] of fits.entries()) {
    const res = await fetch(a.url);
    if (!res.ok) throw new Error(`Couldn't download ${a.filename}: ${res.status}`);
    form.append(`files[${i}]`, new Blob([await res.arrayBuffer()], { type: a.content_type || "application/octet-stream" }), a.filename);
  }
  form.append("payload_json", JSON.stringify(payload));
  return api("POST", `/webhooks/${hook.id}/${hook.token}?wait=true&with_components=true${where.query}`, form);
}

// Two channels into one forum with the same tag would be two posts nothing tells apart
const seen = new Set();
for (const { to, tag } of pairs) {
  const key = `${to} ${tag.toLowerCase().replace(/s$/, "")}`;
  if (seen.has(key)) throw new Error(`Two channels go to ${to} with the ${tag} tag`);
  seen.add(key);
}

let failed = 0;
for (const { from, to, tag } of pairs) {
  try {
    const [source, forum] = await Promise.all([api("GET", `/channels/${from}`), api("GET", `/channels/${to}`)]);
    const label = `#${source.name} → #${forum.name}`;
    const tagged = (forum.available_tags || []).find((t) => same(t.name, tag));
    if (!tagged) throw new Error(`#${forum.name} has no ${tag} tag`);
    const name = POST_NAME;
    const messages = await messagesIn(from);
    const byId = new Map(messages.map((m) => [m.id, m]));
    const post = await postNamed(to, name, tagged.id);
    const hook = DRY_RUN ? null : await webhookOn(to);
    let done = 0;
    if (post) {
      // As many as the webhook already posted there are copied
      for (let before = ""; ;) {
        const page = await api("GET", `/channels/${post.id}/messages?limit=100${before ? `&before=${before}` : ""}`);
        done += page.filter((p) => p.webhook_id && (!hook || p.webhook_id === hook.id)).length;
        if (page.length < 100) break;
        before = page[page.length - 1].id;
      }
      if (!DRY_RUN && post.thread_metadata && post.thread_metadata.archived) await api("PATCH", `/channels/${post.id}`, { archived: false });
    }
    console.log(`${label} (${tagged.name}): ${messages.length} messages, ${done} already in "${name}"${post ? "" : " (a new post)"}`);
    if (DRY_RUN) continue;
    let thread = post && post.id;
    for (let i = done; i < messages.length; i++) {
      const m = messages[i], prev = messages[i - 1];
      const startsGroup = !prev || prev.author.id !== m.author.id || time(m.id) - time(prev.id) > GROUP_GAP
        || new Date(time(m.id)).toDateString() !== new Date(time(prev.id)).toDateString();
      const where = thread ? { query: `&thread_id=${thread}`, body: {} } : { query: "", body: { thread_name: name, applied_tags: [tagged.id] } };
      const sent = await copy(m, startsGroup, byId, hook, where);
      thread = thread || sent.channel_id;
      if ((i + 1) % 50 === 0) console.log(`  ${i + 1}/${messages.length}`);
    }
    console.log(`  done: ${messages.length} in https://discord.com/channels/${guild}/${thread}`);
  } catch (e) {
    console.log(`${from} → ${to}: ${e.message}`);
    failed++;
  }
}
if (failed) process.exitCode = 1;
