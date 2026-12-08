# M1 — Witness Nine Provisioning Economy

> Historical turn-based checkpoint. The default expedition now uses continuous real-time movement and schema-3 saves. See [current expedition validation](EXPEDITION_VALIDATION.md) and [production plan](OPEN_WORLD_PRODUCTION_PLAN.md); results below remain evidence for their original revision only.

**Status:** first mechanical pass and bounded watch preparation verified locally, 2026-12-07. M1 remains open.

**Executable sources:** [world constants](../src/content/world_definition.gd), [simulation](../src/simulation/simulation.gd), [provisioning](../src/simulation/provisioning.gd), [first-week scenario](../tests/first_week.gd).

**Evidence:** [historical M1 command traces and resource accounting](../reports/m1-first-week.json) and [paired preparation-policy evidence](../reports/m1-routine-week.json); the [validation review](VALIDATION.md) describes the environment and integration status. New runs write `reports/local/first-week.json`.

## Purpose and scope

Make one existing place mechanically sustainable through a consequential repair. Exposed cargo and harvest work use tide windows; roof repair, cooking, water transfer and recovery give shelter useful work during the rise. There is no instant infinite refill interaction. This pass does not introduce a general crafting catalogue, regional ecology or seven days of authored encounters.

## Rates and capacities

All condition values use normalized integer game units from 0 to 1,000. They are tuning values, not medical measurements or literal food/fluid quantities.

| Resource or rule | Current contract |
| --- | --- |
| Opening water | 2 carried, 2 in the cistern; the single cargo adds 1. |
| Roof repair | 45 minutes at shelter; consumes 3 scrap and 2 reeds on completion; one persistent repair. Interrupted repair spends elapsed time without taking those completion materials. |
| Rain | Elapsed-day phases [360,720) and [1080,1320): 600 rainy minutes/day. This is a fixed test pattern. |
| Rain collection | Repaired roof only; 1 water per 90 completed rainy minutes. Cistern capacity 6. Full storage discards partial/overflow catchment credit. |
| Drawing | 5 minutes; transfer the prequoted minimum of 3, available cistern water and space up to the six-unit draw allowance. Rain during the job does not silently increase the quote. |
| Drinking | 2 minutes; spend 1 carried water at the start, restore up to 300 hydration on completion. Hydration loses 1/minute, or 2/minute while moving. |
| Root access | Start 1 patch, capacity 2, at most 1 added at each 1,440-minute boundary. This represents accessible harvest stock, not overnight root growth. |
| Harvest | 20 minutes at the reedbed; consume 1 patch and gain 2 raw roots on completion. Brine can interrupt it. |
| Reeds | Start 4 patches, capacity 4, add 1 per 240-minute pressure cycle. Gathering takes 15 minutes and yields 2 reeds plus a field dressing. |
| Cooking | 15 minutes at shelter; spend 2 raw roots and 1 reed as fuel at the start; receive 2 prepared rations only on completion. |
| Nutrition | Start 800; lose 1 on each even absolute minute. Eating takes 4 minutes, spends 1 ration at the start and restores up to 600 on completion. |
| Rest | 30/120/360 minutes, default 30. Needs keep changing. Newly crossing below 120 hydration/nutrition interrupts rest after that minute's effects. Below 150 health, dry sheltered rest can continue without bleeding or health loss that minute; ongoing critical damage interrupts. Recovery actions remain available. |
| Prepare + rest | One bounded shelter intent. Quote the minimum 0–2 carried water and 0–1 ration needed to end the requested 30/120/360-minute rest at hydration/nutrition ≥180. Each drink takes 2 minutes and each meal 4, so total time can be up to 368 minutes. No drawing, cooking or treatment is implicit. |
| Fatigue | Ordinary activity adds 1 on even minutes; movement adds 3/minute; dry sheltered rest removes 2/minute. |
| Exposure | Outside dry ground cools 1 warmth/minute, or 2 in rain; brine cools 9/minute; dry shelter restores 7/minute. Rain is useful for supply and costly for exposure. |
| Starvation and recovery | Nutrition below 120 costs 1 health every 5 absolute minutes. Living sheltered rest restores 1 health every 15 minutes only at warmth ≥600, hydration/nutrition ≥350 and zero bleeding. |

Nominal uncapped rain supply is **6⅔ water/day**, versus **4.8 drinks/day** for ordinary hydration loss before travel. Storage overflow, timing and movement reduce that margin. One root patch provides two 600-unit rations, versus **720 nutrition/day** of decay; collection, fuel and cooking are still required. These are budget comparisons, not automatic daily rewards.

The repair restores catchment function. It does not create an enterable interior, change the underlying terrain or upgrade the existing shelter's warmth. The cistern and consumable stocks remain finite after repair.

## Historical first M1 seven-day policy experiment

`tests/first_week.gd` makes decisions through `new_game`, `preview`, `dispatch` and the normal save API. It does not edit authoritative state, grant supplies or jump the clock. Two policies vary opening order, seed and drinking threshold. They read the authored terrain/tide rules and are informed automated planners, not untrained human players.

The target is 10,080 minutes. Runs stop at the first completed command boundary at or after that horizon; the six-hour maximum command produces an explicit overshoot instead of artificial one-minute walking to land on a test timestamp.

