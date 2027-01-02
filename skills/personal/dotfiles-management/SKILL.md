---
name: dotfiles-management
description: Manage the dotfiles repository, stow packages, and configure agent skills. Use when adding a skill, modifying the stow setup, or working inside ~/dotfiles.
version: 3.2.0
kind: guidance
triggers:
  - "manage dotfiles"
  - "modify stow setup"
  - "work inside dotfiles"
  - "deploy skills"
intent: system
guardrails:
  - Do not stow the workspace/aistuff/ directory.
  - Do not use absolute paths when environment variables are available.
  - Document any new shell aliases in workspace/.alias_descriptions.
resources:
  - ~/dotfiles/do-stow.sh          # repo root, not skill-relative
  - ~/dotfiles/do-unstow.sh
  - ~/dotfiles/workspace/aistuff/skills/AGENTS-TEMPLATE.md
  - <SKILL_PATH>/references/service-installation.md
  - <SKILL_PATH>/references/linux-system-manager-development.md
  - <SKILL_PATH>/references/personal-systemd-services.md
  - <SKILL_PATH>/references/music-sync-and-mpd.md
tools:
  - bash
  - stow
  - git
depends_on:
  - skill-anatomy-and-lifecycle
created_at: 2026-05-30
updated_at: 2027-01-02
---
# Dotfiles management

> **Only relevant when you are explicitly helping the user manage their dotfiles**
> (i.e. the user has asked you to deploy skills, modify the stow setup, or work inside
> `~/dotfiles/`). If you are helping with any other task, ignore this section.

### Repository layout

```
~/dotfiles/
├── .config/            # app configs (Hyprland, kitty, nvim, waybar, rofi, …)
├── workspace/          # scripts, tools, sdk, services (stowed to ~/workspace/)
│   ├── aistuff/            # git submodule — agent assets, NOT stowed to ~
│   │   ├── mcp/                # MCP server definitions, synced by workspace/scripts/agm.sh
│   │   └── skills/             # canonical skills
│   │       ├── .agents             # agent deployment config (4 columns, see below)
│   │       ├── AGENTS-TEMPLATE.md  # source of every agent's instruction file
│   │       ├── TIMELINE.yaml       # auto-generated skill index (never edit by hand)
│   │       └── <category>/<skill-name>/
│   │           └── SKILL.md
├── stow-ignores/       # per-machine ignore profiles selected by do-stow.sh
├── .stow-local-ignore  # stow's ignore list (REPLACES stow's built-in defaults)
├── do-stow.sh          # stow + regenerate TIMELINE + deploy skills + instructions + sync mcp
├── do-unstow.sh        # reverse of do-stow.sh
└── onboard.sh          # first-run machine bootstrap
```

`workspace/aistuff/` is excluded from stow via `^workspace/aistuff$` in `.stow-local-ignore`, so
neither the skills submodule nor the MCP definitions land in `~`.
`do-stow.sh` then does three things beyond stowing:

1. **Skills & index** — regenerates `TIMELINE.yaml` via `skill-manager.sh timeline`,
   prunes managed stale symlinks in each agent's skills dir, flattens every active
   bucket (`engineering`, `productivity`, `meta`, `misc`, `personal`, `in-progress`)
   as symlinks into every agent's skills path, and symlinks `TIMELINE.yaml` alongside
   them so agents never touch `~/dotfiles/` paths at runtime. Fails fast on duplicate
   skill names across buckets.
2. **Instructions** — *generates* each agent's instruction file from
   `workspace/aistuff/skills/AGENTS-TEMPLATE.md`, substituting `{{AGENT_SKILLS_PATH}}` and
   `{{INSTRUCTION_PATH}}`. These are **real files, not symlinks, and they are
   overwritten on every run.** Never edit `~/.claude/CLAUDE.md` or `~/.gemini/GEMINI.md`
   directly — edit `AGENTS-TEMPLATE.md` instead.
