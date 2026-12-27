# First steps on Windows

This page is for you. The notes for Codex are in `AGENTS.md`, which it reads by itself.

## Set up, once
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
6. Install Codex (https://github.com/openai/codex), open it in the `tidebreak` folder and say that you trust the folder, or it will not read its notes.
   Ask: "How does a change get into `main` here?" It should answer: by pull request, when the tests have passed.

That is all. From now on, open Codex in the `tidebreak` folder and tell it what you want. It brings your changes into the game.
