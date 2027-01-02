# Reusable single-page card board component (optional)

For data-app skills whose UI is a **single-page card board** (like Google Keep or Trello) with no sub-page drill-down. Cards default to **full-width** (`--page-max: 100%`) so the grid expands across wide monitors; change `--page-max` only if the user chooses a focused column.

## Data model (per-card files for persistent `DELETE`)

Because mosaic exposes `GET` and `DELETE` only (no `PUT`/`POST`), store **one JSON file per card** so deleting a card in the browser persists across reloads:

```
~/.local/share/mosaic/data/<id>/
├── manifest.json           # { "title": "...", "updated_at": "...", "cards": ["card-101", ...] }
└── cards/
    └── card-101.json       # one card per file
```

`cards/card-101.json`:
```json
{
  "id": "card-101",
  "title": "Database Migration Plan",
  "status": "warning",
  "tags": ["db", "v2"],
  "collapsible": true,
  "default_collapsed": false,
  "preview": "Summary of steps for upgrading PostgreSQL schema...",
  "content": "1. Backup DB\n2. Run DDL scripts\n3. Verify indices",
  "created_at": "2027-01-02"
}
```

On load, `app.js` fetches `data/manifest.json` and loads each `data/cards/<card-id>.json`, skipping any `404` (deleted card). On the next skill run, the script rebuilds `manifest.json` from the files still present in `cards/`.

## Shared CSS design tokens & board layout

```css
:root {
  --page-max: 100%; /* full-width board by default; narrow only if user chooses focused */
  --bg: #f5f4f0; --card: #ffffff; --ink: #1c1c1a; --muted: #6b6a64;
  --line: #e2e0d8; --accent: #4f5d95;
  --healthy: #2e8f63; --healthy-bg: #e2f2ea;
  --warning: #b07c1e; --warning-bg: #f8eed7;
  --critical: #bb4444; --critical-bg: #f9e4e4;
  --unknown: #8a8880; --unknown-bg: #eceae3;
}
@media (prefers-color-scheme: dark) {
  :root {
    --bg: #191917; --card: #232320; --ink: #e8e6df; --muted: #a09e95;
    --line: #3a3934; --accent: #93a1d8;
    --healthy: #5cc498; --healthy-bg: #1e3a2d;
    --warning: #ddaf54; --warning-bg: #3d3321;
    --critical: #e07a7a; --critical-bg: #422323;
    --unknown: #94928a; --unknown-bg: #2e2d29;
  }
}
* { box-sizing: border-box; margin: 0; }
body { background: var(--bg); color: var(--ink); font: 15px/1.55 system-ui, sans-serif; padding: 24px; }
.wrap { width: 100%; max-width: var(--page-max); margin: 0 auto; }

header { display: flex; align-items: baseline; gap: 14px; margin-bottom: 20px; flex-wrap: wrap; }
h1 { font-size: 21px; font-weight: 600; }
h1 span { color: var(--muted); font-weight: 400; }
.home-link { color: var(--muted); font-size: 13px; text-decoration: none; }
.home-link:hover { color: var(--accent); }

.board-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 16px; align-items: start; }
.board-card {
  background: var(--card); border: 1px solid var(--line); border-radius: 10px;
  padding: 16px 42px 16px 40px; position: relative;
  display: flex; flex-direction: column; gap: 10px; transition: border-color .15s;
}
.board-card:hover { border-color: var(--accent); }
.card-title { font-weight: 650; font-size: 16px; word-break: break-word; }
.card-meta { color: var(--muted); font-size: 12.5px; display: flex; gap: 8px; flex-wrap: wrap; }
.badge { display: inline-block; font-size: 11.5px; font-weight: 600; padding: 2px 8px; border-radius: 999px; }
.b-healthy { color: var(--healthy); background: var(--healthy-bg); }
.b-warning { color: var(--warning); background: var(--warning-bg); }
.b-critical { color: var(--critical); background: var(--critical-bg); }
.b-unknown { color: var(--unknown); background: var(--unknown-bg); }
.chip { font-size: 11px; color: var(--muted); background: var(--bg); border: 1px solid var(--line); border-radius: 999px; padding: 1px 8px; }

.card-body { font-size: 13.5px; color: var(--ink); white-space: pre-wrap; line-height: 1.5; }
.card-body.collapsed { display: none; }
.toggle-btn { background: none; border: none; color: var(--accent); font-size: 12.5px; cursor: pointer; padding: 0; text-align: left; font-weight: 500; width: fit-content; }
.toggle-btn:hover { text-decoration: underline; }

.sel-box {
  appearance: none; -webkit-appearance: none; margin: 0;
  position: absolute; top: 14px; left: 14px; width: 17px; height: 17px;
  border: 1.5px solid var(--line); border-radius: 5px; background: var(--card); cursor: pointer;
}
.sel-box:hover { border-color: var(--accent); }
.sel-box:checked { background: var(--accent); border-color: var(--accent); }
.sel-box:checked::after { content: ""; position: absolute; left: 5px; top: 1px; width: 4px; height: 8px; border: solid #fff; border-width: 0 2px 2px 0; transform: rotate(45deg); }
.del-btn {
  position: absolute; top: 10px; right: 10px; width: 22px; height: 22px;
  display: flex; align-items: center; justify-content: center; border-radius: 50%;
  border: 1px solid var(--line); background: var(--card); color: var(--muted); font-size: 14px; line-height: 1; cursor: pointer;
}
.del-btn:hover { color: var(--critical); border-color: var(--critical); }
.bulk-bar { display: flex; align-items: center; gap: 10px; margin-bottom: 16px; padding: 8px 14px; border: 1px solid var(--line); border-radius: 8px; background: var(--card); }
.bulk-bar .count { font-size: 13px; color: var(--muted); }
.bulk-bar button { font: inherit; font-size: 13px; padding: 5px 12px; border-radius: 6px; cursor: pointer; }
.bulk-delete-btn { border: 1px solid var(--critical); background: var(--critical-bg); color: var(--critical); }
.bulk-clear-btn { border: 1px solid var(--line); background: var(--bg); color: var(--ink); }
.empty { text-align: center; color: var(--muted); padding: 60px 0; }
```

