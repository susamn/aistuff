---
name: obsidian
description: Work with Obsidian vaults (plain Markdown notes on disk) and automate via obsidian-cli. Use when reading, creating, searching, or refactoring notes in an Obsidian vault.
version: 3.4.1
kind: hybrid
triggers:
  - "work with obsidian"
  - "notes in obsidian"
intent: notes
guardrails:
  - Do not edit `.obsidian/` workspace or plugin settings from scripts.
  - Prefer `obsidian-cli move` over `mv` — it rewrites wikilinks across the vault.
resources:
  - <SKILL_PATH>/scripts/svgcheck.py
  - <SKILL_PATH>/references/note-writing.md
  - <SKILL_PATH>/references/svg-diagrams.md
  - <SKILL_PATH>/references/tags.md
tools:
  - bash
  - obsidian-cli
  - python3
created_at: 2026-05-30
updated_at: 2026-12-28
---

An Obsidian vault is a normal folder on disk. Notes are plain Markdown and can be edited with any editor — reach for direct file edits when that is simpler, and Obsidian will pick the change up.

# Preface 
This skill will act as the guidebook for ai agents on how to navigate and work with my notes in this vault, named **Galaxy**. Resolve the path properly, so that you can find files and target any notes. If you are reading different fault other than this vault, stop and let me know.

## Resolving Active Vault Path
Obsidian tracks vaults in a config file, which is the source of truth: 
- Linux/WSL2 - `~/.config/obsidian/obsidian.json`
- macOS - `~/Library/Application Support/obsidian/obsidian.json`

If `obsidian-cli` (Mostly _/usr/local/bin/obsidian_) is present and configured, then use it.

## Warning
This is a work in progress skill, so not every is properly written yet, and everything written in it may not hold true. If you notice some fallouts or disagreements, please tell me.

# Navigation
Read the `Navigate.md` file in the vault directory on ways to search diff notes, it also mentions diff tags on how to use them and how these tags organizes the notes.

# My Rules
Here are my rules on how I organize my notes, you will follow the same.
- I keep my screenshots of a note in the `attachments` folder where the note is residing. So `note.md` in `a/b/c` will save all its images or embeds in `a/b/c/attachments`.
- When adding an image, add 500px by default to _square_ images and 800px to _rectangle_ images, I will edit if I want later. So you will add image embeddings like `![[image.png|500]]`. When adding multiple images at the same place, add a space between them and if possible try to show them side by side, so decide the px amount accordingly. I understand in small screens, these images will show vertically, but in laptop or big screens, they will look side by side.
- I use links using obsidian's [[]]. You will also do the same and link my notes.
## What Goes Where?
- When adding new notes, ask me where you think will be more apt and I will confirm.
- Daily journal notes go to `Activity/Journal` folder and using the template: `Templates/Daily Note.md`
- Any academic or learning stuff goes in `Learn/` folder, inside this folder there are diff topic folders to store different notes.
	- The `Learn/Products, Libraries & Tools`  folder contains different notes on diff tools, products for different kinds. Using those tools in different scenarios are saved in different folder and that usage note links this note in the `Learn/Products, Libraries & Tools` folder, so I have a easy way to go to any product or tools and see the backlinks.
- `copilot` folder is ignored as it contains the agent sessions used in copilot. You will not treat this folder contents as notes.
- `.obsidian/` folder contains plugins and workspace data, leave it alone.
- Questions go in a `<Topic> Questions.md` file next to the notes they cover (for example `Learn/Gen AI/RAG/RAG Questions.md`), created from `Templates/Questions.md`. Never write questions inline in a note. If that file already exists, add a new `##` section to it.

# Agent Behavior
Any agent working with my notes I want the agent to behave according to the following rules, not limited to but any more good practices that the agent can suggest, are always welcome.

