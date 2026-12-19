# Demolition King current status

## 2026-12-19 · Polish pass: contrast, bugs, orchard art, TNT

Godot 4.7.2 desktop source 0.23.0. Visual polish plus real fixes found while reviewing the built screens. All 25 standard fixtures and loop seams pass.

**Bugs fixed**
- `first_swing.gd` did not parse: a `func _flash_impact` was nested inside `_score_feedback`, which broke the whole gameplay script. Moved to a top-level function.
- The uncommitted slow-motion sting set `Engine.time_scale = 0.4` on completion and never restored it, leaving the game in permanent slow motion and failing `first_swing_smoke`. Removed; the result sheet already has its own camera showcase.
- Main menu: the featured contract card was hidden unless the save had an error (`_featured.visible = not _save.error.is_empty()`), and the XP readout was overwritten with the contract title. Both corrected.
- `career_board.gd` / `first_swing.gd` carried double-encoded UTF-8 (en dashes, middle dots, ellipsis) that rendered as mojibake in the contracts list. Repaired.
- `district_road.gd` overlapped its stop thumbnails when a district had more than nine contracts (Commercial has 11). Stops now scale to fit the row.
- TNT: the charge button stayed visible under the pause sheet and the result panel, and the aim ghost stayed on screen while paused. Both now hide with the live HUD (`tests/tnt_smoke.gd`, 17 checks).

**Colour**
- UI chrome moved from near-black charcoal (`#202B38`) to deep navy (`#1B3A5C`) with sky rims (`#7FB8E0`), matching the bright low-poly world. Applied to the theme, foundry button frames, main menu panels, career board surfaces, trophy cards, result sheet and HUD plate.
- Contrast re-checked for every text token against the new fill: warm white 10.7:1, gold 8.2:1, muted slate 5.7:1, mint 7.0:1. No token drops below 4.5:1.
- `docs/UI_DESIGN_SYSTEM.md` token table updated.

**Evidence**: `build/polish/` (menu wide + portrait, contracts, garage, store, trophies, settings, career road, briefing, gameplay, result).

## 2026-12-14 Â· Foundry yard and interface

Godot 4.7.2 desktop source 0.23.0 (33). New Blender yard, workshop, shared street faÃ§ades, illustrated navigation, updated hub screens and inspectable fleet. The S22 was left alone. No APK or release claim for this pass. See [portrait](docs/screenshots/foundry/foundry-main_menu.png), [landscape](docs/screenshots/foundry/wide-main_menu.png), [garage](docs/screenshots/foundry/foundry-garage.png) and [First Swing](docs/screenshots/foundry/foundry-first.png). All 24 standard fixtures and loop seams passed during development. Final targeted reruns are recorded in TESTING.md.

Historical checkpoints follow.

## 0.23.0 excavator fleet expansion and impact feel

The excavator now has proven bucket routes on 19 of 30 contracts (was 2): Cedar House, Timber Shed, Keep the Gate, Old Garden Wall, Service Lane, Salvage Bay, Loading Dock, Factory Gatehouse, Sorting Yard, Stack Yard and Deadline Depot clear in one aimed stroke; Brick Duplex, Corner Row, Courtyard House, Warehouse Row and Concrete Office take east root, drive left, lowered west root; Three Swings takes west, center, east feet inside its limit. Each route is asserted in `tests/excavator_smoke.gd` (69 checks) through the real spec gate, preferences and XP unlock â€” not a manual equip. Excluded on evidence: Small Storefront, Machinery Annex, Workshop Strip, Glass Annex and Split-Level Store (bucket passes over raised hangers or stops short), Twin Towers (proven route damages the protected cabinet), and Narrow Service Lane (settled rubble fouls the lane and the bucket cannot clear it). Crane routes are unchanged.

Impact feel now has a pure tier function (`ImpactEffects.tier_for`, asserted by `tests/juice_tiers_smoke.gd`): medium detachments (strength â‰¥0.25) pulse the haptic they previously missed, shake stays â‰¥0.55 with a 250 ms restart interval, and the major-collapse pulse bypasses the haptic cooldown. Callouts were re-tiered (PERFECT HIT once per swing, COMBO at 3/5/8/12/17/25 only, new MASSIVE IMPACT, brace hint once per pin at lower priority, banner title punch gated by reduced motion), TOTAL COLLAPSE and CLEAN DEMOLITION appear in the results details, the swipe gesture leaves a fading afterimage, touch controls gained persistent DRIVE/SWING/HEIGHT labels, scar meshes are cached, the sound pool steals the oldest voice for near-maximum impacts, and debris landings coalesce per material surface. Briefing font floors rose (body â‰¥16, controls â‰¥18) with a landscape widening rescue before clipping; narrow portrait keeps the previous smallest sizes. The store preview no longer hides on short panels, and the boot column respects the display safe area. No physics or scoring changes.

