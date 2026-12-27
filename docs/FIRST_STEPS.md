# First steps for contributors (Windows)

The rules are in `AGENTS.md`. Codex reads them by itself. This page is for you.

## Once: set up
1. In **PowerShell**, install the tools: `winget install Git.Git GitHub.cli Python.Python.3.13`
2. Download **Godot 4.8 stable**, the standard version for Windows (not .NET), from https://godotengine.org/download/archive/4.8-stable/ and unpack it into `C:\Godot`.
   Rename the two programs to `godot.exe` and `godot_console.exe`. Then tell Windows where they are, in PowerShell:
   ```
   [Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\Godot', 'User')
   [Environment]::SetEnvironmentVariable('GODOT', 'godot_console', 'User')
   ```
   Close PowerShell and open **Git Bash** for everything below. `godot_console --version` must say 4.8.stable.
3. Accept the owner's invitation, by email or at https://github.com/hdkkwcx/tidebreak/invitations. Then tell Git who you are and get the game.
   Use the no-reply address shown at https://github.com/settings/emails, because everyone can read the history.
   ```
   git config --global user.name "your GitHub name"
   git config --global user.email "the no-reply address"
   gh auth login
   gh auth setup-git
   gh repo clone hdkkwcx/tidebreak
   cd tidebreak
   python tools/fetch_polyhaven.py
   godot_console --headless --path . --import
   ```
   The last two take several minutes: they download about 440 MB and prepare it.
4. Play it: `godot_console --path .`
5. Run the tests: `tests/parallel.sh`. The end must say `0 failed in all`, and not `FAILED`. On a small computer, `tests/parallel.sh 4` runs four at a time.
6. Install Codex (https://github.com/openai/codex), open it in the `tidebreak` folder and say that you trust the folder, or it will not read the rules.
   Ask: "What are this project's rules for contributors?" It should mention that you never push to `main`.

## For every task
1. Start clean: `git switch main`, `git pull`, `git switch -c name-of-the-task`
2. Tell Codex what you want. Ask for its plan first, and read it.
3. Look at what it changed: `git diff`. Ask about anything you do not understand.
4. Try it in the game yourself.
5. Ask Codex to run the tests, commit, push the branch and open the pull request.
6. GitHub now runs the tests too, which takes a while. If they fail, give Codex the link to the failed run.
7. Write "What I saw in the game" in the pull request yourself. Once the tests have passed and you are happy with it, merge it, or ask Codex to. Not sure? Ask the owner first.

## Asking well
- **Too vague:** "Make the boats better."
- **Good:** "The small boat turns too slowly at low speed. Find where its steering is set and explain it to me. Change only that boat. Show me how to try it in the game."

One thing at a time, say how you will know that it works, and say what must stay as it is.

## When you are stuck
- **Codex has failed twice at the same thing:** stop. Send the owner its summary.
- **You want to throw away everything since the last commit:** `git status` shows what would be lost, `git restore .` discards the changes to existing files. This cannot be undone.
- **It worked yesterday:** run the import from step 3 again, then ask.
- **Codex says that it works:** that is a claim. The tests and the game decide.
