---
name: best-of-n
description: |
  MANUAL TRIGGER ONLY: use when the user explicitly invokes best-of-n through their agent's skill command or asks to run this skill.
  Trade tokens for quality: run N independent attempts at one task in isolation, verify and judge them against criteria fixed in advance, then deliver the winner with the best parts of the runners-up grafted in.
disable-model-invocation: true
argument-hint: "[N] <task>"
---

# Best of N

## Agent compatibility

Use this skill with Claude Code (`/tm:best-of-n` as a plugin or `/best-of-n` locally), Codex (`$best-of-n`), or Kimi Code (`/skill:best-of-n`). Resolve bundled files relative to the directory containing this `SKILL.md`, following symlinks to the source directory. Use the host's available file, shell, and subagent tools; tool names are not requirements. When the host cannot run subagents, do parallel steps sequentially.

One attempt explores one path. N independent attempts sample N paths, and judging them side by side exposes mistakes a single attempt hides. Running this skill authorizes roughly N times the cost of a single attempt, plus judging. Do not ask for confirmation before spending it.

## Inputs

- **Task:** the text after the invocation. If it is empty, ask for one.
- **N:** a leading integer, default 3. Above 5 the gains are usually small: say so once, then honor the request.
- **Criteria:** use the user's criteria if they gave any. Otherwise derive 3–5 concrete, checkable ones from the task and the repository (for example: tests pass, follows existing conventions, handles the stated edge cases, smallest correct diff). Write them down before any attempt starts. Criteria chosen after reading the attempts favor whichever was read first.

## 1. Frame

Read enough of the codebase or context to write one self-contained brief: goal, constraints, relevant files, and how to verify the result. Every attempt gets the same brief and the same criteria.

Decide the kind of task:

- **Code change:** each attempt needs its own workspace.
- **Answer or text:** no workspace; attempts return their output directly.

State N, the criteria, and the verification command in one short message, then continue.

## 2. Attempt

- Run the N attempts independently, in parallel when the host supports subagents or background agents. Without subagents, run them one after another and do not consult earlier attempts while producing later ones.
- **Code changes:** never let two attempts share a working tree. Snapshot the starting point first: use `HEAD` if the tree is clean; otherwise use `git stash create`, which records uncommitted tracked changes as a commit without touching the working tree. Copy over any untracked files the task needs. Give each attempt its own worktree and branch from that base, such as `git worktree add -b best-of-n/<slug>-<i> <path> <base>`, or use the host's worktree isolation. Attempts may commit on their own branches. They must not push.
- **Diversity:** when the task has a real design space, give each attempt a different angle in its brief (for example minimal change, idiomatic refactor, test-first). When it has one obvious answer, use the identical brief and let sampling vary.
- Each attempt ends by running the verification and returning: a summary, its branch or output, the verification output, and known weaknesses.

## 3. Judge

- **Verify, don't trust.** Rerun each attempt's verification yourself, or have a fresh agent do it. An attempt's report of passing tests is a claim, not evidence.
- Disqualify attempts that fail verification, unless every attempt fails. In that case judge on how close each one came, and say so.
- Score each surviving attempt against every criterion. Prefer a judge that produced none of the attempts: a fresh subagent given the criteria and the diffs or outputs, without the attempts' self-descriptions, in shuffled order.
- Pick a winner. Note specific pieces of the runners-up that beat the winner, such as a test case, a handled edge case, or a cleaner helper.

## 4. Deliver

- **Answer or text:** present the winning answer with the grafted improvements.
- **Code changes:** bring the winner's changes into the starting worktree as uncommitted changes, for example `git diff <base> <winner-branch> | git apply`. This applies cleanly because the base matches the starting tree. Never overwrite the user's uncommitted work. Graft runner-up pieces only if verification still passes after combining. Rerun verification on the final result. Commit or push only if the user asked.
- **Clean up** the worktrees and `best-of-n/*` branches this run created, using `git worktree remove` and then `git branch -D`. Keep them if the user asked to, or if anything in them has not been delivered yet.

## Report

1. A table with one row per attempt: angle, verification result, and score per criterion.
2. Why the winner won, and what was grafted from the others.
3. The final verification output.
4. The work spent: N attempts plus judging.
