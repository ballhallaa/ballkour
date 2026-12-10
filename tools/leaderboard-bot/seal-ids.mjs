// Swaps every player's Discord ID on the live-data branch for its ref (refs.mjs), in every file there: the runs,
// the boards' history, the in-game top 10s, the links, the join roles, and so on. Once, when the data first got refs;
// after that the bot and ballkour.com save refs themselves (DATA_REFS on). Run it on a checkout of the branch, then
// look at the diff and commit it. Files that are already refs are left as they are.
//   REF_SECRET=… DATA_ROOT=<live-data checkout> node seal-ids.mjs
process.env.DATA_REFS = "on";
const { REFS_ON, openIds, sealIds } = await import("./refs.mjs");
const fs = await import("node:fs");
const path = await import("node:path");

const root = process.env.DATA_ROOT;
if (!REFS_ON || !root) {
  console.error("Needs REF_SECRET and DATA_ROOT (a checkout of the live-data branch)");
  process.exit(1);
}
const files = [];
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name === ".git" || e.name === ".github") continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else if (/\.(json|opy)$/.test(e.name)) files.push(p);
  }
})(path.resolve(root));
// Every file read first, so an ID one file has as a player is swapped wherever it turns up
const opened = new Map(files.map((f) => [f, openIds(fs.readFileSync(f, "utf8"))]));
let changed = 0;
for (const [f, text] of opened) {
  const before = fs.readFileSync(f, "utf8");
  const after = sealIds(text);
  if (after === before) continue;
  fs.writeFileSync(f, after);
  changed++;
  console.log(path.relative(root, f));
}
console.log(`${changed} file${changed === 1 ? "" : "s"} changed`);
