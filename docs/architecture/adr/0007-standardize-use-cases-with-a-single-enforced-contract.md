# ADR-0007: Standardize use cases with a single, enforced contract

Status: Accepted
Date: 2026-08-12

## Context

POS operations have rules that belong neither to the UI nor to persistence: validating there is
stock before selling, checking the session is open, calculating change, orchestrating "record sale +
decrement stock + record cash movement + enqueue printing". That is a use case's job.

The reference project defines a base `UseCase<R, Params>` contract and then **8 of its 24 use cases
ignore it**, using named arguments with their own signatures. The result is that the contract exists
but means nothing: you cannot write a generic decorator (logging, timing) or treat use cases
uniformly.

A second observed problem: a good share of those use cases are pure one-line forwarding to the
repository, without validating or orchestrating anything, which adds a layer out of ceremony.

## Decision

Define a single contract in `core/usecase/usecase.dart` and **require it without exceptions**:

```dart
abstract class UseCase<R, Params> {
  Future<Result<R, AppError>> call(Params params);
}
class NoParams { const NoParams(); }
```

Rules:

1. Every use case `implements UseCase<R, Params>`. Signatures with their own named arguments instead
   of the contract are **forbidden**.
2. A single public method: `call`, invocable as a function (`await myUseCase(params)`).
3. `Params` is a class with structural equality (Freezed), not a map or loose parameters. No
   parameters → `NoParams`.
4. **A use case must justify its existence**: it validates, orchestrates several sources, or applies
   a business rule. A method that only does `return _repository.x(params.y)` **is not created**; the
   BLoC uses the repository directly. This rule is new and corrects an excess of the reference
   project.
5. Use cases are the natural place to construct `AppError.validation` and `AppError.business`
   (ADR-0004): they are the only error rules born of the domain rather than of infrastructure.
6. A use case may compose other use cases or several repositories; that is what distinguishes it
   from a repository.

On the transactional boundary (recording a sale touches several tables): **ADR-0024** resolves it.
The repository exposes an atomic business operation (`recordSale(...)`) and the use case validates
before invoking it. Rule 6 allows the use case to orchestrate, but never to open the transaction:
that would leave it knowing the database.

## Alternatives considered

**No use case layer: the BLoC calls the repository.**
Rejected as a general rule because business rules would end up in the BLoCs, where they mix with
event handling and state emission, and where testing them requires `bloc_test` instead of a simple
unit test. Besides, the same rule ("do not sell without stock") would have to be replicated in every
BLoC that sells. **Partially accepted** in rule 4: for trivial reads with no associated rule, this
alternative *is* the correct one, and the reference project demonstrates the cost of not admitting
it — it has use cases that only forward one line.

**One application service per feature** (a class with several methods: `SaleService` with `record`,
`void`, `applyDiscount`).
Rejected because it groups unrelated operations into a class that accumulates dependencies: the
service would need every repository for every one of its operations, and testing one would require
building mocks for the others. One use case per operation keeps every dependency justified. Accepted
trade-off: many more files.

**Keeping the contract as a recommendation rather than an obligation** (which is what the reference
project does de facto).
Rejected on direct evidence: 8 of 24 deviated, and the contract became useless for any generic
purpose. A contract that admits exceptions is not a contract, and its only effect is a false sense
of uniformity. If it is adopted, it is enforced with lint/CI (ADR-0019).

## Consequences

### Positive

- Real uniformity: every use case is invoked the same way, which enables generic decorators (timing
  a sale, logging every cash operation) without touching each class.
- Business rules end up in small classes, testable without UI or a database: a "do not sell without
  stock" test is a repository mock and an assertion.
- Rule 4 heads off the most common criticism of this layer (empty indirection) by making explicit
  when **not** to create a use case.
- `Params` with structural equality makes it possible to verify in a test that it was invoked with
  the exact arguments.

### Negative and accepted costs

- One `Params` class per operation: a lot of boilerplate for two-parameter operations. The reference
  project avoided it for precisely this reason in 8 cases, and that pressure will be real here too.
- A single-`Params` contract is rigid: operations with many optional arguments end up less readable
  than with named arguments. Accepted in exchange for uniformity.
- Rule 4 requires judgement and can generate debate about what counts as "trivial"; the operational
  criterion is: if the body is a single forwarding line, it is not a use case.
- The transactional boundary is outside this ADR and is the highest-risk part (a half-recorded sale
  is corruption of the business's data). ADR-0024 closes it, and it must be settled before
  implementing sales.

## Empirical evidence

From the audited codebase, across 24 use cases:

**The contract, and an example of a use case that does justify itself**
- An `abstract class UseCase<R, Params>` with `Future<Result<R, AppError>> call(Params)` and a
  `NoParams` with structural equality.
- The best example found: a use case that **decides** between two repository methods based on an
  input flag — real orchestration, which is what rule 4 demands.
- A BLoC composing two use cases and deciding that the second one's failure is not critical:
  orchestration in the right place when there is no domain rule to apply.

**What motivates rules 1 and 4**
- **8 of 24 use cases do not implement the contract**: they use named arguments with their own
  signatures. The contract exists but cannot be used generically.
- Of those 8, several are also **a single forwarding line**, with no validation or orchestration,
  and return bare values without `Result` (also violating ADR-0003).
- One case conforming to the contract but which is pure forwarding: it satisfies rule 1 and fails
  rule 4. The two rules are independent and both are needed.
