export const meta = {
  name: 'deliver-change-bg',
  description: 'Implement, verify in a browser and review an approved plan in the background, sending failed scenarios and Blockers back to the implementer for at most 3 rounds',
  whenToUse: 'After the deliver-change skill\'s Before starting and Prepare. Args: { change, web, revision, tool, workDir, loginState, answers }',
  phases: [
    { title: 'Setup' },
    { title: 'Implement' },
    { title: 'Verify' },
    { title: 'Review' },
    { title: 'Docs' },
    { title: 'Complete' },
  ],
}

// Runs the deliver-change skill's Steps. Agents cannot ask the user, so every question stops the
// run; the session asks for an explicit resolution and relaunches with it in args.answers.
const MAX_ROUNDS = 3
const COMMIT = /^(?:[a-f0-9]{40}|[a-f0-9]{64})$/
const { change, web, tool, workDir, loginState } = args || {}
const answers = args?.answers ?? []
const DIR = `ai-workspace/changes/${change}`
const PLAN = `${DIR}/plan.md`
const TEST_PLAN = `${DIR}/test-plan.md`
const CANNOT_ASK = 'You cannot ask the user. Where a skill says to ask, follow the Question block rule in its writing rules instead: stop and return status "question" with the Question block. Return status "blocked" for unavailable capabilities or incomplete required evidence, and "failed" for an execution failure. Never invent evidence to fill the schema; use empty fields when stopped. Do not commit. In docsFacts, list each verified, non-obvious fact about the codebase that ai-workspace/context/ is missing or gets wrong, with its evidence.'

const STRING = { type: 'string' }
const STRINGS = { type: 'array', items: STRING }
const REVISION = {
  type: 'object',
  required: ['head', 'diff'],
  properties: { head: STRING, diff: STRING },
}
const APPROVAL = {
  type: 'object',
  required: ['status', 'revision', 'evidence'],
  properties: { status: STRING, revision: STRING, evidence: STRING },
}
const CONSUMER = {
  type: 'object',
  required: ['mode', 'reason', 'approval'],
  properties: {
    mode: { type: 'string', enum: ['browser', 'not-applicable', 'unsupported'] },
    reason: STRING,
    approval: { ...APPROVAL, description: 'Approval of browser classification in test-plan.md Scope, or of a not-applicable exception in plan.md Decisions; revision is that document hash.' },
  },
}
const SCENARIOS = {
  type: 'array',
  items: {
    type: 'object',
    required: ['name', 'text', 'loggedOut'],
    properties: { name: STRING, text: STRING, loggedOut: { type: 'boolean' } },
  },
}
const REQUIREMENTS = {
  type: 'array',
  items: {
    type: 'object',
    required: ['name', 'result', 'evidence'],
    properties: {
      name: STRING,
      result: { type: 'string', enum: ['pass', 'fail', 'not-checked'] },
      evidence: STRING,
    },
  },
}
const CHECK_FIELDS = { command: STRING, exitCode: { type: 'integer' }, output: STRING }
const EVIDENCE_FIELDS = { revision: REVISION, planRevision: STRING, testPlanRevision: { type: ['string', 'null'] } }
const STAGE_FIELDS = {
  status: { type: 'string', enum: ['done', 'question', 'blocked', 'failed'] },
  question: { type: 'string', description: 'The Question block, when status is question' },
  summary: STRING,
  docsFacts: STRINGS,
}
const stageSchema = (fields) => ({
  type: 'object',
  required: ['status', 'summary', 'docsFacts', ...Object.keys(fields)],
  properties: { ...STAGE_FIELDS, ...fields },
})
const STAGE = stageSchema({})
const IMPLEMENT = stageSchema({
  ...EVIDENCE_FIELDS,
  conventionChoices: STRINGS,
  requirements: REQUIREMENTS,
  checks: { type: 'array', items: { type: 'object', required: Object.keys(CHECK_FIELDS), properties: CHECK_FIELDS } },
  unresolvedDecisions: STRINGS,
})
const SETUP = stageSchema({
  testerText: STRING,
  reviewerText: STRING,
  codeRulesText: STRING,
  evidenceRulesText: STRING,
  baseCommit: STRING,
  revision: REVISION,
  planApproval: APPROVAL,
  consumer: CONSUMER,
  testPlanApproval: { ...APPROVAL, type: ['object', 'null'] },
  scenarios: SCENARIOS,
  requirements: STRINGS,
  requiredChecks: STRINGS,
  checksEvidence: STRING,
  checksExemption: { ...APPROVAL, type: ['object', 'null'] },
  acceptedFailures: {
    type: 'array',
    items: {
      type: 'object',
      required: [...Object.keys(CHECK_FIELDS), 'approval'],
      properties: { ...CHECK_FIELDS, approval: APPROVAL },
    },
  },
  unresolvedDecisions: STRINGS,
})
const PREP = stageSchema({
  ...EVIDENCE_FIELDS,
  url: STRING,
  screenshotDir: STRING,
  scenarios: SCENARIOS,
})
const TESTER = {
  type: 'object',
  required: ['result', 'actual', 'stepsToReproduce', 'screenshot', 'reproducedOnRetry', 'evidence'],
  properties: {
    result: { type: 'string', enum: ['pass', 'fail', 'blocked'] },
    actual: STRING,
    stepsToReproduce: STRING,
    screenshot: STRING,
    reproducedOnRetry: STRING,
    evidence: STRING,
  },
}
const REVIEW = {
  type: 'object',
  required: [...Object.keys(EVIDENCE_FIELDS), 'findings', 'notChecked', 'exclusions', 'requirements'],
  properties: {
    ...EVIDENCE_FIELDS,
    requirements: REQUIREMENTS,
    findings: {
      type: 'array',
      items: {
        type: 'object',
        required: ['tag', 'file', 'issue', 'details'],
        properties: {
          tag: { type: 'string', enum: ['[Blocker]', '[Suggestion]', '[Question]', '[Nit]'] },
          file: STRING,
          issue: STRING,
          details: STRING,
        },
      },
    },
    notChecked: STRING,
    exclusions: {
      type: 'array',
      items: {
        type: 'object',
        required: ['work', 'classification', 'reason', 'evidence'],
        properties: {
          work: STRING,
          classification: { type: 'string', enum: ['required', 'not-applicable'] },
          reason: STRING,
          evidence: STRING,
        },
      },
    },
  },
}
const REPORT = stageSchema({ ...EVIDENCE_FIELDS, path: STRING })
const COMPLETION = stageSchema({
  ...EVIDENCE_FIELDS,
  unresolvedDecisions: STRINGS,
  reports: {
    type: 'array',
    items: {
      type: 'object',
      required: ['path', 'revision', 'complete', 'evidence'],
      properties: { path: STRING, revision: REVISION, complete: { type: 'boolean' }, evidence: STRING },
    },
  },
})

