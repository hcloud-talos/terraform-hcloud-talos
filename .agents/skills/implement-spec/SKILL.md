---
name: implement-spec
description: "Implement the result of /to-spec and /to-tickets in code."
disable-model-invocation: true
---

You have been provided a spec. This spec should have tickets associated with it, describing how to implement the spec.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-matt-pocock-skills`.

The goal is the entire spec implemented on a single **integration branch**, with every ticket resolved the way the issue tracker closes work.

The tickets are not a list of steps. They are a **task graph** with blocking relationships between them. This means there is always a **frontier** of tickets which are ready to be grabbed.

Start every subagent with a fresh context window.

Communication to and from subagents should be sparse. Communicate primarily through **context pointers**: to the spec, tickets, research notes, and previous commits. Don't duplicate information already available via pointers.

Run **implementer subagents** with `agent_run`, each in a new worktree (`new.worktree`) based on the integration branch, in the background where possible for maximum concurrency.

## Steps

1. Read the spec and tickets to understand the task graph. Before dispatching, cut each ticket that spans several layers into **packages**: one package is one layer or one reviewable concern. Packages replace their ticket in the task graph, blocked by each other in dependency order.

2. (optional) Use an **exploration subagent** to conduct any exploration required by the tickets - relevant codebase files or external documentation. Ensure the exploration subagent can save files - it should save its markdown notes in a directory outside the repo, accessible by all future subagents. This lets **implementer subagents** focus on implementation rather than exploration.

3. Create the integration branch. If the issue tracker closes work through PRs, or the user asks for one, open a draft PR after the first merge in step 5 (a branch with no commits ahead of main can't open one), marked as closing the spec and tickets.

4. Use **implementer subagents** to implement each ticket or package, each in its own worktree on its own branch. Each implementer subagent:
   - confirms its worktree is based on the integration branch before starting, and resets onto it if not;
   - uses `read` to load the `tdd` skill's `SKILL.md` and follows it to build the ticket or package;
   - runs only fast checks (typecheck, lint, and the tests for the code it touched), never the heavy, machine-wide verification;
   - merges the integration branch tip into its own branch before reporting done;
   - reports its assumptions and open decisions as a separate list.

5. Once an **implementer subagent** completes, merge its work to the integration branch with a **merger subagent**. Then present the implementer's assumptions and open decisions to the user with `ask_user`, and run the heavy, machine-wide verification once yourself, never in parallel with another run.

6. Once a ticket is fully merged, including all its packages, review the ticket: use `read` to load the `code-review` skill's `SKILL.md` and follow it, with the integration branch commit before the ticket's first merge as the fixed point. Fix the findings, and any assumption the user rejected, in a fresh **implementer subagent** before the frontier moves on. If this changes the **frontier** of available tickets, kick off more **implementer subagents** to work on the new tickets. This allows for maximum concurrency.

7. Once all tickets are complete, use `read` to load the `code-review` skill's `SKILL.md` and follow it on the integration branch. Fix all issues raised by the code review in a single **implementer subagent**.

8. If a draft PR exists, mark it ready for review. Otherwise, resolve each ticket the way the issue tracker closes work, and report the integration branch.

9. Clean up all **implementer subagent** worktrees.
