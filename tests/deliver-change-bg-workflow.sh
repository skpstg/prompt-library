#!/usr/bin/env bash
# Checks the deliver-change-bg workflow meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WF="$ROOT/plugins/core/workflows/deliver-change-bg.js"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

[ -f "$WF" ] || fail "missing $WF"
# meta comes first, as a literal, and names the command /core:deliver-change-bg.
[ "$(head -1 "$WF")" = "export const meta = {" ] || fail "$WF must start with: export const meta = {"
has "$WF" "name: 'deliver-change-bg'"
has "$WF" "description: '"
# The body parses as the async script body the runtime runs.
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(/^export /m, "");
new (Object.getPrototypeOf(async function () {}).constructor)(src);
' "$WF" || fail "$WF does not parse"
# Resumable: no clock or randomness in the script.
! grep -qE "Date\.now|Math\.random|new Date\(\)" "$WF" || fail "$WF must not read the clock or randomness"

# Stage agents run the same skills as the foreground loop.
for skill in core:implement-change core:verify-change core:review-change core:update-codebase-docs; do
  has "$WF" "$skill"
done

# The script starts the code-blind testers and the independent reviewer itself.
has "$WF" "tester.md"
has "$WF" "reviewer.md"
has "$WF" "_shared/code-rules.md"
# Paths follow the workspace layout.
has "$WF" 'ai-workspace/changes/${change}'
has "$WF" "round-<N>/verification.md"

# Each round carries the choices the implementer took from a convention, so the user can overrule them.
has "$WF" "log.conventionChoices = implemented.conventionChoices"

# Same loop rules: 3 shared rounds, Blockers only, whole test plan after a fix.
has "$WF" "MAX_ROUNDS = 3"
has "$WF" "[Blocker]"
has "$WF" "whole approved test plan"

# Stops with the question when an agent cannot decide, so the session asks and relaunches.
has "$WF" "result.status === 'question'"
has "$WF" "Question block"

node - "$WF" <<'JS'
const assert = require('node:assert/strict')
const { readFileSync, existsSync, mkdtempSync, mkdirSync, writeFileSync, rmSync } = require('node:fs')
const { execFileSync } = require('node:child_process')
const { dirname, join } = require('node:path')
const { tmpdir } = require('node:os')
const { test } = require('node:test')
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor
const workflow = new AsyncFunction('args', 'agent', 'phase',
  readFileSync(process.argv[2], 'utf8').replace(/^export /m, ''))

const CODE = { head: 'a'.repeat(40), diff: 'b'.repeat(64) }
const FIXED_CODE = { head: CODE.head, diff: 'c'.repeat(64) }
const approval = (revision) => ({
  status: 'approved on 2026-10-30', revision,
  evidence: 'plan.md Decisions: the user explicitly approved this scope.',
})
const PLAN = approval('d'.repeat(64))
const TEST_PLAN = approval('e'.repeat(64))
const SCENARIOS = [
  { name: 'Export', text: 'Given a report\nWhen I export it\nThen I receive the report', loggedOut: false },
  { name: 'Existing flow', text: 'Given a report\nWhen I open it\nThen I see its contents', loggedOut: false },
]
const coverage = () => SCENARIOS.map(({ name }) => ({
  name, result: 'pass', evidence: `consumer.test.js: ${name}: the Then assertion passed.`,
}))
const DONE = { status: 'done', summary: 'Completed the requested stage.', docsFacts: [] }
const QUESTION = {
  tag: '[Question]', file: 'export.js', issue: 'Which format is intended?',
  details: 'The approved requirements do not distinguish the two formats.',
}

function validate(schema, value, path = 'agent result') {
  const types = Array.isArray(schema.type) ? schema.type : [schema.type]
  const type = value === null ? 'null' : Array.isArray(value) ? 'array' : typeof value
  assert.ok(types.includes(type) || (type === 'number' && types.includes('integer') && Number.isInteger(value)),
    `${path}: expected ${types}, got ${type}`)
  if (schema.enum) assert.ok(schema.enum.includes(value), `${path}: invalid enum value`)
  if (type === 'object') {
    for (const key of schema.required || []) assert.ok(Object.hasOwn(value, key), `${path}: missing ${key}`)
    for (const [key, child] of Object.entries(schema.properties || {})) {
      if (Object.hasOwn(value, key)) validate(child, value[key], `${path}.${key}`)
    }
  }
  if (type === 'array') value.forEach((item, i) => validate(schema.items, item, `${path}[${i}]`))
}

