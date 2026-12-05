# No Waste II — GitHub Production Roadmap
> As-of snapshot: **December 4, 2026**. GitHub issues and pull requests record live status, dependencies and decisions.
>
> **Owner-approved integration model:** Each scoped [Role] agent may merge its own passing PR into **dev** after the [exact-head checks and merge guard](DEV_AUTOMERGE.md). Owner personally decides **dev → staging → main**. Regressions in Dev use [revert PRs](DEV_ROLLBACK.md), never force pushes.

## Executive objective

**Build a memorable, polished first-person cleanup and incremental game on one authored street.** The three experiences below are the primary production objectives. The [game vision](../GAME_VISION.md#long-term-progression) carries those foundations into living districts, factory automation, an evolving headquarters and eventual planetary cleanup. Further expansion follows acceptance of the core experience and its quality gates.

The approved visual direction is **C — Industrial Satire**. Use Godot **4.7.2 Standard / Forward+**. Preserve the night reference, polished daylight, original high-detail masters and readable first-person cues. Keep device and preset measurements. Promote performance work into this queue when crashes, freezes, severe stutter, unreadable controls or broad compatibility failures prevent reliable playtesting. Record other tuning opportunities for the graphics presets and LOD backlog. Treat 1080p/60 FPS as a profiling target on defined hardware.

## From Pennies to Pressure

| Priority and intended experience | Existing assignments | Missing integrated deliverable |
| --- | --- | --- |
| **1. Make collecting trash genuinely satisfying.** Learn the complete loop from ordinary spawn. | [#93](https://github.com/KingMM5546/Nowaste/issues/93) and [PR #105](https://github.com/KingMM5546/Nowaste/pull/105) provide the installed loop. [#91](https://github.com/KingMM5546/Nowaste/issues/91) and [#32](https://github.com/KingMM5546/Nowaste/issues/32) cover readable litter, [#31](https://github.com/KingMM5546/Nowaste/issues/31) hands, [#36](https://github.com/KingMM5546/Nowaste/issues/36) pickup and handling, [#37](https://github.com/KingMM5546/Nowaste/issues/37) machine and payout, [#42](https://github.com/KingMM5546/Nowaste/issues/42) audio, and [#103](https://github.com/KingMM5546/Nowaste/issues/103) independent integrated QA. | Production hand contact and release, believable drop and recovery, legible machine states and payout, event-aligned audio and visual feedback on all six litter types. |
| **2. Make the first equipment upgrade feel transformative.** Earn it, buy it, then immediately notice the difference. | [#30](https://github.com/KingMM5546/Nowaste/issues/30) defines the first-shift tuning. [#92](https://github.com/KingMM5546/Nowaste/issues/92) placed Eli's hub. One bench, one tool and a compact notebook belong to [#94](https://github.com/KingMM5546/Nowaste/issues/94) and satisfy the first-upgrade slice of [#38](https://github.com/KingMM5546/Nowaste/issues/38). [#35](https://github.com/KingMM5546/Nowaste/issues/35) owns persistence. [#43](https://github.com/KingMM5546/Nowaste/issues/43) owns the Gate 2 first-shift acceptance. | A working hub transaction in `scenes/main.tscn`, a saved upgrade, and matched before/after route evidence showing a real improvement in collection productivity. |
| **3. Make the player genuinely concerned about the end of the week.** Make the due date, pollution trend and tradeoff change player decisions. | [#39](https://github.com/KingMM5546/Nowaste/issues/39) supplies reachable resident litter, [#40](https://github.com/KingMM5546/Nowaste/issues/40) the shift clock and rest, and [#34](https://github.com/KingMM5546/Nowaste/issues/34) and [#41](https://github.com/KingMM5546/Nowaste/issues/41) the Voss beat and readable HUD. [#44](https://github.com/KingMM5546/Nowaste/issues/44) owns the economic model, [#47](https://github.com/KingMM5546/Nowaste/issues/47) pollution, and [#48](https://github.com/KingMM5546/Nowaste/issues/48) weekly accounting. [#53](https://github.com/KingMM5546/Nowaste/issues/53) and [#54](https://github.com/KingMM5546/Nowaste/issues/54) retain campaign outcomes and QA. | One playable seven-day street cycle with a reliable forecast, increasing waste pressure, a Voss settlement and a recoverable shortfall. Verify the design with deterministic scenarios and independent player choices in the integrated executable. |

**Dependency work earns a place here only when it enables one of the three outcomes.** The current enablers are [#29](https://github.com/KingMM5546/Nowaste/issues/29) and [#77](https://github.com/KingMM5546/Nowaste/issues/77) for independent street and owner acceptance, and [#67](https://github.com/KingMM5546/Nowaste/issues/67) plus #103 for packaging and playtest. District expansion, full skill trees, extra collectibles, broader automation, later cinematics and nonblocking hardware-specific optimization stay in the backlog.

### Collection feedback and first-upgrade proof

- **Contact and weight.** Pair each authored grip anchor with an inspectable grasp frame, attach on contact, and release into a real body with useful bounce or settle. Tune distinct hand motion for small, light and bulky pieces. Verify nearest reachable targeting, occlusion, drop clearance and recovery with the ordinary player controller.
- **Machine and payout.** Make ready, accepted, busy, rejected and finished readable through the intake, physical feed/shred, concise peripheral cues and complementary audio. Author pickup, material-specific drop, intake contact, process, payout and upgrade cues. Match payout feedback to an actual ledger entry. Keep the hand/object and crosshair clear, and make state understandable with audio muted. Replace the prototype glove, static READY signage and temporary shred effect where evidence shows they weaken the loop.
- **One upgrade hypothesis.** Specify one collection bottleneck under #30 and use the existing wallet and hub bench in #94/#38. Increased reach or fewer carry trips are candidates. Hold per-item value and recycler cycle time constant for the benchmark so the measured gain comes from the tool. A new player must be able to find, afford, buy and equip it through normal play.
- **Before/after protocol.** Compare base and equipped tools on one exact build, with the same route, seed, item mix, starting inventory, machine settings, device and graphics preset. Run at least three timed pairs and alternate order. Record deposited items and earned credits per minute, route elapsed time, number of trips and failed interactions. A proposed tuning target is **at least 30% more median completed deposits per minute** on the matched route, with the same payout per item and no increase in failed interactions. Confirm what changed with an unaided player on the normal route, and retain the raw paired results. The target guides tuning. The Creative Director still decides whether the upgrade feels transformative.

### Seven-day economy design proposal

Model a single street over seven calendar days. Days 1–5 are regular shifts. Days 6–7 allow cleanup or recovery. Make visible on Day 1 the next due date, amount, projected shortfall and pollution trend. On Day 3 show the upgrade opportunity and its cost in cash left for Voss. Warn about likely shortfalls on Days 5 and 6. At the end of Day 7, settle once and show the resulting balance, arrears and outstanding waste. Keep later four-week campaign design and five scheduled shifts per week. Confirm the proposed settlement-day change against #44 and #48 before implementation.

**Illustrative calibration for design and QA.** Start with 0 credits and 12 unprocessed units. Use a fixed generation schedule and an illustrative average of 2 credits per processed item, with upkeep of 4 credits on each regular shift and 2 credits on each recovery day. Use the actual item-value mix during gameplay tuning. The first upgrade costs 24 credits and is bought at the start of Day 4 in the example. Waste remains until processed. A deposit or pickup alone cannot clear pollution or award money. The proposed first week owes 45 credits, with subsequent example dues of 60, 78 and 100 announced before their weeks begin. The proposed backlog warnings are amber at 24 and red at 45 units.

| Day | Waste generated | Completed processing | Upkeep | End backlog | End cash |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 8 | 7 | 4 | 13 | 10 |
| 2 | 9 | 8 | 4 | 14 | 22 |
| 3 | 10 | 8 | 4 | 16 | 34 |
| 4, buy tool | 11 | 12 | 4 | 15 | 30 |
| 5 | 12 | 14 | 4 | 13 | 54 |
| 6 | 9 | 7 | 2 | 15 | 66 |
| 7, settle 45 | 11 | 15 | 2 | 11 | 49 |

Post income and upkeep once per day from completed work, retain unpaid amounts as an explicit liability, and persist the date, purchase, backlog and settlement receipt on save/reload. Apply settlement after Day 7 income and upkeep. Use cash up to the due amount and show any remainder as arrears, with a readable recovery option. Reserve campaign loss tuning for #53/#54.

| Fixed replay | Processing by day | Day 7 verdict |
| --- | --- | --- |
| Cash-first, skip the tool | `7, 8, 8, 8, 8, 5, 6` | Pay 45 and end at 31 credits with 32 waste units, entering the next week under amber pressure. |
| Underperform after buying on Day 4 | `7, 7, 7, 8, 7, 3, 3` | Have 36 credits at settlement, pay them, and record 9 credits of arrears. Backlog reaches 40. |
| Do the minimum to pay Voss | `5, 5, 5, 5, 5, 5, 5` | Pay 45 and retain 1 credit while 47 waste units cross the red line. |

These fixtures test the range of outcomes, not production tuning or predictions about player behavior. QA should also replay each around a save boundary, verify settlement cannot be triggered twice, and check that warnings and recovery cues appear before a deficit becomes irreversible. The playable version must let the Creative Director explain the competing uses of the next few minutes of work and choose a course unaided.

## Quality gates and parent epics

| Gate | Milestone / owner check | Primary epic | Rule to advance |
| --- | --- | --- | --- |
| **0** | Reproducible foundation | GitHub PR #1/#4 and CI | Foundation established |
| **1 — current** | Real first-street visuals, renderer, collision, recycler | [#20](https://github.com/KingMM5546/Nowaste/issues/20) | Independent QA + explicit owner **appearance >=8/10** (#29) |
| **2** | Playable, understandable 5-minute first shift | [#21](https://github.com/KingMM5546/Nowaste/issues/21) | Core pickup/economy loop, native tests + owner **feel >=8/10** (#43) |
| **3** | Three-area alpha campaign with four workweeks and five scheduled shifts per week | [#22](https://github.com/KingMM5546/Nowaste/issues/22) | Four-week win and both losses demonstrated with meaningful tradeoffs (#54) |
| **4** | Candidate, compatibility, performance, launch | [#23](https://github.com/KingMM5546/Nowaste/issues/23) | QA-tested Windows staging candidate + explicit owner production approval (#60/#61) |
| **Cross-cutting** | Branch safety, roles, attribution and portfolio board | [#24](https://github.com/KingMM5546/Nowaste/issues/24) | Track release-control enforcement under #9 and board follow-up under #62 |

Later gates remain planned backlog until approved. The [game vision](../GAME_VISION.md) distinguishes owner-directed objectives from proposed mechanics, tuning and pacing.

## Verified repository snapshot (Dec 4, 2026)

- Dev `0b89d420a650a9621f823c31bfd3b72d6edd7253` contains [PR #105](https://github.com/KingMM5546/Nowaste/pull/105), the actual main-game pickup → carry/drop → RECLAIM-01 processing → payout integration for #93. The older [PR #101](https://github.com/KingMM5546/Nowaste/pull/101) delivered the isolated prototype. The configured project scene is `scenes/main.tscn` and the review harness now reuses it. [Post-merge Godot Validation](https://github.com/KingMM5546/Nowaste/actions/runs/47379138225).
- [PR #102](https://github.com/KingMM5546/Nowaste/pull/102) placed Eli's hub and the Voss headquarters landmark. [PR #98](https://github.com/KingMM5546/Nowaste/pull/98) supplied the six original litter assets, [PR #99](https://github.com/KingMM5546/Nowaste/pull/99) improved daylight, and [PR #96](https://github.com/KingMM5546/Nowaste/pull/96) improved landings and small-step traversal. #94 still owns the working upgrade bench and notebook.
- The installed loop uses session-scoped litter and credits, prototype hand and processing visuals, and provisional payouts. Independent #103 verification must pin the actual merged Dev SHA and launch the ordinary packaged executable. Technical evidence in #105 does not resolve creative acceptance.
- Gate 1 [#29](https://github.com/KingMM5546/Nowaste/issues/29) and Gate 2 [#43](https://github.com/KingMM5546/Nowaste/issues/43) remain open. The earlier Creative Director authorization covered #93 and its bounded Dev prototype sequence. Full Gate 2 implementation still needs #29, and full Gate 3 needs the accepted Gate 2 handoff. [Recorded prototype scope](https://github.com/KingMM5546/Nowaste/issues/29#issuecomment-7403119403).
- Hardware-specific day and night findings [#100](https://github.com/KingMM5546/Nowaste/issues/100) and [#70](https://github.com/KingMM5546/Nowaste/issues/70) remain traceable. Observe them on the integrated build and follow the Creative Director's visual-fidelity and playability priorities. [QA direction](https://github.com/KingMM5546/Nowaste/issues/103#issuecomment-7417323548).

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
  Proto105["#93 / PR #105 — normal-game recycling"] --> QA103["#103 — independent Windows baseline"]
  Hub102["#92 / PR #102 — Eli hub placed"] --> Bench94["#94 — bounded bench and notebook"]
  Proto105 --> Bench94
  Bench94 --> FirstShift["Integrated collection and upgrade playtest"]
  QA103 --> FirstShift
  Exit29 --> G2["Gate 2 — playable loop"]
  G2 --> QA43["#43 — first-shift signoff"]
  FirstShift --> QA43
  QA43 --> G3["Gate 3 — campaign"]
  QA43 --> Week1["#44 / #47 / #48 — playable first week"]
  Week1 --> Milestone["Integrated three-goal Dev build + personal approval"]
  FirstShift --> Milestone
  G3 --> QA54["#54 — four-week signoff"]
  QA54 --> G4["Gate 4 — release"]
  Branch9["#9 — protect main/staging"] --> Release60["#60 — staging candidate"]
  G4 --> Release60 --> Release61["#61 — owner-controlled release"]
```

## Specialist assignments and integration order

The Project Manager records the owner role, scoped paths and exact baseline on the originating issue before assignment. Use separate worktrees and serialize edits to `scenes/main.tscn`, `scenes/blocks/industrial_street.tscn`, the player controller, shared collection and wallet scripts, and `assets/asset_manifest.json`. Read-only QA runs on a pinned SHA while authors work elsewhere. Integrate scoped Dev PRs one at a time after current-base exact-head CI and retest merged Dev. If the combined build breaks, pause integration and use the [Dev rollback policy](DEV_ROLLBACK.md).

| Assignment | Availability and owned scope | Handoff |
| --- | --- | --- |
| **[QA] #103 baseline and #77/#29 evidence** | Parallel now. Read-only Windows checkout with merged #105. | Ordinary-game and exported baseline pass/fail, defects, exact SHA and native evidence. |
| **[Design] #30 and #44 preparation** | Parallel with QA and #94. Design documents only. The gameplay stages still require #29 and #43 respectively. | First-shift contract, one upgrade hypothesis, seven-day scenarios and proposed warning timeline. Full #44 campaign balancing follows #43. |
| **[Dev] #94 bench and notebook** | #92 hub placement and #93 normal-game payout are merged. Keep to the authorized, bounded Dev prototype. Own new bench/UI components and their tests. Reserve a single integration window for any shared wallet or scene edit. | In-world purchase, immediate payoff and matched before/after results. Hand persistence to #35 and reuse the contract in #38. |
| **[Art] #31/#32, [Audio] #42, [Dev] #36/#37** | Gate 2 after #29. Agree on the #30 grip and cue contract. Art owns hands/tools and wrappers, Audio owns cue assets, and Dev owns interaction and recycler scripts. Coordinate one manifest writer and one scene integration slot. | Real day/night first-person motion, machine states and synchronized cues on the ordinary route. Reuse the six delivered litter models. |
| **[Dev] #35/#38/#39/#40/#41, then [QA] #43** | Gate 2 after #29. Give saves, shop, residents, clock and HUD separate paths where practical; serialize shared state and scene wiring. | Stable integrated first shift, independent QA and the Creative Director's personal Gate 2 feel decision. |
| **[Design] #44, [Dev] #47/#48, then [QA] first-week verification** | After #43 and authorized Gate 3 scope. Confirm seven-day pacing. Isolate economy, pollution and ledger tests; give one integrator the shared main-scene slot. | Playable first week on the same street. Cross-reference the first-week proof in #54. |
| **[Release] #67 with independent [QA] #103/#43/#54** | Use the existing export route on a pinned, validated, integrated Dev SHA. | One Windows artifact with identity, scope, acceptance evidence and owner playtest instructions. |

### Copy-ready execution prompts

```text
[QA] #103 with #77/#29. Use a read-only Windows checkout at the checked Dev SHA containing PR #105. Launch the configured main scene and the packaged Dev executable. Verify all six litter types, pickup, drop/recovery, range and occlusion, busy intake and unique payouts, day/night routes and Eli's hub approach. Record device/preset/frame times, commands, native captures and defects. Report pass/fail for the integrated baseline and repeat after the bench and economy merge. Leave owner gate decisions pending.
```

```text
[Design] #30 and #44 preparation. Write a docs-only brief for the normal-spawn five-minute shift and one tool that removes a measured handling bottleneck. Provide cost and benefit hypotheses, a hand/cue contract and the seven-day test ledger with a readable warning timeline. Mark tuning as proposed and preserve the #29/#43 dependencies. Full campaign balance stays with #44 after #43.
```

```text
[Dev] #94 first-upgrade slice of #38. Use the integrated Eli hub and #105 wallet. Own new bench and notebook components and focused tests. Reserve shared wallet/scene edits with the Project Manager. Show one normal-spawn earn, buy, equip and use route, three paired before/after runs, duplicate and unaffordable purchase rejection, and focus behavior. Coordinate persistence with #35. Stop at the bounded Dev prototype.
```

```text
[Art] #31/#32 after #29 and the #30 contract. Reuse the delivered litter pack. Own first-person hand/tool sources and wrappers, with weight-specific grip and release poses. Deliver editable masters, provenance and the sockets/frame handoff to #36. Reserve a manifest slot and verify the installed motion under the approved day and night lighting.
```

```text
[Audio] #42 after #29 and the agreed event contract. Own the cue sources and event map in a separate worktree. Deliver original or licensed pickup, material drop, intake, busy/reject, process, payout and upgrade cues. Keep them clear over the street ambience. Hand assets to the integrator and capture actual game audio and the mute/visual-cue case.
```

```text
[Dev] #36/#37 after #29 and #30/#31. Extend merged #105 in the collection and recycler scripts, with a scheduled slot for shared scene wiring. Connect grip/release frames and Audio events, preserve safe targeting and physical recovery, communicate five machine states and pay once after processing. Show all six items in the configured main scene with native Windows evidence and three exact-head checks.
```

```text
[Dev] #47/#48 after personal #43 approval and reviewed #44 pacing. Implement one street's week against the existing wallet, clock and save interfaces. Own dedicated pollution/settlement modules and tests. Show forecasts, a single Day 7 receipt, a recovery option and the balanced, arrears and solvent-but-polluted cases in the normal game. Keep later campaign work gated.
```

```text
[Release] #67 with independent [QA] #103/#43/#54. Export the chosen validated Dev SHA using the existing preview workflow. Verify the ZIP, full SHA in BUILD_INFO.txt and actual executable launch. Provide the acceptance pack below, distinguish baseline from final build scope, and hand it to the Creative Director for personal playtesting. Keep this delivery on Dev.
```

### Consolidated Windows Dev build acceptance

- **Provenance and boot.** From a clean LFS-hydrated checkout on the selected merged Dev SHA, run import, smoke, routes, graphics and relevant gameplay regressions with Godot 4.7.2 Standard. Check exact-head PR CI for integrated changes and post-merge Dev validation. Use the existing [Windows Dev preview procedure](DEV_BUILD_PLAYTEST.md#generate-and-download). Verify Actions run link, artifact name/expiry, full SHA in `BUILD_INFO.txt`, packaged executable and data, clean extraction and actual Windows launch.
- **Collection.** A fresh player can find, pick up, drop, recover and deposit litter from ordinary spawn. Verify all six items, range/occlusion, collision, input and one payout per completed item. Capture unedited native footage of contact, machine response and wallet change in the configured `scenes/main.tscn`. Preserve day/night legibility, site access and the street's perimeter stops.
- **Upgrade.** From earned credits, find Eli's bench, buy and equip the first tool, see the notebook update and immediately use the improvement. Record paired productivity results, failed unaffordable/duplicate transactions and save/reload at accepted milestone scope.
- **Week.** Play all seven days in the ordinary game. Verify forecasts, warnings, a genuine choice, the single settlement and the recovery option with exact wallet and pollution traces. Replay the alternative cases and save/reload across settlement. Use a clock-accelerated QA fixture for accounting and a real owner playtest for felt pressure.
- **Presentation and evidence.** Record exact SHA, engine, hardware, settings, day/night captures, CPU/GPU frame times and FPS, reproducible defects and three experience-level pass/fail observations. Escalate failures that prevent reliable playtesting. Preserve authored presentation and track other device-specific tuning as follow-up.
- **Acceptance authority.** Baseline recycling and first-upgrade exports are interim Dev review builds. Milestone completion requires an integrated Windows Dev build demonstrating all three experiences and the Creative Director's personal `*` approval. Preserve the existing #29 appearance and #43 feel decisions. Staging and Production are separate owner decisions.

## Gate 1 — single beautiful first street

| Issue | Role | Assignment | Status | Dependency |
| --- | --- | --- | --- | --- |
| [#25](https://github.com/KingMM5546/Nowaste/issues/25) | [QA] | Independent PR #18 and PR #19 acceptance | Done | #18, #19 |
| [#5](https://github.com/KingMM5546/Nowaste/issues/5) | [Art] | RECLAIM-01 original .blend/.glb source delivered | Done | PR #15 |
| [#13](https://github.com/KingMM5546/Nowaste/issues/13) | [Dev / QA] | Street perimeter defect and regression | Done | PR #18, #25 |
| [#16](https://github.com/KingMM5546/Nowaste/issues/16) | [Dev / QA] | Graphics presets implemented; production LOD acceptance outstanding | In Dev / QA follow-up | PR #19, #28 |
| [#7](https://github.com/KingMM5546/Nowaste/issues/7) | [Dev] | Integrate RECLAIM-01 into repaired Dev street | Done | PR #69 merged |
| [#26](https://github.com/KingMM5546/Nowaste/issues/26) | [Art] | Distinctive facade sources and in-street placement through #71 | Source and placements merged, full-street acceptance pending | PR #68, PR #76 |
| [#27](https://github.com/KingMM5546/Nowaste/issues/27) | [Art] | Night lighting and navigation readability | Merged, integrated QA pending | PR #80, #77 |
| [#28](https://github.com/KingMM5546/Nowaste/issues/28) | [QA] | Validate actual recycler LOD and graphics presets | In Progress | PR #69 merged; #70 performance finding |
| [#29](https://github.com/KingMM5546/Nowaste/issues/29) | [QA] | Gate 1 final 8/10+ appearance, collision and performance signoff | Pending independent QA and personal owner decision | Current integrated scene, #77, #103 |

**Exit:** no player fall-offs, no blocked approaches, improved neighborhood silhouette and night readability, real Windows captures and performance notes, 8/10+ owner appearance approval.

## Gate 2 — playable vertical slice

Formal Gate 2 implementation follows the Creative Director's #29 approval. The bounded Dev work under #93/#94 supplies a prototype and early feedback under its separate scope. Dependencies below describe the full Gate 2 work.

| Issue | Role | Assignment | Status | Depends |
| --- | --- | --- | --- | --- |
| [#30](https://github.com/KingMM5546/Nowaste/issues/30) | [Design] | First five-minute loop and waste/upgrades specification | Backlog | #29 |
| [#31](https://github.com/KingMM5546/Nowaste/issues/31) | [Art] | First-person hands, initial tool, rig, sockets, contact animation | Backlog | #30 |
| [#32](https://github.com/KingMM5546/Nowaste/issues/32) | [Art] | Reuse six collectible models from #91/PR #98 and verify remaining readability/icon needs | Sources merged, formal Gate 2 acceptance pending | #30, #91 |
| [#33](https://github.com/KingMM5546/Nowaste/issues/33) | [Art] | Three animated resident models with believable motion | Backlog | #30 |
| [#34](https://github.com/KingMM5546/Nowaste/issues/34) | [Design] | Eli Mercer opening letter and Conrad Voss first communication | Backlog | #30 |
| [#35](https://github.com/KingMM5546/Nowaste/issues/35) | [Dev] | Versioned save/load and recovery | Backlog | #30 |
| [#36](https://github.com/KingMM5546/Nowaste/issues/36) | [Dev] | Polish installed pickup, attachment, carry and drop | Dev prototype merged; formal work pending | #31, #32, #93 |
| [#37](https://github.com/KingMM5546/Nowaste/issues/37) | [Dev] | Refine installed recycler intake, states and truthful payout | Dev prototype merged; formal work pending | #7, #36, #93 |
| [#38](https://github.com/KingMM5546/Nowaste/issues/38) | [Dev] | Wallet, first upgrade/tool shop and productivity feedback | Prototype bench tracked in #94; full scope pending | #37, #94, coordinate #35 |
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
| [#48](https://github.com/KingMM5546/Nowaste/issues/48) | [Dev] | Voss escalating weekly settlement, using the timing approved under #44 | Backlog | #43, #44, #38 |
| [#49](https://github.com/KingMM5546/Nowaste/issues/49) | [Dev] | District unlocks; old areas keep polluting | Backlog | #45, #47, #48 |
| [#50](https://github.com/KingMM5546/Nowaste/issues/50) | [Dev] | Equipment skill tree and crews/automation | Backlog | #48 |
| [#51](https://github.com/KingMM5546/Nowaste/issues/51) | [Dev] | Golden trash, collectibles and cooldown magnetism | Backlog | #36, #44 |
| [#52](https://github.com/KingMM5546/Nowaste/issues/52) | [Dev] | Night robbery/risk and fair exhaustion consequences | Backlog | #40, #44 |
| [#53](https://github.com/KingMM5546/Nowaste/issues/53) | [Dev] | Four-week win and two loss outcomes | Backlog | #47–#52 |
| [#54](https://github.com/KingMM5546/Nowaste/issues/54) | [QA] | Full 3-area, 4-week balance simulation/playthrough | Backlog | #44–#53 |

**Exit:** three distinct areas, four workweeks with five scheduled shifts each, escalating Voss obligations, growing pollution, upgrades, nights, special items and reachable win/loss outcomes. At least one viable win and both losses; no trivial money or unavoidable softlock.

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
- [#9](https://github.com/KingMM5546/Nowaste/issues/9) tracks release enforcement. Dev, Staging and Production have protected branches with required CI. Owner-only release authority still applies. [#64](https://github.com/KingMM5546/Nowaste/issues/64) tracks the separate guarded Dev-merge policy.
- [#62](https://github.com/KingMM5546/Nowaste/issues/62) — owner reports that the native GitHub Project `nowaste` was created and linked. The connector cannot verify its custom fields/views directly; the issue remains as optional board configuration follow-up.
- **Issue ownership:** Each new issue/PR title uses a role from the [attribution policy](ATTRIBUTION_POLICY.md). The `[Project Manager]` maintains the roadmap. Role prefixes record attribution, and Codex agents can share GitHub authentication.
- **Human authority:** only actions personally taken by the Creative Director use leading `*`; AI never impersonates owner approval.
- **Concurrency:** Independent work may proceed with authorized per-issue worktrees, explicit path ownership and pinned QA baselines. Use the milestone assignment table for current and gated work.
- **Branch flow:** focused worktree → `dev` PR → 3 exact-head green CI checks → [agent-guarded Dev merge](DEV_AUTOMERGE.md) → post-merge Dev validation (fix/revert under [rollback](DEV_ROLLBACK.md) if broken). The Creative Director playtests integrated Dev and alone approves/merges `dev → staging → main`. No autonomous staging/main promotions.
- **Done means:** exact SHA + reproducible Godot checks + real renderer screenshots/video for visible changes + documented limitations + acceptance checklist. Owner decision is required for creative gate progression/staging/production, **not routine Dev feature PR merges**.
- **Priorities:** P0 = existing blocker / gate acceptance; P1 = next quality milestone; P2 = later campaign/system work; P3 = release/polish backlog.
- **Status meanings:** Backlog = unapproved or later; Blocked = unmet dependencies; Ready = accepted prerequisites and nonconflicting file ownership; In Progress = worktree active; In Review = PR/QA pending; Done = merged/accepted per DoD. GitHub Issue state and Project Status are separate; keep them consistent.

## Native GitHub Projects board setup

Complete [#62](https://github.com/KingMM5546/Nowaste/issues/62) in the **GitHub web UI**. Choose a **user project**, name it `No Waste II — Studio Production`, and import issues from this repository. Create views **Execution Board** (group Status), **Gate Roadmap** (table by Gate, later date/iteration timeline when real dates exist), and **Owner Approvals**. Fields: Status, Gate, Priority, Role, Approval. Refer to [GitHub's official project setup guide](https://docs.github.com/en/issues/planning-and-tracking-with-projects/learning-about-projects/quickstart-for-projects).

**No invented milestones/deadlines:** GitHub Projects timeline needs real target dates. Track dependencies and gates now, assign dates only with a real planned team capacity.

## Roadmap update policy

After each accepted PR, the [Project Manager] reconciles the affected issue/epic checklist, PR status, dependencies, path ownership and the next independent multi-agent queue. The Creative Director reviews changes to gate scope and personally records acceptance.
