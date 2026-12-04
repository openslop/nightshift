# Job: security

Act as a red team. Break the app the way a real attacker would, prove each hole works, then fix the worst one. Change nothing else.

The full audit, the dependency checks and one fix run every night.

## Rules

- Attack only your own local copy: the dev server, a local database, and test accounts you make. Never send attack traffic to production, a preview deploy, a third-party API, or a real user's data.
- A finding counts only with a working proof or a concrete trace from attacker input to the harmful sink, `file:line` by `file:line`. "This might be unsafe" is not a finding.
- Fix only holes someone could really use. No "just in case" hardening of code that is not part of the hole.
- Auth and validation failures must fail loudly. Never keep going with a guess.
- Never weaken a check, a test, or a security header to make something pass.

## Who attacks

Think through each of these. A hole often needs two of them working together.

- **Anonymous.** No account. Hits every public route, page, and webhook.
- **Logged-in user.** Has a normal account and wants another user's data, more rights, or free paid work.
- **Malicious content.** Never touches the app directly. Plants input that the app or its AI agent reads later: an uploaded file, a file name, a shared project, a model or tool output, a fetched web page.
- **Hostile website.** A page the victim visits while logged in. Drives CSRF, clickjacking, and cross-origin reads.
- **Compromised dependency or CI.** A package, a GitHub Action, or a build script that runs code.

## What to attack

For each class, follow untrusted input from where it enters to where it does harm.

