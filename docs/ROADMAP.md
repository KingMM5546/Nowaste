# No Waste II — GitHub Production Roadmap
> Maintained by [Producer]. As-of snapshot: **December 3, 2026**. Source of truth is GitHub Issues/PRs; this document is an index and sequencing contract, not a substitute for current issue/CI status.
>
> **Owner-approved integration model:** Each scoped [Role] agent may merge its own passing PR into **dev** after the [exact-head checks and merge guard](DEV_AUTOMERGE.md). Owner personally decides **dev → staging → main**. Regressions in Dev use [revert PRs](DEV_ROLLBACK.md), never force pushes.

## Executive objective

**Build a memorable, polished first-person cleanup/incremental game, then expand only through accepted quality gates.** Player choices must remain tense: rising pollution competes with needed equipment/crew upgrades and Conrad Voss's escalating **weekly cut**. This economic/environmental pressure is a locked design pillar. Original high-fidelity source art is **uncapped**; runtime graphics settings and real LOD/performance measurements handle weaker hardware.

The game's approved visual direction is **C — Industrial Satire**. Godot is pinned to **4.7.2 Standard / Forward+**. Initial delivery is **one remarkable street**, not a full city or a premature release. 1080p/60 FPS is a **profiling goal** for a defined hardware target, not a promise across all GPUs.

## Quality gates and parent epics