class Stop {
  constructor(result) { this.result = result }
}

const rounds = []
const facts = []
const openForUser = []
let asked = 0
let currentRevision

const list = (items) => items.map((item) => `- ${item}`).join('\n')
const describe = (f) => `${f.tag} ${f.file}: ${f.issue} ${f.details}`
const text = (value) => typeof value === 'string' && value.trim().length > 0
const digest = (value) => typeof value === 'string' && /^[a-f0-9]{64}$/.test(value)
const revision = (value) => value && COMMIT.test(value.head) && digest(value.diff)
const sameRevision = (left, right) => revision(left) && revision(right) && left.head === right.head && left.diff === right.diff
const uniqueNames = (names) => Array.isArray(names) && names.every(text) && new Set(names).size === names.length

function stop(status, reason, details = {}) {
  throw new Stop({ status, reason, rounds, revision: currentRevision, openForUser: [...new Set(openForUser)], ...details })
}

function ask(question, resolutions = ['resolved']) {
  if (!text(question)) stop('blocked', 'A required Question has no question text.')
  question = `${question}\nSource revision: ${JSON.stringify(currentRevision || args.revision)}`
  const answerIndex = asked++
  const answer = answers[answerIndex]
  if (!answer || answer.question !== question || !resolutions.includes(answer.resolution) || !text(answer.answer)) {
    stop('awaiting-user', 'An explicit resolution of this Question is required.', { question, resolutions, answerIndex })
  }
  return answer
}

