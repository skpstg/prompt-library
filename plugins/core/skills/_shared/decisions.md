# Decision rules

Every choice rests on evidence: follow the [writing rules](writing-rules.md). This file says which
choices you ask the user about and which you take yourself, so you neither stall on small things
nor decide what is theirs.

## Ask the user

Ask about each of these, even when there is only one option or you are confident, unless the
approved plan already decides it. Ask as the writing rules say, and wait for the answer.

- What the problem is, what "done" means, what is out of scope.
- Which behaviour changes and which must stay.
- Which approach, when more than one is viable.
- A change to something others rely on: an API, a schema, a message format, a config key, a public
  interface.
- A new dependency, a deletion, or any touch of shared, external or production state. The plan
  decides these only when it names the specific deletion, dependency or state change; a general
  line such as "clean up unused packages" does not.
- Anything the plan or an existing convention does not settle.
- Anything that leaves this session: a commit, push, pull request, comment or message to other
  people. Plan approval never covers this; it never authorises an outward action.

## Decide yourself

A choice is yours only when both are true:

1. The plan or an existing convention settles it. Name the plan line or file you followed.
2. Undoing it is a small local edit.

What counts as an existing convention and as a small local edit is left to your judgment; when
unsure, ask.

For example: a name that follows the surrounding style, which existing helper to reuse, where a test
or helper lives, formatting a tool enforces. Say in your report which
evidence you followed, so the user can overrule you.

## When both apply

If a choice fits both lists, or you cannot tell which it fits, ask.

general.md section 1 is the same rule, written for repos that do not have this file.
