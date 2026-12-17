---
name: invariant
description: |
  MANUAL TRIGGER ONLY: use when the user explicitly invokes invariant through their agent's skill command or asks to run this skill.
  Find every invariant the app relies on but doesn't explicitly enforce: assumptions about data shape, uniqueness, consistency, ordering, state, concurrency, units, and external input that the code depends on with no type, constraint, or runtime check behind it. Reads every file in scope, traces every writer and reader of important state, has separate agents try to disprove each candidate, and repeats until new rounds stop finding much. Returns a ranked catalog with a violation path and the strongest fix for each finding. Read-only.
disable-model-invocation: true
argument-hint: "[path or area]"
---

# Invariant

## Agent compatibility

Use this skill with Claude Code (`/tm:invariant` as a plugin or `/invariant` locally), Codex (`$invariant`), or Kimi Code (`/skill:invariant`). Resolve bundled files relative to the directory containing this `SKILL.md`, following symlinks to the source directory. Use the host's available file, shell, and subagent tools; tool names are not requirements. When the host cannot run subagents, do parallel steps sequentially.

Code treats many facts as true without checking them: this email is unique, this list is non-empty, this handler runs once, this total equals the sum of its lines, every query is scoped to the caller's tenant. Each one is an invariant. It is **enforced** when breaking it is impossible or fails loudly in production. Every other invariant the code depends on is a finding: it holds only until someone adds a second writer, a retry, a concurrent request, or an old client.

Running this skill authorizes a large, read-heavy run. At least one hunter reads every file in scope in full, other hunters trace state across the whole app, separate verifiers challenge every candidate, and gap rounds repeat until they stop finding much. Do not ask for confirmation before spending it.

## Rules

- **Read-only.** Do not edit the app, run migrations, write to databases, or call shared or production services. A throwaway test or script that shows a violation is strong evidence. Run it only offline, in a scratch directory or temporary worktree, and delete it afterward.
- **Cite everything.** Every claim names file:line. "Not enforced" is a claim too: say where you looked.
- **Only relied-on invariants.** A property no code depends on is not a finding. Neither is one the code already handles when it fails.

## What counts as enforced

- **Enforced (not a finding):** a type that makes the violation unrepresentable; a database constraint (NOT NULL, UNIQUE, foreign key, CHECK, exclusion); validation that rejects bad input on **every** path into the state; a runtime check that stays in release builds and fails loudly.
- **Partly enforced (a finding):** enforced on some write paths but not all; debug-only assertions; client-side-only validation; an application-level check with no constraint behind it under concurrency; a cast or non-null assertion; validation that coerces or substitutes defaults instead of rejecting.
- **Unenforced (a finding):** tests, monitoring, comments, naming, convention, or "there's only one caller today."

`references/lenses.md` lists checks that look like enforcement but aren't. Read it before hunting.

## 1. Map the app

- **Scope:** the path or area given as the argument; otherwise the whole app. In a monorepo where "the app" is ambiguous, ask which one.
- **Shape:** languages and frameworks; entry points (routes, handlers, jobs, queue consumers, CLIs, UI); data stores with their schemas and migrations; external services; configuration; how it is deployed (one instance or many, workers, clients still running old versions); how tests run.
- **Coverage list:** every source file in scope, minus vendored, generated, and build output. Record what you excluded. Group the files into slices by module or feature, each small enough that one agent can read every file in it completely.
- **Enforcement inventory:** database constraints from the schema and migrations, boundary validation (schemas, decoders, middleware), the types of core models, auth and tenancy middleware, and assertions that survive release builds. Hunters and verifiers receive this inventory, so they don't rediscover it. It also shows where the model declares more than the database enforces.

State the scope, file and line counts, slices, and planned hunters in one message, then continue.

## 2. Hunt

Give every hunter: the app map, the enforcement inventory, the absolute path to `references/lenses.md`, its assignment, the candidate format below, and the rules above. Run hunters in parallel when the host supports subagents.

- **Slice hunters:** one per slice. Read every file in the slice completely, not search results or skims, and apply every lens. Report any file you could not read.
- **Lens hunters:** one per cross-cutting lens across the whole scope: identity and references, cross-field consistency, state and ordering, concurrency and time, external input, authorization and tenancy, environment and deployment. They trace rather than read. For each important piece of state, find every writer and every reader. Then compare what the readers assume with what every writer guarantees. Most real findings sit in that gap.

