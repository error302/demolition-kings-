# DEMOLITION KING
## Canonical Game Design, Engineering and Commercial Release Master Plan

**Studio:** Error302 Studios
**Project:** Demolition King
**Document version:** 1.2 — 11 December 2026
**Status:** Canonical design and implementation specification. See STATUS.md for verified gates.
**Target:** Android, Google Play first
**Engine:** Godot 4.x, GDScript, Blender
**Delivery model:** Offline-first, free-to-play, optional advertising and optional direct purchases
**Relationship to other projects:** Independent of Turbo World, Untangle Master and Bridge Genius.

The owner supplied a [gameplay and audio brief](docs/GAMEPLAY_DIRECTION.md) on 11 December 2026. The commercial visual pass makes sensor landscape the fresh-profile default. Portrait, Landscape and Follow device remain persistent player choices. Existing saved choices take precedence.

---

## 0. READ FIRST — binding instructions for every development agent

This document is the single canonical product and implementation specification. It is intended to be placed at the root of the Demolition King repository and supplied to every coding agent. Its purpose is to produce a complete, polished, commercially publishable game, not a collection of disconnected prototypes.

### 0.1 Non-negotiable working procedure

1. Inspect the existing local repository before editing. Locate `project.godot`, Git history, current branch, uncommitted changes, scenes, scripts, assets, Android export configuration, existing tests and documentation. Never create a replacement project simply because an existing implementation is unfamiliar.
2. Read this file, `STATUS.md`, `docs/DECISIONS.md`, `docs/TESTING.md` and the latest milestone handover. If any do not exist, create them from actual evidence. Do not mark features complete based on this document alone.
3. Check the installed Godot and Blender versions, renderer support, export templates, Android SDK, Java/JDK and ADB. The owner previously reported Godot 4.7.2 installed; verify locally rather than relying on the reported number or installing another version automatically. Do not upgrade or downgrade without a documented compatibility reason.
4. Run the existing game and tests before changing code. Record actual failures and reproduction steps. Preserve functional features, local save compatibility, package ID and signing identity.
5. Choose the first uncompleted milestone whose prerequisites are satisfied. Implement one coherent vertical slice; test it on desktop and, whenever feasible, a physical Android device. Never skip a quality gate to build the next attractive screen.
6. Use real gameplay, physics and data. No fake progress bars, simulated store purchases in release builds, placeholder buttons, fake ad completions, pretend multiplayer, false analytics or invented benchmark results.
7. Keep code modular and reviewable. Use typed GDScript where appropriate, clear scene ownership, data-driven resources, signal contracts, bounded resource usage, useful error handling and documented dependencies. Use actual engine features, not nonexistent APIs.
8. Avoid large destructive refactors. Do not reset the repository, discard user changes, remove unrelated files, overwrite signing credentials, purchase services, publish, change account settings or activate production advertising without explicit owner authorization.
9. After every meaningful change, run regression checks, record exact commands and results, update `STATUS.md`, tests and relevant decisions, and make a logical Git commit if authorized and safe. Report incomplete work and blockers plainly.
10. If a new decision changes this product specification, record the reason, evidence, trade-off and owner approval in `docs/DECISIONS.md`; update this document only when justified. Do not silently replace the product direction. Numerical tuning defaults below are hypotheses; change them based on measured playtest evidence.

### 0.2 Definition of done for an agent task

A task is done only when its acceptance criteria pass, the relevant UI and mechanics work in the integrated game, no known regression is introduced, relevant tests pass, and the handover identifies the exact remaining work. If hardware, SDK, credentials or network access prevents a test, mark it BLOCKED or NOT RUN; never label it PASS. A desktop run does not substitute for Android verification.

### 0.3 Constraints and decision status

- The original concept is a satisfying 3D demolition-contract game operating wrecking balls, excavators and bulldozers. The smaller games are distinct from Turbo World.
- Core gameplay, progress, levels and earned upgrades must work without internet or accounts. Ads are optional and network-dependent.
- Start with free tooling and no recurring infrastructure expense. No paid server, AI API, physics middleware, asset subscription or paid acquisition without owner approval. Revenue and approval are not guaranteed.
- Use original or properly licensed assets. No cloned commercial game identity or misleading screenshots.
- Use Google AdMob as the initial ad integration target and evaluate Meta Audience Network through AdMob mediation after baseline validation. Approval, adapter compatibility and fill rate are external dependencies.
- Design choices such as hybrid destruction, economy numbers, proposed names, launch contract count, cosmetic shop and visual palette are implementation defaults. Validate them before locking expensive content production. Gameplay supports portrait and landscape at the player’s preference.

---

## 1. Product vision and market positioning

**One-line pitch:** Take control of heavy machinery, turn empty condemned buildings into spectacular piles of rubble, earn your contractor's reputation and build the most impressive demolition fleet in town.

**Player promise:** The pleasure of a perfectly timed impact, a believable collapse and a cleanly completed job in short, replayable sessions. Every swipe or joystick movement must visibly change the world. The game should look premium, feel responsive and be understandable within seconds without sacrificing mastery.

**Audience:** Casual players who enjoy destruction, satisfying physics, construction machinery and simple optimization puzzles. Design broad accessibility and non-graphic, unoccupied, clearly fictional construction sites. No real-world demolition instruction, people being harmed, animals, injuries or realistic explosive procedures. This is an arcade simulation, not an engineering or equipment-operating tutorial.

### 1.1 Pillars

| Pillar | Design rule | Evidence it works |
|---|---|---|
| Satisfying destruction | Impacts have weight; large pieces break free and collapse visibly; debris settles | Players want to repeat a collapse without a reward prompt |
| Meaningful control | Positioning, timing and choice of target change the result | Players improve score through skill, not purchased power |
| Short sessions | One contract generally takes 45–120 seconds | First-time users finish onboarding and can stop after a job |
| Progression | Earn access to new machines, districts, challenges and cosmetic finishes | Players return voluntarily for the next contract |
| Fair monetization | Ads never gate required gameplay; rewards are explicit and optional | Offline play succeeds; low ad-related exits and complaints |
| Performance first | Destruction looks impressive on modest Android hardware | Repeatable physical-device frame, memory and thermal tests |

### 1.2 What makes this distinct

A contract-based career, three genuinely different machines, structural collapse puzzles, protected neighboring props, salvage scoring and an evolving contractor yard. Avoid a repetitive click-to-damage loop or a passive idle game. Each stage should give players a reason to think about where and when they hit, while never requiring knowledge of real demolition engineering. Buildings are designed as fictional game structures with abstract support rules.

### 1.3 Scope by release

- **First playable:** one wrecking-ball crane, one tiny building, controllable swing, visible chunk detachment, collapse and result/retry. Desktop and Android debug builds.
- **Vertical slice:** five handcrafted contracts, garage entry, basic economy, sound/haptics, pause, save, performance controls and final-quality representative visuals. No ads required.
- **Minimum publishable target:** three controllable machines; 30 polished campaign contracts in three districts; three-star scoring; upgrades; cosmetics; offline career; short replay challenges; accessibility; compliant opt-in rewarded ads when approved and tested; validated Android release.
- **Later:** sandbox mode, more districts, larger fictional structures, daily challenges, additional attachments and new cosmetics. Only expand after retention and stability data justify it.
- **Out of scope at launch:** multiplayer, voice chat, online leaderboards, user-generated levels, huge open world, realistic heavy equipment simulator controls, arbitrary runtime mesh cutting, paid server, subscriptions, loot boxes, real-world explosive simulations and complex destructible terrain.

---

## 2. Core experience, game loop and controls

### 2.1 Player journey

First launch → play immediately → guided first swing → satisfying collapse → contract result → receive earned coins and stars → next job or garage → upgrade or unlock equipment → harder contracts → return to yard, replay for mastery.

```
BOOT / SAVE LOAD
  ├─ First launch → minimal tutorial → first contract
  └─ Returning player → contractor yard
                           ├─ Contracts → briefing → gameplay → settlement
                           │                          ↘ pause → resume/restart/exit
                           │                            settlement → next/replay/yard
                           ├─ Fleet / upgrades / cosmetics
                           ├─ Challenges (after unlock)
                           └─ Settings / privacy / support
```

Avoid forced account setup, splash advertising, long cinematics, obligatory shop visits or a network-loading screen at startup. The first interactive impact should happen within 20 seconds of the initial playable screen (target, verify on device).

### 2.2 Contract state machine

`LOADING → BRIEFING → READY → ACTIVE → RESOLVING → RESULTS → EXITING` with `PAUSED` as an explicit substate and separate `ABORTED` outcome. A contract cannot advance, grant reward or change scenes twice because multiple signals fired. Pause freezes gameplay timers and simulation; UI remains responsive. App suspension saves settled career state, pauses the current attempt and returns safely to resume or retry. Mid-attempt persistence is not mandatory at launch; disclose when exiting loses an unfinished attempt. Never lose earned, finalized rewards.

- Briefing: show target model silhouette, machine, objective, constraints and reward in a compact overlay; one large Start action. Tutorial contracts can begin with a brief guided prompt instead.
- Active: player manipulates machinery in a bounded site; only target structures contribute to demolition percentage. Camera follows the action and never obstructs controls.
- Resolving: player input locks when an attempt ends; allow a bounded short settle window (initial 2–5 seconds, hard cap), then finalize score. Do not wait indefinitely for sleeping debris. Show a clear result reason.
- Results: present destruction percentage, stars, earned coins, optional bonus, next/retry and garage. The normal reward is available whether ads load or not.

### 2.3 Screen orientation and camera

**Gameplay orientation:** sensor landscape by default for fresh profiles, with both landscape directions. Settings offers Portrait, Landscape, Reverse landscape and Follow device. Reverse landscape addresses devices with system rotation locked while keeping the system preference intact. Existing choices survive upgrades. Render the orbitable site full-screen. Fit briefing copy against the bottom in portrait and the lower right in landscape. Keep the machine and target in frame in either layout. Rotation preserves the current attempt and cancels incomplete gestures. Verify physical safe areas on both sides of the handset.

Camera: perspective, initial 40–50° FOV with a downward view and the whole contract target in frame. Use a gentle follow to the active tool. One finger on the left side orbits, and two fingers over the open site pinch to zoom. Double-tap the camera area to reset. Keep joystick and hoist fingers independent. Use smooth interpolation and clamped zoom. Reduce motion when the player selects that preference.

### 2.4 Common touch input

The mobile crane uses three separate controls. Input is captured by the control where each touch starts.

- Bottom left: a floating joystick moves the crane while held and stops on release. Axes follow the site so camera orbit cannot change a precise repositioning path.
- Right side of the site: drag directly and release to swing. Lateral bias adjusts aim. A compact vertical hoist moves the ball height independently.
- Show a power arc and pull direction before release. Any future trajectory guide should stop at occluding geometry and indicate its accuracy.
- Top right: pause. Bottom center: contextual reset/recover if machine becomes stuck; confirmation only if it would forfeit the attempt.
- Touch capture: joystick and hoist retain their initiating finger IDs. Two fingers over the open world claim a camera gesture and cancel any provisional swing before release. Locks last until the associated fingers lift or cancel.
- On focus loss, release held inputs, clear stale drag states, prevent stuck acceleration or automatic tool swings.
- Desktop development mapping: WASD/arrow keys for movement/slew; Q/E or R/F for tool height; Space for tool use; Esc pause; mouse for camera where enabled. Controller support is optional after mobile launch, unlike the separate Turbo World project.

