# Endless Survival — Game Bible

**Status:** current real-time exploration direction, updated 2026-12-08. The owner superseded the founding long-turn product model; historical rule descriptions below remain explicitly labeled.
**Setting:** The Sounding · **Region:** the Rill Basin · **Benchmark:** Witness Nine.
**Audience:** adults. Violence, bodily injury, scarcity and disturbing discoveries are consequential parts of the world.
**Authority:** this document defines the intended game. The [open-world production plan](OPEN_WORLD_PRODUCTION_PLAN.md) maps the current region, routes, implementation and quality gates. The README and validation records describe what the build actually proves. A feature appearing here is not evidence that it is implemented.

> The country is sold in hours, not acres.

## Current play contract — the Rill Basin expedition

The game now defaults to **continuous, directly controlled exploration** in a **1,536 × 1,536 m authored region**, nine times the area of the preceding 512 m expedition. The player walks or sprints through a shared continuous landscape, orbits a perspective camera, approaches a physical site and starts work that progresses while weather, tide and survival needs continue. There is no Enter-to-commit step, turn-ending button or synchronous travel animation after already-resolved consequences.

The simulation runs at 20 fixed ticks per active real second. Forty ticks make one world minute: a day takes 48 active real minutes, and the pressure tide takes eight. Time progresses while standing still or inspecting the live nearby-work panel. Escape pause, map, journal, guide, focus loss and a frame stall greater than 500 ms stop the clock; resume spends no unattended time. Closing the game never advances it offline.

### What exploration currently means

