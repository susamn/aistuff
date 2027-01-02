# SVG diagrams in the vault

Three rules that are invisible until a diagram looks wrong, then the layout
conventions, then what `svgcheck.py` cannot see.

## Every tag on one line, and no blank lines in the block

`svg` is not a recognised block-level tag, so it opens a **type-7 HTML block**.
That requires a *complete* opening tag on a single line, and the block then ends at
the first blank line. Break either rule and the block never opens, or closes early:
the rest is parsed as Markdown and the diagram renders as nothing.

Two rules follow, and the first is the one that actually bites:

- **The whole `<svg …>` opening tag goes on one line**, however long the
  `aria-label` makes it. An attribute wrapped onto a continuation line is enough to
  kill it. Collapse inner tags too — cheap, and it removes the whole class of bug.
- **No blank lines between `<svg>` and `</svg>`.** Indentation is fine.

- **A blank line before `<svg>` and after `</svg>`**, and `<svg` unindented at
  column 0. Without the leading blank line the tag is a lazy continuation of the
  paragraph above, not a new block. This one is easy to introduce when replacing a
  fenced block, because a fence is legal directly under a prose line and an HTML
  block is not.

`svgcheck.py` enforces all of this before it looks at any geometry, so a diagram
that cannot render fails the check rather than passing it.

The trap is that it looks fine while you work: Live Preview renders through
CodeMirror and tolerates both, so the diagram shows in edit mode and vanishes in
reading view. Verified by bisection — a diagram identical but for a two-line opening
tag was the only variant of eight that failed to render.

## Obsidian strips `<style>` — use dual-theme presentation colors

CSS classes and `var(--…)` are removed silently. They take `font-size` and
`text-anchor` with them, so every label falls back to 16px anchored left and
spills out of its box — the diagram looks broken in a way the source does not.

Put all styling in **presentation attributes**. Because the vault is
`theme: system` (flipping between `#ffffff` light and `#121212` dark), keep
**body text** and **neutral scaffolding** in `currentColor`, and color semantic
roles and recurring parameters using this dual-theme mid-tone palette (every hex
is verified ≥ 3.6:1 contrast on both light and dark backgrounds):

| Color | Hex | Semantic role |
| --- | --- | --- |
| Blue | `#2f6feb` | Inputs, prompts, data, queries (`x`, `X`, `Q`) |
| Emerald | `#059669` | Active, fast, on-chip, accepted, or positive path (SRAM, compute-bound, `π_θ`, accept) |
| Amber | `#c96a07` | Frozen, cached, reference, memory tier, or secondary model (HBM, KV cache, `π_ref`, draft `q`) |
| Violet | `#8b5cf6` | Outputs, aggregations, syncs, or target models (`All-Reduce`, `O`, target `p`) |
| Rose | `#e11d48` | Bottlenecks, penalties, rejections, or warnings (HBM stall, KL/clipping, rollback) |
| Cyan | `#0891b2` | Intermediate transforms, keys/values, or auxiliary state (`K`, `V`, tiles, running stats) |

### Applying color sensibly

- **Keep box labels in `currentColor`** so primary text maintains >11:1 contrast
  over tinted fills in both themes (`fill-opacity="0.65"` at `font-size="11"`
  for muted second lines).
- **Tint boxes lightly, stroke clearly:** `fill="<hex>" fill-opacity="0.12"`
  with `stroke="<hex>" stroke-opacity="0.78" stroke-width="1.2"`. Neutral or
  structural boxes can stay `currentColor` (`fill-opacity="0.06"`,
  `stroke-opacity="0.28"`).
- **Keep connectors neutral by default** (`stroke="currentColor" stroke-opacity="0.48"`).
  Color a connector and its `<marker>` only when the edge carries a specific
  colored parameter or semantic branch (for example, emerald accept vs. rose
  reject).
- **Show restraint:** Use **2–4 hues** per diagram so color encodes meaning
  rather than rainbow decoration. Always pair color with shape or text
  (`stroke-dasharray="4 3"`, labels) — never color alone.

### Selective inline highlighting & same-term consistency

Keep ordinary prose words (`Tools`, `Prompt`, `Result`, `Miss`, `Input`,
`Output`, `Step`) in plain `currentColor` — box tints already communicate node
roles, and coloring everyday words inside labels or captions creates visual
confetti.

