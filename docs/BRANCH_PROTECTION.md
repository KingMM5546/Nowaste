# Private repository branch protection: required manual setup

**Current verified state (December 3, 2026):** GitHub reports `protected=false` for **dev, staging and main**, `allow_auto_merge=false` for this private repository, and rulesets API 403: "Upgrade to GitHub Pro or make this repository public to enable this feature." The ChatGPT GitHub connector cannot write rulesets or repository auto-merge settings. Until owner resolves this, all three environments rely on **documented process and CI only**, not true enforced server-side branch protection. No privileged merge bot is deployed.

## Recommended setup after enabling an eligible GitHub plan
1. Keep this game repository **PRIVATE**.
2. In repository Settings → Rules → Rulesets (or Settings → Branches for classic branch protection), create **active** rules protecting all three branches: `dev`, `staging`, `main`.
3. **Dev:** require a PR, up-to-date test results where feasible, and the **three distinct check jobs**: `validate` (Godot Validation), `verify_provenance` (Promotion Policy), `verify_role` (Attribution Policy). Set required human approvals to zero while a trusted independent reviewer is unavailable; allow agents to merge PRs **only into dev** after checks. Disallow force push/delete and unexpected bypass.
4. **Staging/Main:** require PR and the same passing checks; no forced pushes/deletions. The Creative Director retains personal approval and actual merge authority. A required reviewer approval count of 0 alone cannot prevent a bot from merging these branches; use restricted permissions/rules or a trusted release process and confirm the owner-only boundary actually works.
5. Optionally enable **Allow auto-merge** in repository General settings when eligible. GitHub's native auto-merge requires qualifying repo settings/merge requirements; it must not be enabled on staging/main promotion PRs.
6. Test safe nonproduction PRs. Verify effective protection in the GitHub UI/API before claiming this safeguard is active. Do **not** test by direct force-pushing to main.
7. Never require a check until it has appeared in GitHub; otherwise future PRs can be locked pending forever.

## Solo owner approval
GitHub does not let PR authors approve their own PRs. If you are currently the only human with write access and PRs are authored under your GitHub account, do **not** require a human PR approval for routine Dev merges. Use required PR checks and an [agent-side guard](DEV_AUTOMERGE.md), then ensure **Staging and Production** releases still require your personally recorded approval and manual merge. Introduce a required independent review only when a trusted separate reviewer is available.

Refer to GitHub's current ruleset documentation for plan and availability requirements.