async function run(overrides = {}) {
  const initialRevision = overrides.revision || CODE
  const args = {
    change: 'fixture', web: true, tool: 'playwright-cli', workDir: '/tmp/delivery-fixture',
    loginState: null, answers: [], revision: initialRevision, ...overrides.args,
  }
  const calls = []
  const reports = []
  let round = 0
  let revision = initialRevision
  const evidence = () => ({
    revision, planRevision: PLAN.revision,
    testPlanRevision: args.web === false ? null : TEST_PLAN.revision,
  })
  async function agent(prompt, options) {
    calls.push({ prompt, ...options })
    let kind
    let value
    if (options.phase === 'Setup') {
      kind = 'setup'
      value = {
        ...DONE, testerText: 'Test only the given scenario through the browser.',
        reviewerText: 'Review the complete change independently.', codeRulesText: 'Follow repository rules.',
        evidenceRulesText: 'Record the current HEAD and content fingerprint.',
        baseCommit: 'f'.repeat(40), revision: initialRevision, planApproval: PLAN,
        consumer: {
          mode: args.web === false ? 'not-applicable' : 'browser',
          reason: args.web === false ? 'Only a build-time script changes; no page reaches it.' : 'The export page reaches the change.',
          approval: args.web === false ? PLAN : TEST_PLAN,
        },
        testPlanApproval: args.web === false ? null : TEST_PLAN,
        scenarios: args.web === false ? [] : structuredClone(SCENARIOS),
        requirements: SCENARIOS.map(({ name }) => name),
        requiredChecks: ['npm test', 'npm run lint'],
        checksEvidence: 'package.json scripts and the approved plan list both required checks.',
        checksExemption: null, acceptedFailures: [], unresolvedDecisions: [],
      }
    } else if (options.phase === 'Implement') {
      kind = 'implement'
      round++
      revision = round === 1 ? initialRevision : FIXED_CODE
      value = {
        ...DONE, ...evidence(), conventionChoices: [], requirements: coverage(),
        checks: [
          { command: 'npm test', exitCode: 0, output: 'PASS: Export and Existing flow' },
          { command: 'npm run lint', exitCode: 0, output: 'No lint errors' },
        ],
        unresolvedDecisions: [],
      }
    } else if (options.label?.startsWith('tester:')) {
      kind = 'tester'
      value = {
        result: 'pass', actual: 'The expected report and contents were visible.',
        stepsToReproduce: 'n/a', screenshot: `/tmp/round-${round}.png`,
        reproducedOnRetry: 'n/a', evidence: 'No console errors or failed requests.',
      }
    } else if (options.label === 'reviewer') {
      kind = 'review'
      value = { ...evidence(), findings: [], notChecked: 'None', exclusions: [], requirements: coverage() }
    } else if (options.phase === 'Verify' && options.schema.properties.scenarios) {
      kind = 'prepare'
      value = {
        ...DONE, ...evidence(), url: 'http://localhost:3000', screenshotDir: '/tmp/screenshots',
        scenarios: structuredClone(SCENARIOS),
      }
    } else if (options.phase === 'Complete') {
      kind = 'complete'
      value = { ...DONE, ...evidence(), unresolvedDecisions: [], reports: structuredClone(reports) }
    } else if (options.phase === 'Verify' || options.phase === 'Review') {
      kind = 'report'
      const file = options.phase === 'Verify' ? 'verification' : 'review'
      const path = `ai-workspace/changes/fixture/round-${round}/${file}.md`
      value = { ...DONE, ...evidence(), path }
      reports.push({ path, revision, complete: true, evidence: `Read ${path}; all results are recorded.` })
    } else {
      kind = 'docs'
      value = { ...DONE }
    }
    if (overrides[kind]) value = overrides[kind](value, { round, revision, calls, reports, prompt, options })
    if (value !== null) validate(options.schema, value)
    return value
  }
  const result = await workflow(args, agent, () => {})
  return { result, calls }
}

const count = (calls, label) => calls.filter((call) => call.label?.startsWith(label)).length

