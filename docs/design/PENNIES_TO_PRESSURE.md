# [Design] From Pennies to Pressure

**Provisional.** One street, one first upgrade, and a seven-calendar-day settlement cycle. This design and its offline simulation prepare #30 and #44. The first-upgrade handoff serves #94. Native behavior and tuning remain subject to playtesting and Creative Director review. The design baseline is Dev `0b89d420a650a9621f823c31bfd3b72d6edd7253` and the proposed production priorities in [PR #106](https://github.com/KingMM5546/Nowaste/pull/106). The installed Dev recycler uses its prototype values, six placements and a fixed 1.65-second cycle. The values below are a new hypothesis. The first-shift scope depends on [#29](https://github.com/KingMM5546/Nowaste/issues/29), and the weekly campaign scope depends on [#43](https://github.com/KingMM5546/Nowaste/issues/43) and first-shift tuning. [#30](https://github.com/KingMM5546/Nowaste/issues/30) · [#44](https://github.com/KingMM5546/Nowaste/issues/44) · [#94](https://github.com/KingMM5546/Nowaste/issues/94) · [Integrated recycler PR #105](https://github.com/KingMM5546/Nowaste/pull/105)

## #30 — The first five minutes

Start with **0 credits**, empty hands and a food wrapper in a clear sightline from the starting sidewalk. The first handful of trash is worth **1–2 credits per piece**. The first visible change is an empty curb patch. The first purchase changes where the player can stand to work. Use authored sidewalk edges and the existing crossing. Define the candidate sequence by item and sightline, then verify placement and travel time on the normal street in Godot.

| Active time | Player action and short feedback | Provisional ledger |
| --- | --- | --- |
| 0:00–0:35 | See and target the wrapper. `E Pick up food wrapper` appears below the center of the view. Fingers meet the grip anchor, then the item follows the hand. `Holding 1/1 · Q Drop` appears lower left. A dropped wrapper lands on clear ground and can be retrieved. | 0 |
| 0:35–1:10 | Follow the view of RECLAIM-01. `E Feed RECLAIM-01`, then `Processing food wrapper · 1.3 s` at the edge. The feed, shred and brief payout chime read as distinct events. `+1 credit · Food wrapper recycled` coincides with completion. | 1 |
| 1:10–2:15 | Repeat with a crushed can and bottle on the first curb loop. Let the player choose the order. A short material-specific pickup/drop sound and a quieter machine cue reinforce contact. After the third completed piece, briefly show `Grabber · 4 / 8 credits` near the wallet. | 4 |
| 2:15–3:20 | Cardboard and a refuse bag on the next leg teach bulk and a longer feed. Readable two-hand contact for the bag is a first-shift art target. At the fifth payout, `Grabber affordable · Eli’s workshop` appears once. The physical hub is the destination. | 8 |
| 3:20–4:05 | `E Use upgrade bench`. Inspect `Long-Reach Grabber · 8 credits` and `Pickup reach 2.65 m → 3.65 m`. Buying gives a brief equip cue and `Grabber equipped`. The optional notebook shows the next action `Collect from the sidewalk edge`. | 0 after purchase |
| 4:05–5:00 | From the same sidewalk line, snag a visible wrapper and bottle beyond the old reach and complete two recycler cycles. The player sees bare curb, then a resident leaves a fresh piece at a reachable edge as the shift ends. In the later weekly mode, the Voss strip is visible after the first payout and the shift recap shows the day’s waste balance. | 2 after 10 gross |

The proposed opening window allows the full five minutes on Day 1. Aim for the dusk cue around 3:00 and keep the demonstration route lit through the close with the final 15 seconds warned. Standard paid shifts have a roughly three-minute active work window. Coordinate lighting, rest and night-risk timing with #40. Pause stops the clock. The five-minute table uses active play time, with a short bench interaction counted toward the route budget. A player who misses the tool keeps their credits and can buy on the next shift. If the bag or another item is missed, surviving litter stays available.

### Starter trash and throughput

