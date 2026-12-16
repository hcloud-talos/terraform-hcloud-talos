---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Use `read` to load the `tdd` skill's `SKILL.md` and follow it where possible, at pre-agreed seams.

Use the smallest check that validates each change. Keep tests focused during development and run broader checks once at the end, following project instructions.

Once done, use `read` to load the `commit` skill's `SKILL.md` and follow it to commit your work to the current branch.

Then use `read` to load the `code-review` skill's `SKILL.md` and follow it to review all commits made in this session. Commit any fixes on top, again following the `commit` skill.
