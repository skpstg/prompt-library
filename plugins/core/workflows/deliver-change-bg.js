export const meta = {
  name: 'deliver-change-bg',
  description: 'Implement, verify in a browser and review an approved plan in the background, sending failed scenarios and Blockers back to the implementer for at most 3 rounds',
  whenToUse: 'After the deliver-change skill\'s Before starting and Prepare. Args: { change, web, tool, workDir, loginState, answers }',
  phases: [
    { title: 'Setup' },
    { title: 'Implement' },
    { title: 'Verify' },
    { title: 'Review' },
    { title: 'Docs' },
  ],
}

// Runs the deliver-change skill's Steps. Agents cannot ask the user, so every question stops the
// run; the session asks, records the answer and relaunches with it added to args.answers.
const MAX_ROUNDS = 3
const { change, web, tool, workDir, loginState } = args
const answers = args.answers || []
const DIR = `ai-workspace/changes/${change}`
const PLAN = `${DIR}/plan.md`
const TEST_PLAN = `${DIR}/test-plan.md`
const CANNOT_ASK = 'You cannot ask the user. Where a skill says to ask, follow the Question block rule in its writing rules instead: stop and return status "question" with the Question block. Do not commit. In docsFacts, list each verified, non-obvious fact about the codebase that ai-workspace/context/ is missing or gets wrong, with its evidence.'

const STAGE_FIELDS = {
  status: { type: 'string', enum: ['done', 'question'] },
  question: { type: 'string', description: 'The Question block, when status is question' },
  summary: { type: 'string' },
  docsFacts: { type: 'array', items: { type: 'string' } },
}
const stageSchema = (fields, required = []) => ({
  type: 'object',
  required: ['status', 'summary', 'docsFacts', ...required],
  properties: { ...STAGE_FIELDS, ...fields },
})
const STAGE = stageSchema({})
const IMPLEMENT = stageSchema(
  { conventionChoices: { type: 'array', items: { type: 'string' }, description: 'Each choice taken from a convention, with the file followed' } },
  ['conventionChoices'],
)
const SETUP = stageSchema({
  testerText: { type: 'string' },
  reviewerText: { type: 'string' },
  codeRulesText: { type: 'string' },
  baseCommit: { type: 'string' },
})
const PREP = stageSchema({
  url: { type: 'string' },
  screenshotDir: { type: 'string' },
  scenarios: {
    type: 'array',
    items: {
      type: 'object',
      required: ['name', 'text', 'loggedOut'],
      properties: { name: { type: 'string' }, text: { type: 'string' }, loggedOut: { type: 'boolean' } },
    },
  },
})
const TESTER = {
  type: 'object',
  required: ['result', 'actual'],
  properties: {
    result: { type: 'string', enum: ['pass', 'fail', 'blocked'] },
    actual: { type: 'string' },
    stepsToReproduce: { type: 'string' },
    screenshot: { type: 'string' },
    reproducedOnRetry: { type: 'string' },
    evidence: { type: 'string' },
  },
}
const REVIEW = {
  type: 'object',
  required: ['findings', 'notChecked'],
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        required: ['tag', 'file', 'issue', 'details'],
        properties: {
          tag: { type: 'string', enum: ['[Blocker]', '[Suggestion]', '[Question]', '[Nit]'] },
          file: { type: 'string' },
          issue: { type: 'string' },
          details: { type: 'string' },
        },
      },
    },
    notChecked: { type: 'string' },
  },
}

class Stop {
  constructor(result) { this.result = result }
}

const rounds = []
const facts = []
const openForUser = []
let asked = 0

const list = (items) => items.map((item) => `- ${item}`).join('\n')
const describe = (f) => `${f.tag} ${f.file}: ${f.issue} ${f.details}`

// Returns the user's answer to the next question, or stops the run so the session can ask it.
function ask(question) {
  const answer = answers[asked++]
  if (answer === undefined) throw new Stop({ status: 'question', question, rounds })
  return answer
}

// Runs one skill stage, answering its Question blocks in order.
async function stage(task, phaseTitle, schema) {
  const prompt = `${task}\n\n${CANNOT_ASK}`
  let result = await agent(prompt, { phase: phaseTitle, schema })
  while (result && result.status === 'question') {
    const answer = ask(result.question)
    result = await agent(`${prompt}\n\nAn earlier attempt stopped with this Question block:\n${result.question}\n\nThe user answered: ${answer}\nThe answer is recorded in ${PLAN} under ## Decisions. Continue the task.`, { phase: phaseTitle, schema })
  }
  if (!result) throw new Stop({ status: 'failed', reason: `A ${phaseTitle} agent returned nothing.`, rounds })
  facts.push(...result.docsFacts)
  return result
}

function testerPrompt(setup, prep, scenario, session) {
  const login = scenario.loggedOut || !loginState ? 'Login state file: none' : `Login state file: ${loginState}`
  return `${setup.testerText}\n\n## Your scenario\n\n${scenario.text}\n\nApp URL: ${prep.url}\nBrowser tool: ${tool}\nWorking folder: ${workDir}\nSession name: ${session}\n${login}\nScreenshot folder: ${prep.screenshotDir}`
}

