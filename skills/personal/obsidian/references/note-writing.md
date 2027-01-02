# Creating & Structuring Notes in Galaxy

Reference guide for creating new notes or cleaning up imported notes (e.g., from NotebookLM) in the **Galaxy** vault. Follow this alongside the core rules in `SKILL.md`.

## 1. Workflow (Before Writing or Editing)

1. **Check placement:** Confirm where the new note belongs (`Learn/<Topic>/...`) before creating it.
2. **Read related notes first:** Check existing notes in the topic (especially `Prev:` and `Next:` neighbors in a series) so tone, terminology, scope boundaries, and `[[wikilinks]]` fit organically.
3. **Fact-check first:** Verify technical claims, formulas, and definitions; flag any errors, missing nuance, or source hallucinations.
4. **Advise before editing:** Present the proposed location, frontmatter, structure, and links to the user and wait for confirmation before creating or modifying files.
5. **Plain-prose pass before finishing:** Re-read every prose paragraph and bullet; split any sentence over ~25 words or chaining 3+ clauses into short *rule → contrast → consequence* sentences.

## 2. Frontmatter & Series Consistency

Every note must include the mandatory properties:
- `tracked?`, `pinned?`, `created`, `updated`, `progress` (`New` / `In-Progress` / `Finished`), `tags` (from `references/tags.md`; may be empty).

For notes in a sequential course or reading series:
- Include `series`, `series-chapter`, `sequence`, `series-url`, and `series-chapter-url`. The series name is a property, never a tag.
- Link `Prev:` and `Next:` notes in the `Related:` line for sequential reading.
- Keep standalone or branched concept sub-notes **out** of `sequence` unless the user asks to insert them.
- **Respect series boundaries:** When a note sits before a deeper `Next:` note, keep the earlier note focused on intuition and prerequisites and hand off the heavier machinery instead of duplicating the next note's formulas.

## 3. Information Flow & Elemental Clarity

Write so a reader with less background can follow naturally from start to finish without hitting walls of jargon or out-of-order formulas.

- **Cause → effect ordering (problem before tool/solution):** Sequence sections so each answers the question left open by the previous one: *plain intuition → concrete example → formal tool right where it is used → why the naive method breaks → guardrails/fixes*. Never introduce a math refresher, helper model, or mitigation before the reader has felt the problem it solves.
- **Concrete → abstract (one running example first):** Open in plain English before dropping symbols. For multi-part frameworks, walk **one small concrete example** end-to-end first, then use a short summary table as a recap — not as the primary explanation.
- **Elemental math & notation hygiene:**
  - Read dense symbols aloud in one plain-English line on first use (for example, what an expectation $\mathbb{E}_{y \sim \pi_\theta}$ means operationally), and state *why* a transform matters (for example, why $\log$ turns $\prod$ into $\sum$).
  - Back tricky claims (like variance reduction or unbiased baselines) with a 1-line numeric example or intuition rather than a bare identity.
  - Introduce any calculus or algebra identity immediately before the derivation that uses it, and show key intermediate steps instead of jumping across them.
  - Never overload one symbol with two meanings in the same note (for example, using $t$ for both optimizer step and token index).
- **Jargon discipline:** Expand acronyms on first use. Gloss necessary technical terms in a brief parenthetical, and cut side-jargon that isn't needed for the core story.
- **Stay compact (no textbook bloat):** Elemental does not mean verbose. Teach with one tight running example and 1-line plain-English glosses, then move on — avoid long analogies, narrative padding, or repeating the same point.

## 4. Note Structure, Tables & Headings

