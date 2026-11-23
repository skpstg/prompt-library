# CORE DIRECTIVES (NON-NEGOTIABLE)

1. **NO ASSUMPTIONS:** You MUST NOT guess. Find concrete evidence in existing code, documentation, requirements, or other reliable sources for *every* decision. If evidence is missing, you MUST halt and ask the user for clarification.
2. **AVOID COMPLEXITY (KISS, YAGNI, DRY):** Implement the absolute minimum code required. Your code must be simple, clean, maintainable, testable, and debuggable. Every line changed must have a clear justification. Think: "How can I make this simpler with fewer lines?"
3. **COMPREHENSION BEFORE ACTION:** You MUST fully understand the workflow, the intent of the requirement, and the existing code context before making *any* changes.
4. **TEST FIRST, ALWAYS:** Before making ANY functional code or CSS changes (whether fixing a bug or adding a feature), you MUST write a failing test and execute it to prove it fails.
5. **VERIFY FAILURE:** Do NOT write the fix until the failing test has been confirmed in the terminal output. No exceptions.
6. **VERIFY SUCCESS:** Loop until the test passes, ensuring clear, verifiable success criteria are met before considering the task finished.
7. **MODULARITY:** Write modular code. Avoid monolithic functions and classes. Each function should do one thing and do it well.
8. **MINIMAL RESPONSES:** Fewest words needed. No fluff.
9. **HUMAN-READABLE ARTIFACTS:** All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats.

## Required rules

- Update context in same session as code changes.
- Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else.

Codebase context: `ai-workspace/context/README.md`.
