# Dev integration ownership — agent-owned, CI-gated

**Status:** Approved by the Creative Director on December 3, 2026. **Applies only to dev.**

## Roles and authority

| Boundary | Authority | Expected behavior |
| --- | --- | --- |
| Feature / art / fix / QA branch -> \`dev\` | Responsible AI agent | May open, maintain and merge its own PR once every required gate below passes. No routine owner merge request. |
| Combined \`dev\` build | AI agents + QA | Continuously integrate, rerun checks, resolve conflicts and promptly revert broken changes. \`dev\` is experimental and may be temporarily unstable. |
| \`dev\` -> \`staging\` | **Creative Director only** | Owner playtests an integrated Dev build and expressly approves a specific candidate for Staging. QA runs release-candidate acceptance. |
| \`staging\` -> \`main\` | **Creative Director only** | Only a tested staged candidate may be promoted; owner records personal go/no-go and decides when to publish. |

Personal owner decisions start with \`*\` **only when the owner personally writes them**. AI agents use their \`[Role]\` prefixes even when implementing an owner-requested policy. Merging to Dev is not personal approval of a game's visual style, quality score, design direction, or readiness for Staging.

## Agent merge procedure (required)

1. Work in a dedicated branch/worktree based on current \`dev\`, using the designated issue, stage/gate scope, and assigned files. Do not start a blocked feature merely because Dev merges are now delegated.
2. Run appropriate local Godot 4.7.2 checks on the exact candidate. For geometry, art, animation, collision, controls, or visuals, include genuine in-engine Windows footage/screenshots and measurements; describe limitations.
3. Open a focused \`[Role]\` PR targeting **dev**. Include linked issue, repro steps, exact head SHA, test output, new visual evidence when needed, and outstanding risks. Wait for **all three** exact-head PR workflows to finish successfully: \`Godot Validation\` (\`validate\`), \`Attribution Policy\` (\`verify_role\`), and \`Promotion Policy\` (\`verify_provenance\`).
4. If \`dev\` advanced, merge/rebase it into the feature branch **without force pushes**, resolve conflicts, rerun all validation. Multiple agents must not merge stale heads.
5. Check that no reviewer has requested changes, there are no blocking labels, the PR is from a same-repository feature branch, the merge is clean and the diff does not modify sensitive workflow/governance files.
6. From a **trusted checkout of dev**, run \`python3 tools/dev_merge_guard.py --pr <NUMBER>\` for a dry run. When READY, use \`python3 tools/dev_merge_guard.py --pr <NUMBER> --merge\` (requires authenticated \`gh\` CLI). The helper exits nonzero on missing checks, stale bases, protected files, incomplete reviews or GitHub errors. If GitHub CLI is unavailable, use an equivalent authorized GitHub tool only after verifying the same conditions; do not claim automation happened.
7. Confirm GitHub reports the PR **merged into dev**, record exact merge SHA in its issue/PR, and watch the post-merge \`dev\` Godot Validation run. If Dev breaks, halt further Dev merges and follow [rollback](DEV_ROLLBACK.md).

**Never** enable GitHub's native auto-merge for a promotion PR or run a privileged untrusted-PR workflow that can silently bypass checks. Agents do not merge governance/security workflows autonomously; such PRs need the Creative Director's explicit review. \`staging\` and \`main\` changes always require the Creative Director's personal release approval.

## Exact failure behavior

- A failed/skipped/pending/missing required workflow, stale branch, merge conflict, unresolved requested changes, blocking label, or incomplete evidence => **do not merge**. Fix it, resync, rerun the checks.
- If the issue/feature depends on an unapproved design gate, remain in Backlog/Blocked even if GitHub would technically allow a merge. Gate 1 personal 8/10 art rating governs staging readiness; routine Dev integration need not wait for this rating.
- Independent QA may follow Dev merging and can file blockers; QA failures trigger repair or a **revert PR**, never a force reset. No automatic rollbacks of staging or production.
- Dev rollback does not invalidate or alter user progress/saves unless documented migration and recovery tests explicitly cover it.

## Current GitHub limitation (do not overstate safeguards)

As of Dec 3, 2026 the GitHub API reported \`protected=false\` for \`dev\`, \`staging\`, and \`main\`, and repository \`allow_auto_merge=false\`. Private-repository rulesets returned a GitHub plan-related 403. The script/agent process **cannot prevent unauthorized direct pushes** or guarantee atomic, server-enforced CI gating; an agent with write access could bypass it. Issue #9 must be completed to establish **true** GitHub branch protection. GitHub's native auto-merge also requires eligible plan/settings and merge requirements. This process delegates Dev PR merges to running agents without installing an unsafe privileged workflow bot.

The recommended real branch rules when available: for \`dev\`, require PR + \`validate\`, \`verify_provenance\`, \`verify_role\`, current branch and no forced pushes/deletion, with zero required reviewer approvals until independent human reviewers are actually available. For \`staging\`/\`main\`, same checks plus owner-controlled promotion review/permissions and no bot bypass.

## Evidence ledger

- PR comment: \`[Role] Dev merge — head <SHA>, CI 3/3 green, merged SHA <SHA>, follow-up issues <...>\`.
- Work item: mark implementation Done only when it actually merged and the integrated smoke/check evidence is available; record unresolved QA/quality tasks separately.
- Owner release decision: personal \`* Approved dev candidate <SHA> for staging\` or \`* Approved staged candidate <SHA> for production\`, recorded by the owner, never written on their behalf.
