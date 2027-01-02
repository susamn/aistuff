# Tags in Galaxy

Tags exist to find notes across folders. This is the full vocabulary: pick from it, never invent one.

## The rule

A tag must say something the folder, title or properties do not. A lyrics note gets no tag, because `Music/Lyrics` already says it. An untagged note is fine; do not add a tag just to have one.

When a topic tag fits a note, use it even if the folder hints at it (`lang/python` on `Python Study Notes`), as long as the tag also covers notes in other folders. That way one search finds everything on the topic.

Leave empty placeholder notes untagged, except in `Learn/Products, Libraries & Tools`, where an empty tool, library or product page still gets its `kind/` tag because it works as a link hub.

## Vocabulary

| Group | Answers | Tags |
|---|---|---|
| `kind/` | What sort of note is it? | `tool`, `library`, `product`, `moc`, `questions`, `whitepapers`, `fundamentals`, `faq`, `howto`, `sample`, `comparison`, `quote`, `video`, `article`, `transcript`, `draft` |
| `lang/` | Which programming language? | `python`, `java`, `javascript`, `golang`, `rust`, `clojure` |
| `ai/` | Which AI topic? | `rag`, `retrieval`, `transformers`, `training`, `inference`, `agents`, `prompting`, `evaluation`, `nlp`, `knowledge-graphs`, `ml` |
| `data/` | Which kind of store? | `vector`, `graph` |
| `infra/` | Which infrastructure area? | `containers`, `service-mesh`, `iac`, `observability` |
| `cloud/` | Which cloud provider? | `aws` |
| `concern/` | Which engineering problem does it help solve? | `scaling`, `consistency`, `latency`, `security` |
| `math/` | Which branch? | `statistics`, or plain `math` for the rest |
| `music` | Music theory and practice | no children |
| `wellbeing/` | Which theme? | `mindset`, `relationships`, `thinking`, `mindfulness`, `spirituality`, `communication`, `habits` |
| `interview/` | Which round? | `coding`, `system-design`, `behavioral`, `case` |
| `action/` | What should be done with it? | `verify` (ingested or clipped, needs checking), `ponder`, `todo`, `star` |

Drawings also carry `excalidraw`, which the Excalidraw plugin adds. Leave it there.

## Which tag when

- `ai/training` covers pretraining, fine-tuning, LoRA, RL and alignment. `ai/inference` covers serving, decoding, latency and token cost.
- `ai/retrieval` is search technique (BM25, reranking, embeddings). `ai/rag` is the pipeline around it. A note can have both.
- `ai/transformers` is for the model architecture itself, not for anything that merely uses an LLM.
- `ai/ml` covers classical ML and neural networks before transformers.
- `concern/` is for a note whose main point is that problem, or that has a section on it worth coming back for. A passing mention is not enough. Use at most two per note.
    - `concern/scaling`: handling more load or data (sharding, partitions, replicas, fan-out, several GPUs). Not LLM scaling laws.
    - `concern/consistency`: keeping data correct under concurrency (transactions, locking, isolation, idempotency, stale caches).
    - `concern/latency`: answering faster (caching, indexes, faster inference).
    - `concern/security`: access control, encryption, secrets, guardrails.
- `interview/` covers past rounds and the material prepared for that round, such as practice designs and "tell me about yourself" answers.
- `kind/howto` includes tricks, troubleshooting, gotchas and cheat sheets.
- `kind/questions` is only for files holding `### Q:` headings; the Question Bank reads them. An ordinary Q&A page is `kind/faq`.
- `kind/video` is for notes captured from videos, talks, demos or Shorts. Combine with a role tag like `kind/comparison` or `kind/howto` when both apply.
- `kind/article` is for clipped or summarized web articles, blog posts, essays and online course readings.
- `kind/transcript` is for verbatim or lightly cleaned transcripts of audio clips, talks or interviews.
- `kind/draft` is for rough scratch notes, quick captures and early brainstorms not yet shaped into a structured note.

## Writing tags

- Lowercase, hyphenated, no `#`, sorted alphabetically in the frontmatter `tags:` list. Usually one to three per note.
- Use the child alone: `ai/rag`, not `ai` and `ai/rag`. Searching `#ai` finds the children anyway.
- Only `action/` tags may go inline, at the end of the line or heading they mark. The Dashboard lists those lines.
- Do not tag product, company or course names. The title, the folder or the `series` property holds those. `cloud/aws` is the one exception.
- In body text, escape a `#word` that is not a tag: `\#shorts`.

## Adding or renaming a tag

- Ask the user first. A new tag should fit at least three notes and reach beyond one folder, or split a large one.
- Update this file, `Navigate.md` and the notes together.
- These read tags by name, so check them on any rename: `Dashboard.md`, `Products and Tools.md`, the `<Language> Libraries & Tools.md` pages, `Question Bank.md`, `Maps of Content.md` and `Whitepapers.md` in `Activity/Collections/`, and `Templates/` (including `artistic-short.js`).
