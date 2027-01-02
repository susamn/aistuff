# House conventions

Machine- and environment-specific conventions that skills must follow. Schema, lifecycle, and config rules live in `skill-anatomy-and-lifecycle`; deployment/stow lives in `dotfiles-management`.

## Paths: environment variables, never literals

Use exported environment variables — never hardcode their expansions or `/home/<user>`:

| variable | contents |
|---|---|
| `$WORKSPACE_PATH` | root holding scripts, tools, services, install, sdk |
| `$SCRIPTS_PATH` | shared scripts |
| `$TOOLS_PATH` | shared tools |
| `$SERVICES_PATH` / `$INSTALL_PATH` / `$SDK_PATH` | services, installers, SDKs |
| `$M2_HOME` | Maven local repository |
| `$GOPATH` · `$CARGO_HOME` · `$NPM_CONFIG_CACHE` · `$PIP_CACHE_DIR` | language caches |

- **Never bypass shared caches**: e.g. `./mvnw -Dmaven.repo.local="$M2_HOME" <goals>`.
- **Skill-local before global**: use `<SKILL_PATH>/scripts/...` for skill-owned code; use `$SCRIPTS_PATH` / `$TOOLS_PATH` only for genuinely shared utilities.

## `tools:` lists binaries, not agent primitives

Skills deploy to multiple agents (claude, codex, gemini, cursor, copilot). List real executables (`bash`, `git`, `jq`, `python3`, `ffmpeg`, `gh`, `stow`) — never agent-specific tool names (`read_file`, `write_to_file`, `run_command`). Describe file operations in capability terms.

## New standalone tools belong in `$TOOLS_PATH`

1. Create at `$TOOLS_PATH/<tool-name>/`.
2. Add a guarded alias in `workspace/.aliases.sh`:
   ```bash
   if [ -d "$TOOLS_PATH/<tool-name>" ]; then
     alias <alias>="$TOOLS_PATH/<tool-name>/<tool-name>.sh"
   fi
   ```
3. Document the alias in `workspace/.alias_descriptions`.
4. Tell the user the path and note it can be added as a git submodule.

## Rclone sync profiles

Store rclone sync configs in `~/dotfiles/.config/rclone-sync-profiles/<name>.conf` (stowed to `~/.config/`). Declare `REMOTE`, `REMOTE_PATH`, `LOCAL_PATH`, `SYNC_TYPE`, `DIRECTION`, `SCHEDULE`, and `RCLONE_OPTS`. Attach systemd units to `personal-services.target`.

## Reuse before writing

Check `$SCRIPTS_PATH` and `$TOOLS_PATH` before writing a new helper — extend existing utilities instead of duplicating them.