Touch targets at least 48 dp equivalent, with safe-area inset, adjustable sensitivity, optional left-handed layout and reduced motion. No gameplay objective depends only on color, audio or haptics. Display actual control mode and machine state.

### 2.5 Three core machines and their verbs

| Machine | Primary actions | Strength | Limitation | Distinct challenge |
|---|---|---|---|---|
| Wrecking-ball crane | Slew base, adjust suspended tool height, build/release swing | Large, satisfying impacts against structures | Requires timing and swing clearance | Strike marked structural game pieces, avoid protected props |
| Excavator | Drive/turn, rotate upper body, raise/lower arm, operate bucket or fictional crusher attachment | Controlled dismantling and selective damage | Smaller area of effect | Precision contracts and collectible salvage |
| Bulldozer | Steer, push with blade, adjust blade height | Pushes light walls and clears debris | Poor against tall/heavy structures | Cleanup, clear lanes and move designated debris |

**Wrecking-ball prototype:** use constrained pivot and a simulated pendulum, with actual collision-based impacts. Make swing direction and timing obvious; use controlled torque/impulses and tune within bounds. Avoid teleporting the ball through buildings or simply playing a canned destruction animation on a tap. A one-button assisted swing may be a tutorial/accessibility option but must still interact physically.

**Excavator prototype:** drive arcade tracks using a predictable constrained controller. Implement a simplified articulated boom and bucket with authored limits, interpolated target poses and sweep/contact detection. The bucket can cause localized game damage; avoid unstable multi-link dynamic joints unless proven stable on phone. Make silhouette and motion visually convincing rather than simulating real hydraulics.

**Bulldozer prototype:** stable arcade chassis movement and blade collider/interaction volume; apply bounded impulses to authorized rubble and light walls. Do not allow dozer to launch heavy rubble into orbit or clip through protected structures. A slow push should still have satisfying scraping audio and particles.

All machines use a common interface for control actions, capability metadata, recovery and HUD hints. Do not duplicate the entire contract controller for each machine. Add a machine only after its prototype has a clear independent gameplay reason to exist.

---

## 3. Visual identity, art direction and feel

### 3.1 Identity

Working title DEMOLITION KING, subject to name and trademark checks before publication. Brand voice: energetic, confident, playful construction-contract language. Avoid military imagery, generic casino aesthetics, copyrighted machinery logos or direct copies of competitor icons.

**Art target:** stylized premium 3D, slightly exaggerated heavy machinery, clean geometric buildings, warm daylight, chunky recognizable debris, tactile industrial surfaces. Think readable miniature construction diorama with convincing weight, not a realistic hazardous worksite. Original yellow/charcoal machinery, blue sky and warm dusty materials. Each district has a distinct architecture and palette. The final image should be immediately legible in a small app-store screenshot.

| Token | Default |
|---|---|
| Asphalt / background | `#151B22` |
| Deep surface | `#222C36` |
| Raised surface | `#303B46` |
| Construction yellow | `#FFC542` |
| Orange accent | `#F58A37` |
| Clean primary text | `#F5F7FA` |
| Muted text | `#A8B6C4` |
| Success / earned | `#42C987` |
| Error / protected warning | `#EF665A` |
| Scene sky | `#A8D8EE` |
| Concrete | warm gray / beige |

Use a licensed, readable bold condensed display typeface for titles and a neutral sans-serif for UI. Verify contrast, multilingual support and licenses. Industrial stripe accents only in small areas (briefing label, safety tape and identity). Use corners and subtle shadows consistently; no massive bounding boxes, giant headers, duplicate currency widgets or neon everywhere. Buttons should be tactile and clearly distinguish normal, pressed, disabled and loading states.

### 3.2 World and lighting

- Diorama-sized controlled site with road boundary, construction fencing, pads, props and a clear background. Use background geometry without unnecessary colliders. Strong foreground/background separation.
- One main directional light, simple ambient/environment lighting, restrained shadows and baked/static lighting where it works with destructible components. Avoid costly dynamic global illumination and excessive transparent overdraw.
- Buildings show floors, windows, beams, facade panels and material changes. Use modular geometry and reusable texture atlases. Damage must be visible as chips, cracks, missing pieces and interior exposure.
- Dust color matches material, use small pooled particles and short effects. Keep camera and controls readable even during collapse.
- Visual progression: suburban low-rise → commercial/warehouse district → industrial district. More complex landmarks later, not first release requirements.

### 3.3 Impact choreography

Each qualified impact triggers a scaled combination of contact sound, mechanical movement, brief dust, small chips, optional localized camera impulse and haptic feedback. Big structural detachments get stronger rumble and distinct sound; low-energy contact should not sound like an explosion. Do not generate expensive effects for every micro collision. Use cooldowns and event coalescing per material/impact pair. Optional brief slow-motion celebration only after completion and never required for play; support reduced-motion mode.

Audio layers: idling engine, load/RPM, track movement, cable/metal strain, concrete fracture, wood crack, debris roll, UI click, star reveal, ambient site sound and short music. Mix SFX above music without clipping. Avoid looping noise fatigue. Separate music/SFX volume and mute. Haptics on/off, default restrained. Verify Android audio focus, headphones, calls and background handling.

### 3.4 Blender asset pipeline

- Unit convention 1 Blender meter = 1 Godot unit. Verify forward/up orientation after glTF export. Apply scale/rotation as appropriate, sensible pivots, consistent naming and no negative scale on physics colliders.
- Keep source `.blend` files organized outside runtime resource folders or managed in Git LFS only if needed; export `.glb` with meshes, materials and relevant animation. Use licensed texture sources and original models. Export preset and script should be reproducible.
- Mesh naming: `DK_<category>_<asset>_<variant>`, separate `VIS_`, `COL_`, `CHUNK_`, `SOCKET_`, `LOD_` groups. Store support-node IDs in authored level resources; never infer core gameplay logic solely from arbitrary mesh names.
- First machine: chassis, cab, pivot, boom, cable/ball, visual tracks, attachment sockets. Rig pivots correctly. Start with primitives and replace visual wrapper without rewriting controller.
- Author each building from modular 1–4 m chunks and lower-cost convex collider proxies; prefracture panels in Blender or use original modular piece meshes. Prefer fewer clean readable large chunks to hundreds of tiny rigid bodies. Use multi-mesh/non-physics decorative fragments for small debris.
- Initial asset budgets (profile, adjust): hero machine 12k–30k triangles, simple building 5k–20k visible triangles before collapse, individual gameplay chunk 50–500 triangles, texture atlases 512–2048 px, limited material slots, simplified collision hulls. Treat these as guidelines not fixed quotas.
- Provide LODs where meaningful and test import time, collision shape, material readability and compressed texture artifacts on device. No ripped game models, protected brand marks, unlicensed commercial fonts or scraped audio. Record license/source/author/redistribution terms and attribution in `docs/ASSET_LICENSES.md`.

---

## 4. UI/UX specification — every screen

Use Godot `Control` scenes, anchored containers, reusable components and a single `Theme` resource with type variations. Prefer responsive layout over hard-coded absolute positioning. Use 1920 × 1080 logical units in landscape and 1080 × 1600 in portrait, expanding to the actual safe area and aspect ratio. Text and controls must scale correctly at 16:9, 19.5:9, 20:9 and tablet sizes. The wireframes describe the content hierarchy. Keep UI separately rendered from the 3D world. No persistent ads on gameplay HUD.

### 4.1 Boot / first launch

Minimal original studio/logo mark, progress indication only for real loading, local save recovery. No mandatory network initialization before Play. Present privacy/consent UI only where required, without blocking offline gameplay unnecessarily. First launch should enter tutorial contract directly, with optional settings. On failure provide Retry or Continue Offline if applicable. A consent decline is not a gameplay failure.

### 4.2 Contractor yard / home

Visual anchor: a live or efficiently rendered 3D yard with the player's active machine, compact top currency row, district/contract banner, primary Play Contract action. If the device cannot sustain a 3D menu, use a static authored preview. No endless background physics.

```
┌─────────────────────────┐
│ DK mark      Coins  Stars│
│ Career rank      Settings│
│                         │
│      [3D MACHINE]        │
│   depot / workshop       │
│                         │
│ NEXT CONTRACT            │
│ Old Town · 04 · 2 stars  │
│ [     START JOB      ]   │
│                         │
│  Yard  Jobs  Fleet  Shop │
└─────────────────────────┘
```

Navigation is four clear destinations. Shop is omitted/disabled with honest explanation until functioning; no dead link. On back navigation, Android system Back should unwind a modal/screen appropriately, not unexpectedly exit an active attempt. No oversized title taking half the screen.

### 4.3 Contract selection / map

District header, completion progress, vertically scrolling contract list or compact nodes. Each card: miniature site silhouette, contract name/number, machine icon, challenge type, best stars and lock reason. Distinct badge only for genuine special job. Select a card → full-screen 3D briefing → start. The briefing lets players inspect the site and check objectives, earning range and equipment before it creates an attempt. Locked contracts explain their earned requirement; no ad to unlock mandatory progression. Remember scroll position. Lazy load thumbnails and reuse card nodes where needed.

### 4.4 Gameplay HUD

```
┌─────────────────────────┐
│ Job 04   TARGET  62%  II │
│ ★ milestones   00:48    │
│ [Protect fence: OK]      │
│                         │
│    BUILDING / COLLAPSE   │
│           🏗             │
│       machinery          │
│                         │
│ Context hint (short)     │
│ (joystick)     [TOOL]    │
│          [recover] [↕]   │
└─────────────────────────┘
```

Only show timer when relevant. Target progress based on real scored structural pieces, not rigid-body count or a fake health bar. Display remaining budget/time/protection as needed for the contract. Stars preview updates without distracting flashes. Protected object marker combines outline/icon/label; color alone insufficient. Tutorial prompts appear contextually and dismiss after successful action, never block input. For target visibility, camera centers above touch zone.

### 4.5 Pause / confirmation

Resume primary, Restart, Settings, Exit to Yard. If exit forfeits unfinished reward, explain. No interstitial from Pause, Restart, Exit or on accidental taps. System interruption should never resume simulation behind a consent or ad overlay.

### 4.6 Results

A short camera move showcases the settled demolition behind a darkened backdrop. Fit the result sheet to its objective rows, with the world exposed on the left in landscape. Show each objective and its outcome, earned stars, actual progress and swings, paid coins and XP, and personal-best recognition. Make Next and Replay available throughout and provide a visible skip action. Use Retry as the primary action for failure. Any later optional reward remains separate from the committed payout.

The award sequence starts after the offline receipt is committed. Show three beveled star slots and reveal earned stars in order using staggered Godot Tweens, ascending original notes, optional haptics and a small reusable gold particle emitter. Finish with coin and XP count-up. Reduced motion displays totals immediately. A reusable medal banner uses AnimationPlayer for a restrained light sweep, with rank promotion feedback driven by the before and after career rank. Priority keeps chain reactions, combos, perfect hits and collapses readable. Feedback comes from actual scored contacts and released sections.

