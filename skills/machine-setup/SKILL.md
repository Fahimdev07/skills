---
name: machine-setup
description: Sets up a new or existing computer (macOS or Windows) with the user's tools and Claude Code configuration from this repo: packages, plugins, MCP servers, global CLAUDE.md, skills and the Obsidian vault. Use when the user sets up a new machine, wants their tools installed or restored, or asks to check that their setup is complete.
---

# Machine setup

Bring this machine to the setup recorded in this skill's folder, then hand the user the steps only they can do. The scripts are the source of truth for what gets installed: run them rather than installing by hand, and keep any change to the setup in the files below so every machine gets it.

| File | Holds |
|---|---|
| `packages/Brewfile` | macOS packages |
| `packages/winget.json` | Windows packages |
| `config/claude.json` | plugin marketplaces, plugins, MCP servers, vault path |
| `config/CLAUDE.md` | the user's global `~/.claude/CLAUDE.md` |
| `config/vault/CLAUDE.md` | the vault's own `CLAUDE.md` |

Paths below are relative to this skill's folder.

## 1. Detect

Identify the OS (macOS, Windows, or Linux). Linux has no package list yet: tell the user, skip the package rows of step 2 and step 3, and carry on with step 4.

Done when you know the OS and which package script applies.

## 2. Plan

Gather what is already on this machine, changing nothing:

- Packages: `bash scripts/install-packages.sh --plan` (macOS) or `powershell -ExecutionPolicy Bypass -File scripts\install-packages.ps1 -Plan` (Windows). Each line is `<status><TAB><name><TAB><kind>`.
- Claude Code config: `node scripts/configure-claude.mjs --dry-run`, when `node` and `claude` are already present. Otherwise every entry in `config/claude.json`, the global `CLAUDE.md`, the skill links and the vault count as "will add".

Present one plan in two tables, Packages and Claude Code, with friendly names (`google-chrome` → Chrome). Mark each row:

- ✓ already installed / already in place
- ○ will install / will add
- ↻ will adopt: an app installed outside Homebrew that Homebrew takes over, so later updates come through it

Ask the user to confirm the plan or name items to skip.

Done when the user has confirmed, with any skipped items noted.

## 3. Install packages

Run the package script, passing skipped packages by their name from the plan:

- macOS: `bash scripts/install-packages.sh [--skip name1,name2]`
- Windows: `powershell -ExecutionPolicy Bypass -File scripts\install-packages.ps1 [-Skip id1,id2]`

Both skip anything already installed, then install Claude Code if it is missing. Windows may show UAC prompts for some installers; tell the user to accept them.

Done when the script exits 0. On failure, report the failing package with its error output and continue with the rest of the steps.

## 4. Configure Claude Code

Run `node scripts/configure-claude.mjs [--skip name1,name2]`, passing Claude Code items the user skipped by their name (a marketplace, plugin, MCP server or skill name, `CLAUDE.md`, or `vault`). It adds the marketplaces, plugins and MCP servers, copies the global `CLAUDE.md`, links every skill in this repo into `~/.claude/skills`, and scaffolds the vault, skipping whatever is already in place.

Under "Needs attention": a `DIFFERS` line means the machine's global `CLAUDE.md` has drifted from `config/CLAUDE.md`. Show the user the diff and merge with them; the merged result goes in both places.

Done when the script exits 0 and every "Needs attention" line is resolved or reported to the user.

## 5. Hand over the manual steps

List only the steps still outstanding on this machine, in this order:

1. Sign in to Claude Code (`claude`, then follow the login) and to the Claude desktop app.
2. `gh auth login` for GitHub.
3. Claude in Chrome: install the "Claude" extension from the Chrome Web Store, sign in, then run `/chrome` in Claude Code.
4. Obsidian: "Open folder as vault" on the vault path from `config/claude.json`. If the user syncs their vault (Obsidian Sync, iCloud, OneDrive), set up sync into that path before adding notes.
5. Optional, for running several Claude sessions side by side: Herdr from https://herdr.dev (its own installer; macOS needs Apple silicon).

Done when the user has the list.

## 6. Verify

Run and report each as pass or fail:

- `git --version`, `gh --version`, `node -v`, `uv --version`, `claude --version`
- `claude mcp list` shows every server in `config/claude.json` as connected
- `claude plugin list` shows every plugin in `config/claude.json` as enabled
- every skill folder in this repo is present in `~/.claude/skills`

Done when every check passes, or each failure is reported with its cause and next step.
