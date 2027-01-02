# Create a New Data-App Skill — Example Prompts

For a brand-new non-guidance skill with a live mosaic dashboard from day one. Load `skill-creator` first — it reads `references/data-app-skills.md` and asks for page width (`Full-width | Focused | Hybrid`) and UI shape before scaffolding.

- "Create a new skill that tracks `<X>` and shows it on mosaic (full-width)."
- "Scaffold a data-app skill called `<name>` in `<bucket>` with `--kind data --webapp`."
- "I want a live full-width mosaic card board for `<idea>`."
- "Add a `webapp/` to the existing `<skill-name>` skill so it shows up on mosaic."

Scaffold command (refuses `--kind guidance`):

```bash
<SKILL_PATH>/scripts/scaffold.sh <name> --category <bucket> --kind <kind> --webapp
```

Then follow `references/data-app-skills.md`:
- Generation script writes directly to `~/.local/share/mosaic/data/<name>/`.
- `webapp/static/` renders it using the chosen page width (`--page-max`) and includes `<a href="/mosaic/" class="home-link">← mosaic</a>`.
- `do-stow.sh` automatically onboards `webapp/` into `~/.local/share/mosaic/apps/<name>` on deploy.
- Keep the scaffolded `Steady state` section in `SKILL.md` so future routine runs only write data.