Apply the centralized industrial UI theme across the home screen, contract board, briefing, garage, career, Trophy Room, pause, settings and results. Use `#EAB83F`, `#182129`, `#F2EFE6`, `#E97625` and `#65C993` for priority, surfaces, text, impact and success. Keep the active HUD compact with the objective and animated destruction progress on the left, relevant restrictions and Pause on the right. Show career and balance inside progression views.

### Trophy Room and contract board

Offer one career entry point from gameplay and results. The contract list displays saved stars, destruction personal best and best swing count. Surface the objective and precision condition before a player restarts or chooses a different site. The Trophy Room presents original engraved bronze, silver, gold, platinum and legendary medals, with progress, tier and unlock date. Use charcoal metal, construction yellow, polished gold and sparing hazard trim. Fit the whole wordmark within its plate and the launcher safe zone, including adaptive Android masks.

### 4.7 Fleet / upgrades

A gallery with three original machine families and unlockable variants/attachments. Preview selected machine, stats relevant to gameplay, current level, next upgrade delta, price and owned status. One purchase confirmation for high-value or irreversible spend; clear insufficient-balance message without automatically opening an ad or payment dialog. Reversible cosmetic selection. Show exactly what an upgrade does. Limit upgrade effects so authored missions remain solvable with baseline machinery. Add preview and rotate camera without accidental purchase. Use the same card component across fleet and cosmetic shop.

### 4.8 Shop / cosmetics

Tabbed earned cosmetics and optional premium purchases once implemented. Preview skin on machine before applying. Display platform-provided localized pricing for paid items, ownership, restore purchases and remove-interstitial option if interstitials exist. No randomized paid packs, false scarcity, misleading sales timers or virtual-currency conversion traps. Rewarded ads remain optional even for paid users. No item that disables a required privacy choice. Launch can omit real-money shop if advertising alone is ready; do not ship broken purchase flows.

### 4.9 Settings / support / accessibility

The initial M7 automatic preset selects Low for reported physical memory up to 4 GiB, otherwise Medium. Manual Low and Medium override detection. Low requests 75% 3D render scale, reduced impact particles, no directional shadows and a 30 FPS cap. Medium requests native scale, full effects and a 60 FPS cap. Players can independently select either cap. Preserve full-resolution UI, input mapping, physics ticks, debris cap and scoring. Offer a larger objective readout and stronger control outlines. Validate presets on hardware before declaring supported tiers. After a successful purchase, separate the receipt from all price buttons and require a new quote before another purchase.

Graphics presets (Low, Medium, High only if profiled), frame cap, music/SFX, haptics, camera shake/reduced motion, sensitivity, left-handed controls, language, privacy options (where required), support, legal/asset notices and build version. Reset progress requires explicit confirmation and must not erase paid ownership restoration. Include retry/recover path for damaged local save. Offline status visible only when optional online feature is used; do not show alarm banners for routine offline play. Settings persist independently of incomplete runs.

---

## 5. Destruction system — core technical design

The destruction engine is the central differentiator and highest technical risk. Build this before the shop, campaign map or ad SDK. Use **hybrid authored structural graphs + real rigid-body debris**. Avoid runtime arbitrary mesh slicing, rigid bodies for every brick or complex real-world structural simulation. This is game abstraction and cannot predict real structures.

Collision reliability is the first physics gate. See [the wrecking ball reliability brief](docs/PHYSICS_RELIABILITY.md). Use a continuous-collision rigid body with a cable constraint, bounded directional force and collision-derived damage. Visible pending structural pieces retain ball collision; sleeping or retired debris is managed by the existing mobile budget. Run repeated physical contacts at multiple render cadences and exercise all sites on Android. Record limits of fixture coverage separately from device acceptance.

### 5.1 Building data and scene composition

A building consists of authored `PieceSpec` resources for structural modules and decorative modules. A piece has stable unique ID, local transform, visual mesh, collider proxy, material ID, mass/inertia proxy, health/threshold, score weight, supports/adjacency, detach rule, target/protected flag, and optional replacement debris. Ground anchors are explicit. No self-supporting cycle survives without a path to a ground anchor under the connectivity rule.

```
ContractSite (Node3D)
  Environment / SiteBounds / SpawnPoints
  StaticProps / ProtectedObjects
  TargetBuilding (BuildingRoot)
    IntactPieces (StaticBody3D or authored compound sections)
    StructureGraph
    DamageReceivers
  MachineRoot
  DebrisManager (pooled nodes)
  CameraRig
  ContractDirector
  UI (CanvasLayer)
```

Keep intact modules static or safely grouped until detached. On detachment, remove the intact visual/collision and spawn a matching bounded `RigidBody3D` or switch pre-created state safely deferred outside physics callbacks. Avoid overlapping old/new collision shapes in the same physics tick. Preserve world transform and apply a bounded impact impulse. Shape casts/CCD for high-speed ball as needed. Avoid concave dynamic colliders; simple convex proxies and compound shapes for moving chunks. Avoid collision callbacks recursively mutating physics during engine flush.

### 5.2 Damage and support algorithm

1. Machine or qualified debris contact emits `ImpactEvent` containing source ID, target piece ID, world contact position, relative velocity/normal, estimated effective energy and source type. Clamp unreasonable values, ignore invalid/duplicate events, qualify using physics layers and current contract state.
2. Estimate arcade impact intensity using e.g. `0.5 * effective_mass * normal_relative_speed^2`, normalized and capped; actual engine impulse/contact API verified per installed Godot version. Use material-specific thresholds and cooldown by source-piece pair. Low-speed resting contact cannot chip away health indefinitely. Bulldozer pressure and excavator attachment use separate bounded interactions.
3. Reduce piece health; trigger damage feedback once per damage band. When below threshold, mark piece detached and dirty its neighborhood. Score it once if eligible.
4. Batch dirty support changes once per physics update (or bounded queue). Traverse from valid ground anchors through remaining supported structural links. Mark disconnected clusters unsupported. For pieces needing multiple abstract supports, apply authored support count/weighted threshold before connectivity traversal. Use stable IDs and a deterministic order of decisions where practical; rigid-body trajectories need not be deterministic across devices.
5. Detach unsupported clusters with short visual stagger if required by spawn budget. Collapse physically, not via a canned video. New structural detachments caused by qualified falling pieces may cascade; cap cascade events per tick to prevent stalls, queue remaining events and drain before results settle.
6. Update real target progress from unique detached piece weights. Use explicit protection/constraint events. Never count decorative dust, spawned chips, repeated impacts or out-of-bounds disappearance as target completion.
7. Settle and pool debris according to budget rules; no changes to already awarded target score because a debris node is recycled.

Start with simple reachability and small buildings. Add weighted support constraints only when gameplay clarity requires them. Graph topology, thresholds and scoring are fictional and intentionally tuned, not real-world engineering advice. Document known unrealistic behaviors and prevent them from becoming exploits.

### 5.3 Example initial tuning resources

Values below are normalized gameplay knobs to calibrate with automated fixtures and playtests, not physical measurements.

| Material | Durability index | Mass class | Feedback | Typical use |
|---|---:|---|---|---|
| Timber panel | 0.45 | Light | Sharp crack, pale dust | Early walls |
| Brick panel | 0.75 | Medium | Chips and warm dust | Residential |
| Concrete module | 1.00 | Heavy | Deep thud, gray dust | Medium contracts |
| Reinforced game frame | 1.45 | Heavy | Metal/stone mix, visible crack stage | Later puzzles |
| Decorative glass | 0.20 | Very light | Small stylized fragments | Visual only or explicit objective |

Define `MaterialSpec` thresholds, resistance, mass bounds, friction, restitution, FX/audio keys and minimum damage cooldown. Clamp angular speed and linear speed within visual/gameplay limits if physics instability occurs. Use stable collision layers/masks: ground, intact targets, active tool/machine, dynamic debris, protected props and trigger volumes. Prevent machine self-collision and unnecessary small-debris pair contacts. Ensure large debris can interact with targets; micro fragments remain visual only.

### 5.4 Mobile debris budget and lifecycle

Starting experimental budgets per site: Low 24–40 active large rigid bodies, Medium 48–70, High 80–100 only after profiling; initial target 4–8 new physics bodies per frame during cascades. Test worst case; adjust based on frame time. Do not silently destroy score-critical pieces to meet a limit.

- Large bodies have a short active period, then sleep naturally. When settled and safe, convert non-interactive rubble to static simplified pile or merge into non-colliding visual decoration. Preserve required cleanup targets as interactable until the objective resolves.
- Pool visual chips, dust, decals and audio sources. Set an upper bound and reuse oldest low-priority effects. Clear all pooled nodes and contact state on contract restart.
- Prioritize hero chunks, score-critical pieces, near-camera chunks and bulldozer cleanup pieces. If the dynamic body budget is full, queue release or use a short logical collapse stagger. Do not let a visible intact module float for an unexplained long time.
- Kill plane and site bounds clean up escaped bodies without extra score. Machine recovery resets to safe spawn with a documented contract consequence, not a free infinite retry exploit. No permanent objects or unbounded lists accumulate across attempts.
- Limit convex shapes per body and avoid hundreds of active contacts. Keep physics fixed-step initially 60 Hz; profile before reducing it. Compare supported engine physics backends on actual target devices before committing. Record physics backend/version in build metadata. No assumption of exact cross-platform replay determinism.

### 5.5 Physics acceptance fixtures

Build `tests/fixtures/`: one anchored wall; bridge of game blocks with alternate supports; unsupported floating cluster; low-speed resting contact; one-ball high-speed contact; cascade tower; protected object next to target; duplicate impact; repeated restart; budget-overflow stress site. Assertions: no duplicate scored piece IDs, no NaN transforms, no detached collision left in place, no unreachable pending cascade, protected objects not counted as targets, expected state outcome from controlled test events. Real trajectory tests use tolerances rather than exact positions. Profile physical collision with visible debug gizmos and log peak bodies, active contacts, graph processing time, pending queue and frame p95.

---

## 6. Contract design, campaign and content production

### 6.1 Contract types

| Type | Goal | Failure/constraint | Design purpose |
|---|---|---|---|
| Basic demolition | Detach threshold of target score weight | Optional time limit only after tutorial | Satisfaction and mastery |
| Precision | Demolish selected section while protecting marked props | Critical protected damage threshold | Careful excavator/ball control |
| Limited swings | Reach target within N counted swing releases | No swings left + settle | Planning and timing |
| Timed job | Reach target before timer | Timeout | Pacing under pressure |
| Cleanup | Push marked rubble into designated zone | Required cleanup count/weight not met | Bulldozer gameplay |
| Salvage | Deliver marked recoverable fictional objects intact | Too much damage or lost object | Selective play |
| Mixed contract | One primary + one optional bonus | Readable single fail condition | Late campaign variety |

Do not introduce more than one new mechanic at a time. Every contract must be completable without purchases, ad boosts or randomized luck. Set goal thresholds based on actual runs with base machinery. Avoid frustrating precision tasks with inaccessible camera angles. Physical chaos is part of the fun but the result should remain understandable.

