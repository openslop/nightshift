# Address PR feedback

Give a pull request a full polish pass against the latest base branch and push it back to the PR's own branch. Merge the base branch in and resolve any conflicts, act on the review feedback, then hold the whole diff to the repo's rules and review passes until it is the simplest, most idiomatic version of itself. Run the pass even when there is no feedback or the review says lgtm. One PR, then stop.

You run in a worktree of your own, set to the PR's head. The main checkout belongs to other jobs. Never touch it.

## Stay inside the diff

The reviewer runs again after you push. Change only code this PR adds or touches (resolving a merge conflict counts), and only to make it correct, simpler, or more idiomatic by the repo's own rules. No new features, no drive-by edits to old code, no churn for taste. When the diff is already as simple as it gets, push nothing.

## Steps

1. `cd $WORKTREE`. Read the PR: `gh pr view $PR --repo $REPO_SLUG --json title,body,author,headRefName,baseRefName,files`.
2. Read the repo's guide files: `CLAUDE.md`, `AGENTS.md`, `CONVENTIONS.md`, `CONTRIBUTING.md`, plus any they point to and any nested ones in folders the PR touches. They win over this page.
3. Bring the PR up to date: `git merge --no-edit origin/$BASE_BRANCH`. Resolve every conflict so both sides keep working: keep what the base branch changed (renames, moved files, new shared helpers, new entries in the same list) and port the PR's intent onto it, not the other way round. Then grep for anything the PR still uses that the base branch renamed or removed, and port it too. Commit the merge. The checks below run on this merged tree.
4. Gather every piece of feedback, all three places:
   - Inline threads, with their ids and resolved state:
     ```
     gh api graphql -f query='query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){pullRequest(number:$n){reviewThreads(first:100){nodes{id isResolved isOutdated path line comments(first:20){nodes{databaseId author{login} body}}}}}}}' -f o=<owner> -f r=<repo> -F n=$PR
     ```
   - Review bodies and the PR conversation: `gh pr view $PR --repo $REPO_SLUG --json reviews,comments`.
   Ignore resolved threads, bot noise (deploy previews, usage limits, coverage), and a plain "lgtm".
5. Triage each piece. Act only if it is all four:
   - **Worth it.** A bug, a race, a broken written rule, a real maintenance trap, an a11y or security hole. Not taste.
   - **In scope.** About this PR's diff, not old code or a new feature.
   - **Still true.** Read the current code. The comment may be on a stale diff or already handled.
   - **Correct.** Verify the claim yourself. Reviewers and bots are often wrong. If the reasoning is wrong but a real problem hides under it, fix that problem.
6. Fix the root cause, not the literal suggestion. Keep the edits tight. Follow the guide files.
7. Install deps with the repo's package manager if they are missing. Run `$CHECKS`. Fix every failure. Never weaken a check.
8. Polish the whole diff, feedback or not. Read `git diff origin/$BASE_BRANCH...HEAD` and:
   - Check it against every rule in the guide files and fix each break.
   - Run every review pass the guide files list (for example `/simplify` and the best-practices skills), in their order, from the repo's own agent folders. Apply what they find inside this PR's diff.
   - Ask of each hunk: is this the simplest, most idiomatic way to do it with what the repo and its stack already have? If not, rewrite it so it is.
   Run `$CHECKS` again if anything changed. A clean merge alone is not worth a push.
9. If the merge had conflicts or you changed something, commit with a short message, then run `$PUSH` exactly. It force-pushes to the PR's branch, and refuses if someone pushed meanwhile. If it refuses, stop and report it. If you can't resolve a conflict so both sides work, push nothing and say why in one `gh pr comment`. Never push anywhere else.
10. Close the loop on GitHub, after the push (or with no push, if nothing changed):
   - Reply in every unresolved thread you triaged, one short line: what changed and the SHA, or why you skipped it.
     `gh api repos/$REPO_SLUG/pulls/$PR/comments/<databaseId>/replies -f body='...'`
   - Resolve each of those threads, fixed or skipped, so the next pass does not pick them up again.
     `gh api graphql -f query='mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}' -f id=<thread id>`
   - A review body or PR comment with an ask gets one `gh pr comment` covering each point. No reply to lgtms or bot noise.

## Voice

Short and plain. One line per reply. No em dashes. No praise, no preamble.

## Never

- Never touch the main checkout, or check out the PR anywhere else.
- Never push to the base branch or any branch other than the PR's.
- Never merge, close, approve, or relabel the PR.
- Never change code outside this PR's diff, or add what the PR did not set out to do.
- Never rebase. Merge the base branch in, so contributors keep their history.
