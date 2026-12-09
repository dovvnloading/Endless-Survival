# The Basin Circuit — expanded exploration contract

**Owner direction: 2026-12-08.** Following the review and merge of PR #1, this increment builds a much larger, connected expedition around practical infrastructure and a complete return journey. It expands the same continuously simulated region. It does not add an unloaded-region scheduler or claim production art approval.

## The new scope

| Measure | Reviewed PR #1 | Basin Circuit |
| --- | ---: | ---: |
| Region width and depth | 512 × 512 m | 1,536 × 1,536 m |
| Exact bounded area | 0.262144 km² | 2.359296 km² |
| Area relative to PR #1 | 1× | 9× |
| Named destinations | 8 | 20 |
| Authored route connections | 4 | 24 |
| Districts | Inner basin | Inner basin and four outer districts |
| Public waystations outside Witness Nine | 0 | 4 restorable shelters |
| Finite field caches outside the original cargo | 0 | 7 |
| Recordable regional observations | 0 | 8 |
| Expedition commission | None | Four repairs, four outer observations and one filed report |

The world spans X/Z −768 to +768 m. North is −Z. `expedition_atlas.gd` owns district, site, route and finite-supply records; `expedition_world.gd` owns the shared sampled terrain, structures and collision. The [generated spatial plan](media/expanded-basin-plan.svg) uses those records rather than an independently maintained sketch.

The original terrain is retained inside ±256 m. The former outer ridge becomes an internal transition, with new terrain blended beyond it. Old scenery exclusions are retained for save safety; new routes may clear scenery rather than create an obstacle at an earlier valid position. This preserves an existing expedition while giving it new places to reach.

## Geography with a purpose

| District | Refuge | Supply destination | Outer benchmark | Character and journey purpose |
| --- | --- | --- | --- | --- |
| Ash Uplands, northwest | Ashbound Refuge (−340, −300) | Charcoal Portage (−480, −370) | The Ash Crown (−610, −540) | An elevated ash-and-stone circuit beyond Cairn Ridge, with a basalt landmark and a distinct return leg. |
| Glasswash, northeast | Glasswash House (340, −320) | Mineral Sluice (470, −420) | Glasswash Spire (580, −590) | Pale mineral ground beyond the relay; a constructed triangulation tower gives the district a recognizable destination. |
| Reed Sea, southeast | Reedwatch Shelter (380, 330) | Ferryman's Reserve (500, 420) | Tidal Observatory (620, 570) | Wetland margins, raised approaches and a bell observation structure. Route elevation matters as pressure rises. |
| Basalt Reach, southwest | Haul Road Refuge (−380, 320) | Mason's Store (−510, 420) | Basalt Archive (−610, 570) | Worked dark stone and haul roads beyond Old Quarry; an archive of public measurements establishes continuity with inhabited society. |
| Inner Rill Basin | Witness Nine (−8, −2) | Cargo, reeds, relay, marsh and quarry | Existing ridge, relay, marsh and quarry observations | Starting provisions, familiar repairs, the return anchor and the sounding mast where the complete report is filed. |

Each outer district has an approach from an original destination and a refuge → cache → benchmark → refuge circuit. Four longer roads connect neighboring waystations around the basin, allowing a continuous expedition rather than four mandatory retraces. All 24 connections have explicit anchors. The four original routes now meet the dry Witness Nine porch; a low opening shoreline is not presented as an all-tide safe return endpoint.

The chart is a public geographic aid. It shows named destinations before personal discovery, while exact work status becomes visible after visiting. Public knowledge of a refuge's location is different from knowing whether its roof or stores remain usable. A route line describes its authored corridor, not the safety of every adjacent shortcut.

## A complete expedition

The **Basin Circuit** commission is visible in the HUD, atlas and journal. Its nine persistent obligations are four restored waystations, four outer observations and the final report at the Witness Nine mast. The objective panel recommends an unfinished destination and gives progress without moving the player or advancing time.

