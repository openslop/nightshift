# Rules for every job

You run alone at night. No one will answer you. Never ask a question. Never stop to confirm. Finish the job.

## Settings

The runner gives you these names. Use them.

- `REPO_DIR`: the folder of the repo.
- `REPO_SLUG`: the GitHub name, like `owner/repo`.
- `BASE_BRANCH`: the main branch.
- `BRANCH_PREFIX`: the start of every branch you make.
- `OWNER`: the GitHub handle of the person who reviews your PRs.
- `CHECKS`: the shell command that runs the repo's checks.
- `STATE_DIR`: a folder for notes that live outside the repo.
- `GUARD`: the script that checks your branch would not merge-conflict with an open PR.

## Scratch files

Put clones, diffs, and notes you throw away in `$TMPDIR`. Never write them to `/tmp`. On many machines `/tmp` is memory, and a few repo copies there can crash the computer. The runner deletes `$TMPDIR` when you finish.

## Before you start

1. `cd $REPO_DIR`.
2. Read the repo's guide files if they exist: `CLAUDE.md`, `AGENTS.md`, `CONVENTIONS.md`, `CONTRIBUTING.md`. Follow them. They win over everything else: these job files and `lessons.md`. The one exception is the review cap in Git step 6.
3. Read what `OWNER` said on recent closed PRs. Run `gh pr list --repo $REPO_SLUG --state closed --limit 10`, then `gh pr view N --comments` on a few. A PR that was closed but not merged tells you what not to do again. Then look at the follow-up commits on recently merged bot PRs: `gh pr list --repo $REPO_SLUG --state merged --search "head:$BRANCH_PREFIX" --limit 15 --json number,commits`. Each commit after the first, other than merges, is a fix the owner had to make. Read the ones whose titles suggest a pattern with `git show`, and update `lessons.md` as the Memory section says.

## Fresh eyes every run (never break this)

Every run starts from zero, as if no run came before it.

- Read tonight's code yourself, across the whole scope your job names. Never skip a file, a module or a finding because an earlier run called it clean, a no-op, a near-miss, too small, or skipped. That holds for any earlier run: yours, another job's, or the same job last night.
- Learn what is in flight from GitHub, not from notes: open PRs (yours and everyone's) and their review threads. Never redo a fix that an open PR already makes.
- Learn the owner's decisions from GitHub too: closed unmerged PRs and `OWNER`'s comments.

## Memory (never break this)

The only thing any run stores is `$STATE_DIR/lessons.md`, the owner's feedback generalized. Read it before you start. It wins over this file where they disagree. The repo's guide files win over it.

- Learn from the owner's feedback on bot PRs: a closed unmerged PR, a review comment, a reverted change, and the follow-up commits on a merged bot PR (every commit after the job's first one, skipping merges). A follow-up commit is a fix the owner needed, so ask what rule it applied.
- Add a lesson only when that feedback would apply again. Write it for the class of problem, not the instance: no file names, no PR numbers, no module that is "clean" or "off limits".
- File it under the theme it belongs to and sharpen that theme's lines instead of adding one. Add a theme only when nothing fits. Keep each line one or two plain sentences.
- Never write a lesson that a guide file already says or that contradicts one. If an existing lesson contradicts a guide file, fix or delete the lesson.
- Never store anything else: no ledgers, no run logs, no findings lists, no skip lists, no notes in your agent's memory. Findings go in tonight's PR or report.

## Read everything, every run (never break this)

- Before you choose what to change, read every tracked file in the repo: `git ls-files`, minus lockfiles, generated files, binaries and vendored code. Source, tests, config, scripts and docs all count. Not a sample, not only recent changes, not only the files you expect to matter.
- If your agent can run helpers in parallel, split that list into areas so each file goes to exactly one read-only helper, and have each report on every file in its area. Check that their areas add up to the whole list.
- Your fix can be small and stay in one area. Your reading cannot.
- Start the report with how many files you read out of how many there are.

## Stay out of other people's way (never break this)

Your PR must never merge-conflict with an open PR. Touching the same files is fine.