- **Read `references/note-writing.md` before creating or rewriting any note.** It holds the full conventions for cause-and-effect flow, elemental math/jargon clarity, scannable tables, frontmatter, 4–5 sentence section prose intros, fact-checking, and advising before edits.
- While adding new notes, if possible read other relevant notes and keep the feel of the new note to be inline with other notes.
- You will create concise, to the point, beautifully crafted notes. You will not add much narratives, filler texts or try to explain the same thing multiple times. Your sentences should be clean. Regardless to say, you will not skip any crucial information, just to make things small and precise. Get a feel of the other notes how things are already existing.
- When you modify a note, always  keep the flow of readability and the logic/story flow intact. Your changes should not feel out of place. The changes must feel organic and should be assimilated with the rest of the notes.
- You will use examples and codeblocks. When ever possible and appropriate, use self-contained SVG diagrams. Excalidraw-style diagrams are also acceptable when they add meaningful clarity.
	- For SVG diagrams, follow:
		- Prefer compact, horizontally flowing layouts that wrap into multiple rows when necessary.
		- Use small boxes, concise labels, and simple directional connectors.
		- When a flow exceeds the available width, continue on the next row using vertical connectors.
		- Never require horizontal scrolling. Optimize for narrow mobile screens.
		- For SVG, use native SVG elements only. Avoid external libraries, frameworks, JavaScript, or dependencies.
		- Color diagrams sensibly using the dual-theme semantic palette in `references/svg-diagrams.md` (no `<style>` or `var(--…)`). Keep normal label words in `currentColor`, and use consistent `<tspan>` colors selectively — only for recurring math parameters/equations (e.g., `Y_t`, `Q`, `π_θ`), named mechanisms (`GQA`, `LoRA`), or a standout data point (`~10×`).
		- Verify with `python3 <SKILL_PATH>/scripts/svgcheck.py <note.md>` before calling a diagram done; it catches connectors ending in empty space, labels overflowing their box, stripped `<style>`/`var(--…)`, and mismatched parameter colors. Conventions, and what the check cannot see: `references/svg-diagrams.md`.
- While adding scientific formulas, you will add them as **LATEX**.
- You will use proper header tags starting from h1 and h2 and onwards and you will _NOT_ add the note name as the initial header, you will just start the note.
- While linking notes, you will remember that not everything needs to be linked, you will make judgements on what linking are actually important. You will try to find potential links as you write new content.
- When you create a note or add a section to one, add a few recall questions, sparingly, for the new content to the topic's `<Topic> Questions.md` (see Question Files), and tell me which you added.

# Activity Notes


# Properties
All notes should have front matter in it with a set of properties. Most of my notes are not having them, I am trying to add them and I am listing the properties that should be there in the notes and with some optional properties. These properties will help to filter, search and organize the notes in the long run. Here are the properties, I am planning:

## Mandatory properties
- id : Text : First line of the frontmatter, unique across the vault, so an agent can point at one exact note.
	- One lowercase letter, then three of `[a-z0-9]` (e.g. `k3x9`). Never `true` or `null`.
	- The templates generate it with a Templater block. When you copy a template outside Obsidian, drop that `<%* … -%>` block and write a fresh `id` yourself, after searching the vault to confirm it is unused. If it is taken, draw another.
	- If two existing notes share an `id`, the older one (by `created`, else file creation time) keeps it, and the newer one gets the first free digit appended (`k3x9` → `k3x91`).
- progress : New/In-Progress/Finished : 
- created : Date
- updated : Date
- tracked? : Boolean
- pinned? : Boolean

## Optional properties
- metadata : Document
- createdBy : Text : The person or agent that created the note.
- correctionsAppliedDate : Date : Any note that is corrected, this date will tell when the corrections were done. A correction note is that which needs regular update to keep the facts correct. In these notes:
	- The incorrect lines are strikethrough
	- The correct lines that are replacing the incorrect notes are styled with green background text.
	- If we are correcting for the second time or third time and so on, the strikethrough lines are removed and the current green background text is strikethrough, as those are stale now and next text get green background.
- tags : List : Pick from the fixed vocabulary in `references/tags.md`, and read it before tagging. A tag must say something the folder, title or properties do not. Never invent a tag; ask me first.
- placeholder? : Boolean : Denotes that this note is only as a placeholder for linking notes.