| Existing litter type | Payout (credits) | Mass (kg) | Serial processing (seconds) | Handling cue |
| --- | ---: | ---: | ---: | --- |
| Food wrapper | 1 | 0.015 | 1.30 | Light pinch and crinkle |
| Crushed can | 2 | 0.035 | 1.50 | Palm grip and short clink |
| Plastic bottle | 1 | 0.075 | 1.50 | Finger wrap and hollow rattle |
| Cardboard | 2 | 0.160 | 1.80 | Flat edge grip and slide |
| Scrap bracket | 3 | 0.520 | 2.20 | Firm grip and solid metallic contact |
| Refuse bag | 2 | 0.850 | 2.50 | Bulky contact, deliberate set-down |

One item per carry, rated through **0.85 kg**. A bag consumes the same one slot as a wrapper. RECLAIM-01 accepts one item at a time and displays `Busy · Keep holding item` for a second attempt. A blocked target leaves the item in the world. A rejected feed preserves the held item. Complete processing once per item ID to post its payout and remove one waste unit. On shift close, an in-progress cycle may finish once and gets credited to that shift before upkeep. A held or uncollected piece carries forward as outstanding waste. The same piece retains its ID through pickup, drop, rest and reload.

Here, the first four planned pieces total 6, the fifth takes earnings to 8 and the seven-piece Day 1 route earns 10. The remaining five of the twelve opening items begin in other parts of the street. Authored first-shift routing and the clock set the pace. Day 1 has no grant, no respawn reward and no available follow-on purchase. Stress test alternate paths, especially high-value scrap first, to set the placement and timing. The seven-piece offline fixture estimates a novice route and does not bound what a faster human can collect.

### #94 — Eli’s first upgrade

**Long-Reach Grabber, 8 existing recycling credits, one purchase.** Normal pickup reach is **2.65 m**, equipped pickup reach **3.65 m** (+1.00 m, approximately +38%). The extended pickup targets visible loose litter only, including borderline pieces at a curb or furniture edge that the player can also approach and collect by hand. Keep world occlusion, interaction range for the bench and intake, drop clearance, carry capacity and recycler behavior as in the current Dev MVP. Show a clear jaw/contact pose and attach at contact. The MVP can reuse the existing hold and tool feedback pending art and Godot review.

At Eli’s `UpgradeBench` marker, show wallet, price and reach before the transaction. At 7 credits show `Need 1 more credit`. At 8, one buy leaves 0 and equips the tool. Re-entry and repeated input show `Owned · Equipped`, with one deduction total. At `SkillsNotebook`, show hands, current tool, its range and `Try the grabber on litter at the curb`. Esc closes either panel and restores normal controller focus. Record session ownership for the MVP and coordinate persistence with #35 when its scope is approved. The formal weekly economy stays with #44/#48.

**Matched route test.** On the same exact build, run at least three timed base/equipped pairs with alternating order and identical seed, six-item mix, protected route, starting inventory, settings, payouts and processor timing. Use a different first-time tester for the unaided path check. Record per-pair deposits/min, credits/min, seconds, trips, failed interactions, and detours avoided. The provisional target is **≥30% more median completed deposits/min**, with no increase in failed interactions. The model budgets 19.5 seconds hand handling/travel and 14.3 seconds grabber handling/travel per item, plus the same processing time in each case. At 1.65 seconds per item, that is 2.84 → 3.76 deposits/min (+33% continuous ideal). The model’s ordinary 180-second clean shift yields about 8 → 11 complete items at the starter mix. The actual reach increase alone may yield less on an open route. Verify that multiple visible pickups avoid meaningful detours and record the measured benefit before accepting the tuning. Run an occluded 3.0 m pickup, clear 3.0 m pickup and clear >3.65 m pickup; compare before and after while keeping the intake and held-item checks in the loop.

## #44 — Seven days, five scheduled shifts

The clock is in-game and active-play based. One week consists of five **scheduled** paid shifts and two shorter, optional recovery windows. The street otherwise has no productive overtime. A missed or skipped window advances the day and still generates litter. A player can read the ledger or choose to move on without replaying that window. Replicate this single-street cycle for the four-week design model. The model abstracts later equipment and does not estimate district layouts, staffing or expansion economics.

