---
name: mosaic
description: Operate, inspect, and debug the local mosaic dashboard host that serves data-app skill webapps. Use when starting, stopping, checking status, opening the mosaic dashboard, inspecting onboarded apps/data, or debugging missing tiles and 404s.
version: 1.0.0
kind: guidance
intent:
  - system
  - debug
triggers:
  - "start mosaic"
  - "stop mosaic"
  - "mosaic status"
  - "open mosaic dashboard"
  - "why is my app missing on mosaic"
  - "debug mosaic"
guardrails:
  - Never delete an entire app's data directory under ~/.local/share/mosaic/data/<id>/ without explicit user confirmation.
  - Never sync ~/.local/share/mosaic/apps/ across machines — it holds machine-local symlinks only; sync ~/.local/share/mosaic/data/ instead.
  - Never add per-app backend routes to mosaic; app behavior belongs in the app's own static JS.
resources:
  - $TOOLS_PATH/mosaic/quick-start.sh
  - $TOOLS_PATH/mosaic/SKILL.md
tools:
  - bash
  - curl
  - systemctl
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Mosaic

Operate and troubleshoot the local `mosaic` host (`http://localhost:47500/mosaic/`), which serves static webapps and JSON data produced by data-app skills.

## Inputs / Prerequisites

- Host repo: `$TOOLS_PATH/mosaic/` (`quick-start.sh`, `services/mosaic.service`).
- Runtime dirs (auto-created on startup):
  - `~/.local/share/mosaic/apps/<id>` — symlinks to each onboarded `<skill>/webapp` (managed by `do-stow.sh`).
  - `~/.local/share/mosaic/data/<id>/` — persistent data files written by data-app skills (rclone target).
- Logs & PID: `~/.config/mosaic/mosaic.log`, `~/.config/mosaic/mosaic.pid`.

## Rules

- Mosaic has 3 generic routes only: `GET /mosaic/apps/<id>/{path}`, `GET /mosaic/apps/<id>/data/{path}`, `DELETE /mosaic/apps/<id>/data/{path}`.
- No restart is required after onboarding/detaching an app — `/mosaic/` globs `apps/*/app.json` live on every request.
- Building a new data-app skill belongs to `skill-creator` (`references/data-app-skills.md`).
- Modifying mosaic's backend/UI/tests belongs to `$TOOLS_PATH/mosaic/SKILL.md`.

## Actions

1. **Start / stop / restart / status / logs**
   - Ad-hoc process:
     ```bash
     $TOOLS_PATH/mosaic/quick-start.sh status|start|stop|restart|logs
     ```
   - Systemd user service (if enabled):
     ```bash
     systemctl --user status|start|stop|restart mosaic.service
     ```
2. **Verify host health**
   ```bash
   curl -s http://localhost:47500/mosaic/health
   ```
   Expected: `{"status":"ok","apps":<count>}`.
3. **Inspect onboarded apps & data**
   - List app symlinks and verify none are dangling:
     ```bash
     ls -la ~/.local/share/mosaic/apps/
     ```
   - List stored data per app:
     ```bash
     ls -la ~/.local/share/mosaic/data/
     ```
4. **Debug common issues**
   - **Tile missing on `/mosaic/`**: check symlink target exists, `webapp/app.json` is valid JSON, and `app.json.id` matches the symlink name. Re-run `do-stow.sh` to refresh skill symlinks.
   - **404 on `data/...`**: verify the skill wrote files to `~/.local/share/mosaic/data/<id>/` (relative path must match what the app's JS fetches).
   - **Port conflict**: override with `PORT=<port> $TOOLS_PATH/mosaic/quick-start.sh start`.

## Validation

- `GET http://localhost:47500/mosaic/health` returns `200` with expected app count.
- `ls -la ~/.local/share/mosaic/apps/` shows valid (non-dangling) symlinks for every active data-app skill.