| Gate | Milestone / owner check | Primary epic | Rule to advance |
| --- | --- | --- | --- |
| **0** | Reproducible foundation | GitHub PR #1/#4 and CI | Foundation established; governance hardening #9 still open |
| **1 — current** | Real first-street visuals, renderer, collision, recycler | [#20](https://github.com/KingMM5546/Nowaste/issues/20) | Independent QA + explicit owner **appearance >=8/10** (#29) |
| **2** | Playable, understandable 5-minute first shift | [#21](https://github.com/KingMM5546/Nowaste/issues/21) | Core pickup/economy loop, native tests + owner **feel >=8/10** (#43) |
| **3** | Three-area, four-five-day-week alpha campaign | [#22](https://github.com/KingMM5546/Nowaste/issues/22) | Four-week win and both losses demonstrated with meaningful tradeoffs (#54) |
| **4** | Candidate, compatibility, performance, launch | [#23](https://github.com/KingMM5546/Nowaste/issues/23) | QA-tested Windows staging candidate + explicit owner production approval (#60/#61) |
| **Cross-cutting** | Branch safety, roles, attribution and portfolio board | [#24](https://github.com/KingMM5546/Nowaste/issues/24) | Security issue #9 and GitHub Project setup #62 completed |

**Later gates are planned backlog, not authorized active implementation.** The current [GAME_VISION.md](../GAME_VISION.md) is draft intent; detailed economy and pacing are approved incrementally by [Design] and the Creative Director, with no invented delivery dates.

## Verified repository snapshot (Dec 3, 2026)

- PR #17 (**uncapped art policy**) and PR #15 (**RECLAIM-01 Blender/GLB asset**) have been merged into `dev`. Model source has completed its source-delivery issue #5. **No separate per-model owner approval is needed before Dev placement**; the Creative Director evaluates the complete integrated street at Gate 1 #29 before Staging.
- [#13](https://github.com/KingMM5546/Nowaste/issues/13) / [PR #18](https://github.com/KingMM5546/Nowaste/pull/18): perimeter defect independently QA-verified and **merged into dev**; original defect issue closed.
- [#16](https://github.com/KingMM5546/Nowaste/issues/16) / [PR #19](https://github.com/KingMM5546/Nowaste/pull/19): player graphics menu/persistence independently QA-tested and **merged into dev**; further real production-model LOD QA is tracked in #28.
- [#25](https://github.com/KingMM5546/Nowaste/issues/25) is **closed** after independent QA passed both PR #18 and PR #19. Their features are in dev.
- [#5](https://github.com/KingMM5546/Nowaste/issues/5) is closed as delivered. [#7](https://github.com/KingMM5546/Nowaste/issues/7) may now integrate the tested source into Dev; final owner visual judgment occurs at [#29](https://github.com/KingMM5546/Nowaste/issues/29).
- [#9](https://github.com/KingMM5546/Nowaste/issues/9) is a release-safety blocker: GitHub reported `protected=false` for `main`, `staging`, `dev`; private repository rulesets API returned plan-related 403. Actions checks alone cannot prevent direct pushes.

## Dependency graph

```mermaid
flowchart TD
  Foundation["Gate 0 foundation"] --> G1["Gate 1 — first street"]
  PR18["PR #18 — boundaries"] --> QA25["#25 — independent QA"]
  PR19["PR #19 — graphics"] --> QA25
  QA25 --> G1
  Asset15["PR #15 — source art merged"] --> Model5["#5 — asset source delivered"]
  Model5 --> Integrate7["#7 — actual recycler placement"]
  PR18 --> Integrate7
  Integrate7 --> Art26["#26 — street polish"]
  Art26 --> Night27["#27 — lighting"]
  Integrate7 --> LOD28["#28 — real LOD QA"]
  PR19 --> LOD28
  Night27 --> Exit29["#29 — Gate 1 signoff"]
  LOD28 --> Exit29
  QA25 --> Exit29
  Exit29 --> G2["Gate 2 — playable loop"]
  G2 --> QA43["#43 — first-shift signoff"]
  QA43 --> G3["Gate 3 — campaign"]
  G3 --> QA54["#54 — four-week signoff"]
  QA54 --> G4["Gate 4 — release"]
  Branch9["#9 — protect main/staging"] --> Release60["#60 — staging candidate"]
  G4 --> Release60 --> Release61["#61 — owner-controlled release"]
```

## Immediate execution queue (not a calendar)

1. **NOW — [Producer]** Adopt owner-approved autonomous Dev integration (issue #64). Update agents and verify the Dev merge guard and rollback runbook; governance changes need a one-time owner-authorized merge.
2. **NEXT [Dev] — #7** Instance the delivered RECLAIM-01 source into the actual repaired street. Agent owns its CI-gated Dev PR; preserve collision, sidewalk clearance and lighting, with real day/night Windows evidence. The Creative Director does **not** have to approve this individual asset before Dev integration.
3. **PARALLEL [Art] — #26** In a separate worktree, create richer facades, signs, materials and supporting art assets without modifying the shared street scene. Agent may merge safe asset PRs into Dev after CI; integrate scene changes serially with #7.
4. **AFTER INTEGRATION — #27, #28, #29** Polish night lighting, independently verify actual GLB LOD and graphics presets, and prepare the **complete Dev build** for the owner's personal 8/10+ visual review. This is the gate for Staging and starting later game scope, not individual feature merges.
5. **OWNER SECURITY — #9** Enable and verify branch protection. Process/CI currently cannot block direct pushes while branches remain unprotected.

**Queue rule:** Agents handle scoped implementations/QA and ordinary Dev PR merges; the Creative Director plays a complete Dev candidate and alone authorizes Staging and Production. No Gate 2 expansion while current milestone scope remains blocked.

## Gate 1 — single beautiful first street

| Issue | Role | Assignment | Status | Dependency |
| --- | --- | --- | --- | --- |
| [#25](https://github.com/KingMM5546/Nowaste/issues/25) | [QA] | Independent PR #18 and PR #19 acceptance | Done | #18, #19 |
| [#5](https://github.com/KingMM5546/Nowaste/issues/5) | [Art] | RECLAIM-01 original .blend/.glb source delivered | Done | PR #15 |
| [#13](https://github.com/KingMM5546/Nowaste/issues/13) | [Dev / QA] | Street perimeter defect and regression | Done | PR #18, #25 |
| [#16](https://github.com/KingMM5546/Nowaste/issues/16) | [Dev / QA] | Graphics presets implemented; production LOD acceptance outstanding | In Dev / QA follow-up | PR #19, #28 |
| [#7](https://github.com/KingMM5546/Nowaste/issues/7) | [Dev] | Integrate RECLAIM-01 into repaired Dev street | Ready | #5, #13 done |
| [#26](https://github.com/KingMM5546/Nowaste/issues/26) | [Art] | Source assets for distinctive facades, signs and materials (world-scene edits later) | Ready (asset-only) | #13 done; no scene overlap with #7 |
| [#27](https://github.com/KingMM5546/Nowaste/issues/27) | [Art] | Night lighting and navigation readability | Blocked | #7, #26 |
| [#28](https://github.com/KingMM5546/Nowaste/issues/28) | [QA] | Validate actual asset LOD and graphics presets | Blocked | #7, #16 |
| [#29](https://github.com/KingMM5546/Nowaste/issues/29) | [QA] | Gate 1 final 8/10+ appearance, collision and perf signoff | Blocked | #7, #25–#28 |

**Exit:** no player fall-offs, no blocked approaches, improved neighborhood silhouette and night readability, real Windows captures and performance notes, 8/10+ owner appearance approval.

## Gate 2 — playable vertical slice

These tasks are **blocked until Gate 1**; their internal dependencies are planned.

| Issue | Role | Assignment | Status | Depends |
| --- | --- | --- | --- | --- |
| [#30](https://github.com/KingMM5546/Nowaste/issues/30) | [Design] | First five-minute loop and waste/upgrades specification | Backlog | #29 |
| [#31](https://github.com/KingMM5546/Nowaste/issues/31) | [Art] | First-person hands, initial tool, rig, sockets, contact animation | Backlog | #30 |
| [#32](https://github.com/KingMM5546/Nowaste/issues/32) | [Art] | Six collectible litter models and readable icons | Backlog | #30 |
| [#33](https://github.com/KingMM5546/Nowaste/issues/33) | [Art] | Three animated resident models with believable motion | Backlog | #30 |
| [#34](https://github.com/KingMM5546/Nowaste/issues/34) | [Design] | Eli Mercer opening letter and Conrad Voss first communication | Backlog | #30 |
| [#35](https://github.com/KingMM5546/Nowaste/issues/35) | [Dev] | Versioned save/load and recovery | Backlog | #30 |
| [#36](https://github.com/KingMM5546/Nowaste/issues/36) | [Dev] | Pickup, attachment, carry and drop | Backlog | #31, #32 |
| [#37](https://github.com/KingMM5546/Nowaste/issues/37) | [Dev] | Recycler intake processing and earnings | Backlog | #7, #36 |
| [#38](https://github.com/KingMM5546/Nowaste/issues/38) | [Dev] | Wallet, first upgrade/tool shop and productivity feedback | Backlog | #37 |
| [#39](https://github.com/KingMM5546/Nowaste/issues/39) | [Dev] | NPC routes, ongoing litter drops and deterministic spawning | Backlog | #33, #32 |
| [#40](https://github.com/KingMM5546/Nowaste/issues/40) | [Dev] | ~3-minute day/night pacing, exhaustion, rest and risk warning | Backlog | #30, #39 |
| [#41](https://github.com/KingMM5546/Nowaste/issues/41) | [Dev] | Short opening/pager and compact first-shift HUD | Backlog | #34, #30 |
| [#42](https://github.com/KingMM5546/Nowaste/issues/42) | [Audio] | First-shift machinery, pickup, money and neighborhood audio | Backlog | #36–#41 |
| [#43](https://github.com/KingMM5546/Nowaste/issues/43) | [QA] | 5-minute new-player test, persistence and 8/10+ feel | Backlog | #30–#42 |

**Exit:** pickup → carry → deposit → earn → first upgrade is clear, responsive and satisfying; three residents create reachable trash, one full day/night prototype, save/reload, owner feel >=8/10.

## Gate 3 — alpha campaign and the locked strategic tension

These tasks are **blocked until Gate 2**.

| Issue | Role | Assignment | Status | Depends |
| --- | --- | --- | --- | --- |
| [#44](https://github.com/KingMM5546/Nowaste/issues/44) | [Design] | Four-week pollution, boss cut, income and upgrades simulation | Backlog | #43 |
| [#45](https://github.com/KingMM5546/Nowaste/issues/45) | [Art] | Two more distinct authored areas (three total) | Backlog | #44 |
| [#46](https://github.com/KingMM5546/Nowaste/issues/46) | [Cinematic] | Expansion, boss settlement and endings sequences | Backlog | #44 |
| [#47](https://github.com/KingMM5546/Nowaste/issues/47) | [Dev] | Persistent per-district pollution generation and cleanup | Backlog | #44 |
| [#48](https://github.com/KingMM5546/Nowaste/issues/48) | [Dev] | Voss escalating five-day-week settlement | Backlog | #44, #38 |
| [#49](https://github.com/KingMM5546/Nowaste/issues/49) | [Dev] | District unlocks; old areas keep polluting | Backlog | #45, #47, #48 |
| [#50](https://github.com/KingMM5546/Nowaste/issues/50) | [Dev] | Equipment skill tree and crews/automation | Backlog | #48 |
| [#51](https://github.com/KingMM5546/Nowaste/issues/51) | [Dev] | Golden trash, collectibles and cooldown magnetism | Backlog | #36, #44 |
| [#52](https://github.com/KingMM5546/Nowaste/issues/52) | [Dev] | Night robbery/risk and fair exhaustion consequences | Backlog | #40, #44 |
| [#53](https://github.com/KingMM5546/Nowaste/issues/53) | [Dev] | Four-week win and two loss outcomes | Backlog | #47–#52 |
| [#54](https://github.com/KingMM5546/Nowaste/issues/54) | [QA] | Full 3-area, 4-week balance simulation/playthrough | Backlog | #44–#53 |

**Exit:** three distinct areas, four five-day workweeks, an escalating Voss obligation, growing pollution, upgrades, nights, special items and reachable win/loss outcomes. At least one viable win and both losses; no trivial money or unavoidable softlock.

## Gate 4 — release quality

These tasks are **blocked until Gate 3**.

| Issue | Role | Assignment | Status | Depends |
| --- | --- | --- | --- | --- |
| [#55](https://github.com/KingMM5546/Nowaste/issues/55) | [Art] | Final visual, motion and cinematic polish | Backlog | #54 |
| [#56](https://github.com/KingMM5546/Nowaste/issues/56) | [Audio] | Complete cleared/original SFX, ambience, music and mix | Backlog | #54 |
| [#57](https://github.com/KingMM5546/Nowaste/issues/57) | [Dev] | Accessibility, menus, inputs and save/recovery UX | Backlog | #54 |
| [#58](https://github.com/KingMM5546/Nowaste/issues/58) | [QA] | Real hardware GPU/CPU/LOD performance matrix | Backlog | #55–#57 |
| [#59](https://github.com/KingMM5546/Nowaste/issues/59) | [QA] | Full campaign, saves, endings and defect regression | Backlog | #54–#58 |
| [#60](https://github.com/KingMM5546/Nowaste/issues/60) | [Release] | Reproducible Windows export and staging candidate | Backlog | #59, #9 |
| [#61](https://github.com/KingMM5546/Nowaste/issues/61) | [Release] | Distribution decision, production promotion and release notes | Backlog | #60, #9 |

**Exit:** accessible, polished, tested Windows export; representative graphics hardware profile; complete saves and ending coverage; explicit staged production release approval. Distribution platform and dates are deliberately not invented.

## Studio operations and assignments

- [#24](https://github.com/KingMM5546/Nowaste/issues/24) is the ongoing operations epic.
- [#9](https://github.com/KingMM5546/Nowaste/issues/9) — **Owner-only** private-repository branch protection for dev/staging/main; release/security blocker. [#64](https://github.com/KingMM5546/Nowaste/issues/64) tracks the separate agent Dev-merge governance rollout.
- [#62](https://github.com/KingMM5546/Nowaste/issues/62) — owner reports that the native GitHub Project `nowaste` was created and linked. The connector cannot verify its custom fields/views directly; the issue remains as optional board configuration follow-up.
- **Issue ownership:** a role is written at the start of each issue/PR title: `[Art]`, `[Dev]`, `[QA]`, `[Design]`, `[Producer]`, `[Audio]`, `[Cinematic]`, `[Release]`, `[Security]`. A role prefix is *not* a verified separate account; Codex agents can share GitHub authentication.
- **Human authority:** only actions personally taken by the Creative Director use leading `*`; AI never impersonates owner approval.
- **Concurrency:** at most two active Codex production worktrees (Art and QA or isolated Dev equivalents); avoid two edits to `scenes/blocks/industrial_street.tscn` or another shared file.
- **Branch flow:** focused worktree → `dev` PR → 3 exact-head green CI checks → [agent-guarded Dev merge](DEV_AUTOMERGE.md) → post-merge Dev validation (fix/revert under [rollback](DEV_ROLLBACK.md) if broken). The Creative Director playtests integrated Dev and alone approves/merges `dev → staging → main`. No autonomous staging/main promotions.
- **Done means:** exact SHA + reproducible Godot checks + real renderer screenshots/video for visible changes + documented limitations + acceptance checklist. Owner decision is required for creative gate progression/staging/production, **not routine Dev feature PR merges**.
- **Priorities:** P0 = existing blocker / gate acceptance; P1 = next quality milestone; P2 = later campaign/system work; P3 = release/polish backlog.
- **Status meanings:** Backlog = unapproved or later; Blocked = unmet dependencies; Ready = accepted prerequisites and one available worktree; In Progress = worktree active; In Review = PR/QA pending; Done = merged/accepted per DoD. GitHub Issue state and Project Status are separate; keep them consistent.

## Native GitHub Projects board setup

Complete [#62](https://github.com/KingMM5546/Nowaste/issues/62) in the **GitHub web UI**. Choose a **user project**, name it `No Waste II — Studio Production`, and import issues from this repository. Create views **Execution Board** (group Status), **Gate Roadmap** (table by Gate, later date/iteration timeline when real dates exist), and **Owner Approvals**. Fields: Status, Gate, Priority, Role, Approval. Refer to [GitHub's official project setup guide](https://docs.github.com/en/issues/planning-and-tracking-with-projects/learning-about-projects/quickstart-for-projects).

**No invented milestones/deadlines:** GitHub Projects timeline needs real target dates. Track dependencies and gates now, assign dates only with a real planned team capacity.

## Roadmap update policy

After each accepted PR, the [Producer] reconciles the affected issue/epic checklist, current PR status, blocker/dependencies and the immediate next two-agent queue; the user reviews any changes to gate scope. Do not quietly treat issue or PR closure as the Creative Director's personal acceptance.
