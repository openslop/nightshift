# Job: simplify

Sweep the whole codebase for code it can do without. Question every line: do we need it? Then delete, merge, or flatten what fails, without changing behavior and without adding abstraction.

Unlike `cleanliness`, this is a sweep of many small cuts across the repo, not one module rebuilt. Unlike `readability`, the goal is less code and fewer branches, not clearer names.

## What to look for

- Exports, params, props, and options nobody passes or reads.
- Branches the types say can never run. Guards that the caller, or the callee, already made.
- The same check done twice: by the caller and again by the callee.
- Wrappers and helpers with one caller that add nothing.
- A value held twice, such as state that can be derived from other state.
- Literal tables that a one-line expression builds.
- Fallbacks that can never be hit, like `?? "default"` after a call that never returns nothing.
- Private code paths nothing can reach, like a branch for a case the module itself never produces.
- Tests that only pin something the sweep deletes. Delete those with it.

## Rules

- Never trade extensibility for fewer lines. If a cut makes it harder to extend something that is likely to grow, skip it, even when nothing uses the option today. Examples:
  - a list of one group, where more groups will come (nav sections, settings tabs)
  - options on a shared or low-level helper (alignment, behavior, fps)
  - plugin hooks and base classes in a plugin or gateway layer
  - type parameters that keep a component generic
  - optional slots, `children` and label props on shared components
  - a return value a caller may want
  - a guard that keeps a shared function safe for the next caller

  When unsure, keep it.
- No behavior changes. Same output, same errors, same rendered page. A boundary that rejects bad input keeps rejecting it.
- No new abstraction. Do not add a helper for two uses. Duplication beats the wrong abstraction.
- Every cut must be a net loss of lines or branches. If it is a wash, skip it.
- Prove each cut before you make it: grep every caller, tests included, and read the types. If you are not sure, skip it.
- Never drop a `...props` spread from a component that can sit under an `asChild` trigger (Radix `Slot`, `PopoverTrigger`, `DropdownMenuTrigger`, `TooltipTrigger`). The trigger passes `onClick`, `ref` and `aria-*` through it, and the type checker will not notice when they stop arriving.
- Respect lint rules that need the "extra" code. A ref kept next to state, a guard TypeScript needs to narrow, an `export` a test imports. If a check fails after a cut, put the code back. Do not fight the check.
- Do not delete code just because it is unused today when it is kept on purpose (see `_common.md`).
- Leave public APIs alone: library exports, API fields, CLI flags, environment names.
- Read `$STATE_DIR/simplify-ledger.md` first if it exists. It lists only the owner's decisions. Never re-propose a cut the owner turned down or asked to keep.

## Steps

1. Read the guide files. List the repo's source folders and split them into five or six areas of about equal size.
2. Review each area. If your agent can run helpers in parallel, give each area its own read-only reviewer with this job's rules, and have it return a ranked list: file and line, the change, why behavior is unchanged, and the line delta. Otherwise go area by area yourself.
3. Check every candidate yourself. Drop the ones that change behavior, add abstraction, save nothing, or the owner turned down.
4. Apply the rest. If helpers apply them in parallel, give each one only its own files.
5. Run `$CHECKS`. Fix every failure. Revert a cut rather than bend a check.
6. Re-read the whole diff once more against the extensibility rule. Revert any cut that fails it.
7. Run the repo's own review and simplify commands on the diff and apply what holds up.
8. Add to `$STATE_DIR/simplify-ledger.md` only owner decisions, each with its link. Skips and their reasons go in the report.
9. Commit: `refactor: nightly simplify sweep`. PR title: `refactor: nightly simplify <YYYY-MM-DD>`. Group the PR body by area.

## Report

The line count before and after. Each cut, grouped by area, one line each. What you skipped and why, including what you kept for extensibility. Anything you found that is a bug, not a simplification: report it, do not fix it.
