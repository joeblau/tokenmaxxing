# Invariant lenses

Each lens is a set of questions to ask of the code. A slice hunter applies all of them
to every file it reads. A lens hunter applies one of them across the whole app,
tracing every writer and reader of the state it concerns.

## 1. Shape and presence

What does the code assume exists, is non-null, is non-empty, or has a particular shape?

- Optional fields treated as required, sometimes only after a lifecycle point: "after onboarding, the user has a profile."
- Collections indexed at `[0]`, `.first`, or `.last`, or passed to `min`/`max`, without an emptiness check.
- Parsed data (JSON, query strings, files, regex captures, `split(...)[n]`) used as if it matched the expected shape.
- Maps and dictionaries indexed by keys assumed present.
- Enums or string unions with a `default` branch that throws, logs "unreachable", or silently does nothing.

## 2. Identity, uniqueness, and references

What does the code assume about how many of something exist, and whether it still exists?

- A lookup by a non-key field (email, slug, external ID) that takes the first result or expects exactly one.
- Check-then-insert uniqueness ("does this exist? if not, create it") without a unique index.
- References with no foreign key; soft deletes that leave references pointing at "deleted" rows; IDs from other services assumed valid.
- One-to-one relationships stored as one-to-many; trees and parent chains assumed acyclic; ownership assumed exclusive.

## 3. Cross-field and derived consistency

What must agree with what?

- Totals equal to the sum of their parts; counters equal to the rows they count; denormalized copies equal to their source; caches and search indexes matching the database.
- Ordered pairs: `start <= end`, `min <= max`, `quantity <= stock`.
- State that implies fields: `status == shipped` implies `shipped_at` is set; `deleted` implies no active sessions.
- Two writes that must both happen (row plus audit log, charge plus order) but have no transaction or outbox.

## 4. State, lifecycle, and ordering

What does the code assume about sequence?

- State machines whose transitions are enforced only by which buttons the UI shows.
- Init before use, open before close, configured before called, called exactly once.
- Events, messages, or webhooks assumed to arrive in order, exactly once, or never retried; handlers that are not idempotent.
- Query results with no `ORDER BY` that are used as if ordered; lists assumed sorted (binary search, merges, "latest is last").
- Migrations, backfills, or deploy steps assumed to have run before code that depends on them.

## 5. Concurrency and time

What does the code assume about who else is running, and when?

- Read-modify-write without a transaction, lock, or compare-and-swap; check-then-act races.
- A single writer, a single instance, a single worker; in-memory state, caches, locks, or scheduled jobs that are only correct with one process.
- Main-thread-only or actor-isolated assumptions crossed by callbacks.
- Clocks: timestamps assumed unique or increasing, timezones assumed UTC or local, DST, clock skew between machines, expiry checked with a different clock than it was set with.

## 6. Numbers, units, and text

What does the code assume about values?

- Divisors non-zero; quantities, prices, and balances non-negative; integers that never overflow or truncate on cast.
- Units: cents versus dollars, milliseconds versus seconds, 0–1 versus 0–100, bytes versus characters.
- Money in floating point; rounding applied at different points by different code.
- Text assumed ASCII, normalized, lowercased, trimmed, or of bounded length; emails compared case-sensitively in one place and insensitively in another; locale-dependent parsing and formatting.

## 7. External input and boundaries

What does the code trust from outside?

- Client input trusted because the client validates it; hidden fields and disabled controls assumed unmodified.
- Third-party API responses, webhook payloads, files, and imports assumed to match documentation, schemas, rate limits, or ordering.
- Pagination assumed to return everything in one page; results assumed bounded.
- Environment variables and config assumed present, well-formed, and consistent with each other; feature flag combinations assumed impossible.

## 8. Authorization and tenancy

What does the code assume about who is asking?