| Day | Work window | New items in Week 1 | Decision or notice |
| --- | ---: | ---: | --- |
| 1 | 300 s opening, then 180 s in later weeks | 8 | After first payout show the Week 1 floor and Day 7 due date. Finish the tool demonstration. |
| 2 | 180 s | 8 | Show what returned to the cleaned curb and whether the current pace can fund Voss. |
| 3 | 180 s | 9 | Bench presents the next order’s cost and what it would leave available for settlement. |
| 4 | 180 s | 9 | Later-model Route Cart order becomes available. A purchase competes with the upcoming invoice and arrives next week. |
| 5 | 180 s | 10 | Show exact due so far and projected wallet after the recovery windows. Alert once if a likely shortfall emerges. |
| 6 | 55 s optional | 5 | Show projected gap at the start and clarify the remaining Day 7 opportunity. Apply another shortfall warning when actionable. |
| 7 | 70 s optional | 6 | Show final work time, finish accepted processing, charge upkeep, settle once and show the receipt. |

### Tuning and settlement

| Week | Generation, items | Voss minimum | Voss percent of weekly gross |
| --- | ---: | ---: | ---: |
| 1 | 55 | 48 | 45% |
| 2 | 62 | 60 | 50% |
| 3 | 69 | 72 | 55% |
| 4 | 76 | 82 | 60% |

- Week 1 opens with 12 outstanding items and 0 credits. Every subsequent week adds one spawned item per day over the prior schedule. New items and the retained backlog are finite. Workday upkeep is 2 credits and recovery-day upkeep 1 credit, each capped by that day’s gross. Day 1 has a one-time upkeep waiver. Empty windows incur no charge. There is one wallet throughout.
- Post `max(weekly minimum, ceil(gross × cut)) + prior arrears` as the invoice. Gross is completed recycling revenue before upkeep and equipment. Announce each week’s minimum and rate at its start. Deduct only at settlement, using any explicit prepaid credit and then available cash. Carry any shortfall forward at face value, with an arrears line and a recovery plan. Give a formal warning after the first shortfall. A second consecutive unpaid settlement causes financial loss. Prepaying voluntarily locks earned cash as credit on the following invoice and grants no discount. The model includes overpayment to test liquidity. Keep this optional outside the first week’s main path.
- Apply each day’s generation, processing and operating charge once. Key payouts by persistent item ID and settlement by week ID. Retain wallet, prepaid credit, current gross, clock, pending/completed items, purchase and receipt through reload. Confirm receipt before advancing the calendar. Resetting position, reloading around close, or mashing settlement offers zero extra earning or time.
- A Route Cart order costs 37, opens Week 1 Day 4 and cuts modeled handling/travel to 10.5 seconds per item when delivered next week. A Sorting Rack costs 57, opens Week 2 Day 4 after the cart, and reduces modeled handling/travel to 8.25 seconds on delivery. They represent fewer carry detours and intake staging respectively. These are offline campaign assumptions with no assets or production scope. The model offers no orders that arrive beyond Week 4.
- For a Week 4 win, pay all arrears and end with at most 20 outstanding items. If the backlog exceeds 12, it must also be at or below the Week 3 close. A campaign without either loss that misses this cleanup target is reported as `Survived below target`. The post-Week-4 treatment of that result belongs to #53/#54.

### Pollution and productivity

`End backlog = opening backlog + resident generation − completed processing`. Pickup, dropping and queuing an item change its location. Processing removes it and pays. Treat pollution units as item counts for the first pass. Visible piles accumulate at protected sidewalk edges or collection spots with safe approaches and no route blockers. Clutter hides smaller objects and creates extra searching or real detours, while the filled areas give a clear cleanup target. Price per item stays fixed. Do not implement a hidden player movement penalty or a percentage income loss.

| Opening backlog | Street pressure | Modeled extra search/travel per processed item |
| --- | --- | ---: |
| 0–23 | Low | 0 s |
| 24–44 | Rising | +2 s |
| 45–64 | High | +5 s |
| 65+ | Critical | +8 s |

Update the productivity tier from the last close. The HUD shows current item count and the direction since the last close, plus a short explanation when entering a tier. Finishing three consecutive calendar days at 65+ causes environmental loss, with a text warning at the first and second critical closes. Going below 65 resets the counter. If collapse and a second financial miss occur together, environmental loss is the primary ending and the receipt still shows the shortfall. Verify that a repeatable safe cleanup route can reduce a high backlog before the third close.

### HUD proposal for the weekly mode

An example Day 5 state with a late equipment order would use this placement. Numbers are illustrative. The crosshair remains clear and there is one wallet readout.

