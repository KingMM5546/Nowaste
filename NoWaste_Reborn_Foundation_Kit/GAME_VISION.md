# NoWaste: Reborn - Game Vision (Draft v0.1)

**Status:** Proposed for creative-director approval. This document is design intent, not proof that the features exist.

## Player fantasy
Start as one overlooked worker clearing litter by hand. Build increasingly effective tools, recycling infrastructure, and eventually crews to reclaim a living city from accumulating trash. Accomplishment must be visible: a cleaned street is beautiful, but its residents keep living and producing more waste.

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
- Four five-day workweeks, escalating review requirements, and meaningful week-to-week strategic choices.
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
