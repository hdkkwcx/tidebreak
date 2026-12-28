@AGENTS.md

# For the owner's Claude

The rules above hold here too. `AGENTS.md` is the one place for shared rules: Codex reads it by itself. Keep it well under 32 KiB,
where Codex cuts it off.
- Build the app: `godot --headless --path . --export-release macOS build/Tidebreak.app`
- Build the Windows zip for friends: `tools/windows/package.sh` (makes `build/Tidebreak-Windows.zip`). Frozen: only when the user asks.
- **A plan waits for the word "start".** While a plan is being discussed, change only the plan. Answers to questions, comments and new ideas are part of the discussion, not a go-ahead:
  begin the work only when the user says "start".
- Work on a branch, run the tests, push the branch and open a pull request. `main` changes only that way.
- **Merge your own pull request once all its tests have passed** (decided by the user on 26 Dec 2026):
  `gh pr merge <number> --merge --match-head-commit <commit> --author-email "$(git config user.email)"`. Without the last part GitHub writes the user's private address into the merge commit.
  Never merge with a test failed or unfinished, and never change the rules of `main` to get something in.
  **If a file passed only on the second try,** look whether the same failure also happens on `main` without your work: in `progress.md`, in an earlier run of `main`, or by counting it there (decided by the user on 28 Dec 2026).
  - It does: merge, and note it in `progress.md` as a task of its own, unless it stands there already.
  - It does not, or you cannot tell: find out why it failed before you merge, and write the cause in the pull request. "It passes here" is not a cause. If you cannot find one, do not merge: tell the user what you know.
- Leave other agents' pull requests to them.
- Commit with the no-reply address set in this repository, never the user's own.
- Update `progress.md` when a piece of work is finished, also for merged pull requests.
- Tests do not show how things look, sound or feel. Look at captures of visual changes, and ask the user to listen to sound changes.