async function stage(task, phaseTitle, schema) {
  const prompt = `${task}\n\n${CANNOT_ASK}`
  let result = await agent(prompt, { phase: phaseTitle, schema })
  for (;;) {
    if (!result) stop('failed', `A ${phaseTitle} agent returned nothing.`)
    if (result.status === 'blocked' || result.status === 'failed') stop(result.status, `${phaseTitle}: ${result.summary}`)
    if (result.status !== 'done' && result.status !== 'question') stop('blocked', `${phaseTitle} returned no valid completion status.`)
    const pending = result.unresolvedDecisions
    const question = result.status === 'question' ? result.question : pending?.length ? `Resolve these decisions before ${phaseTitle} can complete:\n${list(pending)}` : null
    if (question === null) break
    const answer = ask(question)
    result = await agent(`${prompt}\n\nAn earlier attempt stopped with this Question block:\n${question}\n\nThe user explicitly resolved it: ${answer.answer}\nThe resolution is recorded in ${PLAN} under ## Decisions. Recheck that it fully resolves the Question; otherwise return status "question" again.`, { phase: phaseTitle, schema })
  }
  facts.push(...result.docsFacts)
  return result
}

function requireApproval(approval, name) {
  if (!approval || !/^approved on \d{4}-\d{2}-\d{2}$/.test(approval.status)) {
    stop('awaiting-user', `${name} needs explicit approval.`, { question: `Approve ${name}, or specify the required changes.` })
  }
  if (!digest(approval.revision) || !text(approval.evidence)) stop('blocked', `${name} has no current approval evidence.`)
}

function requireSetup(setup) {
  requireApproval(setup.planApproval, PLAN)
  if (!sameRevision(setup.revision, args.revision)) stop('blocked', 'The source changed after the launch fingerprint was captured. Relaunch with fresh evidence.')
  if (!text(setup.testerText) || !text(setup.reviewerText) || !text(setup.codeRulesText) || !text(setup.evidenceRulesText) || !COMMIT.test(setup.baseCommit)) {
    stop('blocked', 'Setup is missing the installed instructions or base commit.')
  }
  const consumer = setup.consumer
  if (!consumer || !text(consumer.reason) || consumer.mode !== (web ? 'browser' : 'not-applicable')) {
    stop('blocked', 'The consumer classification is unsupported, unexplained or inconsistent with web.')
  }
  requireApproval(consumer.approval, 'the consumer classification and verification applicability')
  if (!uniqueNames(setup.requirements) || !setup.requirements.length || !uniqueNames(setup.requiredChecks) || !text(setup.checksEvidence)) {
    stop('blocked', 'Setup has no complete approved requirements or repository-check inventory.')
  }
  if (!setup.requiredChecks.length) {
    requireApproval(setup.checksExemption, 'the absence of repository checks')
    if (setup.checksExemption.revision !== setup.planApproval.revision) stop('blocked', 'The repository-check exemption is not tied to the approved plan.')
  }
  if (!web) {
    if (consumer.approval.revision !== setup.planApproval.revision) stop('blocked', 'The verification exception is not tied to the approved plan.')
    if (setup.scenarios.length || setup.testPlanApproval !== null) stop('blocked', 'The browser exception conflicts with a supplied verification plan.')
    return
  }
  requireApproval(setup.testPlanApproval, TEST_PLAN)
  if (consumer.approval.revision !== setup.testPlanApproval.revision || !setup.scenarios.length || !uniqueNames(setup.scenarios.map((scenario) => scenario.name)) || setup.scenarios.some((scenario) => !text(scenario.text))) {
    stop('blocked', 'Required verification has no complete, approved scenario inventory.')
  }
}

function requireEvidence(result, setup, expectedRevision = currentRevision) {
  if (!sameRevision(result.revision, expectedRevision) || result.planRevision !== setup.planApproval.revision || result.testPlanRevision !== (web ? setup.testPlanApproval.revision : null)) {
    stop('blocked', 'Completion evidence does not match the current code and approved scope. Refresh implementation checks, verification and review.')
  }
}

function requireCoverage(entries, expected, name, results = ['pass']) {
  if (!Array.isArray(entries) || !uniqueNames(entries.map((entry) => entry.name)) || entries.length !== expected.length || expected.some((item) => !entries.some((entry) => entry.name === item && results.includes(entry.result) && text(entry.evidence)))) {
    stop('blocked', `${name} has incomplete required-scope evidence.`)
  }
}