### 6.2 Scoring rules and reward example

`destruction_pct = 100 * sum(weight of unique eligible detached pieces) / sum(weight of eligible target pieces)` (clamp 0–100; validate nonzero denominator). `cleanup_pct` counts unique required items settled in the collection zone using dwell time and current zone state; do not double-count items crossing the line. Protected objects have their own state and cannot add target score.

- 1 star: primary objective met and critical constraints satisfied (e.g. ≥70% target demolition).
- 2 stars: meet stronger objective (e.g. ≥85%) and secondary condition defined by contract.
- 3 stars: mastery objective (e.g. ≥95% with protection or swing/time par). Cleanup uses contract-specific metrics. Stars are monotonic and saved as best, not repeatedly added to career total. Failure is 0 stars; no progress gate relies on perfection.
- First Swing, Loading Bay and Stack Yard award the first star for their destruction objective. The second star uses operational swing par. The third uses tighter swing par and site-specific support hits. For First Swing, hit one base panel. For Loading Bay, strike both bridge supports in two swings. For Stack Yard, strike only the transfer plinth in one swing.
- Use raw values for evaluation and consistent displayed rounding; if 69.95% is below a 70% threshold, avoid displaying misleading 70% success.
- Base reward example for an early success: 100 coins + 20 per achieved star. First-clear bonus 40, optional mastery bonus 20 on first 3-star result. Repeat rewards reduced (e.g. 40% of ordinary reward) but remain worthwhile; disclose replay amount. No ad required. Tune after playtests.
- A post-result rewarded offer might grant a fixed bonus equal to ordinary completion reward, excluding first-clear/mastery bonuses. Show exact coin amount. One successful grant per eligible attempt. Failure offers not tied to recovering losses or required progress; optional bonus not offered during gameplay.
- Do not finalize reward before end conditions and queued collapse events settle. Generate `attempt_id` locally, store settlement transaction and update balance in one atomic save. Retrying the same settlement cannot grant twice.

### 6.3 Playable contracts and district campaign

The campaign starts with five handcrafted jobs, in the order below. Each job has a primary objective, an efficiency objective and a specific mastery objective. Replay uses the same stable save IDs. Selection and the result screen lead to a live, drag-to-orbit site briefing. Inspection does not start the timer, crane, or save receipt.

| Order | Contract | District | Category | Distinct lesson |
|---|---|---|---|---|
| 01 | First Swing | Residential | Standard demolition | Strike one base panel and see its dependent panel fall |
| 02 | Cedar House | Residential | Limited swings | The timber sill breaks more readily than the brick return |
| 03 | Loading Bay | Commercial | Precision | Either support can carry the bridge. Reposition the crane for the second hit |
| 04 | Stack Yard | Industrial | Chain reaction | A single hit can release the transfer tower through its support graph |
| 05 | Service Lane | Industrial | Site clearance | Remove the marked obstructions and preserve the utility cabinet and striped exclusion area |

The five-job Android pass established the baseline for the next two contracts. Job 06, Old Garden Wall, teaches the active job clock with a 25-second limit and a 10-second mastery target. Job 07, Salvage Bay, teaches controlled recovery. The marked steel crate must settle inside its recovery zone, and a direct crane strike ends the job without payout. Inspection and pause do not consume either job's active time.

Jobs 08–13 complete the planned Residential contract set. The sequence reuses the same crawler crane and adds the following decisions through authored geometry and existing physics.

| Order | Contract | Category | Distinct lesson |
|---|---|---|---|
| 08 | Timber Shed | Limited swings | A lighter swipe breaks the amber brace and folds the shed roof |
| 09 | Keep the Gate | Precision | Remove a low pier beside a protected gate and striped access strip |
| 10 | Brick Duplex | Precision | Reposition between two masonry supports under a shared beam |
| 11 | Corner Row | Timed job | Repeat the reposition under an active deadline |
| 12 | Small Storefront | Precision | Raise the ball for the canopy bracket and spare the service counter |
| 13 | Courtyard House | Chain reaction | Release both wings, reach a five-piece chain and protect the fountain |

Jobs 14–22 complete the Commercial run with the base crawler crane.

| Order | Contract | Category | Distinct lesson |
|---|---|---|---|
| 14 | Warehouse Row | Chain reaction | Strike both warehouse columns, then release at least ten pieces in one roof collapse |
| 15 | Clear the Drive | Site clearance | Remove the barricade, wait for rubble to settle clear of the painted lane and protect the access controls |
| 16 | Loading Dock | Salvage | Recover the freight crate in the marked bay before the 30-second deadline and spare the dock controls |
| 17 | Concrete Office | Standard demolition | Charge full swings on two resistant concrete piers to drop the mezzanine and spare the survey station |
| 18 | Three Swings | Limited swings | Travel from the middle frame to the left and then the right, with one swing per frame and a protected gate motor |
| 19 | Glass Annex | Precision | Raise the ball to release the glass gallery from its hanger while preserving the entrance |
| 20 | Narrow Service Lane | Site clearance | Clear two barricades from a confined delivery approach while preserving the service cabinet and striped access |
| 21 | Split-Level Store | Precision | Remove the lower loading pier, then reposition and raise the ball for the upper gallery hanger |
| 22 | Deadline Depot | Timed job | Release the twin freight spans before the 26-second deadline. A single strike within eight active seconds earns mastery |
| 23 | Factory Gatehouse | Precision | Drop the obsolete gate frame from the amber hinge pedestal. Preserve the security cabinet. |
| 24 | Sorting Yard | Salvage | Tip the sorting bin off its timber stand and recover it intact in the marked bay. |
| 25 | Machinery Annex | Chain reaction | Release the low pier and raised bracket to drop eight connected modules. Protect the motor cabinet. |
| 26 | Twin Towers | Chain reaction | Release both tower footings and the shared pipe bridge. Mastery requires a chain of at least eleven pieces and an intact control cabinet. |
| 27 | Workshop Strip | Precision | Raise the ball to the hood hanger and leave the compressor and workbench intact. |
| 28 | Clear Access | Site clearance | Remove the two delivery obstructions and wait for the marked emergency approach to clear. |

Jobs 29–30 complete the 30-contract campaign. Advance with ordinary clears. Keep replay and mastery independent of premium purchases and advertising. Each district introduces a mechanism in a short, readable job before combining it with established rules.

| Order | Contract | Category | Distinct lesson |
|---|---|---|---|
| 29 | Final Shift | Timed job | A shared charging gantry rests on two different supports. Break the concrete forge foot at normal height, reposition, then lift the ball for the steel hanger. The stack falls only when both supports release. Mastery needs two swings, a chain of fourteen and an intact shift office. |
| 30 | King's Contract | Site clearance | Both crown abutments hold the crown span. The marked ceremonial approach must stay clear after the collapse. Mastery needs two swings within sixteen active seconds and an intact foundation stone. |

### 6.4 Authoring tools and validation

`ContractSpec` includes stable ID, district, scene path, machine ID, localization keys, tutorial actions, bounds/spawn/camera, targets, objective config, star thresholds, constraints, rewards, unlock prerequisites, physics budgets and content version. `BuildingSpec` references piece records and support links. `MachineSpec` stores tuning and attachment capability. `EconomySpec` stores rewards/costs/limits. Use Godot Resources `.tres` and typed scripts; JSON only for export/report where useful. Build a headless content validator: duplicate IDs, invalid paths, missing assets, orphan supports, zero score denominator, impossible thresholds, invalid spawn/camera, missing localization keys, invalid prerequisite cycle, unsupported machine/tool requirements and excessive authored pieces. Add editor debug overlays and an isolated preview scene. Author every contract through data and asset composition. Keep structural puzzles handcrafted. Automated validation checks authored constraints and graph integrity. Real playtests determine whether a contract is fair and physically solvable.

---

## 7. Career, economy and retention

### 7.1 Career structure

Earned coins + best stars + contractor XP/rank. Coins are one non-cash earned currency; no cash-out. Rank opens yard decor, districts and cosmetic milestones. Stars reflect mastery, not spending. Unlock base machines through campaign, not grinding for hours or ads. Upgrades modestly improve handling, swing energy cap, tool response or cleanup speed; limit effect to keep baseline valid and tune per machine. Use clear before/after stat labels; avoid pretending arbitrary stat bars are physics measurements.

The first playable career progression uses Apprentice, Heavy Operator, Site Foreman, Master Demolisher and Foundry Legend. Cleared contracts award XP with a larger first-clear grant and a lower replay grant. Heavy Operator unlocks the Precision Hoist. Site Foreman unlocks the Foundry Gold finish. The save records bests, XP, equipment eligibility, medal progress and dated unlocks with the same attempt receipt as the coin award. Repeated settlement or a failed write cannot advance any of them twice. Version-1 saves retain coins and historical star bests during migration. No punitive streak loss or energy/lives timer. Optional daily local challenges rotate handcrafted jobs using date seed; avoid strict time-based rewards that punish missed days. If device clock changes, don't lose progression; local-only rewards have bounded abuse risk. Online leaderboard or cross-device sync later requires separate backend and security design.

### 7.2 Initial economy tuning table

| Item / event | Initial coin value | Rule |
|---|---:|---|
| Early first clear, 2 stars | 180 | 100 base + 40 stars + 40 first clear |
| First 3-star mastery | +20 | Once per contract |
| Optional rewarded bonus | e.g. +140 | Match stated ordinary reward; one eligible attempt |
| Early handling upgrade | 250 | Earn through normal first jobs |
| Mid-tier upgrade | 500–900 | No mandatory progression paywall |
| Earned starter paint | 180–350 | Cosmetic only |
| Premium-looking earned skin | 800–1,500 | Long-term optional goal |

Tune a no-ad, ordinary-skill path: tutorial to excavator to bulldozer to finale. Simulate rewards and expenditures, then test with real players. The player must be able to complete all 30 jobs with free unlocks and baseline equipment. A normal player should have a meaningful upgrade choice after first few jobs, not before first interaction. Use bounded integer amounts, never negative balance, validated price and item ID from data, atomic transactions. Inventory and balances are local at launch, not a secure competitive economy; don't sell high-value consumable currency without validated entitlement and abuse handling.

#### M6 playable economy · 0.20.0

Keep all required routes free. Store purchases use earned coins, one explicit confirmation and persistent tiers. Quick winch costs 250 then 600 for +10% then +20% hoist speed. Rapid return costs 350 then 700 for +15% then +30% excavator retraction. Hydraulic lift costs 400 then 800 for +15% then +30% blade response. Percentages are total bonuses. Extra shift costs 500 for a permanent optional five seconds on timed primary deadlines only. Coastal Works costs 900 and changes paint only. Retain free XP unlocks and baseline settings. Balance target is a first purchase after two jobs and access to every item from first clears alone. Recheck these targets when adding items.

The Career district roads show the real star record and open inspectable contract briefings. Keep the shared Sun Valley scenery bright and visually distinct from interactive targets. Layer district-specific landmarks over the shared terrain as mobile budgets allow. Use the yard and equipment previews to show what the player can earn.

### 7.3 Cosmetic art collections

Develop original machine finishes with visual coherence, not just recoloring:

- **Foundry Gold:** warm yellow, charcoal panels, brushed-metal accents and hazard details.
- **Midnight Contractor:** graphite, copper fittings, subtle amber indicators.
- **Coastal Works:** teal and sand, clean wave-inspired graphics, matching yard signage.
- **Iron Heritage:** orange/red vintage industrial paint, original decals and weathering.
- **Royal Works:** deep navy and gold, premium cab trim and matching garage banner.

Cosmetic equipment must retain collision bounds, gameplay silhouette and readable indicators. Do not attach paid damage multipliers to skins. Shop preview use actual material variants. Offer earnable quality skins as well as premium sets. Design original logo mark, icon and reward badges rather than copied game assets.

---

## 8. Monetization and advertising — commercially responsible design

### 8.1 Launch strategy

Primary goal: optional rewarded advertising. Secondary: optional direct cosmetics and remove-interstitial purchase only if there is a meaningful interstitial product. No subscription, no paid randomized item, no forced ad to play, no real-money withdrawal, no selling player data. Monetization is a product experiment, not promised revenue. A fun, stable game and user retention precede any ad integration.

| Placement | Format | Policy / product rule |
|---|---|---|
| Successful result | Rewarded | Explicit opt-in for known bonus coins; normal reward already granted |
| Garage | Rewarded | Optional small bounded coin bonus (candidate daily cap 3), available only after player choice |
| Career completion milestone | Rewarded | Optional cosmetic preview or defined bonus; never required to unlock career |
| Between completed contracts | Interstitial, later experiment | Only if owner approves, disclosed, after natural break, no first-session interruption; initial cap 1 per 4 completed jobs AND 180 seconds, adjust from data |
| During play, launch, restart, pause, settings | None | No disruptive formats or accidental-click placements |

No banners at launch; screen space is more valuable for control readability. No rewarded interstitial by default. Don't use an ad-close button as a fake reward completion. Never incentivize clicks or installs, only permitted rewarded-ad completion events. No owner/tester clicks on production ads. Use test ads in every development/internal QA configuration, including mediated network test mode.

### First tester and offline profiles · 2026-12-13

Preserve the miniature industrial yard as the main menu backdrop. Give the first contract one obvious gold action and a gesture demonstration that follows handedness and respects reduced motion. Keep the guest progression, upgrades and settings separate. Show only earned stars. The owner retains Tier 2. PC guest testing can proceed while M7 handset validation is paused.

### 8.2 Integration architecture

0.22.0 implements the offline provider and a test-only 50-coin result offer after successful settlement. No live provider is configured. The initial transaction stores a single pending token per career, superseded by a later accepted offer. Resolve simultaneous delayed grants, provider lifetimes and consent before enabling a network provider.

Godot `AdService` façade: `is_available(placement)`, `preload(placement)`, `request_rewarded(placement, attempt_id)`, signals for availability, reward, close and error. `NullAdProvider` for desktop/offline, deterministic `FakeAdProvider` for tests only, `AndroidAdProvider` through verified Android plugin or small maintained native Godot Android plugin bridge. Release builds must exclude fake reward path and test/debug shortcuts. Verify plugin license, Godot version, Gradle, target SDK, Android ABIs, Android SDK and GMA adapter dependency compatibility before committing. Avoid blindly mixing legacy and Next-Gen SDK generations. Use one compatible Android SDK stack and pinned adapter versions. Never claim an untested community plugin works.

Required state machine: `UNINITIALIZED → CONSENT_CHECK → IDLE → LOADING → READY → SHOWING → CLOSED/ERROR`, with per-placement request IDs and at most one full-screen ad active. Consent logic independent of gameplay startup. Initialize only as permitted, preload opportunistically on result/yard, show only after user explicitly taps and placement eligibility is rechecked. Ads are asynchronous: no main-thread block, no indefinite spinner, no repeated request loop; backoff on failures, honor cooldown and network status. Show concise unavailable message and let player proceed.

Reward handling: create pending grant ID tied to attempt and placement; persist intent when appropriate; process SDK earned-reward callback exactly once on main thread and validate expected offer. Dismissal alone never grants. Mediation callback order can differ; treat close and earned reward independently, reconcile delayed callback, test duplicate/reordered/no-reward callbacks and process death. Save grant ID and balance atomically. A canceled ad does not erase ordinary reward. Without server verification, local bonus abuse is possible; limit exposure, never represent it as secure paid entitlements. Do not lock offline career on an incomplete pending ad. Pause game/audio during fullscreen, restore prior state on close only when appropriate. Destroy references safely, refresh consent state when required.

### 8.3 AdMob + Meta Audience Network rollout

1. Build and test the offline vertical slice first, with `NullAdProvider` and test façade.
2. Owner creates/configures app in AdMob under correct developer identity, adds approved Android package, creates rewarded ad units. Keep test IDs/config distinct from production. Ad IDs are not secret keys but still use clean environment configuration. Never embed private service credentials.
3. Integrate verified GMA Android plugin/bridge plus User Messaging Platform (UMP) or applicable consent solution; test first launch, required consent regions, decline, privacy options, offline and no-fill. Initialize and request ads only when allowed. Audit actual SDK data collection and age flags.
4. Validate AdMob-only test ads on physical Android: load, watch, close early, reward, duplicate, fail, no fill, lifecycle and foreground restoration. Check native logs, adapter status, latency, test mode and frame performance. Use official integration tooling.
5. Apply for relevant Meta Audience Network access and configure property/placement, payment/tax details and bidding partner if available to the owner. Meta bidding through AdMob requires compatible Android SDK/adapter and supported format, approvals and account eligibility. Follow current official instructions for both sides, not old waterfall tutorials. Do not assume country availability, approval or a payout date.
6. Add verified Meta adapter/dependency to matching SDK generation, enable mediation group/bidding configuration in AdMob, configure network-specific consent requirements, test network-specific test mode and inspect adapter initialization. Validate APK/AAB size, native library support and memory regression. If unavailable, retain AdMob only; core game unaffected.
7. Before live ads, owner verifies production IDs, SDK versions, privacy disclosures, app-ads.txt where applicable, verified developer website, store link and policy status. Activate only after release approval. Review invalid-traffic risks and country restrictions; never purchase low-quality/fake traffic or click own ads.
8. Test production readiness without clicking live ads. Monitor aggregate fill, eCPM, impression/session, reward completion and user exits; do not promise better revenue solely because Meta is integrated.

### 8.4 Purchases (optional later release gate)

Suggested direct products: one cosmetic set $1.99–3.99, premium collection $4.99, remove-interstitials $2.99–4.99 if that format exists. These are pricing hypotheses; show actual localized Google Play prices, not hardcoded currency conversions. No premium currency required at launch. Verify current supported Play Billing Library and plugin, correct digital goods policy, acknowledgments, pending transactions, ownership/restore and refunds. Native platform purchase dialog only. Prefer server-side verification for production entitlements; if no approved backend, defer IAP rather than claim a local-only system is tamper-proof. If implementing local non-consumable entitlements as a constrained design, document limitations, query platform ownership, reconcile on restore and handle revocation, and obtain explicit approval before release. Never embed service-account private keys. No M-Pesa/direct external payment for ordinary Play digital goods absent applicable verified program and policy. A purchase never directly grants from a UI click or debug signal.

### 8.5 Revenue model — scenarios, not forecasts

`monthly ad revenue (USD) ≈ DAU × sessions/player/day × eligible ad impressions/session × fill × eCPM / 1000 × 30` if impression estimate is pre-fill; if using actual served impressions, do not multiply by fill again. Use blended realized eCPM, not the highest individual country rate.

| Illustrative scenario | DAU | Served impressions per player per day | Blended eCPM | 30-day gross ad revenue |
|---|---:|---:|---:|---:|
| Small start | 100 | 1.2 | $1.00 | $3.60 |
| Modest traction | 1,000 | 1.5 | $2.00 | $90 |
| Strong traction | 10,000 | 2.0 | $3.00 | $1,800 |

Actual eCPM, opt-in, geography, season, fill, policy, demand and retention vary greatly. Revenue is gross illustrative, before taxes, expenses, deductions or currency conversion. Ads alone need meaningful retained usage; don't assume downloads translate into recurring income. Do not buy user acquisition until measured retention and lifetime value support it. Track payouts, fees and tax obligations separately with owner/accountant. Do not expose financial credentials in repo.

---

## 9. Godot architecture and repository structure

Choose a stable engine version compatible with device and Android ad plugin. GDScript typed resources and signals; use C# or native code only for measured bottlenecks or Android bridge need, not default. No external server required for launch. Git with clean `.gitignore`, exclude `.godot/`, local caches, export build outputs, credentials, keystores, passwords and personal tester info. Include project, resource UIDs when required, import settings, licenses and reproducible build instructions. Preserve existing repo layout if already functional; migrate gradually.

```
DEMOLITION_KING_MASTER_PLAN.md
STATUS.md
README.md
project.godot
export_presets.cfg                 # sanitized; no secrets
scenes/
  boot/  yard/  contracts/  machines/  destruction/  ui/  common/
scripts/
  core/  gameplay/  destruction/  machines/  economy/  persistence/
  services/  ui/  diagnostics/
resources/
  machines/  materials/  buildings/  contracts/  districts/  economy/  themes/
assets/
  models/  textures/  audio/  icons/  fonts/  vfx/
source_art/                        # source files or documented external source/LFS
addons/                            # reviewed plugins only
android/                           # only if custom Gradle build/bridge required
localization/
tests/
  unit/  integration/  fixtures/  device/  tools/
tools/
docs/
  ARCHITECTURE.md  DECISIONS.md  TESTING.md  ASSET_LICENSES.md
  PRIVACY_DATA_MAP.md  RELEASE_CHECKLIST.md  HANDOVER.md
```

### 9.1 Services and ownership

| Component | Responsibility | Must not do |
|---|---|---|
| `AppRoot` / `SceneRouter` | Boot, navigation, transitions, lifecycle | Award coins or mutate physics |
| `SaveService` | Versioned persistence, atomic transactions, backup/recovery | Own UI or rely on network |
| `CareerService` | Unlocks, best stars, rank, contract availability | Apply physics or directly grant ads |
| `EconomyService` | Validate/grant/spend transactions and inventory | Trust arbitrary client UI price |
| `SettingsService` | Local preferences, safe defaults | Reset progression unexpectedly |
| `ContractDirector` | State machine, attempt, objective and settlement | Implement machine-specific controls |
| `BuildingRoot` / `StructureGraph` | Intact modules, support state, dirty processing | Change money or scenes |
| `ImpactResolver` | Qualify/cap damage and material feedback | Depend on shop or ads |
| `DebrisManager` | Body budgets, pooling, lifecycle | Lose score-critical objective state |
| `MachineController` | Input actions, movement, tool interaction, recovery | Own save economy |
| `CameraRig` | Framing, safe orbit, effects | Alter physics outcome |
| `AdService` | Consent-aware provider abstraction and callbacks | Grant on dismissal or fake completion |
| `AudioService` | Bus levels, transitions, pooled SFX | Control contract settlement |
| `TelemetryService` | Optional privacy-conscious events, no-op offline | Block gameplay or collect unnecessary identifiers |