| Observed result | Survey first | Cargo first | Neglect repair |
| --- | ---: | ---: | ---: |
| Elapsed minutes | 10,428 | 10,427 | 2,187 |
| Outcome | Survived | Survived | Clean-water provision failed |
| Committed intents | 129 | 125 | 32 |
| Water captured / drawn / drunk | 36 / 33 / 33 | 37 / 33 / 33 | 0 / 2 / 5 |
| Harvest / cook / eat actions | 5 / 5 / 8 | 5 / 5 / 8 | 2 / 2 / 2 |
| Reed-gathering actions | 5 | 5 | 2 |
| Tide-delay decisions / minutes | 6 / 180 | 6 / 180 | 1 / 30 |
| Mid-run save minute | 4,323 | 4,442 | Not required |
| Subsequent saved-continuation comparisons | 72 | 69 | Not required |
| Final health | 1,000 | 1,000 | 997, still alive |

The successful policies complete the repair near the first crest, at elapsed minutes 133 and 132. Their exposed work orders differ, demonstrating that the opening is not tied to one exact sequence. Each later defers some field work at unsafe tide phases and uses shelter while conditions change.

The neglect control follows the same stock-aware approach without repairing the roof. It uses all five initially available water units, then has zero carried and cistern stock and hydration 119 at minute 2,187. This is an observed **provision failure after 36 hours 27 minutes**. The test stops there; it does not claim the player died or that the player could no longer choose to repair.

At the day-three checkpoint, the reference continues uninterrupted while a second simulation loads the actual saved file. Every subsequent command result and complete state, including RNG and bounded history, must match. The scenario also checks exact quoted transfers, rainy-time/capacity bounds, discarded overflow, finite repair/cargo, recipe costs and daily/tidal renewal. The observed run passes **6,448 repeated invariant observations** across **286 committed commands**, with no failures.

## Bounded preparation: fewer intents for the same work

The `prepare_watch` command batches routine carried consumption into one chosen rest. Its quoted order is drinks, meal, rest. Each primitive retains its time, per-item spending, interruption and world effects. Missing required supplies rejects the whole intent before any time passes; an accepted but interrupted sequence keeps its completed steps and stops before later items are spent. Supplies already sufficient for the requested watch are left alone. The reserve target is **180**, not full health or the **350** hydration/nutrition required for healing.

The updated scenario retains the three historical policies unchanged and adds a controlled pair. Both use the same opening and the same preparation decisions. The manual member commits each quoted primitive separately; the batched member commits the entire fixed sequence once. They end at the same minute with identical conditions, inventory, world, bounded journal and RNG. The state comparison excludes only the accepted-intent counter.

| Observed paired result | Manual quoted steps | Prepare + rest |
| --- | ---: | ---: |
| Elapsed minutes | 10,178 | 10,178 |
| Committed intents | 105 | 73 |
| Primitive maintenance actions | 63 | 63 |
| Drink / meal / rest primitives | 32 / 8 / 27 | 32 / 8 / 27 |
| Standalone drink / meal intents | 32 / 8 | 6 / 2 |
| Combined prepare/rest intents | 0 | 27 |
| Water captured / drawn | 33 / 33 | 33 / 33 |
| Harvest / cook actions | 4 / 4 | 4 / 4 |
| Mid-run save minute | 4,526 | 4,526 |
| Subsequent saved-continuation comparisons | 62 | 43 |
| Final health / hydration / nutrition | 1,000 / 210 / 511 | 1,000 / 210 / 511 |

Batching removes **32 of 105 commitments, a 30.5% reduction**, while preserving the exact resource budget and primitive work. The 32 removed commitments are drinks/meals folded into already-planned rests. This is the controlled comparison; differences between this policy and the older 129/125-intent policies cannot all be attributed to the new command because their decisions differ.

The report also retains `maintenance_commands`: 63 for the manual policy and 58 for the batched policy. That second number includes all 27 combined prepare/rest intents, while ordinary rest is excluded from the manual maintenance category. Use total commitments and the identical 63 primitive maintenance actions to assess the batching effect; do not imply that supplies or work disappeared. Across the three retained policies and the controlled pair, the current script passes **10,497 repeated invariant observations**, including normal disk-save continuation.

## Main remaining concern: a safe routine can become the whole game

The original successful policies finish at full health with useful reserves. Each makes **67 provision/treatment maintenance intents** over roughly 7.24 days: about **9.25 per day**, before travel and resting. Thirty-three of those intents are drinks. The bounded-preparation pass reduces repeated commitments in the controlled experiment above. These counts measure accepted game commands, not mouse clicks or the player's attention cost.

After repairing the gutter, waiting safely at the gauge-house still dominates much of the remaining schedule. The experiments prove that resources have coherent sources, costs, limits and consequences, and that batching can preserve them with fewer commitments. They do not establish that repeating the routine is compelling. Test with a human before increasing the number of recipes or buildings. Clearer stock planning and a meaningful existing work opportunity remain candidates for improving decisions while preserving exposure and resource accounting.

The next content obligation should give the player a reason to risk a safe interval, rather than merely increasing hunger rates until they click more often. Art, target hardware, injury depth, credible ecological replenishment and social consequences remain separate open gates.

## Persistence and presentation boundaries

Schema 2 stores nutrition, raw roots, roof repair, cistern stock, partial collection and accessible root stock. Validated schema-1 watches for `sounding-basin-v2` migrate with their existing state preserved and explicit initial values for new fields. Original digests are checked before migration; no retroactive rain or root yield is granted. Incompatible content and future schemas still reject deliberately.

Broken/repaired gutter assets, cistern gauge projection, rain, a saved-clock day/night art curve, contextual site actions and recipe/store UI support the loop. Their current rendered review belongs in the validation evidence. A data field, mesh or shader existing in source is not visual acceptance, and the headless first-week experiment does not certify presentation.
