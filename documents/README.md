# README for inherited documents

These are the **inherited** documents of the rules library.
They are packaged into every `project-rules` bundle and unpacked into the consuming project's `common.in/documents/` directory, which is not version-controlled.

A consuming project keeps its own documents in `documents/`.
The project's `documents/README.md` indexes those, and points here for the inherited set.

The LLM does not read these files as instructions.

## Index

These filenames are canonical.
Do not rename or duplicate one without an explicit task.

- `00-pattern-of-interaction.md` — how to work with an LLM: work items, episodes, async, and review.
- `01-async-worktree.md` — worked example: run the LLM in its own git worktree and merge when the episode settles.
- `02-tool-universe.md` — a survey of LLM tools through the async and attention lens.
- `03-conversation-summary.md` — a summary of the conversation that produced these documents.
- `04-lessons-from-homelab.md` — lessons from the first real application of the skeleton.
- `05-lessons-from-MI25.md` — lessons from the MI25 fan-service project.
- `06-project-pages.md` — project-pages publishing conventions (summary; canonical version in the homelab).
- `07-prompt-maturity.md` — the 0–3 maturity rubric for the prompt protocol, and how to score it.
- `08-prompt-corpus-mindmap.md` — a visual map of the prompt corpus, grouped by role and load condition.
- `09-prompt-relations-graph.md` — a knowledge graph of how the prompt files relate.
- `skeleton-knowledge-graph.md` — a knowledge graph of the skeleton's directories and products.

When you add an inherited document, add it here and to `MANIFEST`.
