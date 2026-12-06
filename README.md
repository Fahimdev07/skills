# Skills

My personal collection of [Claude Code](https://claude.com/claude-code) skills.

## Skills

| Skill | What it does |
| --- | --- |
| [`exam-tutor`](skills/exam-tutor/SKILL.md) | Turns a syllabus into a unit-by-unit Blueprint with time estimates and high-yield topics, then teaches one topic at a time with concept checks. |
| [`machine-setup`](skills/machine-setup/SKILL.md) | Sets up a macOS or Windows machine with my tools (Node, uv, git, gh, Obsidian, Chrome, Claude) and Claude Code config (plugins, MCP servers, global CLAUDE.md, skills, Obsidian vault). Safe to re-run. |

## Install

Clone the repo and link each skill into your Claude skills folder:

```bash
git clone https://github.com/Fahimdev07/skills.git ~/skills
mkdir -p ~/.claude/skills
ln -s ~/skills/skills/* ~/.claude/skills/
```

Then use it by typing `/exam-tutor`, or just ask Claude to help you study for an exam.

## New machine

Install git and Claude Code, clone this repo, then let `machine-setup` do the rest.

macOS:

```bash
xcode-select --install   # provides git
curl -fsSL https://claude.ai/install.sh | bash
git clone https://github.com/Fahimdev07/skills.git ~/skills
mkdir -p ~/.claude/skills && ln -s ~/skills/skills/* ~/.claude/skills/
claude "/machine-setup"
```

Windows (PowerShell):

```powershell
winget install --id Git.Git --exact
irm https://claude.ai/install.ps1 | iex
git clone https://github.com/Fahimdev07/skills.git $HOME\skills
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
Get-ChildItem "$HOME\skills\skills" -Directory | ForEach-Object { New-Item -ItemType Junction -Path "$HOME\.claude\skills\$($_.Name)" -Target $_.FullName }
claude "/machine-setup"
```

The link step makes `/machine-setup` (and every other skill here) available to Claude; a Windows junction needs no admin rights. Without Claude, run `scripts/install-packages.sh` (or `.ps1`) and then `node scripts/configure-claude.mjs` yourself.

To add a tool to every machine, edit `packages/Brewfile` and `packages/winget.json`; for Claude plugins and MCP servers, edit `config/claude.json`.

## Adding a new skill

1. Create `skills/<skill-name>/SKILL.md` with `name` and `description` frontmatter.
2. Link it: `ln -s ~/skills/skills/<skill-name> ~/.claude/skills/`
3. Add a row to the table above.

## Tips for `exam-tutor`

- **Be specific with time:** `/exam-tutor Operating Systems 6 hours` fits the plan and depth to that window.
- **Use active recall:** answer each concept check in your own words rather than "okay".
- **Ask for visuals:** if a topic feels abstract, say "Explain this using a table or a step-by-step flowchart."
- **Keep notes in Obsidian:** name your vault in `~/.claude/CLAUDE.md` (e.g. "My Obsidian vault is at `~/Vault`") and the tutor saves the Blueprint, a note per topic, and the review list there, so you can resume in a later session.

## License

[MIT](LICENSE)
