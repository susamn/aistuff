# Adaptation Checklist for Imported Skills

Import-specific steps only. Defer schema/lifecycle rules to `skill-anatomy-and-lifecycle`, env/tool rules to `skill-creator/references/house-conventions.md`, script rules to `skill-creator/references/script-contract.md`, and mosaic rules to `skill-creator/references/data-app-skills.md`.

## Conversion steps

1. **Frontmatter & sections**: convert frontmatter and headings to match `skill-anatomy-and-lifecycle`; verify `name` is kebab-case and unique across active buckets.
2. **Strip foreign paths & primitives**: replace hardcoded home/repo paths with `<SKILL_PATH>` or env vars (`house-conventions.md`), and remove agent-specific tool names from `tools:`.
3. **Preserve 100% of logic on split**: if the imported `SKILL.md` exceeds 200 lines, move whole topics verbatim into `references/<topic>.md` and link them in `## Read next` — do not summarize away or drop rules.
4. **Adapt scripts**: bring any imported scripts into compliance with `script-contract.md` and `chmod +x` all `.sh` files.
5. **Mosaic tile (if chosen)**: follow `data-app-skills.md` (`webapp/app.json`, `~/.local/share/mosaic/data/<id>/`, onboard via `$TOOLS_PATH/mosaic/scripts/onboard.sh`).
6. **Finalize**: place in `<category>/<skill-name>/`, run `skill-manager.sh timeline` and `skill-manager.sh audit <skill-name>` (must exit `0`), then deploy/commit via `dotfiles-management`.
