---
name: cracked
description: |
  MANUAL TRIGGER ONLY: use when the user explicitly invokes cracked through their agent's skill command or asks to run this skill.
  A really cracked engineer looked at this project and said there's a 10x runtime speedup in it. Find it. Benchmarks the real workload, profiles where the time goes, sends hunters after every kind of 10x win, and prototypes the best candidates in parallel worktrees. Then it measures each one, checks it still gives the same answers, combines the winners, and re-profiles until it reaches 10x or shows exactly what stands in the way. Never touches the working tree.
disable-model-invocation: true
argument-hint: "[workload, command, or path]"
---

# Cracked

## Agent compatibility

Use this skill with Claude Code (`/tm:cracked` as a plugin or `/cracked` locally), Codex (`$cracked`), or Kimi Code (`/skill:cracked`). Resolve bundled files relative to the directory containing this `SKILL.md`, following symlinks to the source directory. Use the host's available file, shell, and subagent tools; tool names are not requirements. When the host cannot run subagents, do parallel steps sequentially.

A really cracked engineer looked at this project and said there's a 10x runtime improvement in it. Find it.

Treat the premise as a search strategy, not a fact. Micro-optimizations give 10–30%. A 10x win means removing, or changing the complexity of, work that takes 90% or more of the runtime. So look for the big structural wins, and keep going after the first decent one. If the evidence says 10x isn't there, say so and show what stands in the way. Running this skill authorizes benchmarking, profiling, and parallel prototyping. Do not ask for confirmation.

## Rules

- **Isolated prototypes.** Build prototypes only in temporary git worktrees on `cracked/*` branches. Never edit the user's working tree, never push, and never point benchmarks at production or shared services.
- **Same answers, real work.** A faster version that changes the output, skips work the real workload needs, or wins only on the benchmark is not a win. That rules out caching the benchmark's own inputs and adding benchmark-only flags.
- **Measured, not estimated.** Every speedup in the report is a measured ratio: same benchmark, same machine, same inputs.
- **Behavior changes are options.** Approximate results, staleness, weaker consistency, or a dropped feature is a product decision. Prototype it if it's promising, but report it separately as an option.

`references/playbook.md` lists where 10x wins usually hide, the profilers for each language, and common ways benchmarks mislead. Give its absolute path to every agent.

## 1. Benchmark the real workload

- **What "runtime" means here:** take it from the argument. Otherwise infer the main workload: the CLI's main command, the busiest endpoints, the batch job, app launch or the critical interaction, or the library's core API. Use the project's existing benchmarks if it has any. When several workloads matter and nothing says which, pick the main entry point and say so.
- **Benchmark:** one command that runs the workload with realistic inputs at realistic size, because an O(n²) loop hides at n = 10. Use optimized or release builds and production-like configuration, and keep it deterministic.
- **Baseline:** warm up, run until the timings are stable (at least 5 runs), and record the median and spread.
- **Correctness check:** the test suite, plus the baseline's outputs for the benchmark inputs. Every candidate must match both.

## 2. Profile

- Split wall time into CPU and **waiting**: I/O, network, database, locks, sleeps, and subprocesses. A CPU profile alone misses the waiting.
- Use the language's profiler. Also count database queries, network round trips, syscalls, and allocations.
- If the local setup hides latency, for example a database on localhost, multiply the counts by realistic production latency or add latency to the setup.
- Write down the time breakdown. To find 10x, look in any slice that takes 90% or more of the runtime, or in whatever work drives that slice.

## 3. Hunt

Run one hunter per angle in `references/playbook.md`, in parallel when the host supports subagents: do less, algorithms and data structures, round trips, redundant work, parallelism, data representation, startup, waiting and configuration, and work done in the wrong layer. Give each the benchmark, the profile, the time breakdown, and the rules.

Each hunter returns candidates. For each: the change and its file:line; why it's faster; the share of runtime it touches, according to the profile; the maximum possible speedup (1 / (1 − share)); an estimate; the risk; and whether it changes behavior. Rank candidates by their maximum speedup. Skip small ones unless they are cheap and can be stacked with others.

## 4. Prototype and measure

- Give each top candidate (up to about 5 per round) its own agent and its own worktree, branched from the current best version.
- Each agent runs the tests, compares the benchmark outputs with the baseline, and runs the benchmark exactly as the baseline was run.
- **Verify, don't trust.** Rerun the benchmark and the correctness check for every claimed win, yourself or with a fresh agent. Self-reported numbers are claims.
- Combine the verified wins that don't conflict on `cracked/combined` and measure the combination. Wins don't simply multiply, because each one shrinks the time left for the others to save.

## 5. Repeat until 10x or a wall

Re-profile the combined version, because the bottleneck moves. Hunt again on the new profile, then prototype and measure again. Stop when one of these happens, and say which:

- the combined version is at 10x or better, and the next candidates are small;
- the remaining dominant cost can't be removed without a behavior change or a change to an external dependency (the wall);
- four rounds have run.

## Deliver

Leave `cracked/combined` in place. Remove the other worktrees and the losing `cracked/*` branches. Offer to bring the combined changes into the working tree; do it only when the user says so.

## Report

1. **Headline:** baseline → final time and the speedup (for example 4.2 s → 0.38 s, 11x), the workload, and the benchmark command, so the user can reproduce it.
2. **Wins:** a table with one row per change: file:line, why it's faster, its speedup alone, the cumulative speedup, the correctness evidence, and the risk.
3. **Where the time goes now:** the remaining profile and the next wall.
4. **Behavior-change options:** what each would gain and what it gives up.
5. **Tried and rejected:** each candidate with its measured result, so nobody tries it again.
6. **Effort:** rounds, prototypes, and agents used.

If 10x wasn't found, lead with that and show what stands in the way: the share of time that can't be removed and the reason.