## Single-page board JS (with persistent `DELETE`)

```js
"use strict";
let CARDS = [];
let SELECTED = new Set();
let COLLAPSED = new Set();
const app = document.getElementById("app");

const esc = s => String(s ?? "").replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const badge = s => s ? `<span class="badge b-${esc(s)}">${esc(s)}</span>` : "";

async function fetchJSON(path) {
  try { const r = await fetch(path, { cache: "no-store" }); return r.ok ? await r.json() : null; }
  catch { return null; }
}

async function deleteCardFile(cardId) {
  const res = await fetch(`data/cards/${encodeURIComponent(cardId)}.json`, { method: "DELETE" });
  if (!res.ok) throw new Error(`delete failed (${res.status})`);
}

async function bulkDelete(ids) {
  const results = await Promise.allSettled(ids.map(deleteCardFile));
  const ok = new Set(ids.filter((_, i) => results[i].status === "fulfilled"));
  CARDS = CARDS.filter(c => !ok.has(c.id));
  ok.forEach(id => SELECTED.delete(id));
  renderBoard();
  const failed = ids.length - ok.size;
  if (failed) alert(`${failed} of ${ids.length} card(s) could not be deleted.`);
}

function renderBoard() {
  if (!CARDS.length) {
    app.innerHTML = `<div class="empty">No cards on this board yet.</div>`;
    return;
  }
  app.innerHTML = "";

  if (SELECTED.size) {
    const bar = document.createElement("div");
    bar.className = "bulk-bar";
    bar.innerHTML = `<span class="count">${SELECTED.size} selected</span>
      <button class="bulk-delete-btn">Delete selected</button>
      <button class="bulk-clear-btn">Clear</button>`;
    bar.querySelector(".bulk-clear-btn").onclick = () => { SELECTED.clear(); renderBoard(); };
    bar.querySelector(".bulk-delete-btn").onclick = () => {
      const ids = [...SELECTED];
      if (confirm(`Delete ${ids.length} card(s)? This cannot be undone.`)) bulkDelete(ids);
    };
    app.appendChild(bar);
  }

  const grid = document.createElement("div");
  grid.className = "board-grid";

  CARDS.forEach(c => {
    const card = document.createElement("div");
    card.className = "board-card";
    const isCollapsed = COLLAPSED.has(c.id) || (c.collapsible && c.default_collapsed && !COLLAPSED.has(`exp-${c.id}`));

    card.innerHTML = `
      <input type="checkbox" class="sel-box" title="Select card" ${SELECTED.has(c.id) ? "checked" : ""}>
      <button class="del-btn" title="Delete card">&times;</button>
      <div class="card-title">${esc(c.title)}</div>
      <div class="card-meta">
        ${badge(c.status)}
        ${(c.tags || []).map(t => `<span class="chip">${esc(t)}</span>`).join("")}
        <span>${esc(c.created_at || "")}</span>
      </div>
      ${c.preview ? `<div class="card-preview">${esc(c.preview)}</div>` : ""}
      ${c.content ? `<button class="toggle-btn">${isCollapsed ? "▶ Show details" : "▼ Hide details"}</button>
        <div class="card-body ${isCollapsed ? "collapsed" : ""}">${esc(c.content)}</div>` : ""}
    `;

    const toggleBtn = card.querySelector(".toggle-btn");
    if (toggleBtn) {
      toggleBtn.onclick = () => {
        if (isCollapsed) { COLLAPSED.delete(c.id); COLLAPSED.add(`exp-${c.id}`); }
        else { COLLAPSED.add(c.id); COLLAPSED.delete(`exp-${c.id}`); }
        renderBoard();
      };
    }
    card.querySelector(".sel-box").onclick = e => {
      e.stopPropagation();
      if (e.target.checked) SELECTED.add(c.id); else SELECTED.delete(c.id);
      renderBoard();
    };
    card.querySelector(".del-btn").onclick = async e => {
      e.stopPropagation();
      if (!confirm(`Delete card "${c.title}"? This cannot be undone.`)) return;
      try {
        await deleteCardFile(c.id);
        CARDS = CARDS.filter(x => x.id !== c.id);
        SELECTED.delete(c.id);
        renderBoard();
      } catch (err) { alert(`Could not delete: ${err.message}`); }
    };
    grid.appendChild(card);
  });

  app.appendChild(grid);
}

async function loadData() {
  const manifest = await fetchJSON("data/manifest.json");
  const ids = manifest?.cards || [];
  const loaded = await Promise.all(ids.map(id => fetchJSON(`data/cards/${encodeURIComponent(id)}.json`)));
  CARDS = loaded.filter(Boolean); // skips 404s for cards deleted via DELETE
  renderBoard();
}
loadData();
```