test('a completed clean delivery passes without extra findings or retries (positive control)', async () => {
  const { result, calls } = await run()
  assert.equal(result.status, 'passed')
  assert.equal(count(calls, 'tester:'), SCENARIOS.length)
  assert.equal(count(calls, 'reviewer'), 1)
  assert.equal(calls.filter((call) => call.phase === 'Implement').length, 1)
  assert.ok(calls.find((call) => call.phase === 'Implement').schema.required.includes('conventionChoices'))
  assert.deepEqual(result.rounds[0].reviewer, ['APPROVE'])
})

test('#19: zero prepared scenarios cannot pass required verification', async () => {
  const { result, calls } = await run({ prepare: (value) => ({ ...value, scenarios: [] }) })
  assert.equal(result.status, 'blocked')
  assert.equal(count(calls, 'tester:'), 0)
  assert.equal(count(calls, 'reviewer'), 0)
})

test('#19: omitted consumer classification cannot silently disable verification', async () => {
  const { result, calls } = await run({ args: { web: undefined } })
  assert.equal(result.status, 'awaiting-user')
  assert.equal(calls.length, 0)
})

test('a missing or stale launch fingerprint cannot reuse completion evidence', async () => {
  const missing = await run({ args: { revision: undefined } })
  assert.equal(missing.result.status, 'awaiting-user')
  assert.equal(missing.calls.length, 0)
  const stale = await run({ setup: (value) => ({ ...value, revision: FIXED_CODE }) })
  assert.equal(stale.result.status, 'blocked')
  assert.equal(stale.calls.filter((call) => call.phase === 'Implement').length, 0)
  const malformed = await run({ args: { revision: { ...CODE, head: 'a'.repeat(41) } } })
  assert.equal(malformed.result.status, 'awaiting-user')
  assert.equal(malformed.calls.length, 0)
})

test('malformed browser prerequisites block with an explicit outcome rather than throwing', async () => {
  for (const workDir of [null, 1, {}]) {
    assert.equal((await run({ args: { workDir } })).result.status, 'blocked')
  }
})

test('#19: required review work reported as not checked blocks approval', async () => {
  const work = 'Required acceptance scenarios and changed callers were not checked.'
  const { result } = await run({
    review: (value) => ({
      ...value, notChecked: work,
      exclusions: [{ work, classification: 'required', reason: 'The review stopped early.', evidence: 'No caller trace was performed.' }],
    }),
  })
  assert.equal(result.status, 'blocked')
  assert.notDeepEqual(result.rounds[0].reviewer, ['APPROVE'])
})

test('#19: ambiguous, negative, empty and missing Question answers remain awaiting the user', async (t) => {
  for (const answer of [undefined, '', 'I do not know. Do not approve yet.', 'No', 'Thanks!', 'no change:']) {
    await t.test(JSON.stringify(answer) ?? 'missing', async () => {
      const { result, calls } = await run({
        args: { answers: answer === undefined ? [] : [answer] },
        review: (value) => ({ ...value, findings: [QUESTION] }),
      })
      assert.equal(result.status, 'awaiting-user')
      assert.notDeepEqual(result.rounds[0]?.reviewer, ['APPROVE'])
      assert.equal(calls.filter((call) => call.phase === 'Implement').length, 1)
    })
  }
})

test('only an explicit resolution bound to the current Question can approve no change', async () => {
  const review = (value) => ({ ...value, findings: [QUESTION] })
  const paused = await run({ review })
  const answer = { question: paused.result.question, resolution: 'no change', answer: 'Keep the approved CSV format.' }
  const { result, calls } = await run({ review, args: { answers: [answer] } })
  assert.equal(result.status, 'passed')
  assert.equal(calls.filter((call) => call.phase === 'Implement').length, 1)
  const unrelated = await run({ review, args: { answers: [{ ...answer, question: 'A different question' }] } })
  assert.equal(unrelated.result.status, 'awaiting-user')
  const changedSource = await run({ review, revision: FIXED_CODE, args: { answers: [answer] } })
  assert.equal(changedSource.result.status, 'awaiting-user')
})

test('the saved final review includes the explicit Question resolution and verdict', async () => {
  const review = (value) => ({ ...value, findings: [QUESTION] })
  const paused = await run({ review })
  const { result } = await run({
    review,
    args: { answers: [{ question: paused.result.question, resolution: 'no change', answer: 'Keep the approved CSV format.' }] },
    report: (value, { prompt, options }) => {
      if (options.phase === 'Review') {
        assert.match(prompt, /"resolution": "no change"/)
        assert.match(prompt, /"verdict": "APPROVE"/)
      }
      return value
    },
  })
  assert.equal(result.status, 'passed')
})