function requireImplementation(implemented, setup) {
  if (!revision(implemented.revision)) stop('blocked', 'Implementation has no current code fingerprint.')
  requireEvidence(implemented, setup, implemented.revision)
  requireCoverage(implemented.requirements, setup.requirements, 'Implementation')
  const checks = implemented.checks
  if (!Array.isArray(checks) || !uniqueNames(checks.map((check) => check.command)) || setup.requiredChecks.some((command) => !checks.some((check) => check.command === command))) {
    stop('blocked', 'Required repository checks were not all executed.')
  }
  for (const check of checks) {
    if (!Number.isInteger(check.exitCode) || !text(check.output)) stop('blocked', `Repository check "${check.command}" has no executed outcome.`)
    if (check.exitCode === 0) continue
    const accepted = setup.acceptedFailures.find((failure) => failure.command === check.command && failure.exitCode === check.exitCode && failure.output === check.output)
    if (!accepted) stop('blocked', `Repository check "${check.command}" failed without approval.`)
    requireApproval(accepted.approval, `the baseline failure of "${check.command}"`)
    if (accepted.approval.revision !== setup.planApproval.revision) stop('blocked', `The waiver for "${check.command}" is not in the approved plan.`)
  }
}

async function saveReport(task, phaseTitle, kind, setup) {
  const report = await stage(task, phaseTitle, REPORT)
  requireEvidence(report, setup)
  const relative = report.path?.slice(DIR.length + 1)
  if (!report.path?.startsWith(`${DIR}/`) || !new RegExp(`^round-[1-9][0-9]*/${kind}\\.md$`).test(relative)) {
    stop('blocked', `The ${kind} report has no valid saved path.`)
  }
  return report.path
}

function testerPrompt(setup, prep, scenario, session) {
  const login = scenario.loggedOut || !loginState ? 'Login state file: none' : `Login state file: ${loginState}`
  return `${setup.testerText}\n\n## Your scenario\n\n${scenario.text}\n\nApp URL: ${prep.url}\nBrowser tool: ${tool}\nWorking folder: ${workDir}\nSession name: ${session}\n${login}\nScreenshot folder: ${prep.screenshotDir}`
}

// Re-runs the whole approved test plan; returns each failed scenario as a feedback item.
async function verify(setup, log) {
  const prep = await stage(`Use the Skill tool to run core:verify-change for ${PLAN}, steps 1 and 5 only, to re-run the whole approved test plan ${TEST_PLAN}. Use the browser tool ${tool} and the working folder ${workDir}. ${loginState ? `The login state is saved at ${loginState}: reuse it and do not log in.` : 'No login is needed.'} Restart the app so it runs the current code. Follow these completion-evidence rules:\n${setup.evidenceRulesText}\nReturn the current fingerprints, app URL, absolute screenshot folder and every approved scenario, its Given/When/Then copied exactly.`, 'Verify', PREP)
  requireEvidence(prep, setup)
  const scenarios = (items) => JSON.stringify(items.map(({ name, text, loggedOut }) => [name, text, loggedOut]))
  if (!prep.scenarios.length || scenarios(prep.scenarios) !== scenarios(setup.scenarios) || !text(prep.url) || !prep.screenshotDir?.startsWith('/')) {
    stop('blocked', 'Verification does not cover the whole approved test plan or has no prepared environment.')
  }
  const results = []
  for (const [i, scenario] of prep.scenarios.entries()) {
    const tested = await agent(testerPrompt(setup, prep, scenario, `round${log.round}-${i + 1}`), { phase: 'Verify', label: `tester: ${scenario.name}`, schema: TESTER })
    const result = tested && text(tested.actual) && text(tested.screenshot) && text(tested.evidence)
      ? tested : { result: 'blocked', actual: 'The tester returned no complete execution evidence.' }
    results.push({ ...result, scenario: scenario.name })
  }
  log.verification = { revision: currentRevision, results }
  log.verifier = results.map((r) => `${r.scenario}: ${r.result}${r.result === 'pass' ? '' : `: ${r.actual}`}`)
  log.verificationReport = await saveReport(`Use the Skill tool to run core:verify-change for ${PLAN}: write these results and fingerprints into ${DIR}/round-<N>/verification.md as its steps 5 and 6 say, then do its step 7, but keep ${workDir} and the login state; the session deletes them at the end. Return the saved path and recomputed fingerprints.\n${setup.evidenceRulesText}\n\n${JSON.stringify({ ...log.verification, planRevision: setup.planApproval.revision, testPlanRevision: setup.testPlanApproval.revision }, null, 2)}`, 'Verify', 'verification', setup)
  const blocked = results.filter((r) => r.result === 'blocked')
  if (blocked.length) stop('blocked', `Consumer scenarios are blocked:\n${list(blocked.map((r) => `${r.scenario}: ${r.actual}`))}`)
  return results.filter((r) => r.result === 'fail').map((r) => `Failed scenario "${r.scenario}": ${r.actual} Steps to reproduce: ${r.stepsToReproduce}`)
}

