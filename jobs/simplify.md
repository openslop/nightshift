# Job: simplify

Sweep the whole codebase for code it can do without. Question every line: do we need it? Then delete, merge, or flatten what fails, without changing behavior and without adding abstraction.

Unlike `cleanliness`, this is a sweep of many small cuts across the repo, not one module rebuilt. Unlike `readability`, the goal is less code and fewer branches, not clearer names.

## What to look for

- Exports, params, props, and options nobody passes or reads.
- Branches the types say can never run. Guards that the caller, or the callee, already made.
- The same check done twice: by the caller and again by the callee.
- Wrappers and helpers with one caller that add nothing.
- A value held twice, such as state that can be derived from other state.
- Literal tables that a one-line expression builds. A list of one item that is mapped over.
- Fallbacks that can never be hit, like `?? "default"` after a call that never returns nothing.
- Hooks, plugin points, and config that no implementation uses.
- Tests that only pin something the sweep deletes. Delete those with it.

## Rules

- No behavior changes. Same output, same errors, same rendered page. A boundary that rejects bad input keeps rejecting it.
- No new abstraction. Do not add a helper for two uses. Duplication beats the wrong abstraction.
- Every cut must be a net loss of lines or branches. If it is a wash, skip it.
- Prove each cut before you make it: grep every caller, tests included, and read the types. If you are not sure, skip it.
- Respect lint rules that need the "extra" code. A ref kept next to state, a guard TypeScript needs to narrow, an `export` a test imports. If a check fails after a cut, put the code back. Do not fight the check.
- Do not delete code just because it is unused today when it is kept on purpose (see `_common.md`).
- Leave public APIs alone: library exports, API fields, CLI flags, environment names.
- Read `$STATE_DIR/simplify-ledger.md` first if it exists. Never re-propose a cut it lists as rejected.

## Steps

1. Read the guide files. List the repo's source folders and split them into five or six areas of about equal size.
2. Review each area. If your agent can run helpers in parallel, give each area its own read-only reviewer with this job's rules, and have it return a ranked list: file and line, the change, why behavior is unchanged, and the line delta. Otherwise go area by area yourself.
3. Check every candidate yourself. Drop the ones that change behavior, add abstraction, save nothing, or are on the ledger.
4. Apply the rest. If helpers apply them in parallel, give each one only its own files.
5. Run `$CHECKS`. Fix every failure. Revert a cut rather than bend a check.
6. Run the repo's own review and simplify commands on the diff and apply what holds up.
7. Update `$STATE_DIR/simplify-ledger.md`: what you cut, and what you skipped and why, so the next night skips it too.
8. Commit: `refactor: nightly simplify sweep`. PR title: `refactor: nightly simplify <YYYY-MM-DD>`. Group the PR body by area.

## Report

The line count before and after. Each cut, grouped by area, one line each. What you skipped and why. Anything you found that is a bug, not a simplification: report it, do not fix it.