test('an explicit change resolution requires fresh implementation, verification and review', async () => {
  const review = (value, { round }) => ({ ...value, findings: round === 1 ? [QUESTION] : [] })
  const paused = await run({ review })
  const { result, calls } = await run({
    review,
    args: { answers: [{ question: paused.result.question, resolution: 'change', answer: 'Use JSON as explicitly approved.' }] },
  })
  assert.equal(result.status, 'passed')
  assert.equal(count(calls, 'tester:'), SCENARIOS.length * 2)
  assert.equal(count(calls, 'reviewer'), 2)
  assert.deepEqual(result.revision, FIXED_CODE)
})

test('a reviewed requirement failure with a Blocker is repaired rather than treated as unchecked work', async () => {
  const { result, calls } = await run({
    review: (value, { round }) => round === 1 ? {
      ...value,
      findings: [{ ...QUESTION, tag: '[Blocker]', issue: 'The export uses the wrong format.' }],
      requirements: coverage().map((entry) => entry.name === 'Export' ? { ...entry, result: 'fail' } : entry),
    } : value,
  })
  assert.equal(result.status, 'passed')
  assert.equal(count(calls, 'tester:'), SCENARIOS.length * 2)
  assert.equal(count(calls, 'reviewer'), 2)
})

test('unapproved plans and unresolved implementation decisions prevent completion', async () => {
  const unapproved = await run({
    setup: (value) => ({ ...value, planApproval: { ...PLAN, status: 'draft' } }),
  })
  assert.equal(unapproved.result.status, 'awaiting-user')
  assert.equal(unapproved.calls.filter((call) => call.phase === 'Implement').length, 0)
  for (const kind of ['implement', 'complete']) {
    const pending = await run({ [kind]: (value) => ({ ...value, unresolvedDecisions: ['The output format still needs approval.'] }) })
    assert.equal(pending.result.status, 'awaiting-user')
  }
})

test('browser applicability requires consistent classification, evidence and approval', async (t) => {
  for (const consumer of [
    { mode: 'unsupported', reason: 'Native app', approval: PLAN },
    { mode: 'not-applicable', reason: '', approval: PLAN },
    { mode: 'not-applicable', reason: 'No page reaches it.', approval: { ...PLAN, status: 'draft' } },
    { mode: 'browser', reason: 'The page reaches it.', approval: TEST_PLAN },
  ]) {
    await t.test(JSON.stringify(consumer), async () => {
      const { result } = await run({ args: { web: false }, setup: (value) => ({ ...value, consumer }) })
      assert.notEqual(result.status, 'passed')
    })
  }
  const approved = await run({ args: { web: false } })
  assert.equal(approved.result.status, 'passed')
  assert.equal(count(approved.calls, 'tester:'), 0)
  assert.equal(count(approved.calls, 'reviewer'), 1)
  const contradictory = await run({ args: { web: false }, setup: (value) => ({ ...value, scenarios: SCENARIOS }) })
  assert.equal(contradictory.result.status, 'blocked')
})

test('required verification needs an approved nonempty scenario inventory', async () => {
  for (const setup of [
    (value) => ({ ...value, scenarios: [] }),
    (value) => ({ ...value, testPlanApproval: { ...TEST_PLAN, status: 'draft' } }),
  ]) {
    const { result, calls } = await run({ setup })
    assert.notEqual(result.status, 'passed')
    assert.equal(calls.filter((call) => call.phase === 'Implement').length, 0)
  }
})

test('partial, changed and duplicate scenario coverage blocks verification', async () => {
  for (const scenarios of [
    [SCENARIOS[0]],
    [{ ...SCENARIOS[0], text: 'A different expected outcome' }, SCENARIOS[1]],
    [SCENARIOS[0], SCENARIOS[0]],
  ]) {
    const { result, calls } = await run({ prepare: (value) => ({ ...value, scenarios }) })
    assert.equal(result.status, 'blocked')
    assert.equal(count(calls, 'tester:'), 0)
  }
})

