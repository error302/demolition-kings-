# Handover

The project is connected to the owner’s GitHub repository at `origin`. The canonical design lives in the master plan.

## 2026-12-13 · 0.23.0 excavator fleet and impact feel

Desktop source is 0.23.0 (33). The S22 remains on 0.21.0 (31) and device testing stays paused by the owner; this build is desktop-verified only. Do not uninstall or downgrade the phone career when it returns.

`allows_excavator = true` was added to 17 contract resources, each proven by a fixture route through the real gate (`spec.allows_excavator` + 180 XP + Garage preference) in `tests/excavator_smoke.gd`: 11 one-stroke clears (Cedar House, Timber Shed, Keep the Gate, Old Garden Wall, Service Lane, Salvage Bay, Loading Dock, Factory Gatehouse, Sorting Yard, Stack Yard, Deadline Depot), 5 two-root clears (Brick Duplex, Corner Row, Courtyard House, Warehouse Row, Concrete Office — east root at spawn height, drive left 72 ticks, lowered west root), and Three Swings (low west foot after driving left, center foot, drive right 100 ticks, east foot at default height). Aimed strokes compute sideways relative to current turret yaw (`desired - crane._yaw`); absolute aim overshoots after a previous stroke. Excluded after probing: Small Storefront, Machinery Annex, Workshop Strip, Glass Annex, Split-Level Store (bucket geometry cannot cleanly reach the raised root), Twin Towers (only proven route damages the protected cabinet), Narrow Service Lane (rubble settles in the lane; the bucket sweep excludes settled DEBRIS-layer pieces, so it cannot be cleared). The excavator fixture's crane-fallback check now uses Workshop Strip since Stack Yard equips the arm. Briefing and attempt already key off the spec flag (`career_board.gd`, `first_swing.gd`), so no code changed for the routes.

Impact tiers are now a pure static function (`ImpactEffects.tier_for` in `scripts/gameplay/impact_effects.gd`); `play()` consumes it. Boundaries: fragments ≥0.14, haptic ≥0.25 (12–31 ms lerp), shake ≥0.55 with a 250 ms restart interval, break audio >0.72. `major_collapse(point, surface)` layers the surface break sound under the rubble rumble (pass the piece surface from `_score_feedback`) and its 40 ms pulse bypasses the 125 ms haptic cooldown. `SoundLibrary.play_at` steals the oldest voice at strength ≥0.9 instead of dropping the sound. `target_wall.gd` coalesces landings per surface (strongest per surface, one emission per 85 ms) and caches scar meshes by quantized size/surface/point/normal/amount (clears at 256 entries). Callouts in `_score_feedback`: PERFECT HIT once per swing (priority 1), MASSIVE IMPACT at strength ≥0.85 with cascade <4 (2), COMBO only at 3/5/8/12/17/25 (3), CHAIN REACTION (4), MAJOR COLLAPSE (5); brace hint is priority 1 and once per pin (`_brace_shown`). TOTAL COLLAPSE and CLEAN DEMOLITION are results-detail prefixes in `_show_result`, not banners. `medal_banner.gd` punches the title scale (TRANS_BACK) unless reduced motion. `touch_controls.gd` keeps a 180 ms fading afterimage of a committed swipe (120 ms static when reduced, cleared by `clear_touches`) and draws persistent DRIVE, SWING and HEIGHT labels.

Verified on desktop after the edits: `juice_tiers_smoke` 15/15, `excavator_smoke` 69/69, campaign 30/30 three-star, CCD 120/120, `first_swing_smoke` 13/13, `menu_flow_smoke` 54/54, content validator 1,445 checks. The standard runner counts were updated (excavator 69, juice 15 added). A scar-cache type-inference parse error briefly broke `target_wall.gd` during development; the campaign fixture spun on Nil errors and was killed — `dominant` is now explicitly typed `float`.

Legibility follow-ups in the same build: `contract_briefing.gd` tiers now floor body text at 16–18pt (was 13–15) with a landscape panel-widening rescue in `_position_details` before the clip guard; narrow portrait (<480 wide) tiers 3–4 keep the previous sizes because Final Shift's long text provably fits only there. The King's Mark line in the briefing hides at tier 4. `career_board.gd` `_fit_store_preview` always shows the preview scaled to panel height (was hidden at ≤1560). `boot.gd` insets its column by the display safe area when one is reported (≥60% guard, desktop unchanged).

King's Mark and Record Book (schema v4): `ContractSpec.mark_percent` (default 100; First Swing authored 25). `ContractRules.remaster_met(spec, facts)` requires progress ≥ mark_percent, `clean` (no protected damage, no restricted breach, no salvage damage — composed in `first_swing.gd` at settle), and 1..par swings. `Progress.settle` stores `mark` per record (sticky), counts distinct full clears (progress 100 crossing), perfect hits (`precise` fact), and total marks; two medals were added (Full House/platinum on full_clears 30, King's Mark/legendary on marks 30). `ContractSave.VERSION` is now 4: `open()` migrates <4 in place, resetting inventory only for <3 (the old blanket reset would have wiped v3 purchases) and calling `_fill_v4` to seed full clears from 100% records while leaving marks unfilled. `_valid` requires the new counters only at version ≥4, accepts an optional bool `mark` per record, and checks inventory/spent at version ≥3 so un-migrated v3 slots still validate. Settlement facts gained `clean` and `precise`; the receipt gains `mark`. UI: mark suffix on contract rows, Mark line in the briefing, fourth evaluation row in `contract_result.gd` (hidden unless the caller passes four rows), career-record counters. The campaign fixture now also asserts every baseline route earns the Mark — 30/30 pass with only First Swing's authored exception. `mark_smoke.gd` covers the predicate, settlement, duplicate immunity and v3 migration (30 checks); m3's medal scenario settles all 30 contracts clean (45 checks). Economy's stacked-hoist check moved from Old Garden Wall to Final Shift because Old Garden Wall now equips the excavator. Full standard suite: 21 fixtures + loop seams PASS. Audio mix and haptic feel remain device-blocked.