// Re-runs the whole approved test plan; returns each failed scenario as a feedback item.
async function verify(setup, log) {
  let retry = ''
  for (;;) {
    const prep = await stage(`Use the Skill tool to run core:verify-change for ${PLAN}, steps 1 and 5 only, to re-run the whole approved test plan ${TEST_PLAN}. Use the browser tool ${tool} and the working folder ${workDir}. ${loginState ? `The login state is saved at ${loginState}: reuse it and do not log in.` : 'No login is needed.'} Restart the app so it runs the current code. Return the app URL, the absolute path of the screenshot folder and every scenario in the test plan, its Given/When/Then copied exactly.${retry}`, 'Verify', PREP)
    const results = []
    for (const [i, scenario] of prep.scenarios.entries()) {
      const result = await agent(testerPrompt(setup, prep, scenario, `round${log.round}-${i + 1}`), { phase: 'Verify', label: `tester: ${scenario.name}`, schema: TESTER })
      results.push({ scenario: scenario.name, ...(result || { result: 'blocked', actual: 'The tester returned nothing.' }) })
    }
    await stage(`Use the Skill tool to run core:verify-change for ${PLAN}: write these results into ${DIR}/round-<N>/verification.md as its steps 5 and 6 say, then do its step 7, but keep ${workDir} and the login state; the session deletes them at the end.\n\n${JSON.stringify(results, null, 2)}`, 'Verify', STAGE)
    log.verifier = results.map((r) => `${r.scenario}: ${r.result}${r.result === 'pass' ? '' : `: ${r.actual}`}`)
    const blocked = results.filter((r) => r.result === 'blocked')
    if (!blocked.length) {
      return results.filter((r) => r.result === 'fail').map((r) => `Failed scenario "${r.scenario}": ${r.actual} Steps to reproduce: ${r.stepsToReproduce}`)
    }
    const answer = ask(`These scenarios were blocked:\n${list(blocked.map((r) => `${r.scenario}: ${r.actual}`))}\nFix the cause, then say how the run should continue.`)
    retry = `\n\nThis is a retry after blocked scenarios. The user said: ${answer}`
  }
}

// Reviews the change; returns each [Blocker], and each [Question] the user wants changed.
async function review(setup, log) {
  const result = await agent(`${setup.reviewerText}\n\n## Code rules\n\n${setup.codeRulesText}\n\nBase commit: ${setup.baseCommit}\nPlan: ${PLAN}`, { phase: 'Review', label: 'reviewer', schema: REVIEW })
  if (!result) throw new Stop({ status: 'failed', reason: 'The reviewer returned nothing.', rounds })
  await stage(`Save this review as ${DIR}/round-<N>/review.md, with N as the core plugin's skills/_shared/workspace.md says, in core:review-change's report format. Change no other file.\n\n${JSON.stringify(result, null, 2)}`, 'Review', STAGE)
  const tagged = (tag) => result.findings.filter((f) => f.tag === tag)
  openForUser.push(...tagged('[Suggestion]').map(describe), ...tagged('[Nit]').map(describe))
  const items = tagged('[Blocker]').map(describe)
  for (const finding of tagged('[Question]')) {
    const answer = ask(`The reviewer asked: ${describe(finding)}\nAnswer "change: <what to change>" or "no change: <why>".`)
    if (answer.startsWith('change:')) items.push(`${describe(finding)} The user answered: ${answer}`)
  }
  log.reviewer = items.length ? items : ['APPROVE']
  return items
}

async function finish(status, stillFailing) {
  phase('Docs')
  if (facts.length) {
    await stage(`If ai-workspace/context/README.md exists, use the Skill tool to run core:update-codebase-docs with these facts found during this run. Otherwise return them in the summary.\n\n${list(facts)}`, 'Docs', STAGE)
  }
  return { status, rounds, stillFailing, openForUser: [...new Set(openForUser)] }
}

try {
  phase('Setup')
  const setup = await stage(`Find the installed core plugin that provides the skills core:verify-change, core:review-change and core:implement-change. Return, copied exactly, the full text of verify-change's tester.md, review-change's reviewer.md and the core plugin's skills/_shared/code-rules.md. Then do core:review-change step 1 only far enough to return the base commit (git merge-base <default branch> HEAD).`, 'Setup', SETUP)
  let items = []
  for (let round = 0; ; round++) {
    phase('Implement')
    const log = { round }
    const implementTask = round === 0
      ? `Use the Skill tool to run core:implement-change for ${PLAN}.`
      : `Use the Skill tool to run core:implement-change for ${PLAN}, following its Feedback items section for these items:\n${list(items)}`
    const implemented = await stage(`${implementTask} In conventionChoices, list each choice you took from a convention, with the file you followed.`, 'Implement', IMPLEMENT)
    log.implement = implemented.summary
    log.conventionChoices = implemented.conventionChoices
    items = web ? await verify(setup, log) : []
    if (!items.length) {
      phase('Review')
      items = await review(setup, log)
    }
    rounds.push(log)
    if (!items.length) return await finish('passed', [])
    if (round === MAX_ROUNDS) return await finish('handed off', items)
  }
} catch (error) {
  if (error instanceof Stop) return error.result
  throw error
}