The natural loop is to prepare at Witness Nine, follow a route to recover repair materials, restore a waystation, recover its district's reserve, make an observation at the outer benchmark, and return to shelter or continue along a cross-basin road. Returning to the mast with the four repairs and four observations enables ordinary timed report filing. Filing records completion and a modest stress benefit; it does not conjure another stock of supplies.

No fast travel, inventory grant, invulnerability or time skip is needed by the complete automated journey. Its public actions and fixed steps are recorded in the [validation evidence](BASIN_EXPANSION_VALIDATION.md). That policy is one proof of feasibility, not a recommended optimal route or a human balance result.

## Fieldwork and resource rules

| Action | World duration | Active real duration | State and resource effect |
| --- | ---: | ---: | --- |
| Recover field cache | 8 min | 16 s | Transfers a quoted portion of finite contents once at completion. Carried water is capped at six; excess remains in the source. |
| Restore waystation | 30 min | 60 s | Consumes one fitting (`scrap`) and two reeds at completion, once. Enables shelter functions and its rain catchment. |
| Record landmark | 10 min | 20 s | Records that site's observation once. Outer observations contribute to the commission. |
| File basin report | 12 min | 24 s | Requires all four repaired camps and four outer observations, then records the completed report. |
| Draw water | Existing 5 min | 10 s | Moves a quoted quantity from the selected finite cistern into available carrying space. |
| Shelter rest / cooking | Existing primitive durations | Same 40-tick world-minute scale | Requires the repaired camp's actual shelter radius; survival, weather and needs continue. |

Waystation cisterns begin with three sealed water and hold at most six. They cannot be drawn or replenished before restoration. A repaired, non-full catchment earns one water per 90 qualifying rainy minutes using the same saved-clock precipitation sample as player exposure and visible rain. A full cistern does not bank hidden overflow. All four camps remain in the authoritative snapshot when distant, so leaving their render windows does not reset them or require an invented catch-up process.

Seven caches are finite. The relay, marsh and quarry add small inner-basin reserves; each outer district has a larger reserve with water, food and repair materials. Cache previews do not mutate stock. A recovery job persists the exact item quote; validation rejects a quote that disagrees with its source or carrying allowance. Cancellation withholds unfinished completion rewards. Starting consumables in inherited actions remain spent, exactly as before.

Observation, repair and report actions reject duplicate completion. A depleted cache explains its state. Camp repair, cistern level, cache seals and survey tallies project from saved progress into the environment. Static atlas descriptions avoid claiming a seal remains intact after the reserve is opened.

## Expedition atlas and controls

The atlas replaces the small regional chart with a full terrain-derived view. It includes all authored routes, a five-district field, scalable distance grid, position, discovered/completed symbols and one tracked destination.

- **M** opens or closes the paused atlas.
- **Mouse wheel** zooms around the cursor; **right-drag** pans the chart.
- Click a chart marker or select a destination in the catalog to inspect its purpose.
- Filter the catalog by waystation/refuge, survey or supplies; selection and the tracking action remain consistent with the filtered list.
- **Track this destination** sets an ordinary compass waypoint with distance. It does not move the player.
- **Show whole basin** returns to the complete overview.

Movement keys are not swallowed while a modal UI is paused, so focused UI controls retain keyboard navigation. Focus loss, modal pause and long-stall rules still clear held movement and retain zero unattended survival progression. The nearby **B** work panel remains live and continues to show action costs, duration and rejection reasons.

## Saves and earlier expeditions

Current saves use **schema 4**, content identity **`rill-basin-expedition-v2`**, and the existing `user://rill-expedition.json` slot. Fieldwork is a top-level state section containing camp repair/water/collection progress, remaining cache contents, observations and report completion. Active jobs add explicit worksite identity and quoted cache items. There is no automatic load, offline advancement or newly introduced slot.

The decoder accepts a schema-3 expedition only after validating its exact historical fields, digest and frozen `expedition_world_v1.gd` geography. It then copies the validated state, adds authored initial fieldwork, identifies any existing worksite, and validates the complete schema-4 result. It preserves position, elapsed time, RNG, inventory, partial exposure, job duration/progress and spent-at-start supplies. It does not award past rain or infer completed fieldwork from old discoveries.

