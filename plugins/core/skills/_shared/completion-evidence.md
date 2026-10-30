# Completion evidence

Missing information is not approval. A stage summary or an empty list of failures is not proof of
completion. Use these rules in implementation, verification, review and both delivery paths.

## Approved scope

- For delivery, read the actual plan and approval record. Record its `approved on YYYY-MM-DD` status, SHA-256 of
  the document bytes and the quoted approval evidence. A draft, missing approval or unresolved
  decision means `awaiting-user`, not permission to proceed.
- Record the consumer/interface classification, its traced evidence and explicit approval.
  Put browser classification in the test plan's Scope and approve it with that document; put a
  non-web exception in the plan's Decisions. Bind its approval to that document's current hash.
  Browser-reachable behaviour requires an approved test plan with at least one scenario. Copy its
  complete scenario inventory, including Given/When/Then and login preconditions; zero, partial,
  duplicated or altered scenarios cannot satisfy required verification.
- The existing non-web exception needs an evidence-backed reason and explicit approval recorded
  in the plan's Decisions. Record it as `not-applicable`, never as executed verification. Missing
  classification or an unsupported, unapproved mode blocks delivery; do not invent an adapter.
- Inventory required repository checks from manifests, CI and repository instructions. Cite those
  sources; an empty inventory needs a separate `checksExemption` with its explicit reason and
  approval tied to the current plan, not an omitted field.
  Record each executed command, integer exit code and observed output. A failed check is accepted
  only when its exact command, exit code and output match a baseline failure explicitly accepted
  in the approved plan. A different failure is not covered by that approval.
- For each required plan requirement/scenario, name the implementation test and assertion and its
  observed result. Review must check that evidence, changed callers and required code rules.
  Classify every review exclusion as `required` or `not-applicable`, with reason and evidence.
  Required work reported as not checked blocks approval. A checked requirement that fails is a
  Blocker for repair, not an excuse to skip the review.

## Current source

Record `revision: { head, diff }`: the actual HEAD commit and a SHA-256 fingerprint of the full
binary diff from the discovered merge-base plus sorted untracked paths, executable bits and
contents (symlink targets, not the files they point at). Include staged and unstaged changes.
Exclude only generated delivery reports/screenshots/logs and codebase-context docs, as below.
Plan and test-plan changes remain included. Record their document hashes separately as
`planRevision` and `testPlanRevision`. In delivery, the latter is null only for an approved browser
exception. Standalone review and verification may lack a plan as their existing scopes allow:
record that document revision as null, classify plan-dependent checks explicitly, and do not claim
this is an approved delivery. Standalone review may also lack a test plan.

Use the same recipe at launch, after implementation checks, when preparing verification, during
review and when checking saved completion evidence. Set `BASE` to the discovered merge-base,
`PLAN` to the plan path and `TEST_PLAN` to the test-plan path. Use `none` for an absent document in
a standalone stage, or for the test plan of an approved delivery exception.
Run the following JavaScript with `node - "$BASE" "$PLAN" "$TEST_PLAN"` from the repository root.
If the required tools are unavailable, report blocked; do not install them without approval.

```javascript
const { execFileSync } = require('node:child_process')
const { readFileSync, lstatSync, readlinkSync } = require('node:fs')
const { createHash } = require('node:crypto')
const [base, plan, testPlan] = process.argv.slice(2)
const git = (...args) => execFileSync('git', args)
const paths = [
  '.',
  ':(exclude,glob)ai-workspace/context/**',
  ':(exclude,glob)ai-workspace/changes/*/round-*/**',
  ':(exclude,glob)ai-workspace/changes/*/delivery-log.md',
]
const hash = createHash('sha256')
const append = (bytes) => {
  const size = Buffer.alloc(8)
  size.writeBigUInt64BE(BigInt(bytes.length))
  hash.update(size).update(bytes)
}
append(git('diff', '--binary', '--no-ext-diff', '--no-textconv', base, '--', ...paths))
const untracked = git('ls-files', '--others', '--exclude-standard', '-z', '--', ...paths)
  .toString().split('\0').filter(Boolean).sort()
for (const path of untracked) {
  const stat = lstatSync(path)
  append(Buffer.from(path))
  append(Buffer.from(stat.isSymbolicLink() ? 'symlink' : String(stat.mode & 0o111)))
  append(stat.isSymbolicLink() ? Buffer.from(readlinkSync(path)) : readFileSync(path))
}
const documentHash = (path) => createHash('sha256').update(readFileSync(path)).digest('hex')
console.log(JSON.stringify({
  revision: { head: git('rev-parse', 'HEAD').toString().trim(), diff: hash.digest('hex') },
  planRevision: plan === 'none' ? null : documentHash(plan),
  testPlanRevision: testPlan === 'none' ? null : documentHash(testPlan),
}))
```

Evidence must match the current fingerprints, not merely the same HEAD with a different dirty
diff. Restart the consumer on current code. After a code or approved-scope change, refresh affected
implementation checks, re-run the whole approved test plan and review again. Never reuse stale
approval, scenario, check or review evidence. Before resuming a background run, the session
recomputes the launch revision after recording Decisions; changed input invalidates cached agents.

## Completion and outcomes

- `passed`: approved scope implemented; required checks complete with no unapproved failure; all
  required consumer scenarios executed and passed; required review complete and explicitly
  approved; saved reports read back and confirmed complete for the current source; no unresolved
  Blocker or Question. Optional Suggestions and Nits remain for the user.
- `awaiting-user`: an approval or explicit decision is missing. Bind each answer to the exact
  Question and source revision. An ambiguous, unrelated, negative or missing answer is not a
  resolution. Ask for explicit confirmation; never classify it as "no change" by default.
- `blocked`: a required capability, setup, scenario, check or completion evidence is unavailable,
  incomplete or stale. Record what is missing; do not run later gates as though it passed.
- `failed`: an execution failed, or failed scenarios/Blockers remain after the shared three
  feedback handoffs. Record the remaining failures and hand them to the user. The initial attempt
  is separate from those three handoffs; exhausting them never means approval.

Implementation alone means "implemented, awaiting verification/review", not delivered. Stage
agents use `done`, `question`, `blocked` or `failed`; `done` is only stage completion, and the
orchestrator maps a Question to `awaiting-user` until explicitly resolved. In foreground runs,
apply the same gates and status names. Record unresolved Questions under the non-success Result,
never alongside a passed result. A clean, complete change needs no manufactured finding or retry.