The career gains the King's Mark: per contract, `mark_percent` demolition (100 everywhere except First Swing's authored 25), nothing protected damaged or breached, inside par â€” checked by the pure `ContractRules.remaster_met` predicate at settlement, stored per contract, shown on contract rows, in the briefing, and as a fourth results evaluation row. It pays no coins or XP. All 30 baseline crane routes earn it (asserted in the campaign fixture). Lifetime Record Book counters (full clears seeded from 100% records, perfect hits, marks) and two medals (Full House, King's Mark) ride on save schema v4, which migrates v3 saves in place without touching wallet, bests or inventory.

Today's Job adds the offline daily ritual: one deterministic contract (from cleared sites) plus one modifier (full clear, clean hands, inside par, beat the clock, big chain) per effective date, worth +60 coins once per date inside the normal settlement. A monotonic highest-date guard makes clock rollback harmless and forward jumps earn at most one bonus per date; missed days cost nothing and there is no streak counter. The menu card opens that contract's briefing directly (with the modifier and bonus shown), and the results sheet notes the bonus when paid. The menu diorama yard now grows with the career: district banner at 30 stars, site sign at 60, parked dozer and excavator silhouettes at 90, and a gold capstone per 10 King's Marks.

Free Demolition is implemented as a stakes-free sandbox: pick any site from the contracts board and play the crane with no clock, swing limits, failures or settlement â€” attempts never begin, so coins, XP, bests and the issued counter provably cannot move (asserted in `tests/sandbox_smoke.gd`). The HUD shows live demolition percentage and swing count; pause offers Reset site and Exit free play. Crane-only for now; excavator/dozer sandbox and a target-% toggle are deferred.

The sound library grew from 43 to 70 generated files (27 new, all synthesized by `source_art/build_sound_library.py` with the existing seeded recipes): brick hit/break pairs (brick no longer aliases to stone audio), a collapse-rumble bed under major and chain collapses, engine start/shutdown cues bracketing each attempt, turret slew tied to yaw rate, reverse beeps, a dedicated blade-scrape sound for the dozer, glass landing shards, a UI back click, and three achievement stings on the banner priorities. Eight unused legacy WAVs were retired (72 files on disk). Existing files are byte-identical under the fingerprint check; `juice_tiers_smoke` now asserts all 26 groups exist and route to the right buses.

An accessibility pass raised touch-target floors across the board (briefing Start 84â€“110cu by tier, board buttons 110cu, HUD Pause/Career 110cu, pause sheet 96cu, settings controls 92â€“110cu, district-road stops 100cu), gave protected props a universal non-color marker (dark cap + white diagonal bands, in game and preview), patterned the recovery zone with a bordered slab, enlarged and outlined the DRIVE/SWING/HEIGHT labels with bigger thumb/hoist knobs, mirrored the HUD cluster and pause sheet in left-handed mode, extended large-HUD scaling to the coach and pause notice, merged the Daily bonus into the earnings line at the smallest briefing tier instead of hiding it, replaced the vibration toggle with Off/Low/Standard intensity, added camera-shake and reduce-motion toggles to the pause sheet, and unified the safe-area guard at 60% with boot re-inset on resize.

Lighting is now one canonical setup across menu, briefing preview and live sites (sun âˆ’54/âˆ’30Â°, #FFE6BD at 0.83, bias 0.04, 24 m shadows; ambient #FFF0D6 at 0.55; the First Swing benchmark sky promoted into the shared `daylight_sky.tres`, its site-only replacement deleted), and the UI gold token is unified at #EAB83F (theme accent, workshop badge, one legacy ink literal). Evidence captures live in `build/wo01/`. Stack Yard gained its first site-specific backdrop (`source_art/build_early_industrial.py`: stacked containers, gantry crane, spur rails behind the tower's fall band; 1,212 tris / 7 materials, no colliders) wired as the contract's `scenery`, verified by the full campaign (37/37, chain 36) and captures in `build/wo03/`.

The main menu was rebuilt to the premium brief (Phase 3): top-left coin/XP pills, circular-masked hero logo top-center, rank bar with the operator badge, featured-contract panel, gold primary action, Daily Job as a thumbnail card (real per-contract renders in `assets/ui/thumbnails/`), and illustrated navigation cards â€” all buttons now use the Phase 2 `GameButton` component (press squash + confirm sound, no double-play) with the secondary theme variation. The boot screen gained a rotating gameplay tip and a Retry action if the menu load fails. Verified on the S22 (install + launch + screenshot) and by menu_flow (54 checks); the logo mask and enlarged free-demolition icon reuse proven patterns but were not re-captured because the handset returned to active use. The full standard suite passes (24 fixtures plus loop seams). See [test evidence](docs/TESTING.md).

Contracts and Settings joined the premium pass (Phase 4): the contracts browser now shows illustrated district cards built from real contract renders, a district completion bar, thumbnail rows with stars, spec-derived difficulty and real coin/XP ranges; Settings is sectioned and its Music/SFX volume sliders drive the actual audio buses (with a test sound). The Briefing gained per-objective star tints, real restriction chips, a best-record line and GameButton back/Begin actions. Both pages keep every existing filter, pager and fixture label. Verified by menu_flow (54 checks), display (16 checks), framing (66 checks) and the full standard suite (24 fixtures plus loop seams). See [test evidence](docs/TESTING.md).

The remaining hub screens followed (Phase 5): the Garage is a showroom with Machinery/Skins/Upgrades sub-tabs, real machine cards (site counts and Ready/XP lock states) and every existing equipment toggle; the Trophy Room has a featured trophy, completion count, tier filters, two-column medal cards with progress and a detail page; the Career page has a rank card, stat tiles, district roads, Today's Job and a milestones panel. Verified by menu_flow (54 checks) and the full standard suite. See [test evidence](docs/TESTING.md).

The HUD and pause sheet joined the pass (Phase 6): compact objective plate, Rajdhani limits with one real protection/crate/approach status line, and a pause sheet with a Resume action and gold title. Store and Settings completed the feasible Phase 7 items: Store section rules, and a Settings General block with the version, a local-only data statement and a Reset settings action. Free Demolition's dedicated selection screen and localization remain deferred (documented in SCREEN_SPECIFICATIONS). Verified by display (16 checks), menu_flow (54 checks) and the full standard suite. See [test evidence](docs/TESTING.md).

Free Demolition got its own selection page (status plate with exit, finish preview, machine cards with real site counts, district filter and thumbnail site rows) and the first localization seam (`scripts/ui/localization.gd`, documented in `docs/LOCALIZATION.md`). `sandbox_smoke` now runs 18 checks. See [test evidence](docs/TESTING.md).

A visual-audit pass followed the six reference images, then a second fix pass after the owner's on-device capture: hub tabs are a single equal-width row (no orphaned Store tab), all 30 contract thumbnails were regenerated as clean renders without HUD overlays and are framed at a fixed landscape aspect, district cards show real representatives with site/star counts, the logo ships with a transparent background (no white disk), the garage preview is an indoor workshop scene, career-road stops are framed contract renders, settings toggles sit on cards, touch controls are larger and raised, and live sites gained collider-free perimeter dressing. Verified by desktop recaptures and the standard fixtures; on-device visual acceptance remains the owner's call. See [test evidence](docs/TESTING.md).

## 0.23.0 S22 install checkpoint

The S22 (Android 15, USB) received 0.23.0 in place: `adb install -r` Success, versionCode 33, versionName 0.23.0, targetSdk 36, minSdk 24. Cold launch 746 ms; menu screenshot in `build/s22-023/`. The career survived untouched â€” revision 164, 7,418 coins, winch Tier 2, 6535 XP, 30 records and 30 bests (90/90 stars) â€” and launch added no attempt or reward. The device was warm (battery ~41â€“45 Â°C, thermal status 3), so this was an install-and-launch checkpoint only: no gameplay, no audio/haptic review, no profiling. Gameplay verification of 0.23.0 (King's Mark flow, Daily job, Free Demolition, yard tiers, protected markers) and the audio mix remain open on device, waiting for a cooler battery. See [HANDOVER](docs/HANDOVER.md) and [TESTING](docs/TESTING.md).

## PC playtest checkpoint

Run **Play Demolition King.cmd** on this PC. Choose **Play as guest**, then **Start career**. The guest has a persistent local career and separate settings. Switching back or relaunching opens the owner's career. The owner chose to retain Tier 2. No refund or new purchase.

The menu now uses the moving miniature yard, a circular logo badge, a gold play action and illustrated navigation. First Swing shows a directional drag guide with a still version for reduced motion. Results emphasize the stars and verified objectives. Desktop mouse input uses the same gesture handling as touch. Keyboard controls remain available.

The standard suite passed 19 fixtures, including all 30 free three-star routes, plus audio seams. Desktop Stack Yard clears passed on Low and Medium. The PC launcher disables VSync and retains the preset frame limit. Medium measured 60.08 FPS across ten collapse windows, with a 149.41 ms first-run spike. See [test evidence](docs/TESTING.md). The S22 never reached a cool baseline before disconnecting. Device testing is paused at the owner's request.


| ID | State | Evidence / gate |
|---|---|---|
| M0 | PASS | Audit, Git initialization, signed debug export and physical boot on Galaxy S22 verified. |
| M1 | PASS | Galaxy S22 aim, height, physical strike, Back, reset, two-finger ownership and interrupted charge verified. Five desktop trials per pendulum completed. |
| M2 | PASS | Desktop fixtures and the S22 three-site profile passed. The bridge stayed up on one support. Stack Yard released 37/37 with a 24-body peak and a drained queue. Across four collapse windows, p95 was 11.27â€“12.31 ms and the worst observed frame was 18.54 ms. |
| M3 | PASS | The offline APK passed swipe-to-result, replay, next contract, abort, cold relaunch and ten consecutive retries on the S22. One first clear earned 220 coins, a distinct replay earned 64, and duplicate taps and restarts left the saved 284-coin balance unchanged. |
| M4 | IN PROGRESS | Direct swipes, two-finger camera ownership, animated tracks, event-driven audio, the landscape-first HUD and cinematic awards are integrated. The S22 Industrial routes passed in Portrait. The wider device matrix and hands-on audio mix review remain open. |
| M5 | PASS | Both opt-in machines cleared two sites each on S22 in Portrait with three stars. See the fleet checkpoint below. |
| M6 | IN PROGRESS | All 30 jobs verified with free machinery on desktop. Both finales previously cleared on S22. Offline store, upgrades, power-up, skin and district map integrated. Tier 2 retained by owner choice. Excavator routes proven on 19/30 contracts (0.23.0). Pacing and player balance checks remain open. |
| M7 | IN PROGRESS | Graphics presets, frame limits, accessible HUD and focus-loss regression integrated. Physical collapse profiling, thermal run, device matrix and localization remain open. |
| M8 | IN PROGRESS | Offline result bonus service and transaction tests. No active ads. Native provider and consent remain open. |
| M9 | NOT STARTED | Release AAB, store assets and testing tracks. |
| M10 | NOT STARTED | Approved staged release. |

Godot 4.7.2 and Blender 5.3.0 are installed. Debug export used matching templates cached locally, JDK 21 and the installed Android SDK. Commands and limitations are recorded in [TESTING.md](docs/TESTING.md).

The 0.6.0 build uses a CCD rigid-body pendulum and keeps queued structural pieces solid. Desktop fixture runs at 20, 30 and 60 rendered FPS each registered 120/120 maximum-speed impacts with zero pass-through samples and 27 mm peak cable error. Desktop M2 and gesture smoke tests passed. This fixture used 40 mm, 200 mm and 750 mm static box targets on intact or queued layers.

The Galaxy S22 upgraded from v1 with 904 coins and all three existing best-star ratings. One real First Swing clear awarded 64 coins and 40 XP, persisted 968 coins and 320 XP, and unlocked the Bronze First Contract and Silver Clean Demolition medals. Force-stop and restart preserved the settled receipt. Stack Yard then collapsed 37/37 pieces on one strike, showed Major Collapse and Gold Chain Reaction, and reached 1,032 coins and 360 XP. The settlement unlocked the Foundry Gold finish. Loading Bay finished in two physical strikes, earned its first three-star result and unlocked Platinum Site Master. That run left the device save with 1,116 coins, 400 XP and three-star bests on all three sites. The debug APK declares vibration permission and can complete and save without network access.

The next physics gate is extended [collision and feedback coverage](docs/PHYSICS_RELIABILITY.md) under sustained mobile play, more approach angles, and a hands-on check of the mix.

The five-contract build loads site geometry, material resistance, support links and objectives from Godot resources. The content validator passed. The base crane earned three stars on all five jobs: First Swing 2/8 in one swing, Cedar House 7/7 in one, Loading Bay 13/13 in two, Stack Yard 37/37 in one, and Service Lane 3/3 in one with the cabinet intact. The baseline unlocked development of jobs 06 and 07. Jobs 08â€“30 remain in the district backlog.

The 0.7.1 build follows the phoneâ€™s orientation by default and offers Portrait and Landscape in Career settings. The Galaxy S22 displayed both live briefing layouts and completed the five-contract touch playtest with three stars on every job. Going through all five briefings left the existing save intact and advanced it through normal settlements. See [the five-contract test results](docs/TESTING.md).

The 0.8.0 desktop campaign clears all seven with the base crane. Old Garden Wall completed 5/5 modules in one swing, and Salvage Bay recovered its crate with 3/3 releases in one swing. The authored timer expired without paying and paused without consuming time. A raised physical strike damaged the crate and paid nothing. Moving debris recorded 360/360 contacts and momentum transfers across the three render cadences.

On the Galaxy S22, 0.8.0 installed over the existing save. Catalog paging exposed both new jobs. Touch play earned three stars in Old Garden Wall and Salvage Bay. A raised hit on a Salvage Bay replay returned zero stars and left the wallet and XP unchanged. Android rotation preferences were restored.

Build 0.9.0 adds Timber Shed, Keep the Gate, Brick Duplex, Corner Row, Small Storefront and Courtyard House. The base-crane regression earned three stars on all thirteen contracts. The new jobs require low or raised strikes, protected objects, alternate supports, a timed reposition or a protected structural chain. Warehouse Row was the next planned Commercial job.

The signed 0.9.0 build is installed on the Galaxy S22. All six new jobs were exercised at 1080 Ã— 2340 with the saved Portrait setting. Timber Shed, Keep the Gate and Small Storefront saved three-star results. The S22 attempts on Brick Duplex, Corner Row and Courtyard House did not complete the second strike. Improving and retesting the mobile repositioning path remains open.

The 0.10.0 APK adds held joystick drive, pull-and-release swing, independent hoist input and a full-screen 3D briefing. Brick Duplex, Corner Row and Courtyard House have original static Blender details. The desktop portrait-control fixture cleared all three in two swings with measured left travel of 1.42 m.

The final 0.10.0 APK is installed on the S22. Brick Duplex, Corner Row and Courtyard House all earned three stars in two swings at 1080 Ã— 2340. The phone measured 1.39 m of left joystick travel and held its position on release. The full-screen preview orbited before any attempt was issued. The saved Portrait and feedback settings remained intact. The Residential campaign now has three-star S22 results for all of its authored jobs across the recorded playtests.

Jobs 14â€“16 add Warehouse Row, Clear the Drive and Loading Dock. All three cleared at three stars in the desktop portrait-control regression. Warehouse Row released all 14 pieces with a 12-piece chain. Clear the Drive settled with the painted lane clear. Loading Dock recovered the freight crate within its 30-second deadline.

On the signed 0.11.0 APK, Warehouse Row, Clear the Drive and Loading Dock each earned three stars at 1080 Ã— 2340 in the saved Portrait mode. That Galaxy S22 playtest left the career at 4,232 coins and 3,160 XP.

Jobs 17â€“19 add Concrete Office, Three Swings and Glass Annex. The base crane earned three stars on all nineteen contracts in the desktop campaign test. Concrete Office dropped 10/10 modules in two swings. Three Swings dropped 9/9 in three. Glass Annex dropped 7/7 in one raised strike and preserved the entrance. The next authored slot is Narrow Service Lane.

On the signed 0.12.0 APK, all three new contracts saved three-star bests at 1080 Ã— 2340 in the player's Portrait mode. The Galaxy S22 career reached 19 perfect contracts, 4,936 coins and 3,780 XP. The device check preserved the orientation and feedback settings.

Jobs 20â€“22 finish Commercial with Narrow Service Lane, Split-Level Store and Deadline Depot. Narrow Service Lane verifies the marked strip is usable after both barricades come down. Split-Level Store combines positioning with a change in ball height. Deadline Depot adds a 26-second job clock and an eight-second mastery target. The next authored slot is Factory Gatehouse.

On the signed 0.13.0 APK, the desktop campaign passed at three stars on all 22 contracts. Narrow Service Lane, Split-Level Store and Deadline Depot each saved a three-star best in the S22's saved Portrait mode. A Deadline Depot timeout paid zero and preserved the best. The career reached 22 perfect contracts, 5,660 coins and 4,420 XP.

Jobs 23â€“25 add Factory Gatehouse, Sorting Yard and Machinery Annex. The S22 saved three stars for each in Portrait, with one gatehouse strike, one sorting-bin recovery swing and two swings for the annex. The visual pass adds a grounded streetscape, responsive launcher and progression screens, an interactive garage, a compact gameplay HUD and a cinematic results sheet. The next authored contract is Twin Towers.

Both landscape directions were verified at 2340 Ã— 1080 on the S22. The pinch moved the camera and left swing and release counts at zero. Reverse-landscape Stack Yard collapsed all 37 pieces and measured 13.90 ms p95 frame time across its 4.33-second collapse window. It reached the existing 24-body cap, released no more than four pieces per tick, retired all 37 and recorded zero escapes. The handset's original portrait selection was restored through the in-game settings.

The final signed 0.14.0 APK cold-launched on the Galaxy S22 in the restored 1080 Ã— 2340 Portrait layout. The saved career held 25 perfect contracts, 6,448 coins and 5,100 XP. The launch added no attempt or reward.

Build 0.15.0 adds Twin Towers, Workshop Strip and Clear Access. A real-time desktop campaign run earned three stars on all 28 contracts. The new touch paths also passed in Portrait and Landscape desktop fixtures. First Swing, Cedar House and Loading Bay have updated Blender scenery and visual details on existing breakable modules. The authoring diff preserved all original scoring, support, material and collision fields on those sites.

The revised signed 0.15.0 APK is installed on the Galaxy S22. The wider Twin Towers briefing shows both tower crowns. Twin Towers, Workshop Strip and Clear Access earned three stars in both Portrait and Landscape in two, one and two swings respectively. Twin Towers released and retired all 28 pieces, with no escapes and p95 frame times of 12.41 ms in Portrait and 13.26 ms in Landscape.

The in-place update preserved the existing career. After the six playtests, the save held 28 perfect contracts, 7,300 coins and 5,820 XP. A cold launch verified the original Portrait preference and the saved career. Final Shift is the next contract to author.

Build 0.16.0 completes the campaign with Final Shift and King's Contract. Final Shift is a 30-second Industrial job: the concrete forge foot holds the charging gantry at normal height and the raised steel hanger holds it on the left. A normal strike, a left drive, a short upward hoist drag and a second strike drop an 18-module stack in a 16-piece chain. King's Contract is a 38-second clearance job: two crown abutments hold the crown span, the release chain drops 13 modules, and the marked ceremonial approach on the left must be free of settled rubble. Both jobs use the existing ContractSpec resources, support graph, debris budget, objective events, career, achievements and save path.

The real-time desktop campaign now clears all 30 contracts at three stars, including the earlier 28. The portrait and landscape desktop control fixtures pass both new routes in two swings. The content validator accepts 30 resources. First Swing, structure graph, M2 sites, contract field failures, gesture and M3 save fixtures pass. The new finale fixture covers a three-swing two-star clear, a timed failure, a first 220-coin mastery, one duplicate settlement with no extra pay and a 56-coin distinct replay.

Blender 5.3 generated `final_shift.glb`, `kings_contract.glb` and two facade skins from `source_art/build_final_shift.py`. Scenery is static and adds no physics bodies. Frame times for the new sites were measured on desktop only. The S22 has not run Final Shift or King's Contract yet, so the device gate for M6 stays open.

## 0.17.0 startup and menu pass

Build 0.17.0 replaces the direct-to-contract start with a studio splash, a threaded load of the menu and an animated main menu. `project.godot` now starts at `scenes/boot/boot.tscn`. The old `scenes/contracts/dispatch.tscn` still opens the career board on request.

The menu is a real 3D diorama: the shared street, an authored site backdrop, the crawler crane with a slow turret sway and a hanging ball on a live cable, drifting camera, sky environment and slow dust. It shows the player rank, coins and the next contract, and it offers Continue career (Start career for a new save), Contracts, Machinery garage, Trophy room and Settings. Free Demolition is not offered because it is not implemented. The layout is a bottom sheet in portrait and a left panel in landscape, with a 1080 Ã— 1600 and 1920 Ã— 1080 reference canvas and Android safe-area clamping.

Navigation uses five hub scenes that inherit the dispatch scene with an `open_view` value. Closing a hub returns to the menu. Continue career opens the next uncleared briefing.

The visual pass adds a CC0 Poly Haven sky, a CC0 ambientCG concrete ground material with triplanar mapping, and Barlow display and body fonts in the shared theme. The sky and the textured ground are applied to every contract scene and to the 3D preview.

Not done in this build: the 80â€“120 sound library and audio bus mix, the pooled VFX library, the premium pass on the first five contracts, device profiling and release preparation. The S22 has not run this build. Recommended scores are in [the assessment](docs/ASSESSMENT.md).

## 0.17.1 Final Shift order lock

Final Shift no longer repeats the low-support plus raised-support shape on its own. The steel `ChargingHanger` is now braced by the concrete `ForgeFoot`: while the foot stands, a direct hit on the hanger is spent but deals no damage and releases nothing. When the foot falls, the brace opens with a metal cue and the hanger can be knocked out.

The tested two-swing route is unchanged. A normal strike drops the foot, the 72-tick left drive and the 0.25 hoist line up the freed hanger, and the second strike still releases 18/18 modules in a 16-piece chain for three stars. A new fixture proves the gate: the hanger first costs one swing, `brace_blocks` is at least one, the hanger keeps its target layer and nothing detaches.

The braced modules are declared per contract with `braced = [{"id": ..., "requires": ...}]` on the contract resource. Other 29 contracts leave the list empty, so their tests and routes are unchanged. The brace is drawn as a thin steel strut between the two modules and the HUD replaces its hint with the lock rule while the pin stands.

## 0.17.2 King's Contract approach check

The marked approach was tested as a possible gate. Seven route variants ran on the real site and stopped after the debris settled: the authored two-swing route, an extra swing 1.4 s after the second, a third swing after driving left, a third swing after driving forward, a third swing after driving into the pile, a lower second strike, a wide left drive, a reversed strike order and a first strike on the span.

Every variant that cleared the job left the approach lane empty. The extra swings recorded no new direct contact, so they never reached the settled rubble. A grid search over 1.6 Ã— 1.2 m zones from x âˆ’3.6 to 0.8 and z âˆ’2.6 to 2.6 found no zone that the authored route keeps clear while a careless route fouls it by two or more modules.

The lane therefore cannot be an honest puzzle gate without changing the collapse, which would put the tested route at risk. It stays out of the fall path, and the briefing now says so: the span is cut to fall into the yard, away from the approach. The briefing no longer says "reopen the approach", the mastery line is only the two-swing, sixteen-second finish with the foundation stone intact, and the HUD objective reads "Keep the marked approach clear of rubble".

The lane moved to `Rect2(-3.55, 0.45, 2.05, 1.70)`, clear of the crane and further from the debris field. The finale fixture now measures the gap from settled debris to the lane and fails below 0.5 m. The authored route measures 0.87 m.

## 0.17.3 isolated test careers

Scene fixtures no longer share the player's career save. `ContractSave.override_path` lets a fixture point the save at its own random `user://test-<name>-<id>` file before it loads a scene, and `ContractSave.fixture_path()` and `ContractSave.remove_files()` create and clean up that file. The game itself still uses `user://career` when no override is set.

The campaign and finale fixtures pass after the change. The campaign clears all 30 contracts at three stars, and the finale fixture reports 0 failures. Two scene fixtures were also run at the same time as a direct check: First Swing passed 13 checks and the M2 sites fixture passed 7 checks, with both processes exiting 0. No `test-...` save files remained after those runs.

## 0.17.5 finale review and studio branding

The splash and main menu now identify Error302 Studios. The menu seats the existing logo in an inset plate, gives the primary career action its own row and uses a two-column layout for secondary destinations. The briefing has stronger text contrast and wider framing for tall structures. Desktop captures cover both orientations.

Continue career now opens the first uncleared contract after any successful clear. King's Contract reserves four of the 24 debris slots for loose rubble and waits for those pieces to settle outside the approach. Desktop tests verified both two-swing finale routes and a blocked approach with all 15 scored modules detached. Install and profile the review build on the S22 to close the physical-device gate.

## 0.17.7 physics and impact pass

The ownerâ€™s overhaul is part of the master plan. The pendulum now selects the strongest closing contact when one collider reports multiple points in a physics tick. The existing Godot Physics backend stays at 60 Hz. Jolt passed the desktop contact and structural budget tests and missed four three-star campaign routes. Godot Physics passed all 30.

The left-handed option mirrors joystick, swipe and hoist zones and keeps the existing camera gesture ownership. Impact feedback uses native pooled dust, chips, splinters, shards and sparks, with a distinct burst and rubble sound for major cascades. Music, sound effects, camera shake and vibration have separate settings. Older settings retain their master audio and orientation values.

The next physical-device gate is the revised campaign finale, both handedness settings and sustained collapse profiling on the S22. The broader machine, environment and device matrix milestones remain open.

## 0.17.8 career UI and live objectives

The main menu shows the next authored contract, its actual first-clear range, rank progress and the full crane. Completed careers open replay selection. Contracts now shows district star totals and a Missing stars filter. Settings and pause share sensitivity values. The active HUD tracks swings against par, time limits, chain targets and timed mastery where applicable.

All 14 standard Godot fixtures and the audio loop check passed locally, including 30 three-star routes, 66 briefing layouts and 42 menu checks. Signed ARM64 debug build 26 is ready. No device was listed on the S22 ADB server. M4 and M6 remain open pending physical testing. See docs/TESTING.md for caveats.

## 0.17.9 S22 destruction pass

Installed code 27 in place after 0.17.8. The 0.15.0 career survived both updates. Verified 90/90 saved stars, cold launch, Stack Yard and two-swing three-star clears on both finales in Portrait and Landscape. Restored Portrait. Peak frame times remain above target. Finish the fleet before the broad visual pass.

## 0.21.0 display and lifecycle checkpoint

S22 update verified in Portrait. Automatic and Low were exercised in settings and the menu. Restored Automatic, preset frame cap and normal HUD. All 18 desktop fixtures and the audio loop test passed. Desktop Low and Medium runs each cleared 37/37 Stack Yard pieces with three stars and no more than 24 active bodies. No sustained FPS claim.

**Wallet decision resolved. Keep Tier 2.** The 0.20.0 phone test was authorized for the 250-coin Tier 1 only. Two separate purchases appeared during the test. Current revision 164 has Tier 2 and 7,418 coins. Revision 163 has Tier 1 and 8,018 coins. Both retain 6,535 XP and the same bests and receipt. No rollback or refund has been applied. Read docs/HANDOVER.md before device runs. The 0.21.0 store isolates completed purchases on a receipt and rejects callbacks without a matching active quote.

## 0.20.0 earned upgrades and Sun Valley (historical)

The new Store accepts earned coins only. Every item is permanent. The Garage can disable handling bonuses, Extra shift and Coastal Works. The original free fleet remains available. The first winch tier costs 250 coins. Clearing every job once for one star earns 4,800 coins against 4,500 for all eight purchases. This is a simulated balance check. Playtesting still matters.

The Career screen now links all 30 jobs through three district roads with actual stars. The menu, loading screen and theme use brighter colors. A shared Blender landscape adds hills, pitched-roof houses, a water tower, gardens and roads without collision bodies. Current desktop captures live under build/m6. This is a shared environment pass. Individual facades and district art still need polish.

17 desktop fixtures and audio seams passed during development. The expanded store test passed 139 checks after correcting a preview callback during rapid navigation. The 0.20.0 APK is signed. The S22 disconnected before installation. See docs/HANDOVER.md for device steps.

## 0.19.0 fleet checkpoint

The Garage unlocks the bulldozer at 650 XP. Clear the Drive and Clear Access offer optional blade cleanup with physical rubble, steering, lift, protection and pass objectives. The crane remains available on all 30 sites. The full desktop suite passed all 16 fixtures and the loop check, including the 30/30 three-star crane campaign and 22 bulldozer checks.

S22 USB update retained the 90-star career and Portrait setting. In Portrait the bulldozer parked 3/3 and 4/4 pieces in one pass each. The excavator cleared First Swing in one reach and Loading Bay in two. All four replays earned three stars. The wallet moved from 8,012 to 8,268 coins and XP from 6,375 to 6,535. Left bulldozer enabled and excavator off.

The dozer runs measured 19.64 and 20.06 ms p95. Sustained 60 FPS remains open. Next verify landscape fleet controls, interrupted input, recovery and balance. See docs/TESTING.md for evidence.

## 0.18.0 fleet integration (historical)

Garage selection unlocks for 180 earned XP. The crawler excavator reuses drive, camera, tracks, height rail and the existing swing budget. Its two-link arm sweeps a bucket through the actual physics world. Compatible contracts use the same stars, wallet, XP and receipts as the crane. Selection survives restart. The other 28 sites retain the crane. Navigation controls stay outside the scrolling list. Equipment and rank announcements can now follow a medal.

All 15 desktop fixtures and the audio loop check passed. The latest signed Android build is ready for device validation. The previous ADB endpoint disconnected after 0.17.9 testing. Device verification was pending at this checkpoint. The owner prioritizes remaining gameplay over campaign-wide polish.