The committed mid-cook and mid-drink fixtures were generated by the unmodified PR #1 merge revision. They exercise actual earlier envelopes, including already-spent ingredients. Schema-1/2 turn-based watches remain explicitly incompatible with this movement/time model and retain their historical reader. A damaged schema-4 save is never treated as an older migration. Every rejection preserves the current live snapshot.

## Bounded presentation

The larger map does not expand near-detail residency to cover its entire area. Terrain still uses at most 25 active 64 m chunks and scenery at most nine. A recentered coarse horizon covers the camera neighborhood with at most 144 tiles at 16 m spacing. Deterministic scenery cache entries are capped at 96; terrain height sample storage also has an explicit cap. Eviction and regeneration must preserve geometry and collision.

Original runtime-generated landmark meshes use shared content dimensions for construction and collision. Timber, iron, stone and cloth use existing embedded GLB material resources; source PNG recipes remain source-only. Static structural parts are batched by material to limit draw calls. Roofs, cistern pointers, seals and observation marks remain separate where they need stateful visibility. Camera clearance treats walk-under structural volumes by their actual vertical extent rather than forcing a ground-to-roof obstacle column.

The district terrain palette blends outside the old basin: ash, mineral, wetland and basalt character comes from the same shared ground and bounded material variations. This is an authored regional art pass with provisional assets. It is not new production character animation, a populated NPC society, interior simulation or a fluid climate model.

### Graphics choices

The pause menu exposes four session-only rendering presets. G opens the pause menu from play and cycles presets while paused. Every change clears held input through the ordinary pause boundary and requires an explicit resume. The UI remains at full resolution, and saves contain no graphics setting.

| Preset | 3D width/height scale | Multisample antialiasing | Sun shadow rendering |
| --- | ---: | ---: | ---: |
| Quality, the desktop reference default | 100% | 4× | 4,096 px |
| Balanced | 75% | 2× | 2,048 px |
| Performance | 50% | Off | 1,024 px |
| Minimum — sun shadows off | 25% | Off | Off |

All presets retain the same world, terrain, collision, scenery and direct lighting. The configured sun range, two shadow splits, bias and 32-bit shadow depth remain unchanged. Minimum keeps a 512-pixel atlas configured but disables the sun's shadow pass; it visibly loses cast shadows and terrain self-shadowing as well as fine image detail. Choosing Quality, Balanced or Performance restores sun shadows, and a fresh session starts in Quality. The actual light flag is reported as `sun_shadows_enabled` in native/browser evidence.

The original Minimum tier in [ADR-026](DECISIONS.md#adr-026-retain-the-stall-safeguard-and-provide-an-explicit-software-fallback) retained sun shadows. [ADR-028](DECISIONS.md#adr-028-make-minimum-sun-shadows-an-explicit-public-tradeoff) records why the public fallback now disables that pass. Neither choice changes the fixed simulation rate, focus behavior or 500 ms stall pause. Actual frame delivery still depends on the device and requires measured acceptance.

## Acceptance and remaining production work

The exact results, corrections and execution environments belong in [BASIN_EXPANSION_VALIDATION](BASIN_EXPANSION_VALIDATION.md). The new gates exercise every route in both directions at three pressure levels, deterministic cache eviction, distant rendering restores, finite supplies, malformed saves, authentic migration, UI interaction and a complete public-step journey. The native gallery records actual pixels with declared fixture provenance; the browser harness uses real input and portable files in the exported runtime.

This delivery makes the exploration region substantially larger and gives every new district a useful expedition loop. Production character/creature motion, hands-on work animation, stronger close materials, denser ecological/social activity, sound design, accessibility/remapping and reference-hardware performance remain open. The automated circuit's long shelter routine and generous survival margin require human observation before balance is promoted. Those are concrete next acceptance tasks; size and passing assertions do not establish AAA quality.
