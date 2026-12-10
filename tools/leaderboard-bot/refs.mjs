// Players' Discord IDs, kept off this public repo. On the live-data branch a player can be a ref instead of their
// Discord ID: "#" and 27 letters and numbers, the ID encrypted with REF_SECRET (the same secret as ballkour.com's
// Worker, "Discord IDs stay here" in its cloudflare/worker.js, which makes the same ref for the same ID). The bot reads
// the data with the IDs back in place (openIds, in boards.mjs readData), so the rest of it only ever sees Discord IDs,
// and with DATA_REFS on it saves refs again (sealIds). The logs and the pictures' .txt files, which anyone can see on a
// public repo, get refs too (hideIds), whenever REF_SECRET is set.
//   REF_SECRET=…   the secret (an Actions secret). Without it, refs are left as they are and nothing is hidden.
//   DATA_REFS=on   save refs in place of the IDs on live-data (an Actions variable, on once the data was converted)
import crypto from "node:crypto";

const SECRET = process.env.REF_SECRET || "";
export const REFS_ON = !!SECRET;
export const SEAL = REFS_ON && process.env.DATA_REFS === "on";

const derive = (what) => crypto.createHash("sha256").update(`ballkour.com ${what}\n${SECRET}`, "utf8").digest();
const MAC = REFS_ON ? derive("ref mac") : null;
const AES = REFS_ON ? derive("ref aes").subarray(0, 16) : null;

const idBytes = (id) => { const b = Buffer.alloc(8); b.writeBigUInt64BE(BigInt(id)); return b; };
// The 12 bytes that start a ref: an HMAC of the ID, which is also the counter that encrypts it
const tagOf = (bytes) => crypto.createHmac("sha256", MAC).update(bytes).digest().subarray(0, 12);
const counter = (tag) => Buffer.concat([tag, Buffer.alloc(4)]);
const ctr = (tag, bytes) => { const c = crypto.createCipheriv("aes-128-ctr", AES, counter(tag)); return Buffer.concat([c.update(bytes), c.final()]); };

const cache = new Map(); // ID → token and token → ID
const known = new Set(); // every Discord ID seen in the data, to hide wherever it turns up
// The token for a Discord ID (the ref without its "#")
export function refOf(id) {
  if (!REFS_ON) throw new Error("REF_SECRET isn't set");
  if (cache.has(id)) return cache.get(id);
  const bytes = idBytes(id), tag = tagOf(bytes);
  const token = Buffer.concat([tag, ctr(tag, bytes)]).toString("base64url");
  cache.set(id, token);
  cache.set(token, id);
  return token;
}
// The Discord ID a token is for, or null for one that isn't a token made with this secret
export function idOfRef(token) {
  if (!REFS_ON || !/^[A-Za-z0-9_-]{27}$/.test(token)) return null;
  if (cache.has(token)) return cache.get(token);
  const bytes = Buffer.from(token, "base64url");
  if (bytes.length !== 20) return null;
  const tag = bytes.subarray(0, 12), plain = ctr(tag, bytes.subarray(12));
  if (!crypto.timingSafeEqual(tagOf(plain), tag)) return null;
  const id = plain.readBigUInt64BE().toString();
  if (!/^\d{17,20}$/.test(id)) return null;
  cache.set(token, id);
  cache.set(id, token);
  return id;
}

// Where the data has a player's ID: as a value of one of these keys, in a top 10's comment, or as a key of a map of
// players (an object or a list after it). The same as ID_AT in ballkour.com's cloudflare/worker.js.
const ID_AT = new RegExp([
  String.raw`\\*"(?:discord|checkedBy|by|downBy|sender|id)\\*"\s*:\s*\\*"(\d{17,20})\\*"`,
  String.raw`#[ \t]*discord:[ \t]*(\d{17,20})(?!\d)`,
  String.raw`\\*"(\d{17,20})\\*"\s*:\s*[{[]`,
].join("|"), "g");
const REF = /#([A-Za-z0-9_-]{27})(?![A-Za-z0-9_-])/g;

// A file's text with the Discord ID back for each ref in it
export function openIds(text) {
  if (typeof text !== "string") return text;
  for (const m of text.matchAll(ID_AT)) known.add(m[1] || m[2] || m[3]);
  if (!REFS_ON || !text.includes("#")) return text;
  return text.replace(REF, (all, token) => {
    const id = idOfRef(token);
    if (!id) return all;
    known.add(id);
    return id;
  });
}
// Text with a ref for every player's ID in it: the IDs where the data has one, and any other Discord ID read before
const swapKnown = (text) => {
  for (const m of text.matchAll(ID_AT)) known.add(m[1] || m[2] || m[3]);
  return text.replace(/(?<![\d#])\d{17,20}(?!\d)/g, (id) => (known.has(id) ? "#" + refOf(id) : id));
};
// A file to save on live-data: refs in place of the IDs with DATA_REFS on, else as it is
export const sealIds = (text) => (SEAL && typeof text === "string" ? swapKnown(text) : text);
// Text anyone will see (a log line, a picture's .txt): refs for the IDs, and for anyone's ID in a Discord address
export function hideIds(text) {
  if (!REFS_ON || typeof text !== "string") return text;
  return swapKnown(text).replace(/(\/(?:users|members)\/)(\d{17,20})(?!\d)/g, (all, at, id) => at + "#" + refOf(id));
}

// The logs: every console line goes through hideIds
if (REFS_ON) {
  for (const level of ["log", "info", "warn", "error"]) {
    const write = console[level].bind(console);
    console[level] = (...args) => write(...args.map((a) => (typeof a === "string" ? hideIds(a) : a instanceof Error ? hideIds(a.stack || a.message) : a)));
  }
}
