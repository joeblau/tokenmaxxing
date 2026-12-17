---
name: hindsight
description: |
  MANUAL TRIGGER ONLY: use when the user explicitly invokes hindsight through their agent's skill command or asks to run this skill.
  Look at the last week of bugfixes and ask: if we started this project over, what architecture decision or feature change would make these bugs impossible? Reads every commit in the window, traces each fix back to the design choice that allowed it, and groups the fixes by that choice. Then it drafts competing from-scratch redesigns and has separate agents replay every bug against each one. Returns the few decisions that would prevent the most bugs, what each costs, and the first step toward it from here. Read-only.
disable-model-invocation: true
argument-hint: "[window: 7d | 30d | since v1.2] [path]"
---

# Hindsight

## Agent compatibility

Use this skill with Claude Code (`/tm:hindsight` as a plugin or `/hindsight` locally), Codex (`$hindsight`), or Kimi Code (`/skill:hindsight`). Resolve bundled files relative to the directory containing this `SKILL.md`, following symlinks to the source directory. Use the host's available file, shell, and subagent tools; tool names are not requirements. When the host cannot run subagents, do parallel steps sequentially.

A bugfix repairs one bug. A design decision can remove the whole class it belongs to. Answer one question: **if we started this project over, which architecture decisions or feature changes would make last week's bugs impossible?**

A redesign counts only if it **prevents** a bug entirely: the bug has nowhere to happen in the new design. "More tests", "better review", and "be careful" don't count. Cutting or reshaping a feature does count. Running this skill authorizes reading every commit in the window and running several agents in parallel. Do not ask for confirmation. Read-only: change no code.

## 1. Collect the fixes

- **Window:** the argument (`7d`, `30d`, `since v1.2`, a commit range); default 7 days. **Path:** an optional argument that limits the scope to part of the repo.
- Read **every** commit in the window on the default branch, not just the ones labeled `fix`. Commit messages lie in both directions. A fix is any change that corrects behavior. Reverts and hotfixes count. Dependency bumps, formatting, and typo-only changes don't, unless they fixed a bug.
- When the hosting CLI is available, pull in each fix's PR and linked issue: the symptom, the report, and the discussion.
- With fewer than 3 fixes, widen to 30 days and say so. If there are still none, report that and stop.

## 2. Find the root of each fix

Give each fix, or each small batch of fixes, to its own agent. For each fix:

- **Symptom:** what broke, for whom, and how it was noticed.
- **Cause:** read the diff and the code around it, not just the message.
- **Why was it possible:** ask "why" until the answer is a design choice, not a person's mistake. Example: crash on nil profile → profile is optional → onboarding can stop halfway → the data model allows a half-created user. That last answer is the root.
- **Recurrence:** search older history for fixes with the same root. A class that keeps coming back matters more.
- **One-off or systemic:** a typo with no design behind it is a one-off. Say so; don't invent a root for it.

## 3. Cluster

Group fixes by their root design choice, not by file or feature. Examples: "state duplicated between client and server", "money as floats", "two code paths write orders", "manual cache invalidation", "feature X's two modes interact". A cluster that holds several fixes, or that recurs in older history, is where redesign pays off.

## 4. Redesign

For each systemic cluster, have independent agents each propose a from-scratch decision that would prevent the whole class, from different angles:

- **Architecture:** data model, state ownership, a single source of truth, boundaries, types, sync model, concurrency model, choice of framework or service.
- **Feature:** cut it, narrow it, merge two modes into one, change the UX so the edge case can't occur. The cheapest code to keep bug-free is code that doesn't exist.

Look for a decision that prevents several clusters at once. Those are the headline.

## 5. Replay

Give each proposal to a fresh agent that didn't write it. Replay every bug in its cluster against the redesign and rate each one:

- **Prevented:** the bug cannot be written in the new design.
- **Reduced:** the bug is still possible, just less likely. This doesn't meet the bar; say so.
- **Moved:** the redesign brings back the same class in a new place, or introduces a worse one.

Also list what each redesign costs: complexity, performance, flexibility, and product capability lost. Drop redesigns that only reduce or move bugs. Keep the one that prevents the most at the lowest cost.

## 6. Path from here

The project isn't actually starting over. For each surviving redesign, say whether it can be adopted incrementally. Give the smallest first step that starts preventing bugs now, and the point where incremental adoption stops and a rewrite would be needed.

## Report

Keep it short.

1. **Headline:** the one to three decisions that would have prevented the most bugs, one sentence each, with the number of fixes each prevents.
2. **Fix map:** a table with one row per fix: commit or PR, symptom, root design choice, and the decision that prevents it (or "one-off").
3. **Each decision:** the from-scratch version; which bugs it prevents and why they can't happen; what it costs; the first step from here.
4. **One-offs:** fixes no design would have prevented, listed plainly.
5. **Coverage:** window, commits read, fixes found, older history searched, and agents used.

Offer to plan the first step for whichever decision the user picks.