Witness Nine remains the provisioning and return anchor. The original outward destinations—Cairn Ridge, North Relay, White Saltmarsh and Old Quarry—now support recorded field observations; the relay, marsh and quarry also hold finite public survey stores. Beyond them, four districts add a damaged waystation, a supply reserve and an outer observation destination each. The basin contains 20 named sites and 24 authored trail segments, including district circuits and routes between waystations. The [current geography and route plan](BASIN_EXPANSION.md#geography-with-a-purpose) and [generated coordinate plot](media/expanded-basin-plan.svg) document their geography. Districts share one continuous world and one clock.

| District | Restorable waystation | Outer observation | Geographic identity |
| --- | --- | --- | --- |
| Ash Uplands, northwest | Ashbound Refuge | The Ash Crown | Wind-cut ridges and weathered basalt pressure witnesses. |
| Glasswash, northeast | Glasswash House | Glasswash Spire | Pale mineral fans and a narrow triangulation tower. |
| Reed Sea, southeast | Reedwatch Shelter | Tidal Observatory | Wet reed islands, raised embankments and suspended pressure bells. |
| Basalt Reach, southwest | Haul Road Refuge | Basalt Archive | Worked strata, quarry approaches and dated stone records. |

The **Basin Circuit** gives these journeys a persistent purpose: restore all four waystations, record the four outer observations, and bring the completed record to Witness Nine's sounding mast. The journal tracks those nine obligations. Merely discovering a place does not complete its repair or observation. The original four landmarks offer useful observations but are not additional final-report requirements. Filing the report records the completed circuit; restored refuges remain usable and exploration continues. This is an environmental field commission in a functioning society, with no claim of implemented NPC conversations, branching quests or settlement life.

Travel remains physical. A waypoint provides a bearing and direct distance without moving the player; there is no instant travel. The paused atlas shows public destinations and trails, allows zoom and pan, and offers a keyboard-accessible filtered catalog. It separates the original chart notes from the player's current repair, observation and supply records. Trail lines and objective suggestions help planning but do not promise that a straight shortcut is safe under the current tide. The outer wetlands deliberately reward following visible raised ground.

Direct movement is authoritative, in integer millimetres, with normalized diagonal speed, stamina-limited sprinting, solid footprints, slope limits and restricted wading. The nearby detailed terrain and collision use the same one-metre triangle field. A worksite must ordinarily be within 3.2 m and reachable without passing through solid geometry. Rest, cooking and drawing at a remote waystation require its actual 3.0 m roof-protected area. A visual marker does not authorize work through a wall.

Seeded weather fronts blend clear skies, overcast, rain, squalls and mist. Their precipitation supplies repaired catchment, wets clothing and leaves damp ground; wind, cold and wet clothing affect heat loss. Daylight changes the sun, moon, sky, local light and visibility. These are implemented regional approximations. Seasons, connected water flow, lightning hazards, detailed clothing/material thermodynamics and a complete climate are not present.

### Work, supplies and persistence

The existing finite salvage, forage, repair, catchment, harvest, cooking, consumption, treatment and rest rules remain useful. Work now takes fixed ticks: ten world minutes of surveying takes twenty active real seconds, and forty-five minutes of repair takes ninety. Costs and risks remain visible before starting. Starting consumables are spent once; completion materials and rewards are applied only when work finishes. Walking away cancels physical site work and wound treatment. Carried drinking and eating continue while walking; holding sprint uses walking speed until the task ends. Explicit cancellation, rising brine or a dangerous interruption cannot refund spent supplies, rewind elapsed consequences or grant unfinished rewards. The historical `prepare_watch` batch is not an expedition action.

Restoring a waystation takes **30 world minutes / 60 active seconds** and consumes **one fitting and two reed bundles at completion**. Its repaired roof permits protected rest and the ordinary cooking and clean-water tasks. Each camp begins with three clean water in a sealed cistern, released for use by the repair. Rain replenishes restored cisterns at one unit per 90 qualifying rainy minutes up to six, including while the player explores elsewhere. A full cistern cannot bank additional invisible water, and unrepaired roofs collect nothing. The repaired roof bays, working lamp and cistern gauge project that persistent condition visibly.

Recovering a cache takes **eight world minutes / 16 active seconds**. The four outer reserves and three original-landmark reserves have finite water, food and repair supplies. Recovery transfers only its quoted stock once. The six-water carrying allowance leaves excess water at the source for a later visit; cancellation, save/load and leaving the area cannot duplicate supplies. A broken seal shows that a reserve has been accessed, while its provision cover remains until the stock is completely empty. The nearby-work panel states costs and outcomes before the player commits.

An observation takes **ten world minutes / 20 active seconds** and is recorded once. Filing the completed circuit takes **12 world minutes / 24 active seconds** at the home mast. Finite stores, shelter repair and time spent recovering create decisions between travel legs; the commission does not grant a renewable loot reward. Its final record and small one-time stress relief preserve the same resource economy.

Physiology still uses conservative completed-minute updates. Any movement charges that minute's exertion, and recovery requires a complete protected resting minute. A rest begun between boundaries can therefore forgo at most one recovery minute while keeping its exact tick duration. This is explicit game tuning, not precise body simulation. The two existing grazers also retain their coarse 15-minute ecological cadence.

Schema **4**, content **`rill-basin-expedition-v2`**, stores fine position, tick phase, active work and its physical site, pending exposure, wetness, stamina, discoveries, resources, all field progress and RNG in `user://rill-expedition.json`. A valid schema-3 expedition migrates explicitly: its old geography and digest are checked first, its existing position/history/resources/unfinished work are preserved, and only the new field sites begin unused. Already-spent drinks or cooking inputs are not charged again. Malformed or incompatible saves/imports preserve the live expedition. Historical schema-1/2 watches remain separate and deliberately incompatible with expedition geography and time semantics. There is no silent defaulting of missing current fields, automatic load, autosave or offline progression.

### Exploration presentation

The camera now frames the survivor closer to eye level with a wider 72° view and a 7 m default follow distance. Looking, orbiting and zooming remain independent of movement. A 1,400 m far plane, shared-geography background and outer landmark silhouettes let the existing country remain visible beyond the local detail window. These changes do not enlarge the 1,536 m playable basin or change its saved geography.

The normal HUD places condition, location, compass and supplies around the screen edges. The central prompt appears for reachable work or an active task and shows its real duration and requirements. Three clickable supply slots mirror the keyboard shortcuts. Site choices open in a narrow, live sidebar with costs, risks and outcomes; map, journal, guide and pause use fitted reading panels with the underlying HUD hidden. The atlas includes a player-heading arrow and progress legend.

The browser game fills the available play area, with session controls available when paused or reached by keyboard. The release must serve this same real-time expedition. The public site was observed serving the historical command interface after real-time source had merged; a stamped export and explicit publication address that delivery mismatch. The [current release record](REALTIME_RELEASE_VALIDATION.md) owns publication status and observed platform results.

### Current controls

| Control | Expedition behavior |
| --- | --- |
| WASD / arrow keys | Walk relative to the exploration camera. |
| Shift while moving | Sprint while stamina permits. |
| Right drag / mouse wheel | Orbit / zoom the follow camera; pan / zoom when the paused atlas is open. |
| E | Start the nearby site's primary work, or inspect an already completed place. |
| B | Toggle the nearby-work panel; the world remains live. |
| 1 / 2 / 3, or the quick-use slots | Drink / eat while walking, or dress a wound while stationary, when valid. |
| X | Cancel active work; consequences remain. |
| M / J / H | Open the paused field map / journal / guide. |
| Atlas click / catalog selection | Mark a waypoint / inspect a destination; the Track button uses the visible selection. |
| Arrow keys in a focused paused catalog | Navigate destinations without moving the survivor. |
| Escape | Close the work panel, or pause/resume. |
| Home | Restore default camera framing. |
| F5 / F9, native | Save / restore an expedition; browser buttons provide the browser equivalents. |
| F10 / F11 | Hide the interface / mute sound. |
| N after death | Begin a new expedition. |

The first-session question is now **how far to range, what to secure or discover, and which way to return as conditions change**. The production bar remains demanding: meaningful journeys, credible contact/animation, clear consequences, coherent materials and measured performance. The current original assets remain provisional; a larger map and working weather do not certify AAA production quality.

## 1. The promise

Endless Survival is a real-time exploration and survival sandbox about inhabiting a place that will continue without you. You move directly through the country and choose work that takes time; pressure, weather and animals spend that time too. People with persistent obligations remain a production goal. A good plan creates options. A bad decision can leave a useful shelter inaccessible, a wound neglected, a relationship damaged or a familiar route underwater.

The player should remember circumstances and decisions: the hour spent carrying a stranger uphill, the equipment left behind to keep a promise, the shelter built where yesterday's map said it was safe. Resource bars support those stories. They are not the central experience.

The first environment must establish this promise with a small number of interacting systems. Its purpose is to test the direction and establish a reproducible standard, not to pretend that a complete survival simulation or final art pipeline already exists.

### Design pillars

1. **Time has opportunity cost.** Useful actions expose the player to other processes. Observation is valuable because it makes a longer commitment safer.
2. **Causes precede consequences.** Weather, materials, anatomy, ecology and human motives explain outcomes. Surprise comes from incomplete knowledge and interactions, not arbitrary punishment.
3. **The world has its own business.** Wildlife follows habitat and food; people pursue work and obligations. Distant regions evolve when simulation time advances.
4. **A place remembers.** Extraction, damage, bodies, abandoned equipment, route knowledge and social decisions persist. Depletion is not replenished merely by leaving the screen.
5. **Complexity must earn its attention.** Add a variable when it creates a meaningful decision. Automate repeated low-risk work and batch routine actions where consequences remain legible.
6. **Craft is visible.** Convincing scale, material response, composition and animation matter at every milestone. A simple asset must still be deliberately made.

## 2. Premises considered and challenged

These are creative hypotheses, not claims that no comparable fiction exists. Originality must survive implementation, playtesting and later reference research.

| Premise | Distinctive potential | Critical objection | Decision |
| --- | --- | --- | --- |
| **The Sounding** — functioning societies lease a brine basin by its intervals of safe exposure. Pressure tides move through connected strata; public witnesses certify routes and shelters. | Environmental prediction, civic obligations, extraction and habitat all use the same clock. A pressure station gives the first scene a clear function and visual identity. | Could become familiar flood survival with occult decoration. It needs observable geology, credible institutions, working distant towns and persistent local consequences. | **Selected.** The physical rules and land-tenure culture are mutually useful to play. |
| **The Inheritance Forest** — the dead become identifiable ecological territories, and their descendants negotiate rights over ancestral growth. | Burial, food and property create unusually intimate survival decisions. | Risks reducing grief to a resource mechanic and making every plant a lore exposition device. The central supernatural rule is difficult to communicate through a first scene. | Rejected as the founding premise. Do not import its supernatural rule into The Sounding. |
| **The Moving Country** — communities cultivate and travel on living landforms whose migrations reshape access to food and other settlements. | Husbandry at landscape scale; migration makes shelter and geography dynamic. | A world carried by enormous organisms has familiar precedents. Moving terrain multiplies navigation, animation and persistence risks before intimate survival works. | Rejected for this game foundation. |
| **The Calendar War** — neighboring valleys inhabit different seasons and exchange years through negotiated crossings. | Time could become a tangible economic and political resource. | Temporal exceptions would obscure the causal clock that this game needs. It invites puzzle solutions and campaign exposition rather than durable ecological simulation. | Rejected. Time is strategically valuable without supernatural time travel. |

### Originality guardrails

- No zombie outbreak, nuclear wasteland, contagious transformation or convenient global collapse.
- No assumption that every unsettling event is supernatural. Instruments and lived knowledge matter.
- No default secret corporation, chosen survivor, lost-memory opening or final machine that fixes the world.
- No cult wallpaper in place of culture. Practices must have social, ecological or historical reasons.
- No arbitrary lethal weather revelation. A new danger must leave evidence that a careful player can learn to read.
- The basin is inhabited, argued over and economically connected. Remote does not mean that civilization has vanished.

## 3. The Sounding: established world rules

### 3.1 A country with intervals

The low country sits above interconnected permeable strata. Dense, cold mineral brine rises through fissures and drains back into the ground in pressure cycles. Water occupies routes, undercuts banks and changes the usefulness of buildings. Safe high ground is valuable because it remains dry across many cycles.

People call the measurable rise and fall **the Sounding**. It predates their written history. Its deep cause is not settled canon. The game must not use that uncertainty as permission for inconsistent local behavior.

The Rill Basin is one worked region among functioning upland towns, market roads, quarry settlements and other basins. Surveying, drainage and extraction have altered local behavior over generations. Some old tables remain useful; others describe a landscape that people themselves changed.

### 3.2 Physical contract

- Brine enters connected low ground through channels and fissures. It does not appear on an isolated summit to punish a player.
- Elevation, barriers, drainage and pressure determine exposure. The foundation may approximate this with a level and terrain mask; that approximation must be documented.
- A rise has warning signs: changing gauge readings, resonating stays, wet seams, animal movement and distant sounding signals. Which signs the player can perceive depends on position, weather and equipment.
- Flooding primarily threatens access, footing, heat and equipment. Mist is not a magical infection. Any future chemical hazard requires an explicit material, exposure pathway and readable warning.
- Weather and pressure are related systems, not interchangeable names for a random event table. A storm can worsen visibility and heat loss even during a falling tide.
- Built structures persist. A damaged gate, removed brace or cleared drain must not silently restore itself after leaving the region.
- Unfamiliar animals have bodies, energy needs, habitats and behavioral limits. They do not spawn beside the player simply because a tension meter is low.
- Simulation uncertainty is seeded and saved. Rendering variation never determines survival outcomes.

### 3.3 Knowledge is useful property

Lowland contracts specify **safe intervals**, access routes and responsibilities. An acre that is usable for four hours is not worth the same as an acre that remains safe for a day. Maps are dated working instruments; an old reliable route may be wrong after excavation or bank failure.

Public **witness stations** measure pressure and attest to passage conditions. Their keepers are surveyors, maintainers and accountable neighbors. A report can protect travelers, divert trade or expose a dishonest lease. Numbers in station names record a regional registry, not a religious order.

**Witness Nine** is a neglected station at a minor crossing in the Rill Basin. Its gauge-house still offers shelter. Its sounding mast still responds to pressure. The station's damage and unfinished work tell a local history without requiring a tutorial character or a global catastrophe.

The player arrives as a capable traveler with reasons to remain. The sandbox does not require amnesia, unique immunity or royal descent. Taking responsibility for a station is an opportunity with obligations, not a mandatory main quest.

## 4. Cultural identity and environmental narrative

Culture grows around the practical difficulty of promising a safe passage through changing ground.

| Practice or institution | Reason it exists | How it can appear in play |
| --- | --- | --- |
| Public witness ledgers | Route claims need a dated record and someone answerable for them. | A damp book, conflicting entries, a useful forecast, later disputes over a report. |
| Paired sounding signals | Travelers compare nearby stations before entering low ground. | A distant bell answers; an absent answer creates uncertainty, not automatic supernatural danger. |
| High-water marks on door jambs | Families and workers keep local evidence across generations. | Several dated scars contradict a newly painted official safety line. |
| Tools tethered above the floor | Workers expect rising water and limited visibility. | Empty hooks, a cut tether, a tool found below a former waterline. |
| Raised burial shelves | Communities protect remains from erosion and scavenging. | Carefully maintained dry ledges, names repaired by different hands, a place avoided during salvage. |
| Shared refuge obligations | A safe house can be the only reachable dry place during a rise. | Helping a stranger consumes food and space but creates a relationship; exclusion has witnesses and consequences. |

The first scene should tell one small, interpretable story: Witness Nine was maintained, somebody attempted a repair, and the stranded cargo arrived after conditions became unsafe. The player may infer abandonment, negligence or interrupted work. A future answer should emerge from physical evidence and people, not a collectible exposition monologue.

Discovery should revise assumptions. A structure presented as natural drainage may incorporate an older human intervention; a supposedly irresponsible keeper may have recorded a real change that the regional registry ignored. These are future story opportunities, not implemented branching quests.

## 5. Historical founding long-turn simulation

**Historical reference only:** sections 5.1–5.6 describe the retained M0/M1 command model and economy evidence. Free planning, synchronous dispatch, grid travel, binary rain and schema-1/2 behavior here do not govern the default expedition. The current contract above and [ADR-018 onward](DECISIONS.md#adr-018-owner-direction-changes-the-game-to-continuous-exploration) supersede them.

### 5.1 An intent, not a universal round

The player chooses an **intent** with a duration and contextual requirements. There is no single round in which every creature performs one action. A twenty-minute salvage job and a five-minute treatment create different opportunities and risks.

The authoritative clock uses integer simulation minutes. An accepted command advances through minute substeps. All relevant systems advance for those minutes in a stable order. The camera, menus, inspection and route planning do not spend time.

“The world evolves independently” means world systems do not wait for the player to visit or notice them. It does **not** mean an offline timer punishes someone for closing the game or considering a decision. There is no wall-clock survival drain in the founding design.

### 5.2 Current command contract

M0 established movement, surveying, salvage, reeds, treatment, drinking and short shelter rests. The first M1 pass adds a finite catchment/food economy and longer rests. Runtime content and tests are the executable authority; change these values deliberately and update this table with them.

| Intent | Intended duration | Decision it should express |
| --- | --- | --- |
| Move | Route-dependent; minimum one minute | Distance, footing, elevation and exposure matter. Local movement includes cautious passage and assessment, not a claim that ordinary walking takes minutes per footstep. |
| Survey | 10 minutes | Spend a safe interval to improve the forecast and understand the station. |
| Salvage | 20 minutes | Recover useful finite supplies while a low position remains accessible. |
| Forage | 15 minutes | Exchange time and local ecological stock for supplies. |
| Rest in shelter | 30, 120 or 360 minutes; default 30 | Recover at a defensible location while needs, rain, tide and ecology continue. Six hours is a commitment that can be interrupted. |
| Bandage | 5 minutes | Spend a finite treatment resource and time to limit an existing injury. |
| Drink | 2 minutes | Use carried safe water; untreated brine is not drinking water. |
| Wait | 15, 30 or 60 minutes | Deliberately observe or cross a pressure window. |
| Repair roof catchment | 45 minutes at shelter | Spend the cargo's 3 fittings and 2 reed bundles on a persistent functional improvement. Materials are consumed on completion. |
| Draw water | 5 minutes at shelter | Transfer the quoted amount from stored water, up to 3 units and the six-unit draw allowance. This does not create water. |
| Harvest roots | 20 minutes at the reedbed | Use one accessible patch to gather 2 raw roots while low ground remains workable. |
| Cook | 15 minutes at shelter | Spend 2 raw roots and 1 reed bundle as fuel at the start; receive 2 rations only on completion. |
| Eat | 4 minutes | Spend a prepared ration at the start; restore up to 600 nutrition on completion. |
| Prepare + rest | Chosen 30/120/360-minute rest plus 0–8 preparation minutes at shelter | Quote the minimum carried drinks and meal needed to finish that rest with at least 180 hydration and nutrition, then execute the fixed steps with their normal costs and interruptions. |

Movement, interactions and UI must share the same command boundary. A click animation cannot quietly change authoritative position before the command validates.

### Founding scenario constants

The implementation contract for Witness Nine opens at local **16:10**, elapsed minute **0**. Its deliberately simple pressure model uses a **240-minute triangular cycle**: brine level **−0.15 m** at minute 0, **+1.35 m** at minute 120, then **−0.15 m** at minute 240. This known test waveform establishes reproducible timing; it is not the complete production geology or weather model.

Movement uses approximately **12 m/minute** before slope and rounding costs. Exposed work is interrupted above **0.18 m** local brine depth; deeper abrasive exposure can cause bleeding above **0.25 m**, and depth above **0.42 m** is a severe hazard and route constraint. These thresholds are explicit game tuning values, not medical or geological measurements. A site must be reachable and valid before a command spends any time.

The foundation's wildlife update cadence is **15 minutes**, with high-ground seeking and nearby-player avoidance as the initial behaviors. A depleted reedpatch recovers one stock unit per **240 minutes**; cargo is finite. Shelter provides a warm dry place. In the first M1 pass, surveying uses the pressure gauge and station weather tables to reveal the authored local tide and rain schedules. More complex seasonal changes and imperfect forecasts remain future work.

These values must remain synchronized with the simulation source and tests. Their inclusion documents the intended integration contract; the validation record determines which behaviors have actually passed.

### 5.3 Commitments and interruptions

Before commitment, expose known duration, required supplies, location requirements and foreseeable exposure. Do not reveal perfect information merely because it exists in the simulation.

Observable immediate danger interrupts supported long intents at a minute boundary. Preserve time already elapsed, materials actually consumed and progress genuinely made. Cancellation cannot reverse weather, movement, injuries or the world clock. The implemented conditions cover changing route passability, rising brine, death, severe injury during long work, and a rest newly crossing below 120 hydration or nutrition. The threshold-crossing minute and its effects still occur. Drinking, eating, drawing water and cooking remain available as recovery actions when their requirements are met; being below a needs threshold does not itself forbid recovery.

A future task may reserve a material at acceptance and consume it at a defined work phase. There must never be a state where cancellation duplicates material. Persistent partial construction and arbitrary resumable jobs are future milestones, not required claims for the first slice.

### 5.4 Determinism and readable uncertainty

- Identical initial state, seed and command sequence must produce the same authoritative result.
- Use a simulation-owned random stream for events that need uncertainty; save its state.
- Stable entity ordering prevents a changed scene-tree order from changing who survives.
- Randomness can select a plausible weather transition or encounter condition. It must not substitute for missing rules.
- Tests should exercise consequences: interrupted work, inaccessible targets, depleted sites, save continuation and long waits.
- World time, event history and resource stock survive saving and loading.

### 5.5 M1 provision and recovery rules

The first M1 loop is deliberately local: recover fittings before the lower cargo site floods; gather reeds and accessible roots; repair the gauge-house gutter; use stored rainwater and prepared food between exposed work windows. The repair restores **rain collection**, not an entire building or a new interior simulation. The existing shelter remains usable before repair.

The protected cistern starts with **2 water** and holds **6**. Carried stock starts at **2**, and the single cargo adds **1**. The unrepaired roof adds nothing. After repair, each **90 completed rainy minutes** adds one cistern unit if capacity remains. A full cistern discards additional catchment progress; there is no hidden overflow reserve. Drawing transfers the amount quoted before the five-minute job, even if rain adds water during it. The six-unit allowance constrains drawing; it is not a general container-weight system.

Rain is an authored first-week schedule: elapsed-day phases **[360,720)** and **[1080,1320)** of a 1,440-minute cycle, totaling 600 rainy minutes per day. These correspond to 22:10–04:10 and 10:10–14:10 on the opening clock. The interval beginning at minute 360 completes its first rainy minute at 361, and an empty repaired collector's first full unit at 450. This is a transparent test weather pattern, not a regional weather simulation. Basin brine never replenishes clean-water inventory.

Root stock starts at **1 accessible patch**, caps at **2**, and gains at most one patch at each elapsed-day boundary. Harvesting consumes a patch on completion. This is an explicit coarse model of accessible harvest stock; it does not claim that a cut rhizome grows back overnight or that an off-screen surveyor exists. More credible ecological recruitment and depletion belong to the later ecology work.

Conditions use normalized integer game units from 0 to 1,000, not medical measurements. Nutrition starts at 800 and loses one unit on every even absolute minute; a completed meal restores up to 600. Hydration continues to lose one unit per minute, or two during movement; a completed drink restores up to 300. Ordinary wakeful fatigue increases by one on even minutes, movement adds three per minute, and sheltered rest removes two per minute.

Dry ground outside shelter cools the player by **1 warmth/minute**, or **2 during rain**. Brine exposure retains its **9/minute** cooling; a dry shelter adds **7/minute**. Rain therefore creates a small real exposure cost alongside its provisioning benefit. These rules do not yet model clothing saturation, wind or drying equipment.

Below 120 nutrition, starvation costs one health every five absolute minutes. Sheltered rest can recover one health every 15 absolute minutes only while alive, warm enough (at least 600), hydrated and nourished (both at least 350), and not bleeding. Recovery is slow and conditional; a safe roof does not erase neglected needs or active blood loss.

Critical injury does not force a stable survivor to restart recovery every minute. Below 150 health, dry sheltered rest continues when there is no bleeding or health loss during that minute. Active bleeding or further critical deterioration interrupts it; exposed work retains its severe-injury interruption. Needs can still wake the player when they newly cross the urgent threshold.

Save schema **2** preserves these resources, repair state and partial catchment progress. Validated historical schema-1 saves for **`sounding-basin-v2`** migrate by preserving their existing fields and adding explicit initial provision defaults. The old state's digest is checked first. Migration grants no retroactive rain collection or root replenishment. Incompatible content, unsupported future schemas and malformed data still reject without replacing the live watch; this is not a promise of universal save compatibility.

The measured budgets, automated policy findings and remaining repetition risk are recorded in [M1 Economy](M1_ECONOMY.md).

### 5.6 Bounded watch preparation

`prepare_watch` accepts the same requested rest durations as ordinary rest, with 30 minutes as the default. The command first quotes a fixed sequence: zero to two drinks, then zero or one meal, then the chosen rest. It uses only finite carried water and prepared rations. Drawing, cooking, harvesting and treatment remain explicit decisions. There is no repeating routine or autonomous survival mode.

Preparation targets **at least 180 hydration and 180 nutrition after the full watch**, accounting for time spent drinking and eating. This is an 18% reserve floor, below the 35% condition requirement for healing. It does not promise full recovery or remove the reason to prepare a better-supplied rest. Already sufficient reserves consume no items. If the minimum required carried supplies are missing, the entire preparation intent rejects without spending time; ordinary rest remains available.

Preview exposes the ordered `steps`, `rest_duration`, total `duration`, `water_cost`, `ration_cost` and conditional `projected_hydration`/`projected_nutrition`, alongside the normal costs and risks. One accepted preparation command counts as one intent. Its primitive steps retain their original integer-minute effects, world updates, item spending and completion effects. Each item is consumed only when its own step starts. An interruption stops the remaining sequence, preserves completed drinks/meals and elapsed consequences, and leaves later items untouched. The journal records the work actually performed.

The paired first-week experiment compares committing those steps manually with the same bounded command. Both runs must agree on the complete physical state, journal, RNG and resource accounting; only the accepted-intent count may differ. This evaluates reduced command burden without changing the economy. It remains an automated test rather than evidence that a human finds the routine engaging. No new persistent fields or schema revision are required.

## 6. Interconnected survival systems

The table below is the intended production direction. It must not be read as the current feature list.

| System | Useful relationships | Avoid |
| --- | --- | --- |
| Body and injury | Wounds alter movement, carrying, sleep, heat retention and treatment needs. Blood or a body can affect scavengers and human evidence. | A single health bar pretending to represent all anatomy; random hidden instant death. |
| Exposure | Wet clothing, wind, shelter, activity and fatigue change thermal risk. Brine can make a short route more costly than a long dry one. | Constant food-and-water clicking with no change in decision quality. |
| Psychology | Sleep, isolation, pain, witnessed violence, social safety and routines affect attention and recovery. | Randomly removing player control or using mental illness as a monster explanation. |
| Ecology | Plants depend on salinity and elevation; grazers move with forage and dry passage; predators follow prey and carrion. | Enemies spawning because the player needs combat. |
| People | Work schedules, claims, information, refuge duties and material needs create cooperation or conflict. | Undifferentiated bandits and universally hostile strangers. |
| Craft and structures | Repair restores specific functions; bracing, drainage, insulation and storage create different benefits. | Hundreds of recipes that only change numerical tiers. |
| Scarcity | Extraction has a location, rate and recovery condition. Lost equipment and depleted sites remain meaningful. | Loot containers refilling when the camera turns away. |
| Consequence | Death, injury, environmental damage and broken promises alter future options. | A scripted tragedy that ignores the player's preparation. |

### Ecology direction

Rill vegetation tolerates mineral stress: low reeds in wet seams, pale grasses on periodically exposed shelves, dark shrubs and sparse trees above the usual reach. Distribution should explain the terrain before the player opens a map.

Representative fauna begin with a believable ridge browser and a channel scavenger. The former seeks dry connected forage; the latter exploits exposed carcasses and shallow channels. Final species need anatomical studies, locomotion and ecological tests before receiving hero asset status. A procedural silhouette in the founding scene is a representation for playtesting, not an accepted creature design.

Hostility should have a cause: territory, hunger, fear, social dispute or a deliberate human objective. Combat is costly and physical. Evasion, observation, shelter and negotiation must remain valid ways to survive.

## 7. Mature content standard

Injury and violence may be severe. A crushed limb, an animal feeding on a body, a failed refuge or an encounter with human cruelty can belong here when the world and systems support them.

Represent cause, vulnerability and consequence. Do not use interchangeable gore decals to claim maturity. A wound should correspond to the damaged body region; a corpse should affect local ecology and the people who knew the person. Avoid sexual violence as ambient dressing. Provide content settings and clear presentation controls as those systems enter production.

The founding environment can establish dread through exposure, silence, material evidence and difficult timing. It does not need gratuitous violence to prove the audience target.

## 8. Witness Nine: historical founding playable environment

This section preserves the small original benchmark brief and its acceptance questions. Witness Nine now sits inside the larger expedition region; its old 66 × 58 m logical footprint is not the current world boundary.

### Spatial brief

The benchmark covers approximately 66 × 58 meters with a two-meter logical grid and continuous visible terrain. West and north hold higher dry ground. A meandering eastern brine channel separates usable low shelves. Terrain must look like connected geology, not a board of stacked cubes.

| Element | Approximate world X/Z | Purpose |
| --- | --- | --- |
| Gauge-house | −8 / −6 | A believable maintained building, sheltered rest and the warm visual anchor. |
| Sounding mast | 2 / −2 | Pressure evidence, survey interaction and a distinctive silhouette. |
| Stranded cargo | 8 / 8 | A finite salvage opportunity near increasing exposure. |
| Reedbed | 4 / 12 | Habitat and a finite forage opportunity. |
| Player opening position | −4 / 6 | A readable view of shelter, route and exposed work. |
| Brine channel | Around X = 10, meandering | Elevation, surface response and changing access. |

These coordinates record the founding render positions in meters. The gauge-house interaction point is its outside approach at (−8, −2); the building footprint is solid. Adjust composition and the shared content definition together when pathfinding, slope readability or framing provides a concrete reason.

### First-session question

**What can I safely accomplish before the next rise, and what should I preserve for afterward?**

The founding short loop is to inspect the place, survey pressure, choose between exposed salvage and forage, return to shelter, and watch the changed conditions. M1 extends it with a functional catchment repair, finite water transfers and cooking: what can be secured outside now, and what useful work should wait for shelter during the rise? More than one sequence should be viable. Shelter must remain reachable in the opening scenario. A demonstration should not depend on secretly knowing an optimal order.

### Acceptance targets for the founding slice

- The player can navigate, inspect the important sites and perform contextually valid commands.
- Height and cover visibly correspond to route and exposure decisions.
- Waiting advances pressure and other implemented world systems without needing a player movement trigger.
- An invalid command explains why it failed and does not consume time or resources.
- Sites have finite state; repeated salvage or forage cannot create unlimited supplies.
- At least one consequential long action changes the next decision.
- Save/load preserves the clock, player state, site depletion and deterministic continuation.
- The camera supports readable framing and deliberate inspection without changing simulation state.
- The actual rendered scene is reviewed against the art bible and photographed at fixed benchmark settings.
- Implemented interactions, unimplemented systems and visual shortcomings are listed honestly in the README and validation notes.

## 9. Scope discipline

The current increment establishes real-time traversal across five plotted districts, seeded weather, diurnal lighting, persistent exposure, finite regional supplies, functional remote shelter repair and a complete observation-and-return circuit. Those systems use the existing survival economy and one authoritative clock. It does not establish a finished AAA world, unlimited content, production character art, enterable buildings, human encounters, deep ecology, complex wounds, multiplayer or an unloaded-region simulation.

Historical M1 policies demonstrate that the retained command economy can survive beyond seven simulated days with resource accounting and save continuation. They do not demonstrate seven days of engaging expedition play. The expanded expedition has a separate public-action journey policy that walks the circuit, manages finite carried supplies, restores and uses the refuges, resumes saves and files the report. Its recorded result establishes the tested route policy's feasibility; it does not establish that the journey is engaging or that every route/seed is balanced. The earlier safe-refuge strategy and repetitive provision burden remain design risks that need human session review.

The [production plan](OPEN_WORLD_PRODUCTION_PLAN.md) sequences authored route/content review, locomotion and contact, a stronger shelter/shoreline benchmark, target hardware, and later physical/social depth. Improve complete journeys and visible causes before multiplying biome, recipe or mission counts. Rendering residency is implemented; a second persistent simulation region still needs its own conservation and catch-up design.

## 10. How this bible changes

Change established world rules with a decision record that explains the effect on existing systems and content. Tag an unproven idea as an experiment. Record what a playtest showed before converting it into a standard. Remove ideas that fail their purpose; do not preserve them because they sound ambitious.

Every milestone review asks: What decision became better? What cause became clearer? What consequence now persists? What visible quality actually improved?
