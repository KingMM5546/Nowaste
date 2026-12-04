# NoWaste II studio orchestration

[Issue #81](https://github.com/KingMM5546/Nowaste/issues/81) covers technical planning and delivery. The Creative Director owns creative intent, Gate acceptance and promotion. The Co-Director turns creative input into proposed requirements. The Project Manager scopes GitHub assignments, reviews dependencies and coordinates Dev delivery. GitHub records assignments and evidence. A separately authorized dispatcher would consume those assignments after Phase A.

## Production workflow

| Step | Accountable role | Handoff |
| --- | --- | --- |
| Vision intake | Creative Director | Record the desired player experience, priority, milestone boundary and any decisions that need a playtest. |
| Requirements | Co-Director | Propose measurable acceptance criteria, non-goals and open creative choices. Get the Creative Director's decision on any new milestone scope. |
| Work-order queue | Project Manager | Persist the reviewed scope in a GitHub issue with its role, priority, gate, dependencies, paths, reproducible validation and expected delivery artifact. Capture trusted scope approval tied to its digest. |
| Dispatch | Project Manager and future dispatcher | Pin current Dev and evidence, evaluate blockers, and reserve the approved scope and paths. The worker receives only its scoped work order, repository instructions, pinned SHA, time bound and required result fields. |
| Development and integration | Assigned specialist | Work in an isolated checkout. Return a role-tagged candidate, commands, results and evidence. Keep PRs focused and target `dev`. Revalidate when Dev or the PR head advances. |
| Independent QA | QA | Test the actual integrated Dev SHA independently of the author. Record routes, collision and graphics results plus genuine Windows captures and measurements when relevant. File blockers and keep the evidence pinned. |
| Windows Dev delivery | Project Manager and Release | Use the existing preview flow for the validated integrated SHA. Link the artifact and run, exact SHA, expiration, controls, change summary and known issues. Check packaged boot and collect native Windows playtest evidence. |
| Feedback | Creative Director and Co-Director | Playtest the precise artifact. The Project Manager turns feedback into prioritized follow-up issues. Only the Creative Director records personal milestone and promotion decisions. |

## Phase A dry run

From the repository root, use Python 3.10 or later with a local UTF-8 snapshot from a trusted operator. The command reads the file and writes JSON to stdout. The code uses the standard library.

```text
python -B -m tools.studio_plan snapshot.json
python -B -m tools.studio_plan snapshot.json --format audit-jsonl
python -B -m unittest discover -s tests -p test_studio_plan.py -v
```

An operator checks live GitHub issues, PRs, assignments, approvals and current Dev validation before assembling a snapshot. Include all active writers and reviews, including manual work. Use `null` or an empty approval list for missing evidence. An issue or label alone grants no authority. The schema checks the shape and consistency of the supplied records. A GitHub URL, owner ID or success value in a local file cannot authenticate its source or prove that a test ran. Phase A consumes a snapshot offline. Treat its eligibility output as a plan for review.

### Version 1 snapshot

See `tools/studio_plan_schema.py` for the executable schema. All listed fields are required. Unknown fields, duplicate JSON properties, duplicate issues or approvals, and dependency cycles invalidate the snapshot. The CLI exits `2` on invalid input and `0` when it produces a plan, including plans containing blocked tasks.

| Field | Format and meaning |
| --- | --- |
| `schema_version`, `repository`, `base_ref` | `1`, `KingMM5546/Nowaste`, `dev` |
| `dev_sha` | Current integrated Dev commit, 40 lowercase hexadecimal characters |
| `dev_validation` | `null` or `{dev_sha, status, run_url}` for the latest observed Godot Validation on integrated Dev. Observe the `validate` job and map its outcome to `success`, `pending` or `failure`. Use `null` for absent or unverifiable evidence. |
| `max_in_flight` | Operator-provided worktree capacity from `0` to `100`, within the limit currently approved by the Creative Director. `0` holds all new work. |
| `tasks` | Array of task records described below |
| `issue_approvals` | `{issue, scope_sha256, owner_id, evidence}` records for the current owner-approved scope. `evidence` links to an issue comment on that exact issue. |
| `gate_approvals` | `{gate, accepted_dev_sha, owner_id, evidence}` records for personally accepted milestones. Gates 1, 2 and 3 use issue comments on #29, #43 and #54 respectively. |

Each task contains the following fields.

| Field | Format and meaning |
| --- | --- |
| `issue`, `role`, `priority`, `gate` | Positive issue number, name from the attribution registry without brackets, `0` to `3` for P0 to P3 and `0` to `4` for the applicable gate. Use `0` for work outside an active gameplay gate. |
| `kind`, `objective`, `acceptance` | `standard`, `governance` or `security`, a concise objective and a nonempty array of reproducible acceptance checks in intended order. |
| `depends_on`, `write_paths`, `excluded_paths` | Arrays of issue numbers and repository-relative literal paths. Paths are case-insensitive for reservations, use `/` and can represent a file or directory. A read-only worker uses `[]` for `write_paths`. Scope a shared manifest to the whole file for write coordination. |
| `target_ref`, `security_hold` | `dev`, `staging` or `main`. Only `dev` is eligible. `security_hold` is `null`, `owner_hold`, `security_review` or `protected_diff`, based on verified issue or PR state. |
| `state` | `queued`, `held`, `active`, `review` or `accepted`. Use `held` for a manual pause or a separate unresolved scope decision. Use `active`/`review` for all assignments that still reserve their write paths. |
| `pr` | `null` until PR evidence is available, then `{number, base_ref, base_sha, head_sha, head_repository, head_includes_base, checks}`. Use the GitHub comparison for `head_includes_base`. Each check is `{name, head_sha, event, status, run_url}`. Capture the latest attempt of each of `validate`, `verify_provenance` and `verify_role` from the expected GitHub Actions workflows. Check statuses are `success`, `pending`, `failure` and `skipped`. |
| `completion` | `null` until `accepted`, then `{dev_sha, qa_evidence}`. The operator verifies the integrated Dev SHA and independent QA before recording acceptance, including that the verified revision is in the pinned Dev history. |

A snapshot with an unapproved management task looks like this. The SHA and run illustrate a previously observed Dev baseline. Refresh both before using it on live work.

```json
{
  "schema_version": 1,
  "repository": "KingMM5546/Nowaste",
  "base_ref": "dev",
  "dev_sha": "a96e63a32c2076362d8330d92085f602304dcf50",
  "max_in_flight": 2,
  "dev_validation": {
    "dev_sha": "a96e63a32c2076362d8330d92085f602304dcf50",
    "status": "success",
    "run_url": "https://github.com/KingMM5546/Nowaste/actions/runs/47262733264"
  },
  "tasks": [{
    "issue": 81,
    "role": "Project Manager",
    "priority": 1,
    "gate": 0,
    "kind": "governance",
    "objective": "Inspect the offline studio plan",
    "acceptance": ["Run the planner tests"],
    "depends_on": [],
    "write_paths": ["docs/STUDIO_ORCHESTRATION.md"],
    "excluded_paths": [".github/workflows"],
    "target_ref": "dev",
    "state": "queued",
    "pr": null,
    "security_hold": null,
    "completion": null
  }],
  "issue_approvals": [],
  "gate_approvals": []
}
```

`eligible_order` is the first prospective queue, ordered by priority and then issue number. Active and review reservations take precedence and consume capacity. Each eligible task reserves its paths against subsequent candidates. Path comparisons match whole path components, so `scripts/player` conflicts with its children and leaves `scripts/player_ui` available. Existing conflicting reservations halt the queue. The planner blocks missing or unhealthy Dev validation, held scope, stale or missing owner approval, unaccepted dependencies, missing prerequisite gate decisions, staging/main and workflow writes. It rejects an understated gate for an existing Gate 2–4 roadmap issue. New work needs verified gate classification at intake. An eligible prerequisite remains unaccepted until a refreshed snapshot contains its completion evidence.

If an assignment already has a candidate PR, the planner reports an external repository, wrong target, stale base or any absent, nonpassing, wrong-head or wrong-event required check. A refresh is needed when the PR changes. A review task retains its state and reservations even with green checks. Governance, security and protected paths require owner review and merge regardless of queue position. Use the trusted Dev merge guard for actual integration.

`scope_sha256` hashes the normalized task scope, including its role, gate, branch, paths, exclusions, dependencies and acceptance checks. `dispatch_key` binds that scope to the repository and issue. State and Dev SHA are recorded separately. The key remains stable as Dev advances, and approved scope changes require a new approval. An identical snapshot always produces identical output. Phase A makes no network calls, starts no workers and posts no GitHub updates.

## Implementation sequence and authority

1. **Phase A governance.** Phase 0 landed in [PR #83](https://github.com/KingMM5546/Nowaste/pull/83). The current phase delivers the offline dispatcher, schema, tests and this threat model. The Creative Director reviews and merges its Dev PR after exact-head `validate`, `verify_provenance` and `verify_role` pass.
2. **Phase B.** Run the [local one-worker simulation and recovery exercises](STUDIO_PILOT.md). A real pilot needs separate authorization. Keep publishing manual and follow the pilot steps below.
3. **Phase C, after pilot review.** The dispatcher starts a pinned Codex SDK session with a role-specific assignment in one isolated checkout at the recorded Dev SHA. Supply issue ID, normalized scope and exclusions, expected tests, stop conditions and a structured result contract. Use read-only QA and separate publisher/merge authority. The worker returns its session ID, proposed patch or commit, test commands and outcomes, artifact references and open blockers. The publisher independently verifies the diff and provenance, then opens a narrow Dev PR under an authorized identity. [Codex SDK](https://learn.chatgpt.com/docs/codex-sdk).
4. **Integrated handoff.** Require all three named checks from the correct `pull_request` event on the current PR head and an up-to-date Dev base. Use `tools/dev_merge_guard.py` from trusted Dev for ordinary scoped integrations. Governance and security go to the Creative Director. Serialize Dev merges and require post-merge validation. Independent QA runs on the actual merged SHA with native Windows rendering, route/collision checks and performance evidence when applicable. Use the existing [Windows preview flow](DEV_BUILD_PLAYTEST.md) on the exact checked Dev SHA and record its artifact, expiration, SHA, build changes and known blockers. The Creative Director playtests and records milestone decisions personally. Gate 2 gameplay waits for Gate 1 approval.

### Persistent state and recovery

Phase A's JSON Lines format emits one `plan_computed` record and one `task_evaluated` record per work order. Each has `schema_version`, `mode`, `repository`, `dev_sha`, `plan_id`, `event_id` and `event`. The plan event records capacity, validation, reservations and eligible order. The task event records the role, scope hash, dispatch key, approvals, blockers and evidence. `plan_id` hashes the canonical plan payload, and event IDs append the event sequence. Replaying identical evidence yields identical IDs. These are proposed decisions and contain no worker execution claims.

The future service would store the queue and lease transitions in durable transactional storage. GitHub issues and PRs would carry the public audit trail. Run states are `queued → reserved → starting → running → review → integrated → verified`, with `held`, `failed` and `cancelled` transitions. In the service ledger, use one append-only JSON event per transition with the following fields.

| Fields | Meaning |
| --- | --- |
| `schema_version`, `event_id`, `occurred_at_utc`, `event_type` | Version, unique delivery-independent event ID, UTC timestamp and transition type |
| `repository_id`, `issue`, `role`, `scope_sha256`, `dispatch_key`, `run_id`, `attempt` | Approved work order and individual run |
| `actor_type`, `actor_id`, `approval_id`, `delivery_id`, `previous_version`, `state`, `reason` | Verified actor, provenance, optimistic transition version and reason |
| `dev_sha`, `branch`, `session_id`, `result_sha`, `pr`, `check_runs`, `qa_evidence`, `build_artifact`, `usage` | Evidence as it becomes available, including usage and remaining reserve. Store restricted session IDs and raw logs in the service ledger and publish safe references on GitHub. |

Use unique delivery and dispatch keys. In a serialized per-repository transaction, recheck current path overlaps and available budget, acquire the issue and path leases, reserve worst-case approved spend, and persist the run plus its initial audit event. Persist `starting` before contacting the SDK. After an interruption, reconcile the SDK session and worker with the recorded attempt. Keep locks and budget reserved when launch is uncertain, then surface the case for human review. Resume a confirmed session or use an explicitly approved next attempt. Lease expiry alone cannot prove that a worker has stopped. Require a matching lease version at each transition so a late result cannot replace the current attempt. Preserve partial work, look up the existing branch/PR before publishing, and revalidate scope, gate, base and head before any external write. Revocations pause new work and quarantine unreviewed results.

### Phase B pilot plan

1. Select one non-sensitive docs/test issue and approve its exact scope, base, one-worker limit, maximum spend and elapsed time, and retry policy. Keep the pilot disabled until those settings and the human approval channel are configured and reviewed.
2. Implement trusted manual intake, transactional leases and the result ledger. Use a fake Codex adapter to test duplicate delivery, stale and revoked approval, conflicting paths, exhausted budget, timeout, and a crash before the session ID is returned. Test that only a fresh approved work order can reserve resources.
3. After separate opt-in, call a pinned Codex SDK adapter once in an isolated checkout. Prove a wall-time and cost bound at the runner or provider boundary before making the call. Reserve the maximum cost and disable automatic paid retries. Keep using the fake adapter if the bound cannot be enforced. For a real run, record usage, the session ID, an allowlisted diff, commands, results and evidence. The worker receives no GitHub write permission, and no release or storage secrets.
4. Have a human review and publish the result into a Dev-only PR. Run the exact-head CI checks and verify cleanup, usage, ledger consistency and recovery evidence. Test event provenance again with any future publisher identity before enabling it. Keep broader dispatch, credentials and write authority behind separate owner decisions. [GitHub webhook guidance](https://docs.github.com/en/webhooks/using-webhooks/best-practices-for-using-webhooks) · [GitHub workflow token behavior](https://docs.github.com/en/actions/concepts/security/github_token).

### Creative Director-only release enforcement

Live Staging and Production rules currently require a PR, a current base and the three CI checks, with zero required human reviews. Preserve those rules. They constrain changes and do not distinguish a valid promotion authorized by the Creative Director from one attempted by another writer with adequate permissions. An account shared with a connector is also insufficient proof of a personal action.

Before approving any unattended write capability, require two independently verified controls. First, use an additional `Restrict updates` ruleset on the exact `refs/heads/staging` and `refs/heads/main` refs. Design its PR-only exception for the Creative Director's GitHub user, or an owner-exclusive role if supported by the repository. Keep that exception on the update-only ruleset so existing PR, no-force-push and required checks stay mandatory for the owner. Exclude every factory app, deploy key and service account from update exceptions and repository administration. Remove shared owner-authenticated sessions from automation. Validate GitHub's identity and ruleset capabilities before selecting a configuration. [GitHub ruleset options](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) · [GitHub ruleset API](https://docs.github.com/en/rest/repos/rules).

Second, require a stage-specific approval check from a separate trusted attestation app with Checks write and no Contents or Administration write. The Creative Director signs an expiring, single-use approval through a human-only authenticated channel, after reviewing the candidate and evidence. Bind it to repository ID, promotion PR number, source and target refs and SHAs, candidate merge SHA, Windows artifact digest and decision. Require distinct check contexts for Staging and Production from that app. Run them against the PR candidate status that GitHub actually enforces. Any head, base, target or PR change, revocation or expiry requires revalidation. The Creative Director still performs the merge personally. Validate candidate binding and revocation in a nonproduction equivalent before proposing production changes. [GitHub expected check sources](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets#require-status-checks-to-pass-before-merging).

Before enabling any writer, gather server evidence that a representative non-owner and each service identity cannot merge a fully green release PR, direct-push, alter rules or supply the required attestation. Verify the owner is blocked by missing CI and by stale or wrong-stage approvals and can merge a legitimate, newly approved PR. If the selected plan cannot enforce these conditions, keep factory publishing manual. Changes to credentials, rulesets or release checks require a separate Creative Director-reviewed security proposal.

### Threat model and rollback

| Risk | Required control before live dispatch |
| --- | --- |
| Public issue edits, misleading instructions, or a forged approval | Treat GitHub text, PR code and model output as untrusted data. Verify webhook signatures and event type, repository and delivery ID. Require a human-only authorization channel bound to the issue and scope hash. The shared owner username, labels and `*` text alone cannot prove who acted. Reject stale, replayed or revoked approval. |
| Credential disclosure through checkouts, prompts, logs or artifacts | Use isolated service credentials, short-lived least-privilege installation tokens, and separate credentials for Codex and publishing. Keep secrets out of worker environments, prompts, logs, repositories and artifacts. Constrain network access, redact output and revoke exposed access. [GitHub App installation authentication](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/authenticating-as-a-github-app-installation). |
| Unreviewed publishes, escalated scope or release privilege | Workers receive a writable task checkout or read-only QA checkout and no GitHub write token. A trusted publisher independently validates actual paths, renames, symlinks, target ref and the signed scope; workflow and governance authority stays human-controlled. Prove that any future write identity cannot promote or alter protections server-side before enabling unattended writes. Current required checks with zero human reviews do not establish that permission boundary. |
| Duplicate charges, crash between dispatch and acknowledgement, or simultaneous writers | Enforce delivery/run uniqueness, transactional leases, a kill switch, bounded attempts, time and spend, with explicit recovery for uncertain attempts. Stop at missing budget or credentials. |
| Missing, stale or forged CI or QA | Read exact-head check events and job outcomes from GitHub. Block missing, pending, skipped or mismatched checks. Run post-merge validation and obtain independent evidence on the integrated SHA. Worker claims and manually dispatched build jobs cannot stand in for required PR checks. |
| Bad Dev integration or a compromised service | Pause dispatch and Dev integration, disable the affected identity, reconcile outstanding runs and preserve evidence. Use a scoped revert PR into Dev followed by fresh validation and QA. Reissue the last verified Windows build if needed, with its actual SHA. Staging and Main remain owner-controlled. |