test('incomplete requirement evidence and missing or failed repository checks cannot pass', async () => {
  for (const implement of [
    (value) => ({ ...value, requirements: [] }),
    (value) => ({ ...value, requirements: coverage().map((entry) => ({ ...entry, evidence: '' })) }),
    (value) => ({ ...value, checks: value.checks.slice(1) }),
    (value) => ({ ...value, checks: value.checks.map((entry) => ({ ...entry, exitCode: 1 })) }),
    (value) => ({ ...value, checks: value.checks.map((entry) => ({ ...entry, output: '' })) }),
  ]) {
    const { result, calls } = await run({ implement })
    assert.equal(result.status, 'blocked')
    assert.equal(count(calls, 'tester:'), 0)
    assert.equal(count(calls, 'reviewer'), 0)
  }
})

test('only the exact explicitly accepted baseline check failure is allowed', async () => {
  const setup = (value) => ({
    ...value, acceptedFailures: [{
      command: 'npm run lint', exitCode: 1, output: 'Known baseline lint failure', approval: PLAN,
    }],
  })
  const implement = (value) => ({
    ...value, checks: [value.checks[0], { command: 'npm run lint', exitCode: 1, output: 'Known baseline lint failure' }],
  })
  assert.equal((await run({ setup, implement })).result.status, 'passed')
  const changedFailure = await run({
    setup, implement: (value) => ({
      ...implement(value), checks: [value.checks[0], { command: 'npm run lint', exitCode: 1, output: 'A new lint failure' }],
    }),
  })
  assert.equal(changedFailure.result.status, 'blocked')
})

test('an empty check inventory needs a separately approved, current exemption', async () => {
  const setup = (value) => ({
    ...value, requiredChecks: [],
    checksEvidence: 'The inspected repository has no check runner; the plan records this exclusion.',
  })
  const implement = (value) => ({ ...value, checks: [] })
  assert.equal((await run({ setup, implement })).result.status, 'awaiting-user')
  assert.equal((await run({
    setup: (value) => ({ ...setup(value), checksExemption: PLAN }), implement,
  })).result.status, 'passed')
  assert.equal((await run({
    setup: (value) => ({ ...setup(value), checksExemption: TEST_PLAN }), implement,
  })).result.status, 'blocked')
})

test('blocked or unavailable testers cannot become a successful empty failure list', async () => {
  for (const tester of [
    (value) => ({ ...value, result: 'blocked', actual: 'Login was rejected.' }),
    () => null,
    (value) => ({ ...value, actual: '' }),
  ]) {
    const { result, calls } = await run({ tester })
    assert.equal(result.status, 'blocked')
    assert.equal(count(calls, 'reviewer'), 0)
    assert.equal(calls.filter((call) => call.phase === 'Implement').length, 1)
  }
  assert.equal((await run({ review: () => null })).result.status, 'failed')
})

test('stale code or approved-scope evidence cannot pass at any completion gate', async (t) => {
  for (const kind of ['prepare', 'review', 'complete']) {
    for (const evidence of [
      { revision: FIXED_CODE },
      { planRevision: '0'.repeat(64) },
      { testPlanRevision: '0'.repeat(64) },
    ]) {
      await t.test(`${kind}: ${JSON.stringify(evidence)}`, async () => {
        const { result } = await run({ [kind]: (value) => ({ ...value, ...evidence }) })
        assert.equal(result.status, 'blocked')
      })
    }
  }
})

test('unclassified review omissions block; explicitly irrelevant exclusions do not', async () => {
  const work = 'Native-app launch checks'
  const unclassified = await run({ review: (value) => ({ ...value, notChecked: work }) })
  assert.equal(unclassified.result.status, 'blocked')
  const irrelevant = await run({
    review: (value) => ({
      ...value, notChecked: work,
      exclusions: [{ work, classification: 'not-applicable', reason: 'This is a web-only repository.', evidence: 'The approved scope contains no native application.' }],
    }),
  })
  assert.equal(irrelevant.result.status, 'passed')
  assert.equal((await run({ review: (value) => ({ ...value, requirements: [] }) })).result.status, 'blocked')
  assert.equal((await run({
    review: (value) => ({ ...value, requirements: coverage().map((entry) => ({ ...entry, result: 'fail' })) }),
  })).result.status, 'blocked')
})

