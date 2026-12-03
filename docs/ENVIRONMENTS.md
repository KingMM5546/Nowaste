# NoWaste: Dev / Staging / Production

**Production branch = main.** All environments are branches of one canonical GitHub repo, not separate ZIPs. No experimental code is promoted automatically.

| Environment | Branch | Intent | Review |
| --- | --- | --- | --- |
| Development | dev | Continuous integration of CI-tested feature/QA/asset work | Responsible AI agent self-merges passing PR; owner reviews complete Dev builds |
| Staging | staging | Release candidate for regression and Windows playtesting | **Creative Director approves dev → staging promotion** |
| Production | main | Stable production code, tagged verified builds only | **Creative Director gives final staging → main approval** |

## Promotion path
1. Each Codex agent creates a focused feat/, fix/, chore/, art/, qa/, docs/, test/, refactor/, perf/ or hotfix/ branch from **dev**, using an isolated worktree.
2. Open feature PR into **dev**. The responsible AI agent runs relevant native tests and attaches genuine evidence, verifies all three exact-head PR CI workflows are green, updates its branch to latest dev and **may merge into dev without owner line-by-line approval**, following [Dev merge guard](DEV_AUTOMERGE.md). If merged Dev breaks, use [safe rollback](DEV_ROLLBACK.md).
3. After the Creative Director plays the integrated **Dev build** and records a personal approval, request a **dev → staging** candidate PR. Run CI, export/test a real Windows build, record exact SHA and known issues. **Agent cannot approve or merge the promotion.**
4. Open **staging → main** PR ONLY after the Creative Director accepts staging. CI must pass and owner records a personal final release approval. The owner merges the PR and tags the exact tested production commit (e.g., v0.1.0-alpha.1).
5. Sync release-only changes back into dev through PR; use merge commits for environment promotions to keep history auditable.

**Forbidden:** feature → staging, feature → main, dev → main, direct pushes to **any** shared environment branch, force pushes, agent-managed staging/main promotions and untested export claims. Emergency patches still use dev → staging → main unless owner expressly authorizes an exception. Routine dev feature merges are AI-owned and CI-gated, not owner-gated.

## Current delivery posture (December 3, 2026)
Foundation and studio changes are in dev. PRs #15, #18, #19 and #63 were merged into dev; the current phase is Gate 1 visual/integration polish. `staging` and `main` have not been promoted to contain all Dev changes. The Creative Director reviews the **combined Dev build** before authorizing Staging, not each individual agent feature PR. View live PR/CI state in GitHub rather than treating this snapshot as current.

## Important limitation
A GitHub Actions job can reject an invalid PR route but cannot prevent a direct push. Real server enforcement requires protected branches and an eligible GitHub plan, currently unverified/unavailable for this private repository. Native GitHub auto-merge is disabled. AI Dev merging is via the explicit checked process, not a privileged bypass bot. See docs/BRANCH_PROTECTION.md.

Local clone: C:\NoWaste. Check the exact branch and commit before demos:
~~~powershell
cd C:\NoWaste
git status --short --branch
git rev-parse --short HEAD
~~~
