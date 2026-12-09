---
description: Audits a pull request with a council of four reviewer agents and posts the verdict on GitHub
argument-hint: <PR number>
---

Audit pull request #$ARGUMENTS using the GitHub CLI (`gh`) and a council of reviewer agents.

Follow these steps strictly:

1. **Gather context.**

   - Run `gh pr view $ARGUMENTS --json title,body,baseRefName,headRefName,headRefOid` and
     `gh pr diff $ARGUMENTS` to get the PR's details and changes. For a large diff, save it to the
     scratchpad and hand the agents its path.
   - Read the complete affected files in the local repository when you need the surrounding context
     or the interfaces that call the changed code.

2. **Review council (in parallel).**

   Launch 4 independent sub-agents (Agent tool) to evaluate the diff from their specialty, ignoring
   trivial formatting (whitespace, commas, import order). Each one reports only evidenced findings,
   with `file:line`, a severity (blocking / suggestion) and a concrete failure scenario.

   - **Agent 1 (Security):** vulnerabilities, injection, exposed secrets or tokens, input validation,
     permissions, and real business data committed to this public repo.
   - **Agent 2 (Logic and performance):** bugs, unhandled edge cases, race conditions, invariants from
     `docs/domain/04-invariants.md`, and inefficient queries or loops.
   - **Agent 3 (Architecture):** unnecessary coupling, readability, duplication, and compliance with
     the prohibitions and conventions in `CLAUDE.md` and the ADRs.
   - **Agent 4 (QA):** unit and integration test coverage, and broken existing contracts. It **must
     also run** the analyzer and the test suite and report the real output, not only a static
     review:
     - Before running anything, confirm the local checkout is the PR's head: `git rev-parse HEAD`
       must match `gh pr view $ARGUMENTS --json headRefOid -q .headRefOid`. If it does not, report
       that and do not present the results as valid for the PR.
     - **Always** call `fvm` by its full path, because `%LOCALAPPDATA%\Pub\Cache\bin` may not be on
       `PATH`. **Never** use the bare `flutter` on `PATH`: it points to a different Flutter version
       from the one pinned in `.fvmrc`.

       ```powershell
       $fvm = "$env:LOCALAPPDATA\Pub\Cache\bin\fvm.bat"
       & $fvm flutter pub get
       & $fvm flutter analyze
       & $fvm flutter test --reporter compact
       ```

     - Report the number of analyzer issues and the passed/failed test counts, naming every failing
       test.
     - If it cannot run them, it must give the exact error. It may not conclude "cannot be run"
       without having tried the path above.

3. **Tech lead synthesis.**

   - Consolidate the four reports.
   - Filter out false positives and contradictions. **Verify every blocking claim against the code
     yourself** before accepting it.
   - Classify the real findings as **Blocking** (prevents merge) or **Suggestions** (optional
     improvements).
   - State the audit's limits honestly: anything a reviewer did not read, check or run.

4. **Publish the verdict on GitHub.**

   - Write a clear Markdown summary of the council's verdict to a file in the scratchpad.
   - If there are **0 blocking issues**, run:

     `gh pr review $ARGUMENTS --approve --body-file <file>`

   - If there are **1 or more blocking issues**, run:

     `gh pr review $ARGUMENTS --request-changes --body-file <file>`

   - If GitHub rejects `--approve` or `--request-changes` because the PR belongs to the
     authenticated user ("Can not approve/request changes on your own pull request"), post the same
     summary with `gh pr review $ARGUMENTS --comment --body-file <file>`. Say in the summary and in
     the terminal that the verdict was not recorded as a formal review state.
   - To correct a review already posted, edit it in place rather than posting a duplicate:
     `gh api -X PUT repos/{owner}/{repo}/pulls/$ARGUMENTS/reviews/<id> -F "body=@<file>"`. Keep a
     dated note of what changed instead of silently rewriting it.
   - Show the PR link and the verdict issued in the terminal.