Use inline `<tspan fill="<hex>" font-weight="600">` **selectively**, only for:

- **Mathematical symbols, parameters, or equation terms** tracked across boxes
  or steps (`Y_t`, `Q`, `K`, `V`, `π_θ`, `W_1`, `m_t`, `p(x)`).
- **Specific named mechanisms or acronyms** being contrasted (`GQA`, `LoRA`,
  `MCP`, `HBM`, `SRAM`).
- **A single standout data point** worth spotlighting (e.g., `~10×`, `4.8 TB/s`,
  `O(T)`).

Whenever one of those selective terms or parameters appears in multiple places,
assign it **one hex** from the palette and reuse that exact hex everywhere it
occurs (boxes, connectors, `<tspan>` spans, and across diagrams in the same
note or series). Inside muted groups (`fill-opacity="0.65"`), add
`fill-opacity="1"` on the `<tspan>` so it stays crisp in dark mode, and keep
the whole `<text>…</text>` on one line.

`svgcheck.py` parses `<tspan>` labels for box fit and fails if the same `<tspan>`
token uses two different `fill` colors within a diagram or across diagrams in
the same note.

```svg
<g fill="none" stroke="currentColor" stroke-opacity="0.48" stroke-width="1.4" marker-end="url(#x-arrow)"> … neutral connectors … </g>
<rect x="10" y="24" width="175" height="44" rx="6" fill="#059669" fill-opacity="0.12" stroke="#059669" stroke-opacity="0.78" stroke-width="1.2"/>
<g fill="currentColor" font-family="monospace" font-size="13" text-anchor="middle"><text x="97.5" y="42">Update <tspan fill="#059669" font-weight="600">π_θ</tspan> on <tspan fill="#2f6feb" font-weight="600">y_t</tspan></text></g>
```

## One viewBox width for every diagram

Always `viewBox="0 0 760 H"`, whatever the diagram contains.

`width="100%"` scales the viewBox to the pane, so a **narrower viewBox renders
bigger**. Sizing each viewBox to hug its own content — which feels tidy — made
diagrams differ in rendered size by up to 2x from note to note. Keep 760, leave
content left-aligned at the text margin, and let a small diagram look small.

Raising 760 shrinks every diagram proportionally; it is the single size knob.

## Layout conventions

- Rows of boxes, `height="34"` (44–46 when a box carries a muted second line).
- Vertical gap of ~34px between rows, so connectors have room to route.
- Label baseline sits at box centre + 4.5; two-line boxes use centre ±8.
- Box width ≈ `len(label) × font-size × 0.6 + 24` padding.
- Connectors are `<path>` with orthogonal `H`/`V` segments only, routed through
  the gaps between rows, never across a box.
- When a flow exceeds the width, wrap to the next row and re-enter at that row's
  **leftmost** box.
- One shared `<marker>` per diagram in `<defs>`, with a unique id per diagram.
- A caption deliberately outside any box gets `data-role="section"`, which
  exempts it from the "label outside every box" warning.
- Prefer showing a relationship as a connector over narrating it in a caption; a
  dashed connector reads well for a link that is weak, deferred or broken.

## What `svgcheck.py` cannot see

A PASS is bounded by these. None is hypothetical; each is a real gap.

- **Straight segments only** (`M`/`L`/`H`/`V`). Curves are not understood, so a
  curved connector's crossing check is meaningless.
- **`transform` is ignored.** Coordinates are read literally. Wrapping content in
  `<g transform="translate(…)">` silently invalidates every check — this is why
  diagrams stay left-aligned rather than being centred with a transform.
- **Label width is estimated** at 0.6em per character, monospace only, and only
  horizontally. Nothing checks vertical overflow.
- **Boxes are matched to connectors by label text.** Two boxes sharing a label
  excuse each other from the crossing check.
- **7px endpoint tolerance** — a connector stopping just short still passes.
- **Cross-diagram scope is limited.** It checks `<tspan>` parameter color
  consistency across diagrams in one note, but cannot judge whether box fill
  roles or viewBox choices stay visually consistent across notes.

Run `render` as the first argument to rasterize light and dark PNGs when the
geometry passes — especially after introducing a new color layout — so you can
eyeball contrast in both themes.