# Question Files
A question file holds the recall questions for a topic. It is a normal note, tagged with `kind/questions`.
## Format
- Frontmatter: `tags: [kind/questions, <topic>]` (for example `ai/rag`), `tracked?: false`, plus the mandatory properties.
  The topic tags show beside each question in the Question Bank. Keep `kind/questions`, it is how the bank finds the file.
- One `##` heading per source note. One `### Q: <question>?` heading per question.
- Under it: `A: <answer>` in one or two sentences, key point first. Then `Source: [[Note#Section]]`.
- No callouts. The `Source:` line is required.
- Answers are plain prose. No tables or code, the Question Bank skips them.
## Writing good questions
- **Most Important** - Use them **sparingly**: roughly one per section if needed, only for a real fact, pitfall or trade-off worth recalling. A short note may get one or two, or none. Never turn every sentence into a question.
- Ask "why", "what happens if" and "A vs B", not "what is X".
- The question must make sense without the note. One idea per question.
- Skip anything the note already says in one obvious line.
- Read the existing questions in the file first. Do not add duplicates.
## Links
- Link to the section: `[[Note#Section]]`.
- Headings that contain `:` `#` `|` `^` break heading links. For those, link the note only: `[[Note]]`.
- After adding a `Source:` link, check that the section exists in the note.
## Keeping them correct
- After creating a note or adding a section to one, add questions for the new content, **sparingly** (see Writing good questions), and tell the user. If the topic has no questions file yet, create one from `Templates/Questions.md` and link it from the topic's overview note.
- Whenever you edit a note, search the questions files for `[[<that note>` and review every match:
  update the answer, fix the anchor, or delete the question if its section is gone.
- If you rename a heading or a note, fix the `Source:` links yourself. Edits made outside Obsidian's
  UI do not update links. Use `obsidian-cli move` for renames.
- Link the questions file from the topic's overview note.

# Recall Callouts
The Question Bank (`Activity/Collections/Question Bank.md`) collects questions from `<Topic> Questions.md` files and recall callouts from every note. When writing or editing a note, add callouts where they help me revise later. They are not decoration.

| Callout        | Use it for                            | Title is                | Body is                                           |
| -------------- | ------------------------------------- | ----------------------- | ------------------------------------------------- |
| `[!remember]`  | a fact, rule or number to memorise    | the fact in one line    | optional detail                                   |
| `[!compare]`   | two or more things that get confused  | `A vs B`                | a one-line verdict first, then a table or bullets |
| `[!tip]`       | a practical shortcut or best practice | the tip in one line     | how or why, briefly                               |
| `[!warning]`   | a gotcha, pitfall or common mistake   | the pitfall in one line | what goes wrong and the fix                       |
| `[!important]` | a point that must not be missed       | the point in one line   | optional detail                                   |
| `[!example]`   | a short worked example of a concept   | what it shows           | the example (code is fine)                        |

Rules:
-  **Most Important** - Use them **sparingly**: roughly one per section if needed, where there is a real fact or pitfall. Do not wrap whole sections in callouts.
- The title must make sense **on its own**, because the Question Bank shows it without the surrounding note.
- Put the key answer in the **first 3 lines** of the body; that is all the Question Bank shows. Tables and code blocks are skipped in that preview, so put a plain sentence before them.
- One idea per callout. Keep them **top-level**: not nested inside lists or other callouts, or they will not be collected.
- Use `[!note]` and `[!info]` for side remarks; they are **not** collected.
- Aliases also work: `hint` as tip, `caution`/`attention` as warning. Prefer the main names.
- Do not write question callouts (`[!question]`, `faq`, `help`). Questions go in `<Topic> Questions.md`.
- Templates exist in `Templates/` (`Questions.md`, `Remember.md`, `Compare.md`).

Example:
```markdown
> [!warning] Mutable default arguments
> `def f(x=[])` shares one list across every call. Use `x=None` and create the list inside.
```

## Output

`svgcheck.py` streams results; there is no artifact to project. stdout carries one
finding per line — `ERROR` or `warn`, each naming the diagram index and the offending
geometry — plus `png <path>` lines in `render` mode. Counts go to stderr. Exit `0`
clean, `1` findings, `2` could not run; on failure it prints one JSON object with
`reason` and `log`, never a stack trace.
