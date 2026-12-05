# No Waste II — Game Vision

The Creative Director set the production priorities below on December 4, 2026. The [roadmap](docs/ROADMAP.md#from-pennies-to-pressure) tracks implementation, evidence and gate decisions. Mechanic details and tuning targets remain proposals until reviewed.

## From Pennies to Pressure

1. **Make collecting trash genuinely satisfying.** A player can spot a piece from eye height, reach and grip it, feel its weight when carrying or dropping it, and see and hear it transform inside RECLAIM-01. The clean ground and the exact payout make each completed action legible.
2. **Make the first equipment upgrade feel transformative.** The player earns the upgrade on the actual street and buys it at Eli's Operations Hub. On a matched route the new tool makes meaningful work faster or easier in a way the player can describe and independent QA can measure.
3. **Make the player genuinely concerned about the end of the week.** Voss's due date and escalating obligation compete with equipment spending and rising pollution. The player can see the shortfall coming, make a decision about what to do next, and recover from a reasonable mistake.

Completion requires the Creative Director to experience and approve all three in one integrated Windows Dev build. The first shift earns its own Gate 2 review, and the playable week uses the existing Gate 3 economy dependencies. Priority and readiness do not authorize gate progression.

## Player fantasy
Start as one overlooked worker clearing litter by hand. Build increasingly effective tools, recycling infrastructure, and eventually crews to reclaim a living city from accumulating trash. Accomplishment must be visible: a cleaned street is beautiful, but its residents keep living and producing more waste.

## Long-term progression

- **Street to planetary scale.** Begin on one authored street, then expand through districts, cities and regions toward planetary cleanup. New territory creates demand and logistics problems while earlier neighborhoods continue producing waste.
- **Handwork to factory automation.** Personal tools lead to crews, processing machinery, automated factories and wider collection and recycling networks. Automation should visibly change the player's work and expose the next bottleneck.
- **Living citizens.** Residents have their own routines, move through the world and create reachable waste. Cleanup and neglect change the neighborhoods they live in. Earlier districts continue to matter after expansion.
- **Evolving headquarters.** Eli starts with a scrappy, walk-in workshop with an upgrade bench, notebook, tools and rest space. It grows into an operations center that reflects the player's crews and infrastructure. Voss's NoTrash HQ remains a visible expression of corporate power and the pressure behind the weekly obligation.

These arcs guide the first street's design. Their production follows acceptance of the core experience and the applicable quality gates.

## Three pillars
1. **A visible, satisfying incremental loop.** Pick up -> carry -> process -> earn -> invest -> clean more, with tangible improvements to range, speed, carrying capacity, throughput, and autonomy.
2. **Expansion is both a reward and a new burden.** Unlocking districts increases income opportunities, litter types, people, and waste generation. Old neighborhoods do not stop producing trash.
3. **Three competing pressures.** New pollution, essential upgrades, and the profit cut demanded by employer Conrad Voss. The player cannot afford to ignore any of them forever.

## Design benchmark
Use the clarity and milestone-driven satisfaction of *How They Built the Pyramids* as a reference for game feel, not a source of copied art, design, text, or code.

## Vertical slice: V1 - One remarkable street
- One hand-authored neighborhood block with coherent roads, intersections, buildings, benches, street trees, and navigation.
- Three distinct, animated residents with understandable routes and ongoing litter generation.
- Six readable trash types, with differentiation by weight/value/processing need.
- Basic hand pickup, a second collection tool, and an expressive, functional recycler.
- One first upgrade that visibly improves the player's productivity and creates a strong desire for the next.
- Day-to-night atmospheric transition, a place to sleep, a fair warning of after-dark risk, and one contextual Voss call.
- A compact, edge-anchored HUD; controls and goals conveyed without text blocking the world.
- Stable saves; a clean Godot import; reproducible scripted smoke test; a manually verified playable Windows build.

### V1 acceptance
A new player can learn the core loop unaided, experience a satisfying first upgrade, and clearly understand why both waste and profits matter. Creative director must score visuals AND core interaction at least 8/10. No geometry, collision, or runtime blocking defects may remain.

## Later alpha (NOT authorized in V1)
- Three or more well-designed districts, each changing the waste curve and equipment needs.
- Four workweeks with five scheduled shifts each, escalating review requirements, and meaningful week-to-week strategic choices. The proposed seven-day calendar adds two days for cleanup or recovery and places settlement at the end of Day 7. Review that pacing in the first-week design before changing campaign timing.
- Spawned temporary powerups and distinct skill paths, including late-game magnetism.
- Night dangers and exhaustion, balanced with clear risk signaling and escape options.
- Win: achieve sustained pollution recovery while keeping the business financially healthy.
- Loss: sustained environmental collapse or repeated failure to meet Voss's company obligations.
- An annoying but entertaining bottom-right Voss communicator with short, contextual messages.

## Core model (to be tuned via simulations and playtests)
`pollution_delta = waste_generated_by_people - waste_permanently_processed`

Money flow is separate: recycling income - operating costs - Voss's contractual cut - capital purchases. Expansion should create a temporary productivity shortfall, not an instant soft lock.

## Non-goals for V1
Full campaign, randomized city generation, dozens of skill trees, cutscenes, complex multiplayer, bespoke platform ports, and large catalogs of unvalidated asset variants.

## Review questions before art production
- First-person mood: playful/cozy versus sharply satirical industrial?
- Target hardware and desired framerate?
- Are character stylization and facial expression more important than photorealistic materials?