Today's Job and the evolving yard (same 0.23.0 build): `scripts/gameplay/daily_job.gd` is a pure picker — `pick(date, eligible)` hashes the effective date over eligible (site, modifier) pairs; clock requires `mastery_seconds > 0`, chain requires `chain_goal > 0`. `evaluate(profile, best, contract_id, stars, facts)` runs inside `ContractSave.settle` (before the receipt is built, using pre-settlement bests for eligibility) and adds a +60 `daily_bonus` to coins and the receipt in the same commit; duplicates return early so it cannot re-pay. `profile.daily = {last, highest, count}`: highest only advances, last/count move only on a met modifier for the picked contract — rollback re-earns nothing, a forward jump earns once for the new effective date. No streak is stored or shown. `_fill_v4` now also refills a missing daily dict, `open()` normalizes v≥2 careers through `_fill_v4`, and `_valid` type-checks daily when present at v4. Fixtures may inject the calendar via `DailyJob.today_override`. The menu gains a Daily job button (hidden until something is cleared; `assets/ui/menu/daily.svg`, imported) that sets `DailyJob.pending_site` before opening the briefing hub, where `first_swing.gd` consumes it in place of next-uncleared. The briefing shows the modifier + bonus line through `career_board.gd` → `contract_briefing.present(..., daily_text)` (hidden at tier 4 like the Mark line), and `_show_result` appends the bonus to the details. Settlement facts gained `elapsed` for the clock modifier. The yard lives in `menu_world.gd`: `yard_tier(stars)` 0–3 (30/60/90) toggles banner/sign/fleet, `mark_steps(marks)` toggles up to three gold capstones; `main_menu._refresh` calls `set_yard` with summed best stars and profile marks. `daily_smoke` (21) and `yard_smoke` (17) cover the picker, modifiers, bonus-once/rollback/forward behavior, migration refill, tiers and prop visibility; the menu-flow destination list gained "Daily job". Full standard suite: 23 fixtures + loop seams PASS.

Free Demolition (same 0.23.0 build): `ContractSave.sandbox` is a session static set by the menu's Free demolition button (new `assets/ui/menu/free.svg`) and cleared when the main menu next becomes root. In sandbox, `_begin_attempt` starts the attempt with a fake id and never calls `begin()`; equipment branches are guarded off (crane only); the physics tick advances elapsed only and never finishes; `_update_readout` takes a sandbox branch (live % + swings, no state transition); `_record_swing` no longer sets `block_swing` at the limit; `_show_result`/`_next_site` return immediately; pause relabels Retry→Reset site and End attempt→Exit free play (which clears the flag and returns to the menu). The contracts board emits `site_chosen` directly in sandbox (`Play free` row buttons), so hub → site → play is the whole flow. `sandbox_smoke` proves real demolition, no resolution past limits, reset survival, and byte-level career invariance (coins/XP/bests/issued across Stack Yard, reset and Cedar House limit abuse); the menu-flow destination list gained Free demolition. Full standard suite: 24 fixtures + loop seams PASS.

Audio expansion (Slice B, same 0.23.0 build): `build_sound_library.py` gained brick materials/breaks via the existing tables plus collapse rumble ×3, engine start/shutdown (procedural sweeps), slew ×3, blade scrape ×3, reverse beep ×3, glass land ×3, ui_back, and achievement perfect/chain/major stings (23 + 6 brick = 27 new files; 70 lib files total). `sound_library.gd` groups gained all of them; `bus_for` routes ach→Achievement, bla/rev→Machinery. Wiring: `impact_effects.play` dropped the brick→stone alias (brick_hit/brick_break now real; indirect glass landings use glass_land), `scrape()` uses blade_scrape, `major_collapse` layers collapse_rumble, new `rumble()`/`engine_start()`/`engine_shutdown()` helpers. `first_swing` plays engine start on attempt begin (sandbox included) and shutdown on result/exit, and rumbles once at the chain latch. `crane.gd` feeds yaw-rate slew and reverse state into `machinery_audio.motion(track, reel, delta, slew, reverse)` (dozer path passes turn/reverse too; defaults keep other callers). `medal_banner` plays a sting per priority band when no emblem is shown. The eight unreferenced legacy WAVs (ball_impact, concrete_break, *_contact ×4, cable_winch, crawler_tracks) were deleted. Loop seams and fingerprints pass with zero drift on pre-existing files (regenerated `tests/sound_fingerprints.txt` only adds rows). `juice_tiers_smoke` covers group existence and bus routing (47 checks). Mix levels remain provisional until the Slice-C device listening session.

Accessibility pass (same build, from the 0.23 re-audit): `Graybox.mark_protected` (dark cap + two white diagonal bands, no shadows) is applied in `target_wall._add_protected` and mirrored in `site_preview` for protected ids; `Graybox.mark_recovery` replaces both flat recovery slabs with a bordered slab. Target floors: `_button` 110, `_option` 110, `_choice` pick 104 tall, orientation picker 92, pager 96, contract-row inspect 110, store review 200×110, results Skip 120×88 and buttons 112, bonus 110, menu profile switch 112, HUD Pause/Career 110, pause-sheet buttons 96 with new Camera shake / Reduce motion toggles (synced in `_set_paused`, saved immediately; shake-off clears live motion), district-road stops 100×100 with rescaled art. Briefing tiers: Start heights [110,96,88,80,64], Back heights [96,84,76,72,72]; tier 4 compensates with separation 0 and tutorial 14 so Final Shift fits 640×360 (214 needed vs 245 available, verified by probe + framing); narrow-portrait legacy sizes retained except Start 56/48. At tier 4 the Daily line merges into the earnings label instead of hiding. HUD cluster and pause sheet mirror to the left in left-handed mode; large-HUD now also scales coach (29→34) and pause notice (25→30); safe-area guard unified at 60% and boot re-applies insets on viewport resize (`_apply_safe_insets`). Touch labels are 27px outlined at higher alpha, DRIVE clamped inside its area, thumb knob Ø88/104 and hoist knob Ø52/64. Vibration is now Off/Low/Standard (`haptic_intensity`, legacy bool migrated on load, Low scales pulses ×0.55). `m2_sites_smoke` gained protected-marker checks (87). Keyboard camera/variable-power parity remains deferred.