Only genuinely application-wide services are autoloads. Contract-scoped objects live in the contract scene; free them on exit. Prefer explicit dependency injection through scene setup or typed references; avoid massive global singleton and brittle `get_node` paths. Use signals for events and clear lifecycle subscription/disconnection. Keep expensive operations off per-frame UI code. Physics changes occur at safe physics steps; asynchronous SDK callbacks marshaled to main thread. Avoid thread access to scene tree unless engine documentation explicitly permits.

### 9.2 Data and event contracts

Use typed classes or resources. Representative payloads:

```
ImpactEvent { attempt_id, source_id, target_piece_id, contact_position,
              contact_normal, relative_speed, intensity, source_kind }
PieceDetached { attempt_id, piece_id, score_weight, reason }
ContractOutcome { attempt_id, contract_id, status, stars, destruction_pct,
                  cleanup_pct, protection_status, duration_ms, swings_used }
EconomyTransaction { transaction_id, kind, amount, item_id?, attempt_id?,
                     created_at, schema_version }
RewardOffer { offer_id, placement_id, attempt_id?, amount, expiry/session }
```

Signals include `attempt_started`, `piece_detached`, `objective_changed`, `attempt_finished`, `transaction_committed`, `ad_availability_changed` and `settings_changed`. Use unique IDs and bounded event queues. Save schema version and content version separate. Never use an elapsed timer as unique attempt ID. Use a sufficiently unique random ID or persisted counter/UUID strategy. Guard callbacks against stale attempts and scene destruction.

### 9.3 Save format and local persistence

Use `user://` with versioned JSON or Godot resource serialization (no unsafe executable object deserialization from untrusted data). Example logical JSON:

```json
{
  "schema_version": 1,
  "content_version": "1.0",
  "coins": 0,
  "xp": 0,
  "contracts": {"01": {"best_stars": 0, "cleared": false, "best_score": 0}},
  "machines": {"crane_basic": {"unlocked": true, "upgrade_levels": {}, "skin": "default"}},
  "owned_cosmetics": [],
  "settled_attempts": [],
  "claimed_reward_ids": [],
  "pending_reward_offers": [],
  "settings": {"music": 0.7, "sfx": 0.8, "haptics": true, "reduced_motion": false},
  "tutorial_flags": {},
  "local_challenge": {}
}
```

Implement validate → prepare transaction snapshot → write temporary file → flush/close → atomic replacement where supported → retain last-known-good backup → publish change signal. Verify real filesystem semantics on Android. If write fails, keep in-memory and disk consistency; show a clear retry/error, do not claim saved. Validate missing fields, bounds, IDs, negative values, invalid JSON, truncated file, future/old schema and migrations. Recovery from backup must be visible and must not silently overwrite valid future schema. Avoid unbounded journal: keep a bounded ledger for recent attempt/ad IDs with safe compaction and persisted session/sequence rules; never prune IDs still eligible for callbacks. Use a single serialized write queue. Persist on settlement, purchase, upgrade, setting changes (debounced) and lifecycle pause. Test abrupt process kill, disk full, duplicate callbacks, restart and version migration. Device-local save is not a security boundary; no unverified promise of anti-tamper. Offer local reset/export only with safe UX; cloud sync is later scope.

### 9.4 Build configuration and security

Debug, internal/test and production configurations: debug overlays and fake ads only in explicit test build; internal QA uses official test ad IDs and test mode; production excludes test grants and private logs. Package name candidate `com.nurheli.demolitionking` (verify available and owner approved before first Play registration; never change existing package casually). Maintain semantic human version and monotonically increasing Android version code. Set application name and icon; signing keys managed by owner with secure offline backup; no passwords in terminal transcript, repo or plan. Use approved Play App Signing, upload key and release signing strategy. Review permissions: only those necessary, no contacts, location, mic, broad storage or camera for basic game. Internet only for approved optional SDKs. Check dependency licenses, native libraries, exported Android components, network security and production logging. Do not collect hardware identifiers or sensitive information for analytics.

---

## 10. Performance, Android device quality and optimization

### 10.1 Targets (initial acceptance budgets; not measured yet)

| Metric | Low preset baseline | Higher tier |
|---|---|---|
| Target frame rate | Stable 30 FPS | 60 FPS when sustained |
| Frame time p95 | ≤33.3 ms target in representative gameplay | ≤16.7 ms target |
| Peak memory | Aim <450–600 MB on selected 3–4 GB device | Measure and tune |
| Cold start to usable menu | Aim <5 s on reference midrange; record low-end separately | Improve from measurement |
| Contract load | Aim <3 s typical, show honest progress if longer | As measured |
| Download size | Aim <100 MB first release, smaller if feasible | Review compressed AAB delivery |
| Dynamic debris | 24–40 active bodies starting budget | 48–100 only with profiling |
| Reliability | Zero known reproducible blockers; beta target ≥99% crash-free sessions with meaningful sample | Monitor ANR/crash dashboard |

Benchmark Godot Mobile vs Compatibility renderer before committing; start with Compatibility for widest low-end reach if visual requirements are met, compare Mobile on representative devices. Forward+ desktop results are not representative. Lock renderer strategy after physical test; if one renderer cannot meet visuals or hardware targets, explicitly choose supported device range or fallback and document it. Avoid requiring high-end Vulkan for simple arcade graphics without evidence.

### 10.2 Optimization playbook

- Physics: simplify colliders, reduce active bodies, use sleep and pools, cap per-frame work, stagger cascades, no unnecessary `contact_monitor` on every micro fragment. Measure physics step time separately from rendering.
- Rendering: shared materials, batching/MultiMesh for decor where appropriate, opaque surfaces, low overdraw, compressed textures, reduced resolution scale, limited shadow distance/resolution, culling and LOD. No excessive real-time lights or post-processing.
- Memory: lazy load district scenes/resources, release prior scene references, cap FX/audio pool, reuse materials, avoid runtime mesh duplication, test repeated 20+ level changes. Use loading transitions that do not freeze UI; prepare assets incrementally as engine allows.
- UI: update objective labels on signal, not every frame; pool long contract list if necessary; avoid rebuilding full control tree for one coin change. Touch input and physics remain responsive during effects.
- Thermal: run 20–30 minute sessions with consecutive demolition stress, record FPS, p95/p99, thermal state if accessible, memory, battery trend and crashes. Frame cap low-end. Reduce effect quality automatically only with transparent setting/fallback, not gameplay scoring.
- Do not solve performance by removing all collapse visuals. Preserve high-impact hero pieces, good audio, visible structural chain and dust silhouette; trim micro debris, shadows, resolution and nonessential background first.

### 10.3 Device matrix

Test at least: low-end Android 3–4 GB RAM with common GPU; midrange Android with different GPU; high-end reference (owner has used Samsung Galaxy S22, verify availability); small and tall displays with cutout; Android versions within claimed support; tablet if supported. Test airplane mode, slow/intermittent data, storage low, battery saver, rotation policy, screen lock, app background/restore, phone call/audio focus, ad return, OS Back, process death and locale. Use physical device, not emulator alone. Record model/OS/build/render preset, scene, sample duration, actual metrics and log location. Do not collect personal device identifiers in reports. If low-end hardware unavailable, mark acceptance pending and recruit testers rather than inventing numbers.

---

## 11. Testing and quality gates

### 11.1 Automated tests

Use a lightweight headless Godot test runner or vetted compatible GUT/GdUnit plugin (check license and engine version). Headless unit tests for pure logic, integration scene tests for interaction, physical-device tests for real performance and SDKs. Provide script/command for CI; verify exact executable path and engine flags. Example commands (adapt to installed binary):

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/run_all.gd
```

Do not add non-existent test scripts or claim these commands currently succeed. A test runner must return nonzero on failures and exit cleanly, with bounded waits and logs. Test content validator on every level/resource change. CI should validate import/parse, unit tests, content references and optionally debug export with safe credentials, not upload to Play. No production signing material in public CI. Track flaky physics tests explicitly rather than ignoring failures.

| Area | Essential test cases |
|---|---|
| State machine | Start twice, pause/resume, abort, timeout, settle cap, late callback, restart while resolving |
| Structure graph | Anchor reachability, alternate support, cycle without anchor, duplicate detach, cascade queue |
| Impacts | Cooldown, low speed, invalid target, repeated contacts, capped intensity, protected layer |
| Scoring | Weight sum, rounding, zero target invalid, protected object, cleanup zone dwell, stars monotonic |
| Economy | Duplicate settlement, insufficient funds, invalid item, atomic save, replay, first-clear once |
| Save | First boot, migration, truncated file, disk failure, process kill, backup, settings |
| Controls | Multi-touch ownership, focus loss, thumb release, left-hand mode, stuck recovery |
| UI | Safe area, large text, aspect ratio, modal Back, no inaccessible/offscreen controls |
| Ads | Consent denied, offline, no fill, early close, duplicate/reordered reward, failure, process death, resume |
| Purchases if enabled | Pending, success, duplicate, canceled, restore, refund, invalid product, offline |
| Performance | Worst cascade, prolonged play, repeated restarts, memory trend, background/foreground |

### 11.2 Manual playtest rubric

Ask testers to play first without explanation; observe: can they identify target, understand input, complete first job, read results, choose next contract and find upgrade? Rate satisfaction, fairness, control clarity, visual readability, sound, ad intrusiveness and willingness to replay. Record where players stopped and why, not just whether they said they liked it. A minimum of two independent people should validate representative contracts before launch; broader closed-test cohort recommended. Fix repeated confusing issues before adding content. Ensure paid/ad-free baseline progression test using airplane mode.

### 11.3 Release blockers

Any reproducible crash/ANR, save loss or double reward, impossible required contract, input lock, inability to play offline, incorrect ad grant, privacy/consent failure, live ad in debug, unsafe purchase flow, broken Back/resume, major accessibility issue, unsupported required device, unlicensed asset or misleading store claim blocks release. Ads/IAP may be feature-disabled to ship a polished offline game, only with owner approval and honest store disclosures. Do not ship the core game with fake services or hidden broken buttons.

---

## 12. Ordered implementation milestones and acceptance gates

No calendar promises. Advance only after gates pass; scope is deliberately staged to prevent an unfinished game full of menus and no satisfying destruction.

| ID | Deliverable | Gate / evidence |
|---|---|---|
| M0 | Audit existing repo; create project only if none; tooling, Git, Android debug export | Actual engine version, renderer candidate, physical APK boot, status and decisions recorded |
| M1 | Graybox crane, touch input, camera, one wall and contact | Player can aim/swing and detach real chunk on Android; no teleport or input lock |
| M2 | Hybrid graph, cascade, scoring and debris budgets | Support fixtures pass; 3 representative collapse sites; measured body/frame budget |
| M3 | Complete first contract loop, results/retry, tutorial, save | Offline first launch to result; duplicate settlement tests; 10 consecutive restarts |
| M4 | Five-contract vertical slice, representative original art, audio, garage and settings | Android playtest; readable controls; impact satisfaction; no major performance blocker |
| M5 | Excavator and bulldozer prototypes, fleet interface | Both have meaningful controllable verbs; each clears own test site on phone |
| M6 | Campaign authoring tools, 30 polished contracts, economy/unlocks/cosmetics | Validator pass; all required jobs verified free and offline; balanced replay and no impossible gate |
| M7 | Device optimization, accessibility, save/lifecycle and localization | Physical matrix, worst cascade, 20–30 min thermal run, regression gates |
| M8 | AdMob reward integration and consent; Meta optional mediation | Test mode on phone, callback/consent/SDK tests, no-fill/offline pass; owner production approval pending |
| M9 | Store-ready AAB, store assets, policy/data map, closed testing | Signed build verified, tester feedback, no known blocker, production access process |
| M10 | Approved staged production rollout and post-launch iteration | Owner authorizes release; monitor crashes, reviews, retention, ads; rollback/runbook ready |

**Optional purchases:** separate milestone after verified billing/entitlement design and owner approval; not a dependency of M0–M7. If external advertising approval is delayed, keep offline release candidate ready and do not activate broken or unapproved SDK paths. Meta is not a prerequisite for AdMob-only launch.

### 12.1 First coding-agent sprint (precise sequence)

- `DK-001` inspect repo, installed Godot/Blender/SDK and actual current project state. Create/update STATUS, README run steps, DECISIONS and baseline test notes. Report blockers before new dependencies. If no project, initialize versioned Godot project with sanitized export setup and approved location.
- `DK-002` build a single low-cost graybox site (ground plane, boundaries, simple modular wall, crane pivot/ball, camera and minimal debug HUD). Set collision layers and input map. Add actual desktop play controls. No polished art yet.
- `DK-003` implement typed crane control, pendulum prototype, collision/impact resolver, detach one piece and visible debris. Compare simple constrained body/joint vs assisted pendulum, select based on stability/feel. Add debug intensity and body counts.
- `DK-004` implement mobile touch ownership and responsive HUD; export APK using verified templates/SDK; install with owner-approved connected Android device and capture actual gameplay. Verify pause/Back/focus loss. Fix renderer/input issues.
- `DK-005` add small support graph and deterministic structural decision fixture; detach unsupported modules, enforce queue and body budgets; record worst collapse frame time and actual test output. Add retry with full cleanup.
- `DK-006` implement objective, state transitions and simple result/retry; add save settlement and idempotency unit tests. Play first contract with no internet. No ad SDK yet.
- `DK-007` add sound and limited dust/haptics; test response and tune. Obtain owner playtest feedback on feel before modeling detailed buildings/machines or expanding the campaign.

First sprint deliverable: a real installed Android debug APK with a playable crane, building collapse, target scoring and restart. Not a store-ready game. Prioritize M0–M3 and actual physical gameplay. No shop, full map, billing, ads, or second machine until first mechanic works.

### 12.2 STATUS.md starter format

```md
# Demolition King — current status
Last verified: YYYY-MM-DD / commit / build / agent
Current milestone: M0 (audit until evidence establishes otherwise)