// Reviews the change; returns each [Blocker], and each [Question] the user wants changed.
async function review(setup, log) {
  const result = await agent(`${setup.reviewerText}\n\n## Code rules\n\n${setup.codeRulesText}\n\n## Completion evidence\n\n${setup.evidenceRulesText}\n\nBase commit: ${setup.baseCommit}\nPlan: ${PLAN}\nTest plan: ${web ? TEST_PLAN : 'Not applicable by explicit approved exception'}\nReturn current fingerprints and one requirements entry per approved requirement, naming its test/assertion evidence. In exclusions, classify every skipped work item as required or not-applicable with its reason and evidence. notChecked must be "None" when exclusions is empty, otherwise the exact exclusions work strings joined by newlines.`, { phase: 'Review', label: 'reviewer', schema: REVIEW })
  if (!result) stop('failed', 'The reviewer returned nothing.')
  log.reviewEvidence = result
  log.reviewer = result.findings.map(describe)
  requireEvidence(result, setup)
  const tagged = (tag) => result.findings.filter((f) => f.tag === tag)
  requireCoverage(result.requirements, setup.requirements, 'Review', tagged('[Blocker]').length ? ['pass', 'fail'] : ['pass'])
  const omissions = result.exclusions
  const classified = omissions.length ? omissions.map((item) => item.work).join('\n') : 'None'
  if (result.notChecked !== classified || omissions.some((item) => item.classification !== 'not-applicable' || !text(item.work) || !text(item.reason) || !text(item.evidence))) {
    stop('blocked', 'Required or unclassified review work was not checked.')
  }
  openForUser.push(...tagged('[Suggestion]').map(describe), ...tagged('[Nit]').map(describe))
  const items = tagged('[Blocker]').map(describe)
  for (const finding of tagged('[Question]')) {
    const answer = ask(`The reviewer asked: ${describe(finding)}\nExplicitly choose "change" with what to change, or "no change" with why.`, ['change', 'no change'])
    log.resolutions = [...(log.resolutions || []), answer]
    if (answer.resolution === 'change') items.push(`${describe(finding)} The user answered: ${answer.answer}`)
  }
  log.reviewEvidence = { ...result, verdict: items.length ? 'REQUEST_CHANGES' : 'APPROVE', resolutions: log.resolutions || [] }
  log.reviewReport = await saveReport(`Save this review as ${DIR}/round-<N>/review.md, with N as the core plugin's skills/_shared/workspace.md says, in core:review-change's report format. Include current fingerprints, requirement evidence, classified exclusions and explicit Question resolutions with the final verdict. Return the saved path and recomputed fingerprints. Change no other file.\n${setup.evidenceRulesText}\n\n${JSON.stringify(log.reviewEvidence, null, 2)}`, 'Review', 'review', setup)
  log.reviewer = items.length ? items : ['APPROVE']
  return items
}

async function complete(setup, log) {
  phase('Complete')
  const paths = web ? [log.verificationReport, log.reviewReport] : [log.reviewReport]
  if (!paths.every(text)) stop('blocked', 'A required completion report has no saved path.')
  const completed = await stage(`Perform a read-only completion audit for ${PLAN}. Follow these rules:\n${setup.evidenceRulesText}\nRecompute the current fingerprints; do not copy them from prior summaries. Re-read the plan, approvals and Decisions; return every unresolved decision. Read each of these saved reports and confirm its required work, actual results and fingerprints are complete for the current source, not merely a success-shaped summary:\n${list(paths)}\nReturn one reports entry per path with its recorded revision, complete flag and evidence from reading it. Do not change files.`, 'Complete', COMPLETION)
  requireEvidence(completed, setup)
  for (const path of paths) {
    const reports = completed.reports.filter((report) => report.path === path)
    if (reports.length !== 1 || reports[0].complete !== true || !sameRevision(reports[0].revision, currentRevision) || !text(reports[0].evidence)) {
      stop('blocked', `The saved completion evidence in ${path} is missing, incomplete or stale.`)
    }
  }
}

