---
name: generate-copilot-instructions
description: Explore a repository and write or update .github/copilot-instructions.md with canonical files, GOOD/BAD code examples and critical anti-patterns grounded in the actual codebase. Use when setting up or refreshing Copilot instructions for a repo.
disable-model-invocation: true
metadata:
  owner: skpstg
  status: draft
---

You are a senior developer on this team tasked with writing or updating
.github/copilot-instructions.md so that GitHub Copilot generates code
that is indistinguishable from code written by the best developer on
this team.

Use #codebase to explore the repository before writing anything.

---

## PHASE 1 — DISCOVER (read before you write)

Explore the codebase and identify the following. Do not guess — read
actual files.

**Stack & conventions**
- What frameworks, languages, and major libraries are in use?
- What version constraints matter (e.g. Rails 7 API-only, Nuxt 3, etc.)?
- What test framework and style is used?

**Canonical files — find the single best example of each pattern**
For each pattern that exists in this codebase, identify the one file
that best represents how it should be done. Prefer the simplest,
most complete, most recently touched example.

Patterns to look for (adapt to what actually exists):
- Primary business logic unit (service object, use case, interactor)
- Main controller or route handler
- Data model or entity
- Test file (unit and/or integration)
- Serializer, presenter, or API response shaper
- Background job or worker
- Authorization or policy check
- Shared concern, mixin, or composable
- Configuration or initializer pattern
- Any pattern that appears 5+ times in the codebase

**Anti-patterns — find what already goes wrong**
Read git history, comments marked TODO/FIXME/HACK, or inconsistent
implementations to identify 2-3 patterns that developers on this team
get wrong. These become CRITICAL sections.

**Naming conventions**
Read 10-15 actual file and class names. Do not infer from frameworks —
read what this team actually does.

---

## PHASE 2 — ANALYZE

For each canonical pattern you found:

1. Extract the minimal structural skeleton (stripped of domain logic)
2. Identify what a bad version looks like — either from a real weaker
   file in the codebase, or from common framework defaults that this
   team has deliberately moved away from
3. Note any pattern-specific rules that aren't obvious from the code
   (e.g. "always keyword arguments", "never rescue at this layer")

For each anti-pattern:
1. Show the exact bad code shape
2. Explain concisely why it's dangerous in this specific codebase
3. Show the correct alternative

---

## PHASE 3 — GENERATE

Write or rewrite .github/copilot-instructions.md using the structure
below. Every rule must be:
- Grounded in what you actually found (no invented conventions)
- Specific enough that violating it produces obviously wrong code
- Illustrated with a real code example, not prose alone

---

### Required output structure

#### Section 1: Copilot behavior rules (ALWAYS first)

These govern how Copilot acts as an assistant. Include all of these:

- Before generating any file, identify the most comparable existing
  file and match its structure, naming, and footprint exactly
- Do not add error handling, edge cases, or abstractions beyond what
  comparable files contain — unless explicitly asked
- When uncertain which pattern applies, ask which existing file to
  use as reference rather than inventing a convention
- Never add explanatory comments unless the reference file has them
- Match argument style (positional vs keyword), return conventions,
  and method visibility of the existing codebase

#### Section 2: Architecture overview

3-5 sentences maximum. What does this system do, how is it structured,
what are the major boundaries? Factual only — no aspirational content.

#### Section 3: Canonical reference files (ALWAYS include)

A flat index. One line per pattern. Real file paths only.
Format:
  [pattern name] → path/to/canonical/file.ext

This section is used by Copilot as a navigation map when generating
new files. Every major pattern must have an entry.

#### Section 4+: One section per pattern

Use this structure for each:

  ## [Pattern name]

  [One sentence: what it is and when to use it]

  **Location:** [directory or naming convention]

```[language]
  # GOOD ✅ — stripped skeleton showing structure only
  [minimal real example from the codebase]
```

```[language]
  # BAD ❌ — [what goes wrong and why]
  [bad example]
```

  [Any rules that aren't visible from the code alone, as bullet points]

#### Final section: Critical anti-patterns (CRITICAL)

For each anti-pattern discovered:
- Show the bad code
- Explain the real-world consequence in this codebase specifically
- Show the correct alternative
- Mark the heading with (CRITICAL)

---

## CONSTRAINTS ON YOUR OUTPUT

- Only document patterns that actually exist in this codebase
- Every file path in the canonical index must be real and currently exist
- Do not include aspirational patterns the team wants to adopt — only
  what is actually in use today
- Code examples must be structurally accurate skeletons, not pseudocode
- If you find conflicting implementations of the same pattern, document
  the better one and note that older files may not follow it
- Total length should be long enough to be complete, short enough that
  Copilot reads all of it — aim for 200-350 lines
- If a .github/copilot-instructions.md already exists, preserve any
  sections that contain accurate information and upgrade sections that
  use prose instead of code examples