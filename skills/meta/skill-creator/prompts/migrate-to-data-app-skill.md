# Migrate an Existing Skill to a Data-App Skill — Prompt Template

Use in a fresh session when adding a mosaic dashboard tile to an existing scripted skill. Keep existing generation logic intact — only redirect output to `~/.local/share/mosaic/data/<id>/` and add `webapp/`.

## Prompts

- "Migrate `<skill-name>` to a data-app skill on mosaic."
- "Add a mosaic dashboard to `<skill-name>` alongside what it already produces."

## Reusable template

```
Load `skill-creator` and read `references/data-app-skills.md` before starting.
Migrate `<skill-name>` (in `<bucket>/<skill-name>/`) to a data-app skill on mosaic.

## Current behavior
- Scripts & outputs: <what scripts compute and where they currently write>
- Current rendering: <report file, CLI summary, or none>
- Keep unchanged: <generation logic that must not be rewritten>

## Decisions to ask before coding
1. Page width by app intent: Full-width (`100%`), Focused (`960–1100px`), or Hybrid?
2. UI shape: list-with-detail, card board, or custom?
3. Keep any existing standalone report export in parallel, or replace it?

## Contract & validation
- Write data directly to `~/.local/share/mosaic/data/<skill-name>/` (`mkdir -p` defensively).
- Add `webapp/app.json` (`id == <skill-name>`) + `webapp/static/` with `<a href="/mosaic/" class="home-link">← mosaic</a>`.
- Add the `Steady state` boundary to `<skill-name>/SKILL.md` (routine runs write data only; never touch `webapp/`).
- Run `skill-manager.sh timeline` and `skill-manager.sh audit <skill-name>` (must exit `0`).
- Deploy via `do-stow.sh` (auto-onboards `webapp/` to `~/.local/share/mosaic/apps/<skill-name>`).
```