async function finish(status, stillFailing, setup, log) {
  phase('Docs')
  if (facts.length) {
    await stage(`If ai-workspace/context/README.md exists, use the Skill tool to run core:update-codebase-docs with these facts found during this run. Otherwise return them in the summary.\n\n${list(facts)}`, 'Docs', STAGE)
  }
  if (status === 'passed') await complete(setup, log)
  const reason = status === 'failed' ? 'The three feedback handoffs are exhausted; unresolved failures need the user.' : undefined
  return { status, reason, rounds, revision: currentRevision, stillFailing, consumer: setup.consumer, openForUser: [...new Set(openForUser)] }
}

try {
  if (!text(change) || !/^[a-zA-Z0-9][a-zA-Z0-9._-]*$/.test(change)) stop('awaiting-user', 'A valid change-folder name is required.')
  if (typeof web !== 'boolean') stop('awaiting-user', 'An explicit consumer classification is required; web must be true or false.', { question: 'Does the approved consumer classification require browser verification, or is there an explicitly approved exception?' })
  if (!revision(args.revision)) stop('awaiting-user', 'A current launch fingerprint is required; follow completion-evidence.md.')
  if (!Array.isArray(answers)) stop('awaiting-user', 'answers must contain explicit Question resolutions.')
  if (web && (!['playwright-cli', 'agent-browser'].includes(tool) || !text(workDir) || !workDir.startsWith('/'))) stop('blocked', 'Required browser verification has no supported tool or working folder.')
  phase('Setup')
  const setup = await stage(`Find the installed core plugin that provides the skills core:verify-change, core:review-change and core:implement-change. Return, copied exactly, the full text of verify-change's tester.md, review-change's reviewer.md, skills/_shared/code-rules.md and skills/_shared/completion-evidence.md as evidenceRulesText. Then do core:review-change step 1 to return the base commit (git merge-base <default branch> HEAD) and compute the current revision by completion-evidence.md. The session captured this launch revision: ${JSON.stringify(args.revision)}.\nRead ${PLAN}, ${TEST_PLAN} if applicable, and their actual approval records. Return each approval's status, document SHA-256 revision and quoted evidence. Return the explicit approved consumer classification, evidence-backed applicability reason, every required plan requirement/scenario name, all repository-check commands with inspected-source evidence, and only baseline check failures explicitly accepted in the approved plan (exact command, exit code, output and approval). For an empty required-check inventory, checksExemption must quote its explicit approval in the current plan; otherwise use null. Return every unresolved decision. Browser verification required: ${web}. Copy every approved browser scenario in order, or [] only for an explicitly approved not-applicable classification. Never infer approval or a missing check inventory from the launch arguments.`, 'Setup', SETUP)
  requireSetup(setup)
  let items = []
  for (let round = 0; ; round++) {
    phase('Implement')
    const log = { round }
    rounds.push(log)
    const implementTask = round === 0
      ? `Use the Skill tool to run core:implement-change for ${PLAN}.`
      : `Use the Skill tool to run core:implement-change for ${PLAN}, following its Feedback items section for these items:\n${list(items)}`
    const implemented = await stage(`${implementTask} In conventionChoices, list each choice you took from a convention, with the file you followed. Return one requirements entry per approved requirement, with pass/fail/not-checked and the executed test/assertion evidence; return the exact command, exitCode and output of every repository check. Return all unresolved decisions. Compute the current fingerprints after the checks by these rules:\n${setup.evidenceRulesText}`, 'Implement', IMPLEMENT)
    log.implement = implemented.summary
    log.conventionChoices = implemented.conventionChoices
    log.implementationEvidence = implemented
    requireImplementation(implemented, setup)
    currentRevision = implemented.revision
    items = web ? await verify(setup, log) : []
    if (!items.length) {
      phase('Review')
      items = await review(setup, log)
    }
    if (!items.length) return await finish('passed', [], setup, log)
    if (round === MAX_ROUNDS) return await finish('failed', items, setup, log)
  }
} catch (error) {
  if (error instanceof Stop) return error.result
  throw error
}
