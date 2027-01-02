# Data-app skills (mosaic)

A non-guidance skill is **data-app-backed** when its output is also browsable as a live tile on `mosaic`. Detection is structural: the skill contains `webapp/app.json` (never a separate `kind`).

## 1. Ask & specify before building

Before adding `webapp/`, confirm these with the user — do not infer from other skills:
1. **Dashboard vs file/CLI**: does this need a live mosaic tile, or is a file/CLI summary enough? Only add `webapp/` on explicit yes.
2. **Page width (decided by app intent — never default blindly to a narrow column)**:
   - **Full-width** (`--page-max: 100%`) — wide tables, card boards, code diffs, split panes, multi-column dashboards.
   - **Focused** (`--page-max: 960px`–`1100px`, centered) — prose reports, narrow forms, single-column reading views.
   - **Hybrid** (`100%` outer shell + centered reading panel inside detail tabs).
3. **UI shape**: list + detail drill-down (`references/webapp-list-view.md`), single-page card board (`references/webapp-card-board.md`), or custom (mosaic imposes zero rendering framework).
4. **App spec (what the skill contains)**:
   - **Data schema**: fields written to `${MOSAIC_DATA_HOME:-~/.local/share/mosaic/data}/<id>/` — document in `<skill>/references/schema.md` (`"schema": 1`, `manifest.json`, and per-item file shape).
   - **Views & interactions**: columns/sections/tabs, search/filter controls, and whether browser `DELETE` is wanted.

## 2. What a data-app skill contains

```
<skill>/
├── SKILL.md                   # resources (webapp/app.json, references/schema.md),
│                              # Artifact creation flow, Deliver URL, summary projection, Steady state
├── references/
│   └── schema.md              # versioned JSON contract ("schema": 1) for manifest + item files
├── scripts/                   # writes to $DATA_DIR, validates schema, rebuilds manifest, prints summary
├── fixtures/                  # optional: offline sample inputs when skill calls external CLIs/APIs
└── webapp/
    ├── app.json               # required: {id, name, description, version, entry}
    └── static/                # required: served at /mosaic/apps/<id>/...
        ├── index.html         # default entry
        ├── js/app.js
        └── css/style.css
```

- **`app.json` required fields**: `id` (kebab-case, **must equal skill directory name**), `name`, `description` (shown on tile), `version` (SemVer), `entry` (relative under `static/`, default `index.html`).
- **Mandatory home link**: every data-app header must include a visible link back to mosaic's root dashboard:
  ```html
  <a href="/mosaic/" class="home-link">← mosaic</a>
  ```
- **Thin static view only**: plain HTML/CSS/JS; never ship a per-app backend server. Prefer a static `index.html` template whose JS calls `fetch("data/...")` over scripts that generate raw HTML strings.
- **No `webapp/data/` directory**: never store or commit runtime data inside `webapp/`.

## 3. Artifact creation flow & data-home contract

Every data-app skill creates mosaic-viewable artifacts in **4 ordered steps**:

1. **Produce data**: script computes deterministic output directly, or agent writes staging JSON for judgment-heavy content and hands the path to the script.
2. **Validate & write item atomically**:
   - Target root: `DATA_DIR="${MOSAIC_DATA_HOME:-$HOME/.local/share/mosaic/data}/<id>"` (`mkdir -p "$DATA_DIR/items"` defensively — never assume mosaic is installed or running).
   - Validate item ID as URL/filename-safe slug (`^[a-z0-9][a-z0-9_-]*$`) and validate JSON against `references/schema.md` (`"schema": 1`).
   - Write via temp file + `mv` to `"$DATA_DIR/items/<item-id>.json"` (or `"$DATA_DIR/<item-id>/"`) so crashes never leave partial JSON.
