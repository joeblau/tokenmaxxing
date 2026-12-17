# Cracked playbook

## Where 10x hides

One hunter takes each angle. The biggest wins are usually at the top of this list: work
that can be removed beats work that can be made faster.

### 1. Do less

- Results computed and then discarded, filtered out, or overwritten.
- Computing everything when only the first item, a count, or a yes/no answer is needed.
- Eager loading of data, relations, or modules that most runs never touch.
- Work repeated on every run whose inputs rarely change. Precompute it at build or deploy time.
- Features or steps that run on every request but matter only in rare cases.

### 2. Algorithms and data structures

- Nested loops over the same collections; repeated `contains` checks on lists or arrays.
- Sorting inside a loop; re-sorting data that is already sorted; linear scans for lookups.
- String building by repeated concatenation; regexes compiled inside loops.
- Quadratic cost hidden in a library call made per item (`list.index`, `Array.includes`, `remove(0)`).
- Too much recursion or backtracking; a missing index on a hot lookup.

### 3. Round trips

- N+1 queries: one query per row instead of one join or one `IN` query.
- Sequential network calls that are independent; per-item API calls where a batch endpoint exists.
- Missing database indexes; `SELECT *` or whole-table fetches filtered in application code.
- Unbuffered or line-at-a-time I/O; `fsync` per item; many small writes instead of one large one.
- Chatty protocols: one request per field, per page, or per retry.

### 4. Redundant work

- The same value computed repeatedly with the same inputs: missing memoization or caching.
- Files, configs, or templates re-read and re-parsed per call.
- Clients, connections, thread pools, or compiled models created per request instead of once.
- Data serialized and deserialized repeatedly between layers of the same process.

### 5. Parallelism

- Independent work done serially: across cores, across requests, across I/O waits.
- A blocked event loop or main thread; synchronous I/O in async code.
- Lock contention, an over-broad critical section, or a global interpreter lock limiting a CPU-bound hot path.
- Pools sized too small: connection pool of one, single worker, concurrency limit of one.

### 6. Data representation

- Boxing, dynamic dispatch, or dictionary-of-objects layouts on a hot path where flat arrays or structs would do.
- Row-by-row processing where columnar or vectorized processing applies (NumPy, Arrow, SIMD, SQL aggregates).
- Large buffers copied instead of borrowed or sliced; allocations inside tight loops.
- Heavy text formats (JSON, XML) on internal hot paths where a binary format or no serialization would do.

### 7. Startup

- Heavy imports or module initialization that run before any work starts; load them lazily.
- Repeated cold starts: new processes or containers spawned per task, JIT warmup paid every run.
- Interpreted startup that could be a long-running process, a snapshot, or an ahead-of-time build.

### 8. Waiting and configuration

- Sleeps, polling intervals, fixed timeouts, or backoff on the normal, successful path.
- Debug builds, development mode, verbose logging, assertions, or profiling hooks in the measured workload.
- Compression, caching, keep-alive, or HTTP/2 disabled; JIT or optimizations turned off.
- Self-imposed rate limits or concurrency limits set far below what the system can handle.

### 9. Work done in the wrong layer

- Aggregation, filtering, or joins done in application code instead of the database.
- Loops in an interpreted language over data a native library could process in one call.
- A general-purpose tool doing a specialized job (a regex where a parser fits, or the reverse).
- Work on the client that the server could do once, or the reverse.

## Profilers

Measure whole commands with `hyperfine --warmup 3 '<command>'` where available.
Otherwise use a harness with warmup runs and at least five measured runs. Report the median.

- **Python:** `py-spy record` (sampling, works on a running process), `scalene` (CPU, memory, and native code), `cProfile`, `line_profiler`, `python -X importtime`.
- **Node and JavaScript:** `node --cpu-prof`, `clinic flame` and `clinic doctor`, `0x`; the browser DevTools Performance panel for frontend runtime.
- **Go:** `pprof` (`go test -bench . -cpuprofile`), `go tool trace` for scheduling and blocking.
- **Rust:** `cargo flamegraph`, `samply`, `perf`, `criterion` for benchmarks. Confirm `--release`.
- **JVM:** async-profiler, Java Flight Recorder.
- **Swift and Apple platforms:** Instruments Time Profiler (`xctrace record --template 'Time Profiler'`), Release builds.
- **C and C++:** `perf record`, `valgrind --tool=callgrind`, optimized builds.
- **Ruby:** `stackprof`, `rbspy`.
- **Waiting:** `strace -c` or `dtruss` for syscalls; database query logs and `EXPLAIN ANALYZE`; request counts per operation; tracing spans where the project has them.

## How benchmarks mislead

- Inputs too small to expose complexity; data that fits in cache only at benchmark size.
- Warm runs measured against cold ones, or the reverse; first-run JIT or disk cache effects.
- Debug builds, development configuration, or a profiler attached while timing.
- A database or service on localhost hiding network latency that production pays.
- Microbenchmarks whose work the compiler removes because the result is unused.
- Noise: CPU frequency scaling, thermal throttling, background load. Re-run anything that looks too good.
- An output that changed without anyone noticing. Compare outputs with the baseline on every run.
