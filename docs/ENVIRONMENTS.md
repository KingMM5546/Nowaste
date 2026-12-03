# NoWaste: Dev / Staging / Production

**Production branch = main.** All environments are branches of one canonical GitHub repo, not separate ZIPs. No experimental code is promoted automatically.

| Environment | Branch | Intent | Review |
| --- | --- | --- | --- |
| Development | dev | Integration of CI-tested feature/QA/asset work | Codex technical reviewer; creative owner approves significant visuals/gameplay |
| Staging | staging | Frozen candidate for actual Godot Windows playtest | Creative owner approves dev → staging promotion |
| Production | main | Stable production code, tagged verified builds only | Creative owner gives final staging → main approval |

## Promotion path
1. Each Codex agent creates a focused feat/, fix/, chore/, art/, qa/, docs/, test/, refactor/, perf/ or hotfix/ branch from **dev**, using an isolated worktree.
2. Open feature PR into **dev**, passing Godot CI plus relevant asset or physics tests; attach actual visual evidence when changing appearance.
3. Open **dev → staging** PR for an agreed release candidate. Run CI, export/test a real Windows build, record exact commit SHA and known issues. Do not auto-merge.
4. Open **staging → main** PR ONLY after user accepts staging. CI must pass and the release owner records final approval. Tag the exact merged/tested production commit (e.g. v0.1.0-alpha.1).
5. Sync release-only changes back into dev through PR; use merge commits for environment promotions to keep history auditable.

**Forbidden:** feature → staging, feature → main, dev → main, unreviewed direct pushes to main, force pushes, untested export claims. Emergency patches go through dev → staging → main unless the owner explicitly authorizes a documented exception.

## Initial state
Foundation PR #1 already merged into main and passed Godot CI. Both dev and staging were seeded from THAT production foundation, not from unfinished studio work. First-street PR #3 now targets dev; studio PR #4 remains separately reviewed. Staging and main intentionally match until the first approved dev promotion.

## Important limitation
A GitHub Actions job can REJECT a nonstandard PR path, but cannot prevent a direct push. Real server enforcement requires branch rules, currently unavailable for this private repository on its current GitHub plan. See docs/BRANCH_PROTECTION.md.

Local clone: C:\NoWaste. Check the exact branch and commit before demos:
~~~powershell
cd C:\NoWaste
git status --short --branch
git rev-parse --short HEAD
~~~
