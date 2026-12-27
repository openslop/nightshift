# Job: tests

Keep only tests that catch real bugs in behavior users rely on. Delete the rest. Add a test only where a critical behavior has none. Unit and integration tests only; browser end-to-end tests belong to `smoke-tests`.

The whole test suite and the code it covers, every night.

## The bar

A test earns its keep only if it fails when its behavior breaks: a line it covers is deleted, or the code is changed in a reasonable way that does the job slightly differently and wrongly (a flipped condition, an off-by-one, a dropped call, a wrong field, a skipped step, a changed default). The behavior must be one the app needs to work for its users: data, money, work, access, or a core flow.

Delete a test that:

- Restates the code. It expects the same constant, map, config, prompt text or copy the code defines, or mirrors the implementation step by step. Google calls these change-detector tests: they break on every refactor and catch no bugs.
- Asserts only that a mock was called with what the code passes it.
- Passes when its behavior is broken, or fails when the code is refactored and the behavior stays the same.
- Tests the framework, a library, or the type system instead of the app.
- Repeats a stronger test of the same behavior.
- Guards nothing a user would miss.

If a weak test is the only guard of a critical behavior, rewrite it to meet the bar instead of deleting it.

## Writing a test

- Test through the public interface, the way callers use it. Render a component and act through what a user sees (roles, labels, text), never through state, hooks or internals.
- One test per behavior, not per function. The name states the behavior a user expects: `refunds the balance when a job fails`, not `handleFailure works`.
- Real code first, then a fake, then a mock. Mock only slow or external boundaries: network, paid APIs, the clock. Assert on outcomes (return values, stored state, what renders), not on calls.
- No logic in a test: no loops, branches or computed expectations. Write the expected value out, unless the code defines it (a price, a limit, an option list). Then read it from its source or assert the relation.
- Search for the shared fixtures, render helpers and mocks before you build your own, and use them whole. Set only the fields this test reads. Clear beats DRY for what the test is about, not for its setup.
- A good test never changes unless the requirement does.
- Big snapshots are change detectors. Keep a snapshot only when it is small and pins output a user sees.

## Proof

Every verdict needs a proof, like a security finding.

1. Name the behavior the test guards in one plain sentence.
2. Break that behavior in the source: delete the line, flip the condition, change the value, swap the field. Try two or three realistic changes. If the test reads a value from its source, don't change that value: break the code that uses it.
3. Run only that test file. A test you keep or add must fail on each change and pass once you undo it. A test that stays green on every reasonable change to its behavior fails the bar.
4. Undo every change. The job never changes app code. A real bug you find goes in the report.

A gap is a critical behavior you can break without any test failing. Prove it the same way before you add a test for it.

## Steps

1. List every test file and the source each covers. Split them across read-only helpers if your agent can run them in parallel. Each helper mutates only its own `git worktree` in `$TMPDIR` and reports, per test: the behavior, the verdict (keep, delete, rewrite, rename), and the proof.
2. Read the source for critical behaviors with no test that fails when they break.
3. Re-run the proof yourself for every verdict before you act on it.
4. Apply the verdicts and add the gap tests. Rename only when a name misstates the behavior.
5. Run `$CHECKS`. Never lower a coverage threshold. If deletions trip one, keep those tests and say so. Run `$GUARD`.
6. Commit: `test: nightly tests <YYYY-MM-DD>`. PR title: `test: nightly tests <YYYY-MM-DD>`.

The PR body lists each deleted test with why it fails the bar and a change it missed, and each added test with the behavior and a change it catches.

## Report

- Tests read, kept, deleted, rewritten, renamed and added.
- Gaps you left and why.
- Bugs the proofs found.
- What you skipped and why.
