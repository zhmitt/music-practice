# Restore database initialization retry

## Outcome

A transient SQLite load or schema failure can recover through the existing pending-write retry, with one shared initialization attempt for concurrent callers.

## Acceptance

- [x] A failed load followed by the normal retry persists the pending session.
- [x] Concurrent startup and write callers share one load and schema initialization.
- [x] A schema failure closes only its named pool before retry; successful initialization clears the startup failure.

## Scope / non-goals

Only database initialization and its existing Vitest fixture. No schema, native runtime, UI, dependency, workflow or deployment change. The primary checkout and its unrelated staged work are untouched; this temporary lane starts at published `8e749d4f15111c145696027a2a328a7c5167a43b`.

## Tasks

- [x] Reproduce the failed pending-write retry on unchanged implementation.
- [x] Release a rejected initialization promise and dispose of the failed attempt's named pool.
- [x] Run focused existing persistence tests and relevant static checks; obtain integration-owner source review.

## Verification

- Before fix: `npm test -- src/lib/db.init.test.ts` failed the retry and failed-schema cases (2 failed, 2 passed).
- After fix: `npm test -- src/lib/db.init.test.ts src/lib/db.sqlite.test.ts src/lib/db.semantic-sqlite.test.ts src/lib/db.test.ts` passed 16 tests in four files.
- `npm run check`: zero errors and warnings. Targeted `npx eslint src/lib/db.ts src/lib/db.init.test.ts --max-warnings 0` and existing Prettier formatting passed.
- Root source review accepted the two-file semantic change. These are synthetic SQL-plugin fixtures; native Tauri pools and the live UI were not exercised. Unchanged full-suite results were not repeated.

## Blocker / Next

No local implementation blocker. Commit remains local because push/CI authority is reserved for a later concrete candidate decision. Integration owner reviews the complete candidate and decides publication.
