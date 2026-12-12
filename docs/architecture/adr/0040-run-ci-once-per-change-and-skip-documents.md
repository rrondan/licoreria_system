# ADR-0040: Run CI once per change, and not for changes to documents only

Status: Accepted
Date: 2026-12-11
Accepted: 2026-12-11, by the project owner.

> **Scope.** When the two workflows start. This refines the triggers in rule 3 of ADR-0019 ("`push`
> to any branch and `pull_request`") and in rule 2 of ADR-0035 ("on every push"). The rest of both
> ADRs stands.
>
> The pull request that brings this ADR also changes what the Windows workflow checks, and installs
> Flutter through FVM in both. None of that is decided here: it is what ADR-0015, ADR-0018 (rule 6)
> and ADR-0019 (rules 2 and 3) already asked for.

## Context

Both workflows start on every push to any branch and on every pull request. While a pull request is
open, each commit therefore runs everything twice: once for the push and once for the pull request.

Measured on 2026-12-11, over the four days since the first pull request:

- 207 runs. In 78 cases the same workflow ran for both events on the same commit.
- 4 pull-request runs and 4 runs on `main` were for changes to documents only.

No gate reads a document: neither workflow, nor the tests, nor the files in `tool/` open anything
in `docs/` or any `.md` file, and none is an asset of the app.

This costs no money. The repository is public, and GitHub does not charge for its standard runners
in public repositories ([GitHub, Actions
billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)). It costs
attention: every commit shows four checks, two of them repeated, and a pull request is ready only
when the slowest has finished. It would also cost money if the repository ever became private.
GitHub lists the usage of those four days at USD 29, against the USD 12 a month its free plan
includes for private repositories.

## Decision

Both workflows start:

1. **on a pull request**, when it is opened and on each push to it;
2. **on a push to `main`**, which checks the merged result and publishes the Windows build of
   `main`;
3. **by hand** (`workflow_dispatch`), for a branch that has no pull request yet.

They do not start when **every** file changed is a document: a file under `docs/`, or a `.md` file.
For a pull request, GitHub compares the whole pull request, not its last push. One that changes
code keeps running in full, even when its last commit only touches a document.

A file counts as a document only while no gate, test or build reads it. The change that makes one
of them read a document takes its path out of the filter, in the same pull request.

macOS keeps running next to Windows on every pull request, so ADR-0035 keeps its purpose: a red
macOS build is seen before the merge.

## Alternatives considered

**Keep both triggers on every push (ADR-0019 as written).** Rejected: while a pull request is open,
the push run adds nothing to the other one. Its one advantage is a branch checked before it has a
pull request, and starting the workflow by hand, or opening the pull request as a draft, covers
that.

**Run on push only, and drop `pull_request`.** Also one run per commit, and a branch is checked
from its first push. Rejected: a push run checks the branch alone. The pull-request run checks the
branch merged with `main`, which is what will exist after the merge. It would also leave the filter
looking at each push, so the last commit of a pull request could end up with no check.

**Run macOS only on `main`.** It is about three quarters of the listed price. Rejected while the
repository is public: the runs are free, and a break would be found after the merge instead of
before. It is the first thing to change if the repository becomes private.

## Consequences

### Positive

- One run of each workflow per commit. The 207 runs measured would have been 104.
- A pull request shows two checks, not four.
- The check says whether the merged result works, not only the branch.

### Negative and accepted costs

- A branch with no pull request is not checked, and publishes no Windows build, unless someone
  starts the workflow by hand.
- GitHub does not run these workflows while a pull request has a merge conflict. The conflict is
  resolved first.
- Nothing enforces the rule about documents that a gate starts to read. It depends on the review.
- Neither check can be made **required** with this filter: GitHub leaves the check of a skipped
  workflow pending, and that blocks a pull request that only changes documents ([GitHub, workflow
  syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)).
  Today `main` requires only the `audit-pr` status, which does not depend on them.
