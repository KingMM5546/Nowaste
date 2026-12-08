# Issue #9: Dev ruleset smoke-test record

This file is intentionally nonfunctional. It was added in an isolated QA branch to verify GitHub server-side ruleset enforcement **on the Dev branch only**.

Target: `dev`  
Scope: documentation only, no Godot source, assets, workflows or promotion changes  
Intended checks: `validate`, `verify_provenance`, `verify_role`  
Protected branches not touched: `staging`, `main`

## Validation procedure

1. Open a normal pull request with this document as its only changed file.
2. Observe whether GitHub blocks merging while required checks are pending.
3. Confirm all three named checks appear from GitHub Actions and test on the exact PR head.
4. Do not merge until the co-director has reviewed the protection results. Record pass/fail under Issue #9.
5. Verify the same three rulesets separately against branch metadata without altering staging or production.

**Important:** PR-check enforcement is separate from the unattended agent privilege boundary. Agents must never be given unrestricted credentials capable of promoting Staging or Production.

CI trigger investigation: this branch was updated through the connected GitHub integration to check whether a pull_request synchronize event starts the required checks. No release branch is modified.

