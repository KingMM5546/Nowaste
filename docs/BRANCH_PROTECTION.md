# Private repository branch protection: required manual setup

**Current verified state:** GitHub's rulesets API returned HTTP 403: "Upgrade to GitHub Pro or make this repository public to enable this feature." The ChatGPT GitHub connector cannot write rulesets. Until this is resolved, main is protected by **process and CI only**, not by enforced server-side branch protection.

## Recommended setup after enabling GitHub Pro or an eligible Team plan
1. Keep the game repository PRIVATE.
2. Visit repository Settings → Rules → Rulesets. Create an ACTIVE branch ruleset **Protect production**, targeting exactly main.
3. Require PR before merge. Require checks from the actual Actions check names: **validate** (Godot Validation) and **verify_provenance** (Promotion Policy). Require an up-to-date branch when practical. Block deletion and force pushes. Do not add bypass actors.
4. Create equivalent ruleset for staging (PR, checks, no forced pushes/deletes). Optional ruleset for dev (PR+checks). Test rule availability using a low-risk PR—do NOT test using a force push to production.
5. Never require a check until it has actually run and appeared in GitHub; otherwise merges may be locked pending forever.

## Solo owner approval
GitHub does not let PR authors approve their own PRs. If you are currently the only human with write access and PRs are authored under your GitHub account, do NOT set required approving reviews=1. Use PR + checks, document your decision, and personally merge the release PR. Introduce one independent required review only once another trusted collaborator exists.

Refer to GitHub's current ruleset documentation for plan and availability requirements.