```text
WEEK 1 · DAY 5/7                                       38 credits
SHIFT ENDS  00:42
VOSS  48 due Day 7
Forecast  6 short

                                  •

                        E  Feed RECLAIM-01

Holding 1/1 · Q Drop                             POLLUTION ↑ 27 · Rising
                                                 Voss pager (brief, on event)
```

- Upper left stays fixed through the week. Day 1 shows the calendar and the next due date. Recovery days show `RECOVERY ENDS` in place of `SHIFT ENDS`. From the end of Day 5 show the final available work days. On Day 7 use `SETTLEMENT AFTER THIS WINDOW`. At 15 seconds, add `Ending soon` once with an optional cue.
- `VOSS 48 due Day 7` is due so far, including prior arrears. Expanded ledger shows `Current minimum`, `Gross cut`, `Prior arrears`, `Prepaid credit`, and `Projected amount short` or `Projected covered by N`. The forecast uses six gross credits per remaining scheduled shift and two per recovery window in the baseline model. During a window include remaining work time, and reduce the forecast when a worse recent completion rate or current reachable stock supports less. Recompute after a payout, purchase, closing window or skipped shift. Use the same estimate for the pre-purchase wallet preview. Mark projections with words, distinct from actual balance and due.
- Pollution sits above the bottom-right pager. Use arrow plus `Rising`, `High`, or `Critical`, and show `2 of 3 critical closes` when appropriate. If the trend is flat or down, render a flat or down arrow with the same severity label. Use petroleum/graphite backing, light text and accent borders. Convey every warning through explicit words as well as color and optional audio. Keep the target prompt one line below the reticle and keep inventory and payouts out of the held-object silhouette. Check day/night, muted audio and 1280×720 and 1920×1080 with text scaling.
- Pager messages occupy one line at a time and can be replayed from the ledger. Use `Voss settlement due Sunday` on first exposure and `Forecast is 6 credits short` when the result can still change. Quiet persistent labels and a readable receipt carry the details.

## Deterministic design replay

Run with Python 3.10+ and no dependencies from the repository root. The model uses integer credits and milliseconds, a fixed ordered starter inventory, then named-seed draws from a fixed six-type mix. Every strategy receives the same daily spawn sequence at seed 3044. Process the oldest queued pieces that fit the available time, including processor service time. Processing and travel are modeled serially. Pauses, human movement, competing routes, per-placement reach and audio are outside this model. A provisional reserve policy forecasts six gross/four net per remaining regular shift and two gross/one net per recovery window, then keeps four extra credits available after later equipment orders. Day 1’s affordable grabber is exempt.

```powershell
python -B docs/design/pennies_to_pressure.py --check
python -B docs/design/pennies_to_pressure.py
python -B docs/design/pennies_to_pressure.py --daily --scenario balanced
python -B docs/design/pennies_to_pressure.py --scenario balanced --generation-percent 110
python -B docs/design/pennies_to_pressure.py --scenario balanced --work-percent 90
python -B docs/design/pennies_to_pressure.py --scenario balanced --work-percent 110
python -B docs/design/pennies_to_pressure.py --scenario balanced --seed 3045
```

### Balanced replay, first seven days

| Day | New / processed | Gross | Upkeep | Equipment | Voss paid | Closing cash | Closing backlog |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 8 / 7 | 10 | 0 | 8 | 0 | 2 | 13 |
| 2 | 8 / 11 | 17 | 2 | 0 | 0 | 17 | 10 |
| 3 | 9 / 11 | 17 | 2 | 0 | 0 | 32 | 8 |
| 4 | 9 / 11 | 14 | 2 | 0 | 0 | 44 | 6 |
| 5 | 10 / 11 | 15 | 2 | 0 | 0 | 57 | 5 |
| 6 | 5 / 3 | 5 | 1 | 0 | 0 | 61 | 7 |
| 7 | 6 / 4 | 7 | 1 | 0 | 48 | 19 | 9 |

### Three strategies over four weeks

Per cell, amounts are closing cash / arrears / litter. The simulation ends at the first loss.