- Every query scoped to the current tenant or user, rather than relying on each call site to add the filter.
- The caller owns the object whose ID it sent.
- Admin-only code reachable only by admins because the link is hidden.
- IDs assumed unguessable; tokens assumed single-use or unexpired without a check.

## 9. Environment, deployment, and versions

What does the code assume about where and alongside what it runs?

- A writable, persistent, or shared filesystem; a specific OS, locale, or timezone.
- Every client on the latest version; mobile apps and old browser tabs that send old payloads for months.
- Server and database schema deployed together; old and new code never running at once during a rolling deploy.
- Services that share a database while each assumes it is the only writer.

## 10. Size and scale

What does the code assume stays small?

- Whole tables or result sets loaded into memory; N+1 loops assumed short.
- Request bodies, uploads, lists, and strings assumed bounded; recursion depth assumed shallow.
- Queues assumed to drain; retries assumed to stop.

## Checks that look like enforcement but aren't

- **Debug-only assertions:** Swift `assert`, C and C++ `assert` under `NDEBUG`, Python `assert` under `-O`, Rust `debug_assert!`. They disappear in production. Swift `precondition`, Kotlin `require` and `check`, and Rust `assert!` remain.
- **Compiler trust:** casts, `as!`, `!!`, TypeScript `!` and `as`, `any`, `@ts-ignore`, `# type: ignore`, `unsafe`. They tell the compiler to stop checking.
- **Erased types:** TypeScript types on `JSON.parse`, `fetch().json()`, or other external data. There is no runtime check.
- **Lenient decoders:** decoders and validators with defaults or coercion fill in missing or wrong fields instead of rejecting them.
- **Bypassed model validation:** ORM validations skipped by bulk updates (`update_all`, `QuerySet.update`, `updateMany`), raw SQL, imports, seeds, and migrations.
- **One validated path:** validation on the API path while admin tools, jobs, scripts, consumers, or other services write the same state directly.
- **Racing checks:** an application-level uniqueness or balance check with no constraint or lock. Two requests pass it at once.
- **Unchecked enum columns:** enums in code stored as strings or integers in the database with no CHECK constraint.
- **Client-side checks:** validation in the web form or mobile app only.
- **Detection, not prevention:** tests, monitors, and reconciliation jobs notice violations after the fact; they do not stop them.
- **Words:** comments, docs, naming conventions, and code review habits.

## Search signals

Signals point to reliance sites. They are leads, not findings: confirm each one by reading the code around it.

- **Swift:** `!` unwraps, `try!`, `as!`, `.first!`, `fatalError`, implicitly unwrapped `Type!`, `unowned`, debug-only `assert`.
- **Kotlin:** `!!`, `lateinit`, unsafe `as`, `.first()`, `.single()`.
- **TypeScript and JavaScript:** non-null `!`, `as`, `any`, `@ts-ignore`, `@ts-expect-error`, `JSON.parse`, `[0]`, `parseInt` or `Number` without a NaN check, `process.env.X!`, `Object.keys(x)[0]`.
- **Python:** `assert`, `cast(`, `# type: ignore`, `[0]`, `dict[key]`, `os.environ[...]`, `.get(...)` followed by attribute access.
- **Rust:** `.unwrap()`, `.expect(`, `unreachable!`, `unsafe`, `as` numeric casts, `[i]` indexing, `debug_assert!`.
- **Go:** ignored errors (`_ =`, `_, _ :=`), type assertions without `ok`, map reads assumed present, `[0]` on slices.
- **SQL and ORMs:** the first row of a query without `ORDER BY`; `LIMIT 1`, `.first()`, or `.get()` on non-unique columns; model declarations (`null=False`, `unique=True`, `@Column(nullable = false)`) that no migration enforces; bulk updates and raw SQL that skip model validation.
- **Comments:** a case-insensitive search for
  `should never|can't happen|cannot happen|impossible|always|never be|assum|guarantee|by construction|invariant|expected to|safe because|must (be|have|not)|TODO|FIXME|HACK|XXX`.
