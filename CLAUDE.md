@AGENTS.md

# For the owner's Claude

The rules above hold here too, except "Contributors", which is for others. `AGENTS.md` is the one place for shared rules: Codex reads it by itself. Keep it well under 32 KiB,
where Codex cuts it off.
- Build the app: `godot --headless --path . --export-release macOS build/Tidebreak.app`
- Build the Windows zip for friends: `tools/windows/package.sh` (makes `build/Tidebreak-Windows.zip`). Frozen: only when the user asks.
- **A plan waits for the word "start".** While a plan is being discussed, change only the plan. Answers to questions, comments and new ideas are part of the discussion, not a go-ahead:
  begin the work only when the user says "start".
- Work on a branch, run the tests, push the branch and open a pull request. `main` changes only that way.
- **Merge your own pull request once all its tests have passed** (decided by the user on 26 Dec 2026): `gh pr merge <number> --merge --admin --match-head-commit <commit>`. `--admin` skips only the approval, never the tests.
  Never merge with a test failed or unfinished, and never change the rules of `main` to get something in. If a file passed only on the second try, say so.
- **Leave other people's and other agents' pull requests to them.** The user's friend merges their own once the tests pass (decided by the user on 26 Dec 2026).
- Commit with the no-reply address set in this repository, never the user's own.
- Update `progress.md` when a piece of work is finished, also for merged pull requests.
- When the user asks for a look at a contributor's pull request: read the whole diff, run the tests on it here, and look at pictures on the Mac. It was made on Windows.