| Strategy | W1 | W2 | W3 | W4 | Outcome |
| --- | ---: | ---: | ---: | ---: | --- |
| Excessive saving: decline equipment throughout | 7 / 0 / 23 | 1 / 0 / 44 | 0 / 32 / 79 | — | Environmental loss on W3D7. The first two invoices clear while the street deteriorates. |
| Excessive investing: order every available upgrade once affordable | 0 / 18 / 9 | 0 / 42 / 4 | — | — | Financial loss on W2D7. Buy on W1D1, W1D4 and W2D4. The cart improves cleanup before the second miss. |
| Balanced: buy starter tool, then retain a settlement buffer | 19 / 0 / 9 | 45 / 0 / 9 | 19 / 0 / 16 | 43 / 0 / 13 | Win. Order cart on W3D5. It arrives W4D1, in time to clear more than the final week generates. |

```mermaid
xychart-beta
    title "Unprocessed items at the first two settlements"
    x-axis ["Save W1", "Save W2", "Spend W1", "Spend W2", "Balance W1", "Balance W2"]
    y-axis "Outstanding items" 0 --> 50
    bar [23, 44, 9, 4, 9, 9]
```

**Overpaying Voss.** Reserve policy plus prepaying the next minimum spends every remaining liquid credit in Weeks 1–3. The first 19 credits become next-invoice credit and wallet falls to 0. This deterministic run wins because nothing else makes an emergency claim on that cash. The trace exposes cash lockup without inventing a loss.

**Recovery replay.** Miss W1D3 and work half of W1D4. Finish Week 1 owing 6 with 27 litter. From W2, model a rehearsed route fitting 20% more effective work into the same play window. Clear the arrears at W2D7 and finish Week 4 with 58 credits and six litter. Use this as a measurable recovery hypothesis for QA, not a guaranteed rescue.

| Balanced sensitivity | Result at W4D7 | Cash / arrears / litter |
| --- | --- | ---: |
| Seed 3044, baseline | Win | 43 / 0 / 13 |
| +10% generation, rounded per day | Survived below target | 15 / 0 / 61 |
| −10% effective work time | Survived below target | 2 / 0 / 68 |
| +10% effective work time | Win | 53 / 0 / 7 |
| Seed 3045, baseline effort | Win | 75 / 0 / 8 |

The two adverse runs clear Voss while the street misses the cleanup target. Before approving tuning, measure normal route variance and the real reach upgrade, then adjust opening prices or the day budgets and measure the resulting payment and cleanup margins. In particular, replace the model’s 5.2-second per-item gain and 20% recovery efficiency with measured route data before relying on them.

## Manual acceptance and remaining evidence

- [ ] #30/#43. In the normal Windows main scene, a first-time player collects unaided, hears and sees the actual first credit, reaches eight by the fifth suggested payout, finds Eli, buys, and uses the new reach before 5:00 active time. Capture timestamps and actual wallet values. Check altered route order, a missed pickup, occlusion, safe drop, busy intake, paused time and route clarity.
- [ ] #94. At 7 and 8 credits, verify exact purchase, repeated/reopened interaction, immediate reach and notebook focus. Run the paired benchmark on both ordinary and edge-heavy routes and record the median, raw pairs and failure counts. Record any remaining grip or persistence dependency.
- [ ] #44/#48. Replay saving, investing, balanced, overpaying and recovery. Check the due forecast before a purchase and before both short windows, complete and resume at the settlement boundary, and verify once-only payment, carried arrears, rising pollution and reachable recovery.
- [ ] #41/#54. Check HUD comprehension at both resolutions, with audio muted and varied lighting. Ask the tester to identify the due date, remaining work time, forecast shortfall and backlog trend without prompting. Log whether the Voss dates influence their decision.

The offline baseline assertions cover deterministic replay, ledger conservation, purchase pacing, both loss cases, the recovered win and a timer cutoff. Dev `0b89d420` passed the existing `./tools/validate.ps1 -GodotExe $godotExe` checks locally with Godot 4.7.2 Standard. That command runs `--headless --path . --import` followed by `--headless --path . --script` for `res://tests/smoke.gd`, `res://tests/blockout_routes.gd` and `res://tests/graphics_settings.gd`. Route timing, provisional visuals, campaign save/reload, and player feel require actual implementation and independent Windows playtests. The design fixtures pass. Gate 1, Gate 2 and campaign acceptance remain pending their respective reviews.