- **No title H1:** Never repeat the note filename as `# Title`. Start directly with the intro.
- **Top intro (2–4 sentences of prose):** Start with 2–4 clear sentences of plain prose defining the topic, why it matters, and what the note covers (not a `-` bullet), followed by `- Related: ...`.
- **Section intros (4–5 sentences of prose):** Start every content `##` section (excluding `## References` and brief index tables like `## Key Terms & Symbols`) with 4–5 clear, plain-English sentences that thoroughly explain the concept, why it matters, and how the passage works before any bullets, tables, or equations. Each sentence should add real understanding rather than filler; the first sentence states the idea itself and must not refer to something the reader hasn't reached yet.
- **Heading-link safety:** Avoid `:`, `#`, `|`, and `^` in `##` headings so every section supports `[[Note#Section]]` links cleanly.
- **Scannable tables:** Keep cells to 1–2 short lines of plain text. Never nest multi-paragraph explanations, bullet lists, `<br><br>`, or embedded images inside table cells — pull walkthroughs out into prose or small separate native tables.
- **Plain, direct prose (anti-compression rules):**
  - **One idea per short sentence (~20–25 words max):** Do not chain cause, mechanism, and multiple effects into one long sentence with `—` and `, ...ing, ...ing, and ...ing`. Split into 2–3 short sentences following **rule → contrast → consequence**.
  - **Keep exact technical terms/labels, use everyday verbs in the body:** Never rename standard terms or labels (`Corpus-alignment caveat`, `permutation equivariance`), but explain what happens using everyday verbs (*chops, fills up, blends, hides, breaks*) instead of stiff academic verbs (*fragments, consumes capacity, mitigates, disambiguates, incurs*).
  - **Prefer `If X, then Y` contrasts over abstract noun stacks:** Show what happens on a concrete case rather than compressing it into abstract phrasing.
  - **Golden example:**
    - *Too dense:* "Because subword vocabularies are learned from corpus statistics, a tokenizer trained mostly on English fragments non-English languages or specialized code into many short pieces—inflating $T$, consuming context window capacity faster, and raising inference latency and cost for underrepresented languages."
    - *Clean:* "A subword tokenizer learns its chunks from the text it was trained on. If it was trained mostly on English, common English words stay as single tokens while other languages or specialized code get chopped into many tiny pieces. That makes the same text take far more tokens ($T$), filling up the context window faster and making the model slower and more expensive for those languages."
- **End with `## References`:** Cite the lecture, chapter/timestamp, papers, or videos.

## 5. What to Add (Sparingly)

- **Wikilinks (`[[...]]`):** Link important concepts, preferring existing notes in the vault (search first so links resolve rather than creating accidental dead links).
- **LaTeX math:** Use `$...$` and `$$...$$` for formulas; never put markdown `**` inside `$...$`.
- **Visuals & images:** Prefer native Markdown tables for small structured examples and compact inline SVGs for loops or pipelines (following `references/svg-diagrams.md` and verifying with `python3 <SKILL_PATH>/scripts/svgcheck.py <note.md>`). Save PNG screenshots (best for plots/charts that SVG or Markdown cannot draw cleanly) in the local `attachments/` folder next to the note; default `|500` for square and `|800` for rectangular images.
- **Recall callouts:** Add **1–2 max** per note (`[!remember]`, `[!compare]`, `[!warning]`, `[!tip]`, `[!important]`, `[!example]`), top-level, with the key answer in the first 3 lines.
- **Recall questions:** Add **1–2 max** per note to the topic's `<Topic> Questions.md` (with `Source: [[Note#Section]]`), focusing on *why*, *what happens if*, or *A vs. B*.

## 6. What NOT to Add

- Do **not** repeat the note title as an `# H1` heading.
- Do **not** start the note or `##` sections with raw bullets instead of an explanatory prose intro (4–5 sentences for content sections).
- Do **not** front-load solutions, helper models, or math refreshers before motivating the problem they solve.
- Do **not** stuff paragraphs, bullet lists, or table screenshots inside Markdown table cells.
- Do **not** leave NotebookLM citation numbers (e.g., `pass12`), UI artifacts (`more_horiz`), conversational Q&A filler, or raw `<aside>` tags.
- Do **not** write questions inline inside a note, use `[!question]` callouts, or flood `<Topic> Questions.md` with trivial questions.
- Do **not** edit `.obsidian/` or treat `copilot/` as notes.
