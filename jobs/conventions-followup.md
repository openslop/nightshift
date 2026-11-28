# Job: conventions-followup

The `conventions` job leaves a list called `Flagged, not fixed`. This job works that list. Behavior changes are allowed here. They must be small, deliberate, tested, and named in the PR body.

## Inputs, in order

1. The ledger at `$STATE_DIR/conventions-ledger.md`. One line per flag. Status is one of `open`, `shipped #N`, `blocked: PR #N (date)`, `superseded: why`, or `rejected: <owner link>` for a flag the owner turned down. Make the file if it is missing. Never take an owner-`rejected` or `shipped` item again.
2. The `Flagged, not fixed` sections of past sweep PRs, newest first: `gh pr list --repo $REPO_SLUG --state all --search "nightly conventions sweep in:title" --limit 10 --json number,body`. Add any flag not in the ledger as `open`.
3. `OWNER`'s comments on the last three follow-up PRs. A closed, unmerged PR becomes `rejected` lines in the ledger.

Check every flag against today's code before you touch it. Mark stale ones `superseded`.

## What to take

Pick one theme, not a grab bag. About 3 to 6 flags. About 15 files at most. A reviewer must hold the whole PR in their head.

Order:

1. Likely live bugs: a button that does nothing, a tooltip that cannot open, an error that gets swallowed on a real path.
2. Tighten a type so a check is no longer needed, then delete the check.
3. Design token fixes. Read the repo's design doc first.
4. Duplication last.

Skip a flag tonight, and say why in the report, if:

- The fix would conflict with an open PR (`$GUARD` fails). Mark `blocked: PR #N`.
- The fix needs a new dependency, a new layer, a cache or memo shim, or a comment to explain itself.
- The right answer depends on product intent you cannot read from code, docs, or tests. Mark `needs owner: question`. Do not guess.
- It is only a rename or a re-sort with no real gain. Skip it.

## How to fix

- The fix is whatever the repo's rule files say the right shape is, not the exact words in the flag.
- If a check exists only because a type allows a value that never really happens, tighten the type and delete the check. Look at every place that uses it.
- Branch on one clear `kind` field, not on a word buried inside the data.
- Defaults and opinions belong in the layer that owns them, not in low-level helpers. Move the tests with them.
- Code that catches an error, logs it, and carries on should let the error through instead, unless `OWNER` said the carry-on was on purpose.
- Update tests that pinned the old behavior. Add one that pins the new. Never delete a failing test to go green.
- Do not force a type to be quiet when you could fix the type.

## Steps

1. Read the ledger, the sweep PRs, and `OWNER`'s comments.
2. Choose the batch. Write it down, with skip reasons, before you edit.
3. Fix. Run `$CHECKS`. Run `$GUARD`.
4. Commit: `refactor: nightly conventions follow-up <YYYY-MM-DD>, <theme>`. Open the PR with the body below.
5. Update the ledger. Touched flags become `shipped #N`. Skips and their reasons go in the report. Add new flags as `open`. Do not commit the ledger; it lives outside the repo.
6. If nothing qualifies, update the ledger anyway and report no change.

## PR body

```
Nightly conventions follow-up. Theme: <theme>.

## Behavior changes
- `<file>`: <before> to <after>. Why: <rule>. Tests: <which>.

## Contract changes
- <type or field made required, union variant added, guard deleted, references updated (count)>

## Flags resolved
- <id>: ...

## Skipped tonight
- <flag>: blocked by PR #N | rejected: <why> | needs product call: <the question>

## Checks
<what ran, all pass>

## Merge-conflict guard
<guard output>
```