WO-01 lighting unification (same build): canonical = the shipped live-site setup. `daylight_sky.tres` now carries the benchmark palette (top #54BDF5, horizon #CFEEFF, ground horizon #FFF5DF, ground bottom #F3CF95, sun_angle 22, curve 0.24); `first_swing.tscn` sun energy is 0.83 with bias 0.04 (the runtime override and the site-only sky swap in `first_swing.gd` are deleted; `_apply_benchmark_look` keeps only the yard dress boxes). `menu_world` sun: (−54,−30,0), #FFE6BD, 0.83, 24 m, ambient #FFF0D6/0.55; `site_preview` sun matches and gains explicit shadows (UPDATE_ONCE keeps the cost one-time); both no longer set `REFLECTION_SOURCE_DISABLED`, inheriting the live default (BG) so all three read the same. WO-02: theme accent (4 values) → #EAB83F (0.917647, 0.721569, 0.247059), `workshop_badge` GOLD → #eab83f, `first_swing` ink fossil #151b22 → #182129. Display-gold derivatives (#f2d08a/#ffda65/#ffd479) and world/FX tints stay as documented environment-layer colors. Captures: `build/wo01/{stack_game,stack_brief,stack_brief_tall,first_game,kings_game}.png`. Verify visually on the next device pass; framing/menus/fixtures all green.

## 2026-12-13 · 0.23.0 S22 install checkpoint

The owner reconnected the S22 (SM-S901U, Android 15) via USB (R5CT62RY8LJ). Battery was 88% but warm: ~41–42 °C and Android thermal status 3 before install, climbing to 44.8 °C by the end of the checkpoint. A short, low-heat pass was run deliberately: export → in-place install → cold launch → career verification. No touch injection, no gameplay, no soak.

- Export needed the project-local sandbox (`APPDATA=$PWD\.godot\audit-roaming`, `LOCALAPPDATA=$PWD\.godot\audit-local`) — the global profile has no templates/JDK. Editor settings there point at the Android SDK and the local JDK 21 toolchain.
- `build/demolition-king-0.23.0.apk`, SHA-256 `6EAA58B196348625331807878A07C530FBEA9AB2B91F1EFE38018286BE8B62A5`, 36.1 MB, installed with `adb install -r` (Success). `dumpsys package` confirms versionCode 33, versionName 0.23.0, **targetSdk 36**, minSdk 24.
- Cold launch `am start -W`: Status ok, TotalTime 746 ms. Menu screenshot: `build/s22-023/menu-launch.png`.
- Career preserved exactly: revision 164 (7,418 coins, winch Tier 2, spent 850), 6535 XP, 30 records, 30 bests (90/90 stars), issued 98. Launch added no attempt or reward (revisions unchanged). The save is still schema v3 on disk — it migrates to v4 (marks/daily/full-clears counters) on the next settlement, per design. Raw copies: `build/s22_career{0,1}.json` (local only; do not commit private backup files).
- Deliberately NOT done this session (thermal gate): replay routes, new-feature touch verification (Daily job, Free Demolition, yard tiers, protected markers, haptic intensity), audio mix, collapse profiling, thermal soak. Those need a cooler device (≤ ~35 °C battery and thermal status ≤ 2). Next device session should first verify the King's Mark flow (replay Stack Yard, check the Mark on the result sheet and the fourth evaluation row) and the menu yard/banner tiers at 90 stars.

## 2026-12-13 · 0.22.0 PC playtest

Work on PC only until the owner makes the handset available again. Android reported thermal status 3 and battery 42.0 °C before the profiling app ran. A separate DK Thermal QA package was installed but the device disconnected during cooldown. Neither 20-minute phone run started. Do not reset or downgrade the phone career. The owner expressly retained the Tier 2 winch and 7,418 coins. No further purchases.

Use Play Demolition King.cmd on the development PC. Guest mode starts a separate career and uses separate settings files. It is a convenience for playtesting with another person, not an access control. A cold start selects the owner. Ask the first tester to find and clear First Swing without coaching, observe the first drag and whether they can explain their stars, then let them find Cedar House. Record genuine feedback before changing difficulty.

Medium with desktop VSync disabled averaged 60.08 FPS across 10 collapse windows. The first window peaked at 149.41 ms, the next nine at 23.89 ms or less. Profile first-use loading before broad visual changes. Do not apply the PC launcher flag to Android without measuring.

M7 remains open for hardware, sustained timing, accessibility and localization. See TESTING.md for the desktop runs. M8 has a disabled offline service and transaction tests. Nothing requests consent, loads a network SDK or shows an ad. Next implement verified Android consent and a test-only bridge after compatibility checks, including activity lifecycle, sound, callback retention and failure handling. Keep the offline route available. No live IDs or SDK approval.

## 2026-12-13 · 0.21.0 installed on S22

Supersedes the prior purchase instructions. Do not buy any more upgrades. The 0.20.0 store opened with 8,268 coins, 6,535 XP and 30 perfect contracts. The owner approved Tier 1 only. During the touch test the wallet advanced through both tiers. The source of the second confirmation is unverified. After the in-place update, career.0.json held revision 163 (8,018 coins, spent 250, winch 1) and career.1.json held revision 164 (7,418 coins, spent 850, winch 2). Other career data, issued ID 98, bests and receipt matched. Both versions decode to schema 3. The signed 0.21.0 launch showed 7,418 coins.

Owner subsequently chose to keep Tier 2. Leave both slots intact and never commit the private backup.

Build build/demolition-king-0.21.0.apk (31) SHA-256 F6614C93CCA2EDB8C4E28B96BA006C53694F6AB1A8414CA6792BD6E553350303. Installed with adb install -r. Settings restored to Portrait, Automatic, By graphics, normal HUD. Next compare Stack Yard on both presets, record physical frame windows, then run the M7 device and thermal matrix. See TESTING.md. Desktop M7 checks use isolated saves.

## Historical 0.20.0 economy and environment

The current signed debug build is build/demolition-king-0.20.0.apk (code 30, SHA-256 0E382E8713FFD9C5CC644C122E81F10D84B2496390CA0F0C33DEFE30399EEF60). The S22 was absent from ADB on 5037 and 5039. Last wireless endpoint timed out. Install with adb install -r when it returns. Do not uninstall or downgrade after the version 3 save is written.

Verify the 0.19.0 baseline of 90 stars, 6,535 XP, 8,268 coins, Portrait, dozer enabled and excavator off. The owner explicitly approved buying only the first Quick winch tier for 250 in-game coins. Verify tier and wallet first. If already purchased, do not buy again. Otherwise open Store, review, cancel, review again, confirm once and expect 8,018 coins before any further rewards. Cold restart and check tier 1, XP, stars and settings. Test hoist, district navigation, blade and collapse frame pacing in the new valley. Restore Portrait. No live purchase has been made in this checkpoint.

scripts/gameplay/workshop.gd defines prices and effects. Save.purchase reopens the latest generation, validates the quoted tier, XP and wallet, then commits inventory and debit together. Versions 1 and 2 migrate on read and write on the next transaction. The spent field accounts for purchases since the immutable last reward receipt. Settlement resets it. Do not infer current coins from a duplicate receipt. The Garage applies preferences to the next attempt. Extra shift changes only the primary deadline. Mastery, physical impulses and scoring remain unchanged.

The shared environment is built with Blender 5.3 via source_art/build_sun_valley.py. Reimport with the matching Godot 4.7.2 before exporting. See TESTING.md for simulations and visual evidence. Next work includes distinct district landmarks, usability testing on both orientations and profiling. Preserve all crane and alternate fleet routes.

## 2026-12-13 · 0.19.0 installed fleet checkpoint

Supersedes the 0.18.0 installation instructions. Godot 4.7.2 exported build/demolition-king-0.19.0.apk (code 29, SHA-256 13E3B52A33FA4937EC10A95DCFE16CA444091BB97E34B770A6555459AAF9B8F3). Verified the signature, installed over the old debug app with install -r and confirmed versionName. USB appeared alternately on ADB ports 5037 and 5039. Check devices -l first. Never uninstall to update.

The S22 is in Portrait, bulldozer on, excavator off. Garage choices are independent, XP-gated and take effect on the next attempt. The 650 XP dozer uses the same receipt, stars and record as each crane job. The legacy swings field counts forward passes here. Replay pays normally, and re-submitting the same attempt pays nothing.

Use the joystick to steer and drive. Reverse and pivot are free. The rail raises the blade and world drags orbit. On Clear the Drive hold forward with the blade down. On Clear Access pivot left about 18 degrees before pushing. Wait for every piece to settle in the chevron bay. A protected contact costs mastery. Replay if rubble leaves the site.

ContractSpec declares collection_bay, push_targets, dozer_heading_degrees and dozer_hint. The crane controller stows the ball and drives the tracked chassis. scripts/machines/bulldozer.gd checks prospective hull and blade contacts, articulates the links and pushes physics bodies. TargetWall uses the existing support graph, keeps detached pieces mobile and checks centers inside the bay, full bounds outside the lane and 0.6 seconds of low motion before retiring the pile. Use small sites below the 24-body budget. The independent Blender exports and source are listed in ASSET_LICENSES.md.

Both machines passed their Portrait S22 clears. See TESTING.md. Next verify landscape, cancellation, save after cold restart, and real player recovery of off-axis pieces. Profile before adding shader cost. Keep the 30 baseline routes intact. M6 economy balancing remains open.

## Implementation

- `project.godot` and `export_presets.cfg` configure orientation, the Compatibility renderer, input, collision layers and debug export.
- `scenes/contracts/first_swing.tscn` owns the site, wall, crane, camera, lighting and HUD.
- `scripts/machines/crane.gd` applies bounded swipe momentum, drive, slew and cable adjustment using the CCD rigid body in `pendulum_ball.gd`. Its custom integrator maintains cable length and limits input acceleration. `scripts/ui/touch_controls.gd` commits single-finger swipes on release and quarantines a camera sequence until every finger lifts.
- `assets/contracts/*.tres` author scored pieces, geometry, resistance, supports, objective text and mastery. `contract_catalog.gd` registers stable IDs and onboarding order. Preserve the existing IDs when changing titles or moving jobs. `target_wall.gd` qualifies hits, scores unique weighted releases and drains unsupported panels bottom-first. `structure_graph.gd` finds disconnected pieces through anchor reachability. `debris_budget.gd` retires settled bodies and removes escaped rubble.
- `scripts/gameplay/impact_effects.gd` pools dust and positional crack/thud audio, and warms the dust render path on site entry. `collapse_metrics.gd` logs bounded debug profiling windows after qualified strikes.
- `source_art/crawler_crane.blend` and the generator feed three lightweight visual GLBs. The preferred logo is in `assets/branding/`.
- `tests/first_swing_smoke.gd` drives the main scene through contact, collapse and reset. `tests/m2_sites_smoke.gd` covers the bridge and tower budget. `tests/device/profile_m2_s22.ps1` replays real swipes for device profiling. See [TESTING.md](TESTING.md).
- `scripts/gameplay/contract_attempt.gd` owns attempt phases and waits for the collapse queue. `contract_rules.gd` owns stable IDs, thresholds, swing pars and reward rules. `contract_save.gd` writes checksummed, versioned career snapshots in alternating slots under `user://`.
- `scripts/ui/contract_result.gd` presents saved results, replay, retry and the next contract. Tweens stage three original star slots and the coin and XP counters. A reusable sparkle emitter and original ascending cues run from the committed receipt. `medal_banner.gd` uses AnimationPlayer for the shared light sweep.
- Read the owner's [gameplay and audio brief](GAMEPLAY_DIRECTION.md). `camera_gestures.gd` smooths bounded orbit and zoom. `gesture_settings.gd` keeps sensitivities in a separate local config.

- `career_progress.gd` derives operator ranks and equipment unlocks and supplies medal definitions. `contract_save.gd` migrates v1 on open and commits career progress, personal bests and reward receipts together. Existing stars seed 40 XP each. Existing medal criteria are recognized on the next paid clear and dated at recognition.
- `career_board.gd` shows Contracts, Trophy Room and Career in a safe-area modal. `reward_preferences.gd` persists audio, vibration and reduced motion separately. Precision Hoist increases cable-height response, and Foundry Gold equips the new finish when entering a site.
- F8 in debug builds toggles ball speed, mass, rope error, active debris and physics time. `tests/pendulum_ccd_smoke.gd` runs repeated maximum-speed intact/queued contacts independently of save and reward logic.

## Remaining

M2 passed on 2026-12-11. First Swing released 2/8 on the baseline strike. Loading Bay reached 1/13 with the deck still supported, then 13/13 when the second support fell. Stack Yard queued at the 24-body cap and released and retired all 37 pieces. The M2 profile runner targets the 0.3.0 baseline because 0.4.0 opens a result after the objective settles.

M3 passed on the 0.4.0 portrait build. Its first clear and replay left 284 saved QA coins, which persisted through force-stop, relaunch and ten consecutive retries. The M3 procedure is in [TESTING.md](TESTING.md).

The 0.5.0 landscape APK is installed on the S22. The update loaded the existing version-1 career, and the controlled follow-up kept its wallet, best stars and last paid receipt unchanged. Physical QA exercised both landscape directions, camera takeover from the Drive zone, double-tap reset, canceled swipes, height and a real Loading Bay hit. The run restored the prior Android rotation settings.

The 0.6.0 in-place update preserved the S22 legacy career, then awarded and persisted coins, XP and medal unlocks through real gameplay and cold relaunch. All three sites earned three stars on the S22, including Platinum Site Master after the two-support Loading Bay clear. The verified career reached 1,116 coins and 400 XP. The Android rotation and feedback preferences were restored after testing. See [TESTING.md](TESTING.md) for commands. Keep M4 open while completing the remaining coverage in [the physics reliability brief](PHYSICS_RELIABILITY.md), material-sensitive secondary impact cues, motion-dependent machinery audio and the five-contract content gate. Keep new scopes compatible with stable contract IDs, the alternating save slots and bounded debris release.

## 0.7.0 campaign handover

The opening scene is `scenes/contracts/dispatch.tscn`. Dispatch shows the First Swing briefing and opens the existing gameplay scene only after confirmation. Contract selection and next-job navigation reuse the briefing. `site_preview.gd` renders the same modular data in a separate viewport. Medal banners now fade at the edges and the Trophy Room uses divider rows.

The first five pass the base-crane physics regression. Run `tests/validate_contract_content.gd` after editing a resource and `tests/contract_campaign_smoke.gd` before changing the order or publishing content. The S22 three-star touch run passed on all five in 0.7.1. Before jobs 06–30, test more failure paths, verify resistance under glancing contacts and validate representative timed and salvage jobs. Keep the remaining collision and material feedback gates open.

The mobile orientation preference is saved alongside feedback preferences. The default uses Android's full-user policy. The gameplay HUD adapts to the display size and uses a wider horizontal camera frame in portrait. Briefing previews redraw once after a resize, and a different layout cancels the previous touch sequence.

## 0.8.0 timed and salvage handover

Jobs 06 and 07 are Old Garden Wall (Residential timed demolition) and Salvage Bay (Commercial recovery). Their stable IDs are `old_garden_wall` and `salvage_bay`. Do not rename the IDs or alter existing receipts. Add future jobs through ContractSpec resources. Salvage checks the actual released crate position, low speed and 250 ms dwell. The direct crate strike ends the attempt with zero stars and no coins or XP.

`debris_piece.gd` reports significant solver contact impulses only for active debris. The wall queues the strongest landing behind a short global cooldown. `impact_effects.gd` uses the existing three voices for stone, timber and steel cues. `machinery_audio.gd` uses measured travel, rotation and cable length changes. Recreate the original waveform assets through `source_art/build_site_audio.py` if tuning the audio. Run the seven-job campaign regression, the field failures test and the moving and static CCD variants before changing collapse behavior.

The final S22 build passed the catalog page controls, both new three-star clears, and the damaged-crate zero-reward replay. Keep the next checkpoint focused on the next district puzzles and a sustained Android performance and audio pass.

## 0.9.0 Residential district handover

Jobs 08–13 complete the currently planned Residential set. Their stable IDs are `timber_shed`, `keep_the_gate`, `brick_duplex`, `corner_row`, `small_storefront` and `courtyard_house`. The same authored module types feed site previews and live physics. Decorative details attach to the module that owns them and have no additional collision shapes. Restricted markings share their implementation between the preview and the physical site.

The full campaign regression now runs all thirteen jobs. The Courtyard House and Small Storefront mastery checks combine the normal objective with preservation. Leave the S22 feedback settings and Portrait preference as saved. The next authored slot is Warehouse Row in the Commercial district. Keep the remaining device profiling and listening pass open.

The owner asked for more finished site art and a clearer mobile control layout. The current site assets are assembled from authored Godot modules. The crawler crane is the asset modeled in Blender. The initial control direction to playtest is a touch-down thumbstick for continuous driving, a dedicated drag-and-release swing with a power preview, a separate hoist control, and a camera drag region that never dispatches machinery input. Reference material includes the [Apple game control guidance](https://developer.apple.com/design/human-interface-guidelines/game-controls), [Construction Simulator 4 mobile control FAQ](https://www.construction-simulator.com/en/faq-cs4.php), and the [Golf Clash power guide](https://playdemic.helpshift.com/hc/en/6-golf-clash/faq/1499-how-do-i-add-perfect-power-to-my-shots/?p=android&s=new-to-golf-clash).

The S22 Portrait playtest awarded three stars for Timber Shed, Keep the Gate and Small Storefront. The first strike and reposition were exercised on the other three. Focus the next device check on second-strike alignment for Brick Duplex, Corner Row and Courtyard House before marking the district fully verified on Android.

## 0.10.0 mobile controls and environment handover

`touch_controls.gd` owns touches by initiating region and sends a held site-axis drive vector to the crane. The swing scales by distance, with a power arc and aim bias. Hoist movement has its own region. Single-finger camera drags and pinches stay inside camera ownership. On pause, resize or focus loss, held inputs clear.

`contract_briefing.gd` provides the full-screen orbitable preview with safe-area overlays. The same optional `ContractSpec.scenery` loads in preview and gameplay. The Blender source and generator are `source_art/residential_scenery.blend` and `source_art/build_residential_scenery.py`. Export with Blender's factory startup to keep add-ons out of the batch run. The environment GLBs are visual and have four to seven material batches per site.

The desktop portrait-control scene test exercises the real input router against the three remaining Residential jobs and verifies two-swing payouts. The test helper at `tests/device/S22Touch.java` adds portrait camera, hoist and held-joystick routes. Preserve the S22's saved Portrait preference during physical testing.

The S22 0.10.0 portrait run closed the outstanding Brick Duplex, Corner Row and Courtyard House device gate. Each cleared in two swings with a 1.39 m left reposition. The original save and phone Portrait choice stayed intact. The next authored contract is Warehouse Row in the Commercial district.

## 0.11.0 Commercial district handover

Warehouse Row, Clear the Drive and Loading Dock use stable IDs `warehouse_row`, `clear_the_drive` and `loading_dock`. Warehouse Row shares a twelve-piece roof chain across both supports. Clear the Drive uses the optional `ContractSpec.clearance_zone`. Target rubble whose projected bounds intersect the marked lane stays movable by the ball. The result waits for all targets to detach and the remaining rubble to retire outside the lane. Loading Dock reuses actual crate recovery with a 30-second limit and protected controls.

The Commercial scenery is editable in `source_art/commercial_scenery.blend`, generated by `source_art/build_commercial_scenery.py`. Its three visual GLBs are used in both the full-screen preview and the live yard. Next authored slot is Concrete Office. Run the unified portrait control test with `-- --commercial` for the three new jobs.

The final 0.11.0 S22 build passed all three Commercial routes in Portrait. Warehouse Row used two swings. Clear the Drive and Loading Dock used one each. The saved Portrait and feedback preferences were verified unchanged. The existing career progressed through normal contract receipts and retained 4,232 coins and 3,160 XP.

## 0.12.0 Commercial district handover

Contracts 17–19 use stable IDs `concrete_office`, `three_swings` and `glass_annex`. Concrete Office needs two resistant piers released to drop the mezzanine. Three Swings has three independent gate frames and a hard three-swing limit. Glass Annex uses the independent hoist to target the gallery hanger and adds a glass contact cue through the existing pooled effects.

The editable Blender file is `source_art/office_scenery.blend`. Regenerate it and the three GLBs with `source_art/build_office_scenery.py`. Each GLB appears in the full-screen orbit preview and play site. The target modules and protected objects stay in the `ContractSpec` resources. Run `godot --headless --path . --script tests/portrait_contract_controls_smoke.gd -- --office` to exercise the three new touch routes. Continue with slot 20, Narrow Service Lane.

The S22 contains the final signed 0.12.0 build and has three-star bests for all three. For Three Swings, give the ball time to settle after driving right and before releasing the third swing. For Glass Annex, the passing device route used a roughly 110 px upward hoist drag, then a full swing from the start position. The final career and APK hash are recorded in [TESTING.md](TESTING.md).

## 0.13.0 Commercial completion

Jobs 20–22 use stable IDs `narrow_service_lane`, `split_level_store` and `deadline_depot`. Narrow Service Lane reuses real debris clearance and combines it with a marked restriction and a protected cabinet. Strike the amber post, reposition left for the timber foot and let rubble settle. Split-Level Store takes a normal-height right strike, then a left reposition and a short upward hoist drag for the gallery hanger. Deadline Depot uses the existing active clock and a central transfer plinth that releases both freight spans.

The editable scene is `source_art/commercial_finale.blend`. Regenerate the three scenery models with `source_art/build_commercial_finale.py`. That generator shares the coordinate conversion and material batching in `source_art/scenery_export.py` with the Office sites. Run `godot --headless --path . --script tests/portrait_contract_controls_smoke.gd -- --commercial-finale` for the portrait routes. Continue with slot 23, Factory Gatehouse.

The signed APK is installed on the S22 and the three new contracts passed in Portrait. The successful Narrow Service Lane route drove about 1.32 m left after the first strike. Split-Level Store used about 1.35 m of left travel and a 110 px upward hoist drag before the second strike. Deadline Depot took one full release from the start. A separate timeout replay preserved the three-star best, coins and XP. See [TESTING.md](TESTING.md) for the APK hash and receipt evidence.

## 0.14.0 Industrial contracts and commercial visuals

Factory Gatehouse, Sorting Yard and Machinery Annex use stable IDs `factory_gatehouse`, `sorting_yard` and `machinery_annex`. Gatehouse clears through the amber pedestal. Sorting Yard needs its bin intact and settled in the green bay after striking the timber stand. Machinery Annex requires the right pier at normal height, a reposition left and a raised strike to the second bracket. Continue authoring with Twin Towers.

The four static models come from `source_art/industrial_streets.blend` and `source_art/build_industrial_streets.py`. The same street mesh appears in gameplay and briefings. The former perimeter walls still bound collision but are visually hidden. Visual track shoes use two MultiMesh belts driven by actual track travel and heading. The Blender crane exporter excludes the baked shoes from its runtime chassis.

The central theme is `assets/ui/industrial_theme.tres`. The dispatch scene opens the career home, and the existing Career Board owns district filters, garage, settings and trophy views. New profiles default to sensor landscape. Keep stored orientation indices 0 Follow device, 1 Portrait, 2 Landscape and 3 Reverse landscape stable. Garage equipment selections extend the local preferences file, while earned XP gates and contract settlement stay in the existing career save.

Run `tests/portrait_contract_controls_smoke.gd -- --industrial`, `tests/landscape_gesture_smoke.gd` and the campaign smoke. Production readiness still requires the broader device matrix and guided and unguided player testing.

Both landscape cuts are recorded in `build/v014-comparison`. The S22 kept its Android rotation lock during the tests. Use the in-game Reverse landscape option to test the opposite cutout. The Stack Yard pinch trace and 37-piece collapse profile are in `build/v014-comparison/release-stack-metrics.log`. The final signed build and measured conditions are listed in [TESTING.md](TESTING.md).

## 0.15.0 Late Industrial contracts and legacy facades

Jobs 26–28 use stable IDs `twin_towers`, `workshop_strip` and `clear_access`. Twin Towers takes a normal-height hit to the east footing and a left reposition for the west footing. Workshop Strip takes a short upward hoist drag and one strike to the hood hanger. Clear Access takes two low strikes and keeps the attempt open until its marked emergency approach clears. Final Shift and King's Contract are the remaining campaign slots.

Rebuild the nine scenery and facade GLBs with `source_art/build_late_industrial.py`. The editable file is `source_art/late_industrial.blend`. The three normalized facade skins are attached by `Graybox.add_details` to existing panels, glazing and crates in gameplay and briefing. The validator checks that those skins contain no collision nodes. Tall briefing compositions derive additional lift and distance from the authored piece bounds.

The revised `build/demolition-king-0.15.0-final.apk` is installed on the S22. Jobs 26–28 passed at three stars in Portrait and Landscape, and the phone is back in its original Portrait preference. The career cold-launched with 28 perfect contracts, 7,300 coins and 5,820 XP. Start the next authoring pass with Final Shift.

The portrait control fixture covers the baseline routes with `-- --industrial-late` and the landscape input zones with `-- --industrial-late --landscape`. The device driver in `build/v015-device.ps1` and the screenshots, receipts and logs in `build/v015-s22` are local test artifacts. For cold-launch checks use `am start` with the resolved launcher activity. The `monkey` launcher briefly re-enabled Android auto-rotate during this pass, so the original system Portrait lock was restored and verified through Quick Settings. See [TESTING.md](TESTING.md) for the APK fingerprint and measured playtest results.

## 0.16.0 Campaign completion

Jobs 29 and 30 use the stable IDs `final_shift` and `kings_contract`. Final Shift is an Industrial timed job with a 30-second limit. The concrete `ForgeFoot` anchors the charging gantry at normal height and the raised steel `ChargingHanger` anchors it on the left. The gantry, the forge stack, the flue, the ladle and the timber scaffold stay up until both supports release. A normal strike, a 72-tick left drive, a 0.25 upward hoist drag and a second strike drop all 18 modules in a 16-piece chain. Three stars need two swings, a chain of at least 14 and an intact shift office. The first star needs 100% demolition.

King's Contract is a site-clearance job with a 38-second limit. Both crown abutments hold the crown span, so the span drops when the second abutment releases. The 13-piece chain must settle outside the marked ceremonial approach on the left of the crane. Three stars need two swings, sixteen active seconds and an intact foundation stone. A settled module keeps the job active until the ball pushes it out of the approach, or the timer ends the attempt.

Both resources follow the existing ContractSpec fields and need no new code. The result sheet adds the line "Campaign complete" when the finished job is the last catalog entry. Its primary button then opens First Swing again, so the career wraps without a dead end.

`source_art/build_final_shift.py` writes `source_art/final_shift.blend` and exports `final_shift.glb`, `kings_contract.glb`, `facade_forge_skin.glb` and `facade_crown_skin.glb`. Run it with Blender's factory startup and a local `BLENDER_USER_RESOURCES` directory. The forge and crown facade skins attach to existing scored modules through `Graybox.add_details`; the validator checks that the skins carry no collision nodes. All scenery is static and adds no debris bodies.

Run `tests/final_contracts_smoke.gd` for the two golden routes, a three-swing two-star route, a timed failure and the settlement replay checks. Use `tests/portrait_contract_controls_smoke.gd -- --finale` and add `--landscape` for the touch routes. `tests/framing_capture.gd` saves briefing and live-site frames for framing review. Scene fixtures set `ContractSave.override_path` to their own random `user://test-...` career before they load a scene, so parallel runs are safe. Use `ContractSave.fixture_path()` and `ContractSave.remove_files()` for a new fixture. The real `user://career` is only used by the game itself.

Remaining: the S22 has not played either new contract. A physical run should confirm the two-swing routes, the approach clearance, the frame times and the "Campaign complete" transition. The Final Shift physics monitor peak of 589 ms in one headless portrait run disagrees with its 21 ms worst frame and needs a device measurement. Broader device-matrix, audio and thermal gates stay open as before.

## 0.17.0 startup and menu handover

`project.godot` starts at `scenes/boot/boot.tscn`. `scripts/ui/boot.gd` draws the studio mark, requests `scenes/ui/main_menu.tscn` with `ResourceLoader.load_threaded_request`, and switches after a 1.5 s minimum hold. Do not point `run/main_scene` back at a contract scene.

`scripts/ui/main_menu.gd` owns the menu UI and navigation, and `scripts/ui/menu_world.gd` owns the diorama. The diorama reuses `crane.gd` constants and the chassis, turret and ball GLBs without physics. Set `reduced` on `menu_world.gd` to stop the camera drift and the swing.

The hub entries `scenes/contracts/hub_*.tscn` inherit `dispatch.tscn` and set `open_view` (`home`, `briefing`, `contracts`, `trophies`, `career`, `garage`, `settings`) plus `exit_to_menu = true`. `first_swing.gd` maps them onto `career_board.gd`, and `career_board.exit_to_menu` changes the back label and the close action. Keep both defaults (`open_view = "home"`, `exit_to_menu = false`) so the site scenes and the existing fixtures behave as before.

The menu does not play music yet. Add a licensed loop on a Music bus before release, and keep it muted until the player enables sound.

## 0.17.1 braced supports

`contract_spec.gd` has `braced: Array[Dictionary]`. Each entry is `{"id": held, "requires": pin}`. `target_wall.gd` copies valid entries into `braced_until`, draws a thin steel strut between the two modules in `_braces`, blocks damage to the held module and emits `brace_blocked`, then frees the strut and emits `brace_released` when the pin detaches. `first_swing.gd` announces the block and swaps the HUD hint for the lock rule.

Only `assets/contracts/final_shift.tres` uses it: `ChargingHanger` stays locked until `ForgeFoot` detaches. Keep the pin a root module that the authored route removes first, or the lock hides the only route. A blocked hit still costs a swing on purpose.

## 0.17.2 King's Contract clearance lane

`kings_contract.tres` keeps `clearance_zone = Rect2(-3.55, 0.45, 2.05, 1.70)`. The lane is a guarantee line on the open pad left of the crane, outside the measured debris field: the authored route leaves 0.87 m of clearance, and the fixture fails if that drops below 0.5 m.

Do not claim the lane adds a second puzzle. Measurements in `TESTING.md` show that extra swings, a lower strike, a wide drive, a reversed order and a span-first strike all leave it empty. Making it a real gate needs a debris source or a fall change that the tested two-swing route does not have. If that work happens, rerun the variant probe and keep the route at three stars.

## 0.17.3 test career isolation

`contract_save.gd` has a static `override_path`. When a fixture sets it, `Save.new()` uses that path unless the caller passes an explicit path. Use `ContractSave.fixture_path("<name>")` to make a random `user://test-<name>-<id>` path and `ContractSave.remove_files(path)` to delete the `.0.json`, `.1.json` and `.tmp` files at exit.

Every scene-level fixture sets the override before it loads a scene: campaign, field failures, finale, first swing, landscape gestures, M2 sites, menu flow, portrait controls, pendulum comparison and the framing capture. The finale settlement check also uses `fixture_path()` for its separate save. `m3_contract_smoke.gd` is not a scene fixture; it already passes an explicit random path to `Save.new(path)`, so it needed no change.

The menu fixture now expects "Start career" as the first button, because its isolated career is new. The campaign (30/30 at three stars) and finale (0 failures) fixtures pass after the change. A same-time run of First Swing and M2 sites also passed with exit 0 from both.

## 0.17.5 review fixes and interface

The player-facing identity is Error302 Studios. `boot.gd` owns the startup wordmark and `main_menu.gd` displays the studio credit beneath the game logo. The Android package ID is retained for in-place upgrades and existing saves. The menu, career board and dispatch briefing now share `ContractSave.next_uncleared_site()`. Completed one- and two-star jobs are still available from Contracts.

King's Contract now ships with four loose rubble bodies behind the approach. A low hit from the far left can knock them into the lane. They share the 24-body cap with released modules. The authored golden route still hits east then west in two swings. The finale fixture verifies the low hit can foul the lane and separately checks full demolition with a controlled obstruction. It checks that a blocked lane holds the attempt open and awards no stars.

For the next S22 session, install `build/demolition-king-0.17.5-review.apk` over the current build. Confirm the splash and in-game orientation preference survive launch and verify both finale routes, the final results transition and collapse telemetry in Portrait and Landscape. The windowed desktop reference captures are named `build/review-menu-*` and `build/review-briefing-*`.

## 0.17.7 overhaul integration

0.17.7 was the impact review build. It supersedes 0.17.5 and the intermediate 0.17.6 export. Confirm the existing career and feedback preferences after an in-place update. Test the mirrored joystick, swing, hoist and camera in both orientations. Then run Final Shift, King's Contract and Stack Yard. Capture frame times and check the impacts under default and reduced motion.

The pendulum emits one contact per collider episode using the strongest inward speed reported on entry. `target_wall.gd` qualifies energy, changes damage and awards structural progress. `impact_effects.gd` consumes that event and the existing major-collapse threshold, with four dust emitters, three fragment emitters and one dedicated major-collapse emitter. Brick Duplex uses a brick palette and shares the stone audio family. Shake adjusts only the camera's horizontal rendering offset and clears at pause and when the preference is disabled. Keep the existing master-audio option for older saves.

Keep the shipping configuration at Godot Physics 60 Hz. Repeat the Jolt comparison before any switch and address the four changed campaign outcomes listed in [TESTING.md](TESTING.md). The desktop visual and solver logs are local under `build/overhaul`. Effekseer has upstream Android ARM64 support. A pinned Compatibility-renderer export and device comparison is required before adoption. Native particles provide the working impact path.

## 0.17.8 UI and gameplay handover

Install `build/demolition-king-0.17.8.apk` in place on the S22 when available. Preserve the existing debug application ID, signing key, career and orientation choice. The user-facing studio remains Error302 Studios. This build supersedes 0.17.7.

- Verify the home crane, payout, next job, filter and star totals in Portrait and both landscape directions. Missing stars includes unplayed contracts and partial clears. The filter follows the current district and resets when the board is recreated.
- Test sensitivity in Settings and Pause, then cold-launch to confirm persistence. Verify both handed layouts, pinch ownership and the safe area. Repeat Final Shift and King's Contract in both orientations, checking the upper-right counters, and profile Stack Yard. Record haptics, audio and frame times before marking M4 complete.
- Keep `ContractRules.reward`, catalog order and saved best stars authoritative. The new counters and filters do not award anything. No physics or save schema change. Check repeated scene changes for memory growth before release.
- Local Godot Android export uses APPDATA under `.godot/audit-roaming` and LOCALAPPDATA under `.godot/audit-local`. The system profile lacks the matching templates and configured JDK.

## 0.17.9 verified checkpoint

The S22 now has 0.17.9, 90/90 stars and Portrait restored. Do not reset the career. See TESTING.md for the two-direction finale results. Use landscape-forge or portrait-split-store with 1190 ms drive for Final Shift, and landscape-crane or portrait-crane with 1200 ms drive and 240 ms settle for King. Real touch timing varies. Never inject input when the game loses focus.

Fracture meshes replace visual geometry on qualified contacts, preserve box bounds and share chipped undersides within a collapse. Keep collisions and settlement separate. The new Blender reclamation kit is visual only. Revisit clearance wait feedback, high frame times and the landscape pager.

## Historical 0.18.0 desktop and export checkpoint

Install build/demolition-king-0.18.0.apk over 0.17.9 with adb install -r after confirming the S22. No uninstall or save edit. Existing phone career already qualifies. Open Garage, enable the excavator, verify the 3D model and restart. Replay First Swing with one full reach into the low row. On Loading Bay, reach the right support, let the arm retract, drive left for about 1.2 seconds, then reach the left support. Check cancellation, repeated swipes during return, height, camera, pause and both orientations. Confirm remaining jobs still use the crane. Restore Portrait. Check the fixed pager on a completed career.

Machine compatibility is opt-in on ContractSpec. Both the briefing and attempt check the saved preference, XP and eligibility. The arm is mounted on the shared tracked vehicle, with the ball frozen, masked and hidden. Changing equipment applies to the next attempt. Bucket extension sweeps intact targets, queued pieces and site geometry. The excavator does not scoop loose rubble. See 0.19.0 above for cleanup. Preserve the successful 30 crane routes.

Source art and the regeneration scripts are under source_art. Local rendered checks are in build/fracture including fleet-garage.png, fleet-crane.png, pager.png, arm-preview.png, first_swing-arm.png and loading_bay-arm.png.