Candidate format:

- **Invariant:** one precise, falsifiable sentence. "Every `Order` with status `shipped` has a non-null `shipped_at`", not "orders are consistent".
- **Relied on:** file:line for each site, and what the code there does that assumes it.
- **If violated:** the concrete consequence (crash, wrong result, corrupted data, security hole) and whether it would be loud or silent.
- **Enforcement:** none, or what exists and why it falls short, with file:line.
- **Ways it breaks:** the writers, inputs, interleavings, or code changes that could make it false.
- **Confidence:** high, medium, or low, and why.

## 3. Merge

Deduplicate. One invariant reached from several sites is one finding with several reliance sites, and independent rediscovery signals that it matters. Split candidates that bundle several invariants. Drop restatements of what the type system already guarantees.

## 4. Verify

Give candidates, in batches grouped by area, to fresh verifiers that did no hunting. A verifier tries to kill each candidate:

1. **Reliance.** Does the code actually depend on it, or does it already handle the violation? If it handles it gracefully, drop the candidate.
2. **Enforcement.** Search for anything that enforces it: types, a constraint in any migration, validation layers, middleware, guarantees from the framework or a library. "It's only written in one place" counts only after checking every writer: scripts, jobs, admin tools, migrations, seeds, imports, and other services that share the store. If it is enforced on every path, drop the candidate.
3. **Violation.** Construct a concrete path that makes it false: an input, a sequence of calls, a concurrent interleaving, a writer that bypasses validation, an old client, a partial failure, a retry.

Each candidate gets one verdict, with file:line evidence:

- **Violable now:** a concrete path exists. This is a bug.
- **Latent:** it holds today by convention or accident. Name the plausible change that would break it silently.
- **Dropped:** it is enforced, or nothing relies on it. Give the evidence.

## 5. Saturate

"Every" requires looking for misses. After verification, run a gap round. Fresh hunters receive the verified list and look for invariants that aren't on it. They focus on the slices with the densest findings, the most critical state (money, auth, personal data), and any files the coverage list shows nobody read in full. Verify their candidates the same way. Stop when a round adds fewer than about 10% new verified findings and nothing high severity, or after three gap rounds. Record which condition stopped it.

## 6. Rank and fix

Rank by consequence, silence, and likelihood:

- **Critical:** violable now, with silent data corruption, wrong money, or a security or tenancy breach.
- **High:** violable now with a loud failure on a real path; or latent with a critical consequence.
- **Medium:** latent with a significant consequence; or violable now with a rare or moderate impact.
- **Low:** latent with a minor consequence.

For each finding, recommend the strongest enforcement that fits, at a layer that covers every writer:

1. Make it unrepresentable: non-optional types, enums, value types, and parsing into checked types at the boundary.
2. A database constraint, or a transaction, lock, or isolation level for concurrency invariants.
3. Validation at the boundary that rejects bad input, on every path in.
4. A runtime check that stays in release builds and fails loudly.
5. A test or monitor only when none of the above is feasible. Say that it detects violations rather than preventing them.

For data invariants, include a read-only query that checks whether existing data already violates it. Adding a constraint fails on dirty data, so running that query is the first step of the fix.

## Report

Write the full catalog to a markdown file outside the repository, named `<repo>-<YYYY-MM-DD>.md`. Under the Claude plugin, put it in `${CLAUDE_PLUGIN_DATA}/invariant/`. Otherwise use `${XDG_DATA_HOME:-~/.local/share}/tokenmaxxing/invariant/`. Put it in the repository only if the user asks.

The catalog contains:

1. **Summary:** counts by severity and verdict, and the top findings in one line each.
2. **Findings, by severity:** the invariant, verdict, reliance sites, violation path, consequence, current enforcement, recommended fix, and check query if any.
3. **Dropped candidates:** one line each, with the evidence that dropped it, so the user can audit the verifiers.
4. **Coverage:** files in scope, files read in full, exclusions, the number of gap rounds and why they stopped, and the hunters and verifiers used.

In the reply, give the summary, the critical and high findings, and the catalog's path. Do not change code. Offer to add the recommended enforcement for the findings the user picks.