## Environment
- Engine: UNVERIFIED
- Blender: UNVERIFIED
- Android SDK/JDK/export templates: UNVERIFIED
- Physical device and renderer: UNVERIFIED

## Milestones
| ID | State (NOT STARTED/IN PROGRESS/BLOCKED/PASS) | Evidence | Next action |
| M0 | NOT STARTED | none | Inspect repository and tools |

## Commands run and results
- Not run yet.

## Known defects / blockers
- Record actual evidence, severity and reproduction.

## Next single task
- DK-001 until repo inspection proves otherwise.
```

Add all milestone rows on initial setup. In `docs/HANDOVER.md`, record branch, last commit, modified paths, exact reproduction/commands, physical test status, design deviations, risks and next smallest coherent task. Keep owner informed; do not overstate progress.

---

## 13. Google Play publication, privacy and policy

The owner has reported verification of a personal Play developer account; confirm actual Play Console status and package identity before registering/uploading. No automatic publication. Current external rules can change; recheck live official documents and Console warnings immediately before release, including target SDK, Android App Bundle, native library compatibility (including applicable 16 KB memory-page support), Play Billing, ad policy and developer verification. Do not pin stale requirements just because a plan mentioned them.

### 13.1 Store preparation checklist

- Verify title/name availability and trademark risks; original icon, launch screen, screenshots, feature graphic, description, contact/support email, developer identity and privacy policy on owner-approved site. No real machinery brand use unless authorized.
- Android package ID approved, version code, application label, tested release signing and Play App Signing. Build signed AAB for Play (debug APK only for local testing); verify supported ABIs and native library checks for engine and all plugins. Target current API level and satisfy Console warnings at submission.
- Correct category (Game, Simulation/Arcade subject to listing fit), content rating questionnaire (non-graphic fictional destruction), actual target age groups and honest advertising declaration. Do not assume adult-only audience; visual style may attract younger players. Choose audience based on actual design and intended marketing; if children included or mixed audience, comply with applicable Families/age rules, certified ad SDKs and neutral age screen where required. Do not use personalized advertising to children or bypass restrictions. Defer ads if compliance cannot be confirmed.
- Data Safety form and privacy policy match the actual packaged SDKs, collected/shared data, purposes, retention, deletion and permissions; do not claim no collection if ads/analytics SDKs collect data. Document data map and SDK versions. Provide required consent/privacy options and respect opt-out. No login required; if future account creation added, implement required account/data deletion flow.
- App access instructions for review: all offline career features accessible without login; explain optional network/ad dependencies. Submit real gameplay screenshots, no fabricated graphics or unimplemented features. Review language localization and accessibility. Test content and final policy declarations before submission.

### 13.2 Closed testing and production access

For personal developer accounts created after 13 November 2023, the official Play requirement checked on 10 December 2026 states a closed test with at least 12 testers continuously opted in for at least 14 days before applying for production access. Confirm account applicability and current Console requirement; production access is not automatic. Recruit more than the minimum (e.g. 15–20) to allow dropouts, obtain consent for invitations and do not buy fake testers. Owner has an existing tester recruitment workflow; do not embed their emails in the repository. Use internal track first for smoke checks, then closed track; share opt-in link and request meaningful gameplay feedback, devices and bug reports. Continuous opt-in matters; address actual issues during testing. Answer production-access questions truthfully from recorded evidence. No false reviews, fake engagement or claims of testing not performed.

### 13.3 Store listing creative brief

- Icon: readable silhouette of original yellow wrecking-ball crane with a chunky breaking concrete block against deep charcoal/blue background; strong center composition, no tiny text, no fake award icon. Export current Play required size (verify; commonly 512×512).
- Feature graphic: original stylized construction diorama, crane foreground, collapsing fictional building, restrained DEMOLITION KING logo. Verify required size (commonly 1024×500). Do not show people, flames or real dangerous procedures.
- Screenshot sequence: 1 actual satisfying collapse, 2 machine variety, 3 precision objective, 4 bulldozer cleanup, 5 yard/customization, 6 campaign progression. Use actual device build capture; short legible captions optional, no invented gameplay.
- Short description candidate: “Swing, crush and clear! Master heavy machines and satisfying demolition jobs.”
- Long description direction: describe three actual machines, short jobs, offline career, realistic-feeling arcade physics, unlocks and optional ads as actually implemented. Do not claim every planned feature at launch. Avoid deceptive earnings, superlatives that cannot be verified or copied competitor names.
- Video: 10–20 second authentic mobile recording: immediate impact within first 2 seconds, visible collapse, quick replay of machine variety, final logo. No copyrighted music without commercial license. Localize store text when ready.

### 13.4 Release operations

Use internal → closed → approved production rollout (staged where available) with owner authorization. Record release build commit, AAB checksum, version, SDKs, feature flags, testing evidence and store declarations. Maintain rollback/halt procedure (typically pause rollout and ship corrected higher version; cannot assume downgrade of installed app), save migration compatibility and known issues. Provide support contact and triage template. Review Play vitals/crashes and ad policy status after rollout. No production secrets in issue reports. Keep a reproducible signed release process controlled by owner.

---

## 14. Analytics, launch growth and ongoing revenue improvement

Start with local QA counters and privacy-conscious aggregate reporting. Optional analytics SDK only after approval, consent/privacy audit and no recurring cost review. Prefer Play Console aggregate metrics and voluntary tester feedback initially. No analytics required for offline play. Do not send raw touch trajectories, unnecessary precise location, contact details or persistent identifiers. If tracking installed SDKs, document event purpose and retention. Never invent player metrics or submit fake engagement.

### 14.1 Minimal event design (only if permitted)

`first_launch`, `tutorial_start/complete`, `contract_start`, `contract_result` (ID, result, duration bucket, stars), `contract_retry`, `machine_unlock`, `upgrade_purchase` (earned coins only, not sensitive payment data), `reward_offer_shown/accepted/earned/failed`, `ad_impression` where supported, `settings_changed` (non-sensitive), `crash/performance_sample` via approved mechanism. No per-frame telemetry. Batch bounded and discard safely offline; never make networking block gameplay. Use aggregate SDK impressions and revenue as available; do not double-count event and provider metrics. Separate debug/test traffic.

### 14.2 Initial success hypotheses

| Measure | Initial product question / target |
|---|---|
| Tutorial completion | Aim ≥80% of measured first launches, investigate abandonment |
| First contract time | Most new players can finish within 2 minutes |
| D1 retention | Aim ≥25% in a meaningful cohort; improve gameplay if weak |
| D7 retention | Aim ≥8–12% as a hypothesis, not market guarantee |
| Contract retry | Are retries voluntary mastery or repeated frustrating failures? |
| Crash-free sessions | Aim ≥99% beta with adequate sample and no known severe blockers |
| Rewarded ad opt-in | Measure voluntary acceptance, reward success and exits; no forced target |
| Revenue | Actual served impressions, fill, blended eCPM, ARPDAU and net receipts |

Define denominator/cohort/time zone for each metric; small samples are noisy. No paid acquisition until actual retention, revenue and cost evidence. Calculate lifetime value from retained cohorts, not optimistic DAU assumptions. Prioritize fixes to tutorial, controls and early contract difficulty over raising ad load.

### 14.3 Organic launch plan

Record actual gameplay clips, post satisfying collapses and machine comparisons on studio social channels; test hooks and captions with consent where needed. Use short videos and honest store links; no spam, fake reviews or misleading claims. Invite real construction/physics game communities where allowed. Encourage reviews after successful sessions using approved Play in-app review flow if integrated; no reward for positive reviews, no filtering only happy users. Respond to bug reports, prioritize low-end device feedback and document changes. Later experiments: compare onboarding hint, reward presentation and level ordering through small ethical tests; preserve consent and avoid manipulative targeting. Keep updates independent from Turbo World and the other games.

### 14.4 Expansion backlog (only after core proven)

More districts, contract challenge variants, sandbox with a capped authored building library, optional machine attachments and yard customization, time trial/score sharing without public personal data, additional localization, enhanced original art and physics variations. Consider cloud backup or leaderboard only with explicit budget/security/privacy design. Reuse stable studio modules (settings, save transaction pattern, ad façade, privacy and UI components) for Untangle Master and Bridge Genius after this game has proven them; no shared framework rewrite before launch. Turbo World remains separate with different multiplayer needs.

---

## 15. Risk register and decisions to verify

| Risk | Mitigation / gate |
|---|---|
| Destruction feels fake | Real contacts, visible structural changes, physical playtest before content |
| Collapse tanks FPS | Hybrid graph, bounded bodies, pooled FX, stress fixture and device profiling |
| Machine controls frustrating | Landscape gesture validation, machine-specific controls, tutorial and sensitivity |
| Campaign repetitive | Distinct machine verbs, contract constraints, authored site variation, real playtests |
| Asset production too slow | Modular kit, reusable materials, first graybox, original low-poly art |
| Ad SDK incompatibility | Provider façade, verified plugin/adapter, test mode, AdMob-only fallback/offline |
| Ad approval or fill unavailable | Game remains playable; no revenue guarantee, defer activation |
| Monetization drives churn | Rewarded-first, natural breaks, strict frequency caps, no mandatory ads |
| Local save corruption | Atomic validated writes, backup, migrations, process-kill tests |
| Paid entitlement abuse | Defer billing until validated architecture and restore/refund support |
| Google Play rejection | Current policy check, age/data/ads disclosures, actual testing, no unsupported claims |
| Budget overrun | No paid infrastructure by default, stage gates, owner consent for spend |
| Agent loses continuity | Canonical plan, Git, status/handover and verified task gates |

Open production decisions include the final name and application ID, renderer and device support, launch age audience, exact art models and audio licenses, final level count if quality gates justify change, AdMob/Meta access, SDK/adapter/plugin versions, production ad frequency, paid purchase implementation, publication territories, store account and production access, and privacy/legal review. Current implementation and device verification are recorded in [STATUS.md](STATUS.md) and [TESTING.md](docs/TESTING.md).

---

## 16. Authoritative reference links and verification log

References are starting points; agents must check documentation against installed engine/version and live Play Console at implementation. Official Google pages for personal-account testing, Android rewarded ads/test ads and Meta bidding mediation were checked while authoring (10 December 2026). Other links are reference entry points for verification; exact SDK versions and plugin selection intentionally remain unpinned until a compatibility audit.

- Godot Android export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Godot 3D optimization: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html
- Godot `RigidBody3D`: https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html
- Godot physics troubleshooting: https://docs.godotengine.org/en/stable/tutorials/physics/troubleshooting_physics_issues.html
- Godot rendering methods: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
- Godot Android plugin documentation: https://docs.godotengine.org/en/stable/tutorials/platform/android/android_plugin.html
- Godot 3D asset import: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- AdMob Android overview: https://developers.google.com/admob/android/quick-start
- Rewarded ads: https://developers.google.com/admob/android/rewarded
- Test ads: https://developers.google.com/admob/android/test-ads
- Mediation: https://developers.google.com/admob/android/mediation
- Meta Audience Network bidding (legacy SDK guide): https://developers.google.com/admob/android/mediation/meta
- Meta Audience Network bidding (Next-Gen SDK guide): https://developers.google.com/admob/android/next-gen/mediation/meta
- UMP / privacy: https://developers.google.com/admob/android/privacy
- Play personal-account testing: https://support.google.com/googleplay/android-developer/answer/14151465
- Play test tracks: https://support.google.com/googleplay/android-developer/answer/9845334
- Play release rollout: https://support.google.com/googleplay/android-developer/answer/9859348
- Play target API: https://support.google.com/googleplay/android-developer/answer/11926878
- Android 16 KB page-size compatibility: https://developer.android.com/guide/practices/page-sizes
- Play Billing: https://developer.android.com/google/play/billing
- Play developer policy center: https://play.google.com/about/developer-content-policy/
- Android app signing: https://developer.android.com/studio/publish/app-signing

---

## 17. Handoff prompt — paste into any coding agent

> You are the lead engineer for Demolition King, an offline-first, premium-feeling 3D mobile arcade demolition game by Error302 Studios. Read `DEMOLITION_KING_MASTER_PLAN.md` in full. It is the canonical product and engineering specification. Inspect the actual local project, Git status, Godot/Blender/Android tools, STATUS.md, decisions, tests and last handover before editing. Do not restart from scratch or discard working functionality. Determine the first incomplete milestone and implement the next smallest coherent task. Prioritize real satisfying demolition physics, mobile touch controls, support graph, performance, scoring and the offline contract loop before menus, ads or monetization. Use GDScript, original modular Blender assets and approved free tools. No paid services or production releases without owner approval. Run actual tests and Android device builds where possible; never invent success. Document changes, commands, measured results, remaining blockers and next task in STATUS and HANDOVER, keeping this specification aligned with any approved decisions. Work toward the final release by passing every milestone gate, not by pretending the entire game is complete. If no project exists, begin DK-001/M0. If one exists, continue from the first verified incomplete milestone.

**END OF CANONICAL MASTER PLAN**

## Executed in 0.17.0

- Phase 1 (audit): the baseline is recorded in [STATUS.md](STATUS.md) and the new assessment.
- Phase 4 (startup and menu): done as described above. Studio splash, threaded load, animated 3D menu, five implemented destinations, hub wrappers, portrait and landscape layouts.
- Phases 2, 3, 5–10: still open. The physics defects listed in the reliability brief, the 80–120 sound library, the pooled VFX library, the premium pass on the first five contracts, device profiling and release preparation were not delivered in this build.

## 18. Physics, destruction and visual quality overhaul

The 2026-12-12 owner brief adds the following acceptance requirements to the existing milestones. Work in the current Godot project. Checkpoint verified work before a major change and preserve the 30 contracts, offline progression, saves, achievements and navigation. Use original or properly licensed assets and avoid paid or recurring dependencies.

| Priority | Implement | Acceptance evidence |
| --- | --- | --- |
| P0 · Crane physics | Audit actual missed contacts. Keep a rigid-body pendulum with CCD, correct shapes and layers, a continuous cable, bounded tension/energy loss, believable rebound, configurable mass/cable length and collision-driven force transfer. Compare built-in Jolt with the existing backend before changing the shipping configuration. | Repeat thin-wall, glancing, high-speed and simultaneous debris contacts at multiple cadences and solver/tick candidates. Check cable error, transfer, consistent routes and sustained Android cost. Never animate the active ball along a preset transform path. |
| P0 · Structural destruction | Use the existing support graph with authored foundations, columns, walls, beams, floors, roofs and breakable modular fracture pieces. Glass should shatter, timber splinter, brick crumble, concrete fracture with mass, and steel resist and bend. | Alternate support stays intact, loss of its last connection drops dependent pieces, material resistance changes the outcome, loose or escaped debris grants no repeat progress, and retry restores the site. |
| P0 · Controls | Refine momentum, rotation, hoist and swipe smoothing. Preserve gesture ownership for camera orbit/zoom. Add a left-handed layout, adjustable sensitivity, optional vibration and contextual teaching in both orientations. | Physical touch runs verify targeting, responsiveness, touch interruption, camera isolation and safe areas in both orientations. |
| P1 · Feedback | Route validated impacts into material audio variations, particles, bounded camera response and haptics. Use actual damage, score and combo events for feedback. Keep music, sound effects, shake and vibration independently adjustable. | Effects follow material, strength, position and direction. Use pooled budgets and distance/quality scaling for dust, brick chips, shards, splinters, sparks, ground impacts, airborne dust, hydraulic effects and celebrations. Optional slow motion belongs after completion. |
| P2 · Production quality | Build colorful, readable industrial environments with modular art. Polish the splash, menu, contract selection, garage/upgrades, Trophy Room, statistics, settings, pause, success and failure/retry. Keep authored objectives, mastery, chain and preservation scoring, personal records, XP and medals tied to verified outcomes. | Inspect real gameplay captures. Pass representative puzzle routes, mastery losses and repeat-settlement checks. Progression remains available offline. |
| P3 · Mobile release | Profile rigid-body and particle budgets, sleeping/retirement, collision proxies, instancing, compressed textures, distance/quality reduction and automatic presets. Validate signed Android exports and optional monetization. | Record before/after CPU and GPU frame times, memory, loading, thermal behavior and repeated retries. Aim for sustained 60 FPS on the S22 and a playable 30 FPS preset on low-end hardware. Ads are optional and never interrupt active demolition or gate earned completion. |

Evaluate [Godot’s built-in Jolt](https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html) and [Effekseer for Godot 4](https://github.com/effekseer/EffekseerForGodot4) against the installed Godot version, Android ARM64, the shipping Compatibility renderer and license notices. Verify the exported runtime before adopting a plugin. Native Godot particles are the supported fallback. Keep Terrain3D and Voxel Tools out of the dependency graph until a concrete gameplay feature requires them.

Record source and scene changes, test commands and raw results, dependency verdicts, an Android artifact when available, and the remaining device gates in `STATUS.md`, `docs/HANDOVER.md` and `docs/TESTING.md`.

- 0.17.1 adds an order-lock mechanic to Final Shift so the contract is not a second copy of the two-support pattern. The two-swing route and its three-star result stay intact.

- 0.17.2 measured the King's Contract approach against careless routes. The lane stays a guarantee line outside the fall path, and the briefing now states that instead of implying a second task.

### 18.1 Career navigation and mastery feedback

Show the next job in authored order with the first-clear range calculated by the same rules as settlement. After all contracts are cleared, offer replay selection. District totals count each contract’s best stars once. Missing stars includes unplayed and partially mastered jobs. Keep swing par visually separate from hard limits, show chain or timed mastery progress where applicable and retain the actual settlement rules. Settings and pause share gesture sensitivities. Verify short tablet screens alongside phone orientations.

## 19. Owner direction · playable game before campaign-wide polish

The December 12 vibrant art and AAA-inspired briefs refine the presentation targets in sections 17–18. Keep Error302 Studios as the current identity. Prioritize reliable core play and the remaining fleet and progression milestones before the broad art pass. Keep the crane routes, existing saves and earned rewards working. Preserve offline play. Never represent a 90-star save as release readiness.

First Swing is the benchmark for later visual rollout. Capture the same mobile views before and after. Build a colorful miniature place with warm sun, soft contact shadows, subtle reflections, beveled architecture, rich paint, a readable skyline and neutral negative space. Residential gardens and houses, commercial shopfronts and signage, and industrial container yards and factories need distinct silhouettes. Give targets, protected props, restricted lanes and salvage distinct symbols, shapes or patterns in addition to color. Use mobile presets and measure the cost. Retain the official logo, idle machinery and a prominent career action. Keep celebrations proportional to real accomplishments.

| Palette | Colors |
| --- | --- |
| Brand | Machinery #FFC107, impact #FF852B, charcoal #202B38, warm white #FFF5DF |
| Environment | Sky #54BDF5, grass #70C94B, sand #F3CF95, terracotta #E87960 |
| Progression | Achievement #FFD700, success #35D98B, XP #46A5FF, rare #A66CFF |

Before visual sign-off score machinery, gestures, physics, puzzles, environment, sound, HUD, navigation, rewards, progression, optimization and overall polish separately from 0–10 with evidence. Aim for 9+, leaving untested dimensions open. Review first impressions, color balance, hierarchy, accessibility, frame pacing, real-device recordings, headphone and phone speaker mixes. Require a five-contract review before applying the benchmark broadly. Verify licenses and record provenance before integrating external assets. Keep optional modes hidden until playable.
