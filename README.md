# Leaderboard data

The leaderboards' data, kept on its own branch so the commits for every run stay off `develop`:

- `leaderboards/runs.json`: the runs sent from [ballkour.com](https://ballkour.com), saved by the website as they come in, and the runs taken off the boards (`"removed"`).
- `leaderboards/history.json`: every board the leaderboard bot has posted to Discord, saved by the bot after each post.

Players are refs here, not Discord IDs: `#` and 27 letters and numbers, which only ballkour.com and the leaderboard bot can turn back into the ID (`tools/leaderboard-bot/refs.mjs` on `main`, with the `REF_SECRET` secret). To add someone by hand, use their ref: `REF_SECRET=… node -e 'import("./refs.mjs").then((r) => console.log("#" + r.refOf("<Discord ID>")))'` in that folder prints it.

The courses' own files stay on `develop`, in `leaderboards/`. A push here that changes `runs.json` posts the new boards (`.github/workflows/leaderboard-new-runs.yml`). To take a run off, move it from `"runs"` to `"removed"` in `runs.json` and commit it here.