3. **Rebuild `manifest.json` last**:
   - Scan files currently on disk in `"$DATA_DIR/items/"` and atomically write `"$DATA_DIR/manifest.json"` — this automatically drops items previously deleted via mosaic `DELETE`.
   - Recommended entry shape: `{id, generated_at, schema_version, tier: "hot"|"cold"}` plus lightweight list summary fields.
4. **Emit summary projection + handle**: print one compact line per item + `<artifact>: $DATA_DIR/manifest.json` to `stdout`, then deliver `http://localhost:47500/mosaic/apps/<id>/`.

### Gotchas to enforce in every data-app skill

- **Relative URLs + no stale browser cache**: in `webapp/static/`, always use relative paths with **no leading slash** (`fetch("data/manifest.json", { cache: "no-store" })`, `css/style.css`) — a leading `/data/...` 404s, and browser caching hides freshly written/deleted items. Only the home link is absolute (`/mosaic/`).
- **Lazy per-item loading**: list views fetch only `data/manifest.json`; detail views lazily fetch per-item/chunk files on demand.
- **Persistent browser `DELETE`**: mosaic has `GET` and `DELETE` only (no `PUT`/`POST`). Store **one deletable file/dir per item** and skip `404`s on load — monolithic JSON cannot persist partial browser deletes.
- **Read-only modes never touch `DATA_DIR`**: mosaic's freshness LED uses file `mtime` in `DATA_DIR`; commands like `summary` or `list` must never write or touch files there.
- **Backup boundary**: only `~/.local/share/mosaic/data/` is synced (`rclone`); `~/.local/share/mosaic/apps/` is machine-local symlinks only.

## 4. Onboarding & delivery

- `do-stow.sh` **automatically onboards** every active skill containing `webapp/app.json` by symlinking `<skill>/webapp` → `~/.local/share/mosaic/apps/<id>` and pruning stale/moved/deprecated links.
- No per-skill onboarding config flag or `<skill>/webapp/data` symlink is needed (mosaic serves `DATA_HOME/<id>` directly).
- Skills never reference mosaic's install path or `do-stow.sh` at runtime. In `SKILL.md`'s `## Deliver` section, give the user `http://localhost:47500/mosaic/apps/<id>/` and refer to the `mosaic` skill if the host is not running.

## 5. Steady-state boundary (must be in the skill's `SKILL.md`)

Once `webapp/` exists, **routine invocations only run the generation script and write data to `~/.local/share/mosaic/data/<id>/`**. Mosaic serves new files immediately with no publish step.

- Do **not** edit `webapp/app.json`, `webapp/static/`, or script logic during a routine run unless explicitly asked. If a routine run surfaces a rendering or script bug, report it as a suggestion — never fold fixes silently into the data run.
- `scaffold.sh --webapp` adds this block automatically; for migrations, add it to `SKILL.md`:

```markdown
## Steady state (mosaic)

Once `webapp/` is deployed via `do-stow.sh`, routine invocations write data directly to
`~/.local/share/mosaic/data/<id>/`; mosaic serves it immediately with no publish step.
Do not modify `webapp/` or script logic during routine runs unless explicitly asked.
```

## 6. Mosaic host contract (3 generic routes only)

- `GET /mosaic/apps/<id>/{path}` — static passthrough from `webapp/static/`.
- `GET /mosaic/apps/<id>/data/{path}` — data passthrough from `~/.local/share/mosaic/data/<id>/`.
- `DELETE /mosaic/apps/<id>/data/{path}` — deletes one file or sub-directory under `data/<id>/`; refuses deleting `data/<id>/` root (`400`).

- `/mosaic/` root stays read-only; delete controls live only inside each app's own UI (shared card-grid convention: circular button in top-right corner).
- Bulk delete has no dedicated endpoint — compose parallel `DELETE` calls client-side with `Promise.allSettled()`.
- Never add per-app backend routes to mosaic.
- Optional E2E tests: follow `$TOOLS_PATH/mosaic/tests/` (copy fixture to temp dir → onboard → assert → unboard).