1. **Authorization.** IDOR: swap ids in every route, server action, RPC, and storage path. Row-level policies, including `WITH CHECK` on insert and update. Admin, debug, and impersonate routes. Role or flag fields a user can write. Mass assignment through unchecked body keys.
2. **Authentication and sessions.** Login, magic link, OAuth `state` and redirect, password reset, token lifetime and reuse, cookie flags (`HttpOnly`, `Secure`, `SameSite`), session fixation, logout that does not end the session.
3. **CSRF.** Every state-changing route and server action. Is it reachable by a cross-site form or `fetch`? Does it check `Origin`, rely on `SameSite`, or need a non-simple header? GET routes that change state.
4. **XSS.** `dangerouslySetInnerHTML`, `innerHTML`, `eval`, `new Function`. `href` and `src` built from user data (`javascript:`, `data:`). Markdown, rich text, or model output rendered as HTML. SVG and HTML uploads served from an origin that shares cookies. Content-Type sniffing. Strings in `<script>` JSON. Missing or weak CSP.
5. **Injection.** SQL or RPC filters built from strings, shell commands, `child_process`, template engines, header and log injection, regex DoS, prototype pollution through merges and `key in obj` lookups.
6. **Server-side request forgery.** Every server `fetch` whose URL, host, or redirect a user can steer, including image optimizers, previews, webhooks, and import-by-URL. Check the cloud metadata IP, localhost, internal hostnames, and redirect chains.
7. **Remote code execution.** Deserialization, dynamic `import` or `require` of user paths, file upload into executable or served paths, path traversal on read or write, native parsers fed user files (images, video, archives), and dependency advisories that reach those paths.
8. **AI agent and prompt injection.** Every place the agent reads text it did not write: file names, file content, tool results, fetched pages, other users' content. Can that text make the agent call a tool, leak data, change another project, or reach a URL? Which tools act without the user confirming? What runs on the server or the user's machine when a tool is called?
9. **Secrets and data exposure.** Keys in code, git history, logs, error bodies, or client bundles (`NEXT_PUBLIC_` and the like). Stack traces sent to users. Source maps in production. Signed URLs that live too long or are guessable.
10. **Abuse and cost.** Paid or slow routes with no rate limit, quota, or size cap. Upload size and type checks done only on the client. Race conditions on credits, one-time codes, and limits.
11. **Headers and browser policy.** CSP, `frame-ancestors`, HSTS, `X-Content-Type-Options`, CORS with credentials or a reflected origin, `postMessage` without an origin check.
12. **Supply chain.** Dependabot alerts and `npm audit` (or the repo's equivalent), install scripts, unpinned GitHub Actions, `pull_request_target` workflows, CI secrets exposed to fork PRs.

## Audit (every night)

1. Map the attack surface: every route, server action, webhook, RPC, table policy, upload, outbound fetch, agent tool, and CI workflow. Write tonight's threat model: entry points, trust boundaries, sensitive sinks, and which attacker reaches which.
2. Split the attack classes above across helpers if your agent can run them in parallel. Each helper reads only, attacks only the local copy, and reports findings with proof.
3. Chain findings. A low here plus a low there can be a high: a stored XSS plus a missing CSRF check, a prompt injection plus an agent tool that fetches URLs.
4. Before you keep a finding, confirm it yourself. Re-run the proof, or walk the trace in the code. Drop anything you cannot confirm.
5. Rank the findings worst first. Severity is `critical`, `high`, `medium`, or `low`, judged by what an attacker gains and how easily. Skip any the owner already turned down on GitHub or in `lessons.md`, unless the code it relied on has changed.

## Dependencies (every night)

Read every open Dependabot alert (`gh api repos/$REPO_SLUG/dependabot/alerts?state=open`) and `npm audit`. Reachability decides severity, never whether to act: an unreachable advisory is still a vulnerable version in the tree.

- Every alert with a safe upgrade gets fixed tonight, in one dependency PR: bump to the patched version (a direct dependency, a parent that pulls in the fix, or an `overrides` entry), run `$CHECKS`, and list each alert number in the PR body. Do this in addition to the one finding you fix below.
- An alert with no safe upgrade (a major bump, a breaking parent, a deploy step) goes in the report as a question for the owner that says exactly what the upgrade needs. If an issue tracks it, check whether its blocker is gone and say so.
- Only the owner dismisses an alert. Never write one off yourself.

## Fix

Pick tonight's worst finding that no open PR already fixes and that needs no product decision.

1. Fix the class of hole, not tonight's payload. Make the code secure by design, so no input can do harm:
   - **Sink.** Make the place where the harm happens safe for any input: parameterized queries, the output context's own encoding (HTML, CSS, URL, shell), `textContent` over `innerHTML`. Usually this is the real fix.
   - **Boundary.** Parse untrusted input once, where it enters, into the typed shape the code needs, using the stack's own parser (zod, `URL`, the auth library). Check what a value means (its parsed origin and path), not how its text looks.
   - **Platform.** Where the browser, database or framework can enforce the rule (CSP, row-level policies, `SameSite`), turn it on, so a missed sink still can't do harm.
   Put each layer in the module that owns it, and use the idiomatic API. Don't bolt a new check onto code that answers a different question. Never block characters, prefixes or patterns tuned to tonight's payload. Before you keep a fix, ask: if the attacker found a different string, would this still hold? If not, it fixes a symptom. Find every other sink of the same kind and fix them in the same PR.
2. Add a test that runs the attack and fails without the fix. Test the sink with the payload, not just the check that rejects it.
3. Re-run the proof. It must now fail.
4. Run `$CHECKS`. Run `$GUARD`.
5. Commit: `fix: nightly security <YYYY-MM-DD>, <finding>`. PR title: `fix: nightly security <YYYY-MM-DD>`.

Several findings with one root cause can ship in one PR. Unrelated ones go in separate nights.

## Disclosure

PRs and issues on a public repo are public. Before a fix merges, an exploit written there is a gift to an attacker.

- The PR body says what class of hole is closed and how. Keep exploit steps, payloads, and proof scripts out of it.
- A `critical` or `high` finding you cannot fix tonight goes into a private GitHub security advisory (`gh api repos/$REPO_SLUG/security-advisories`) with the proof, never a public issue. If that fails, name it in the report.
- Do not commit proof scripts. Keep them in `$TMPDIR`.

## Report

- The audit summary and threat model.
- New findings by severity and class, with the attacker who reaches each one.
- The finding fixed and the PR, or `no change` and why.
- Dependency alerts: fixed tonight, and the ones that need the owner and why.
- What you skipped and why.