3. **MCP** — runs `workspace/scripts/agm.sh sync`, which merges
   `workspace/aistuff/mcp/mcp-servers.json` into each agent's MCP config.

### Pausing vs retiring a skill

See `skill-anatomy-and-lifecycle` for bucket/pause/retire conventions and the canonical `SKILL.md` schema. After renaming or moving a skill, re-run `./do-stow.sh`.

### Stow commands

```bash
./do-stow.sh          # full setup
./do-unstow.sh        # full teardown
stow -vt ~ .          # manual stow (.stow-local-ignore handles exclusions)
stow -Dvt ~ .         # manual unstow
stow -vt ~ . --adopt  # resolve conflicts
```

### Adding a new agent

Edit `workspace/aistuff/skills/.agents` — four whitespace-separated columns, `-` meaning "none":

| column | meaning |
|---|---|
| `name` | agent identifier |
| `skills_path` | where skill symlinks are deployed |
| `instruction_symlink` | absolute path of the generated instruction file |
| `mcp_config_path` | absolute path for the synced MCP servers JSON |

```
gemini   ~/.gemini/skills   ~/.gemini/GEMINI.md   ~/.gemini/mcp.json
cursor   ~/.cursor/rules    -                     ~/.cursor/mcp.json
```

Then run `./do-stow.sh`. Because `workspace/aistuff` is a submodule, committing is
two steps: commit changes inside `~/dotfiles/workspace/aistuff`, then
`git add workspace/aistuff` in `~/dotfiles` to bump the submodule pointer.

### Services

`linux-system-manager` is an in-tree tool at `$TOOLS_PATH/linux-system-manager`
(absorbed from its standalone repo; history on the `lsm-history/*` branches).
Unit files and engines live in `$SERVICES_PATH`, not inside the tool. Install and
inspect them from `asm` → Section 5: **54** shows what is installed, **55**
installs or updates. Never hand-write per-profile unit files — an rclone sync
needs only a profile, since the profile name is the systemd instance.

Changing the tool itself (menu capability, new distro, installer) — read
`references/linux-system-manager-development.md`, which points at the tool's own
maintainer guide at `$TOOLS_PATH/linux-system-manager/SKILL.md`.

Membership in `personal-services.target` is declared by each unit's own
`[Install]` section, not by the target, and `systemctl enable` writes that link
whether or not the target exists. The failure modes here are silent: systemd
accepts the broken configuration and runs nothing.

### Music sync and MPD

Tracks and playlists arrive by **different mechanisms**. Audio is an rclone sync
from Drive on a timer. Playlists and lyrics are the `music-metadata` **git** repo,
pulled by hand — do not add a systemd unit to automate that pull: the SSH key is
passphrase-protected, so it has no way to authenticate and would fail every run.

`~/.config/mpd/mpd.conf` is **generated**, not stowed — `mpdc configure` rebuilds
it from the version-controlled `mpd.conf.bak` template, taking `music_directory`
from the tracks profile's `LOCAL_PATH` and `playlist_directory` from a path it
asks for. Direct edits to `mpd.conf` are silently discarded. The template ships
`playlist_directory "@PLAYLIST_DIR@"`, a placeholder rather than a real path, so
an unconfigured `mpd.conf` fails loudly instead of pointing MPD somewhere nobody
chose.

Read `references/music-sync-and-mpd.md` before editing a sync profile, moving the
library, retiring a sync, or debugging a sync that ran but changed nothing.

### Read next

| file | when |
|---|---|
| `references/service-installation.md` | installing on a new machine, adding a sync or service, what lands where |
| `references/linux-system-manager-development.md` | changing the tool: menu items, new distro, installer, the traps that have bitten |
| `references/personal-systemd-services.md` | `personal-services.target`, scope semantics, debugging a unit that "enabled fine" but never runs |
| `references/music-sync-and-mpd.md` | rclone sync profiles, `mpd.conf` generation, music library paths |
