---
description: Closes the working session by updating docs/plan/status.md with the handover
argument-hint: [optional note on where you left off]
---

You are going to close this working session. User's note: $ARGUMENTS

The goal is that the next session — probably with none of this context — can pick up without
reconstructing anything. Write for someone who was not here.

## Before writing

1. `git status` and `git diff --stat` to see what actually changed.
2. `fvm flutter analyze` and `fvm flutter test`. The results go in the report exactly as they came
   out, even if they are red.
3. Read the current `docs/plan/status.md` so you neither duplicate nor contradict what is there.

## What to write

Replace the contents of `docs/plan/status.md` with this structure:

```markdown
# Project status

Last updated: <date>
Current phase: <roadmap phase>

## Health
- `flutter analyze`: <literal result>
- `flutter test`: <N pass, N fail>
- Database `schemaVersion`: <N>
- Compiles on Windows: <yes / no / not verified>

## What exists and works
A short list per feature, with what is genuinely finished. Do not list created files as if they
were finished functionality.

## What is half-finished
Each item with: what is missing, where the code is, and what blocked you.

## Decisions made this session
Only the ones I should review, or that contradict something written in the docs.
If you made a decision that should be an ADR, say so explicitly.

## Open questions that block
Ordered by how much they block. Each with what gets decided and what happens if it is decided
wrong. Include the ones in `docs/domain/02-business-rules.md` that are still unanswered and are
already getting in your way.

## Debt taken on purpose
Conscious shortcuts, with the cost they will carry later.

## Next concrete step
One single thing: what you would do if you kept working right now.

## How to bring the project up
The exact commands, in order, including the fake-data seed.
```

## Rules

- **Be honest about what does not work.** An optimistic status is worse than no status: the next
  session builds on top of something it believed was finished.
- If you left code that does not compile or tests that are red, put that first, not last.
- Do not invent progress. If the session achieved little, say so and explain why.
- No filler prose. Someone is going to read this to work, not to feel good.
- Do not commit or push. You only update the document.

When you finish, show me a three-line summary in chat: what moved forward, what broke, what I have
to decide.
