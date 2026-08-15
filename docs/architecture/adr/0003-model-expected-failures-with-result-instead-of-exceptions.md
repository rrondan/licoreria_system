# ADR-0003: Model expected failures with `Result<T,E>` instead of exceptions

Status: Accepted
Date: 2026-08-12

## Context

In the POS, most failures are **expected and actionable**, not exceptional: insufficient stock,
printer out of paper, a uniqueness constraint violation when recording a sale, session already
closed. If those failures travel as exceptions, a function's return type says nothing about what can
go wrong, and forgetting one `try/catch` is enough to kill the app mid-transaction.

The reference project solved this with its own `Result<T,E>` and it is its best decision: it is the
only pattern in that codebase entirely independent of transport, and therefore the most transferable
to a context where the data source is SQLite and a printer rather than HTTP.

## Decision

Every repository and use case method returns `Future<Result<T, AppError>>`. Exceptions are reserved
for programming errors (bugs), not for business or infrastructure failures.

Reactive reads do **not** travel through this channel: they return a bare `Stream<T>`.
`Stream<Result<T, AppError>>` does not exist (ADR-0022).

The sealed `Result` from the reference project is replicated:

```dart
sealed class Result<T, E extends AppError> { ... }
final class Success<T, E extends AppError> extends Result<T, E> { final T data; ... }
final class Error<T, E extends AppError>   extends Result<T, E> { final E error; ... }
```

Key points kept as-is:

1. `E extends AppError` — the parameter is **bounded**, so the compiler prevents returning an error
   that does not belong to the domain taxonomy (see ADR-0004).
2. The names `Success`/`Error` instead of `Left`/`Right`: they read without mental translation.
3. Consumed with Dart 3 **exhaustive pattern matching**
   (`switch (result) { case Success(): … }`).
4. The combinators `map`, `mapError`, `flatMap`, `fold`, `getOrElse`, `dataOrNull` and the async
   extensions (`mapAsync`, `flatMapAsync`) are included.
5. No external dependency is added (`dartz`, `fpdart`, `either_dart`).

Boundary rule: converting an infrastructure exception into an `AppError` happens in **one kind of
place only**, the datasource (see ADR-0009); the repository merely re-propagates with
`on AppError catch (e) => Error(e)`; the BLoC extracts `error.message`.

## Alternatives considered

**Exceptions with `try/catch` at every layer.**
Rejected because the method signature does not document the possible failures and the compiler does
not force handling them: Dart has no checked exceptions. In a POS that means the "no stock" path can
go unhandled until it happens in production. The reference project keeps a residue of this approach
and shows the exact cost: one of its datasources contains an **unreachable**
`if (error is AppError) rethrow`, because `AppError` does not implement `Exception` — dead code that
nobody detected because the exception flow is not type-verifiable.

**`Either<L,R>` from `dartz` or `fpdart`.**
Rejected on ergonomics and dependency grounds. `Left`/`Right` do not communicate intent (you have to
remember the error is the left one), their API drags in functional-programming vocabulary that adds
nothing here, and it adds an external dependency for something Dart 3 already solves with
`sealed class` + pattern matching. The reference project documents this choice explicitly in its own
`Result` header: "replaces `Either<Failure, T>`".

**Returning `T?` (null) to signal failure.**
Rejected because it collapses every failure into a single value with no information: "could not
print" and "out of paper" would both be `null`, and the person at the register needs to know which
one in order to act. The reference project uses exactly this anti-pattern in its two search-history
slices, where any failure becomes an empty list, and the result is that corrupted data is
indistinguishable from "no data".

## Consequences

### Positive

- Every method signature documents that it can fail, and the exhaustive `switch` forces handling it.
- The pattern is **transport-independent**: it works the same for drift, printer FFI and, in phase
  6, Supabase. It is the piece that makes adding sync leave the shape of the code unchanged.
- Zero external dependencies.
- Expected errors cannot take down the app through a forgotten `catch`.
- It makes testing the failure path easy: constructing `Error(AppError.persistence(...))` is trivial
  compared with simulating an exception.

### Negative and accepted costs

- **Verbosity**: every call requires unwrapping the `Result`; you cannot just chain with `await`. In
  long chains you need `flatMap` or nested `switch`es.
- `Result` does **not** capture exceptions automatically: if a datasource forgets its `try/catch`,
  the exception escapes anyway. The discipline moves to the base class in ADR-0009, and that is the
  single point to review.
- Awkward coexistence with APIs that throw (drift, FFI): there is always a boundary where
  translation happens, and that boundary must be in one place or it degrades. The reference project
  provides the counterexample: 1 of its 8 features stepped outside the pattern and lost all error
  classification without anything detecting it.
- Risk of "decorative Result": if `Result` is returned but the `Error` is ignored (as the reference
  project's history slices do, returning empty lists), you pay the verbosity without the benefit.
  Repositories **cannot** have methods without an error channel.

## Empirical evidence

From the audited codebase:

**The pattern, implemented and in production**
- A `sealed class Result` of ~120 lines with `Success`/`Error`, the full set of combinators (`when`,
  `map`, `mapError`, `flatMap`, `fold`, `getOrElse`, `dataOrNull`, `errorOrNull`), the async
  extensions and three convenience aliases. Zero external dependencies.
- The base use case contract returns `Future<Result<R, AppError>>`.
- **8 of the 10 repository contracts** return `Future<Result<T, AppError>>`.

**What motivates the boundary rules**
- **2 repository contracts without `Result`** — both search-history ones — whose errors dissolve
  into empty lists. It is the only hole in the pattern, and it coincides exactly with the two slices
  where corrupted data became indistinguishable from "no data".
- 1 datasource with dead code (an unreachable `rethrow`) from trusting the exception flow instead of
  the return type.
