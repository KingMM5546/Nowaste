# Dev regression recovery and release rollback

**Authority:** AI agents may fix/revert merged changes in \`dev\` through a new, tested PR. The Creative Director alone authorizes staging and production promotions/rollbacks.

## When a merged Dev feature breaks

1. **Stop integrating more PRs** if Dev has a parser/runtime error, player fall-through, irrecoverable crash, corrupt save, or critical regression. Identify exact failing Dev SHA and last passing SHA from Actions/PR merge history.
2. Determine whether a narrow fix-forward is safe. If the root cause is unclear or user-playtest is blocked, choose a revert of the specific offending PR instead of adding speculative code.
3. Create an isolated \`fix/revert-<PR_NUMBER>\` branch from **the current Dev head**; do not reset/push force or rewrite shared commit history.
4. If the offending PR used a merge commit, do \`git revert -m 1 <MERGE_COMMIT_SHA>\` from a clean branch. If squash-merged, revert the squash commit normally with \`git revert <SQUASH_SHA>\`. When a change depends on subsequent commits, examine the diff and revert in dependency order; never blindly revert unrelated shared work.
5. Run a fresh Godot import, smoke/route/collision/settings checks and any regression relevant to the broken feature. Attach logs, a real Windows reproduction before/after if applicable, known limitations and the exact SHA.
6. Open a focused \`[Dev]\` revert PR into \`dev\` linking the broken PR and QA failure. Run all three exact-head CI checks and use the [agent merge guard](DEV_AUTOMERGE.md). If the rollback PR cannot pass, escalate to the owner and isolate the damage; **do not bypass checks**.
7. Watch post-merge Dev CI, reproduce the fixed path, record the restored known-good capability and create a separate replacement-feature issue when needed.

## Release rollback

- Staging and Production are **not** agent-owned. A rollback requires a personal Creative Director decision and a verified known-good Windows artifact and commit.
- Preserve release tags, backup files, migration compatibility and changelog. If a promoted build fails, prefer redeploying the last proven artifact or an owner-approved revert PR following the promotion path. Do not force reset \`staging\`/\`main\`.
- Test player save compatibility before restoring older builds. Production reversal is not synonymous with \`git revert\`: players may already have new-format save files.

## Example (developer's terminal; choose real SHAs)

~~~powershell
git fetch origin
git switch dev
git pull --ff-only origin dev
git switch -c fix/revert-123
git revert -m 1 <MERGE_COMMIT_SHA>
# Run real Godot validation and capture evidence.
git push -u origin fix/revert-123
gh pr create --base dev --head fix/revert-123 --title "[Dev] Revert regression from PR #123" --body "..."
# Let CI finish; run merge_guard only after checks are green.
python3 tools/dev_merge_guard.py --pr 124 --merge
~~~

**Never use** \`git reset --hard\` followed by a force push to shared \`dev\`, \`staging\` or \`main\` as a substitute for a reviewed revert.