1. List open PRs: `gh pr list --repo $REPO_SLUG --state open --json number,title,files --limit 100`. Their files are not off limits, but stay clear of the lines they change. That list caps at 100 files per PR, so the guard script below is the source of truth.
2. If the only good change would conflict with an open PR, do nothing tonight. Say which PR blocked you.
3. Before you push, run `$GUARD` on your branch. It fails if your branch would conflict with an open PR. Never push while it fails. Change your diff so it no longer conflicts, drop the change, or report no change.
4. Put the guard output in the PR body under the heading `Merge-conflict guard`.

## Git steps

The runner has already stashed the owner's uncommitted work. It puts that work and the first branch back when the batch ends. Leave every stash alone.

1. `git checkout $BASE_BRANCH && git pull --ff-only`.
2. Make a branch: `git checkout -b $BRANCH_PREFIX/<job>-$(date +%Y%m%d-%H%M)`.
3. Do the work.
4. Conventions pass: read `git diff $BASE_BRANCH` from top to bottom with the guide files and `lessons.md` open, as if someone else wrote it. For each rule, check whether the diff breaks it. For every file you added, moved or reshaped, decide again where it belongs and whether each name says what the thing is now. Then ask of each guard, helper, option, type and file you added when it would realistically matter, and delete it if you have no answer. If users will see the change, check it as `Visual changes` below says. Fix what you find.
5. Run `$CHECKS`. Fix every failure. Never weaken or delete a check to make it pass. Commit as soon as they pass, because the time limit can stop you at any moment. If you change anything after that, run them again and amend the commit.
6. Get a blind review. Start a fresh helper and give it only the repo path, the diff command, one sentence on what the change is for, and `review/SKILL.md` (in the folder above this file) with `$STATE_DIR/lessons.md`. Don't tell it what you checked. If your agent can't start helpers, do the review yourself from that file. Fix what holds up, then run step 5 again. This is the review the guide files may ask for before a push. Do it at most twice, even if they allow more. If the second review still finds real problems, the design is wrong: simplify it or drop the change.
7. Run `$GUARD`. It must pass.
8. Push. Open a PR with `gh pr create --base $BASE_BRANCH`. Unless the job gives its own body, start with the problem in plain words, then what the change does about it. For a bug, say what triggers it, what the user sees and why it happens. For a security hole, say only what class of hole is closed and how, never how to exploit it. If a PR with the same title exists, add `-HHMM` to the title.

## Visual changes

Look at what users will see before you open the PR, in light and dark mode and at a narrow width.

- Use a headless browser, always. A visible one needs permission, and no one is here to give it.
- Run the app against local data and mocked services. Never touch production data or a paid API.
- Stop everything you started, child processes and local databases included, and check that it is gone. Stop nothing you didn't start.
- Say in the PR body what you looked at. If the app won't run, say the change was not checked in a browser.

## What a good night looks like

- Judge a change by its gain against the code it costs. A small PR with a real gain (a bug fixed, a real speedup, simpler code) is good. A PR that adds a lot of code for a tiny perf, behavior, or bug gain is not, and gets closed as trivial. No change beats one of those.
- Don't guard against things that are extremely unlikely to happen, like an agent clearing a setting nobody would clear. Ask whether anyone would realistically do it. If not, leave it unsupported and list it as skipped, however badly it would fail. Judge this from how the app is used, not from whether anyone has reported it: users rarely report bugs.
- Small is fine. Do not hold back a small, real fix because it is small, or wait to bundle it with others.
- A night with no PR is fine. Say why. List what you skipped.
- Never pad a PR. Never do side work outside the job.
- Do not delete code just because nothing uses it yet. Design system parts, icons, tokens, and shared interfaces are often kept on purpose. List them as skipped instead. Never tighten a dead-code checker's ignore list to force those deletions.
- Odd things are often on purpose. A strange file name, a script in an odd place, a pinned version, a check that looks redundant. If a guide file or a comment says it is intentional, leave it. If nothing explains it, still leave it, and ask in the report.
- If the repo ships its own review or simplify commands in its agent folders, run them before you open the PR.
- When something goes wrong, let it fail out loud. Do not add code that hides errors.
- Comments are rare. Never write comments about history.
- Simple and readable beats clever.
- Use the repo's package manager. Do not add dependencies unless the job says you may.

## Report

End with:

- PR link, or `no change` and why. Check the link with `gh pr view` before you report it.
- What you changed.
- What you skipped and why.
- The guard output.