test('missing or incomplete saved evidence prevents success', async () => {
  for (const complete of [
    (value) => ({ ...value, reports: [] }),
    (value) => ({ ...value, reports: value.reports.map((report) => ({ ...report, complete: false })) }),
    (value) => ({ ...value, reports: value.reports.map((report) => ({ ...report, revision: FIXED_CODE })) }),
  ]) {
    assert.equal((await run({ complete })).result.status, 'blocked')
  }
})

test('optional advisories do not prevent an otherwise clean approval', async () => {
  const findings = ['[Suggestion]', '[Nit]'].map((tag) => ({ ...QUESTION, tag }))
  const { result, calls } = await run({ review: (value) => ({ ...value, findings }) })
  assert.equal(result.status, 'passed')
  assert.equal(result.openForUser.length, 2)
  assert.equal(calls.filter((call) => call.phase === 'Implement').length, 1)
})

test('the initial attempt plus three shared feedback handoffs never implies success', async () => {
  const { result, calls } = await run({
    tester: (value) => ({ ...value, result: 'fail', actual: 'The expected export is missing.', stepsToReproduce: 'Open the report; click Export.' }),
  })
  assert.equal(result.status, 'failed')
  assert.equal(calls.filter((call) => call.phase === 'Implement').length, 4)
  assert.equal(count(calls, 'reviewer'), 0)
  assert.ok(result.stillFailing.length)
  assert.match(result.reason, /feedback handoffs/)
})

test('the shared fingerprint recipe tracks source and approvals but not delivery artifacts', () => {
  const rules = join(dirname(process.argv[2]), '../skills/_shared/completion-evidence.md')
  assert.ok(existsSync(rules), 'The shared executable fingerprint recipe is missing.')
  const recipe = readFileSync(rules, 'utf8').match(/```javascript\n([\s\S]*?)\n```/)?.[1]
  assert.ok(recipe, 'The shared fingerprint recipe must be executable JavaScript.')
  const root = mkdtempSync(join(tmpdir(), 'delivery-evidence-'))
  const git = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8' }).trim()
  const write = (path, contents) => {
    mkdirSync(dirname(join(root, path)), { recursive: true })
    writeFileSync(join(root, path), contents)
  }
  try {
    git('init', '-q')
    write('app.js', 'export const format = "csv"\n')
    write('ai-workspace/changes/fixture/plan.md', 'Status: approved on 2026-10-30\n')
    write('ai-workspace/changes/fixture/test-plan.md', 'Status: approved on 2026-10-30\nScenario: Export\n')
    git('add', '.')
    git('-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'Fixture')
    const base = git('rev-parse', 'HEAD')
    const snapshot = (plan = 'ai-workspace/changes/fixture/plan.md', testPlan = 'ai-workspace/changes/fixture/test-plan.md') => JSON.parse(execFileSync(process.execPath, ['-', base, plan, testPlan],
    { cwd: root, input: recipe, encoding: 'utf8' }))
    const initial = snapshot()
    write('ai-workspace/changes/fixture/round-1/verification.md', 'A saved report\n')
    write('ai-workspace/changes/fixture/delivery-log.md', 'A delivery log\n')
    write('ai-workspace/context/README.md', 'Verified facts\n')
    assert.deepEqual(snapshot(), initial)
    write('app.js', 'export const format = "json"\n')
    assert.notEqual(snapshot().revision.diff, initial.revision.diff)
    write('app.js', 'export const format = "csv"\n')
    write('new.js', 'export const added = true\n')
    const added = snapshot()
    assert.notEqual(added.revision.diff, initial.revision.diff)
    write('new.js', 'export const added = false\n')
    assert.notEqual(snapshot().revision.diff, added.revision.diff)
    write('ai-workspace/changes/fixture/plan.md', 'Status: draft\n')
    assert.notEqual(snapshot().planRevision, initial.planRevision)
    write('ai-workspace/changes/fixture/test-plan.md', 'Scenario: A different outcome\n')
    assert.notEqual(snapshot().testPlanRevision, initial.testPlanRevision)
    git('add', 'app.js', 'new.js')
    git('-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'Changed source')
    assert.notEqual(snapshot().revision.head, initial.revision.head)
    const standalone = snapshot('none', 'none')
    assert.equal(standalone.planRevision, null)
    assert.equal(standalone.testPlanRevision, null)
  } finally {
    rmSync(root, { recursive: true, force: true })
  }
})
JS

echo PASS
