# Testing

## 2026-12-14 · Foundry PC renders

24 standard fixtures plus audio seams passed during this pass, including 30/30 three-star campaign routes. After final preview and lighting changes, targeted reruns passed menu flow (54), display (16), yard (17) and economy (140). Desktop capture script under ignored build/m7/look.gd used a fixture career, portrait 540×960, landscape 960×540, additional 410×889 and 920×420 completed-career layouts and 950×535 First Swing. Captured each machine and simulated a half-turn. No Android measurements. The final desktop medium preset uses 2× MSAA, so earlier performance measurements do not establish current frame rates.

## 0.23.0 visual-audit fixes (second pass) · 2026-12-14

Targeted verification before the full run: `menu_flow_smoke` 54, `display_smoke` 16, `landscape_gesture_smoke` 16, `portrait_contract_controls_smoke` 6 — all PASS. Visual recaptures (`build/m7/portrait.gd`, windowed) regenerated `live-main_menu/contracts/garage/trophy_room/settings/career/road.png`: single-row hub tabs, unclipped district detail lines, clean landscape thumbnails without HUD artifacts, workshop garage scene, transparent logo. Full standard runner: **STANDARD TESTS PASS** (24 fixtures + `check_loop_seams`); slowest campaign 292.76s, excavator 164.70s, final contracts 78.32s. Not verified: on-device visual acceptance (phone capture used for the contracts screen only).

## 0.23.0 visual-audit response · 2026-12-14

Audit source: `build/m7/visual-audit.html` (rendered from `6536038` with fresh desktop captures). Changes: larger raised touch controls, white-keyed logo shaders and a lighter menu wash, sub-tabbed Settings, larger trophy emblems/plaques, larger contract thumbnails/titles, and catalog-derived garage counts. Verified by `menu_flow_smoke` (54), `display_smoke` (16), `landscape_gesture_smoke` (16; its full-throw drag now matches the 96 px joystick radius) and `portrait_contract_controls_smoke` (6). Full standard runner: **STANDARD TESTS PASS** (24 fixtures + `check_loop_seams`) on a loaded machine (campaign 610.82s, bulldozer 347.10s, pendulum comparison 349.70s; timings are not meaningful under load). Not verified: on-device visual acceptance.

## 0.23.0 UI Phases 4–7 · 2026-12-14

Contracts and Settings redesign verified by `menu_flow_smoke` (54 checks) and `display_smoke` (16 checks). Briefing polish verified by `framing_capture --all-sites` (66 checks, 30/30 sites, all layout tiers) and `menu_flow_smoke` (54). Garage showroom, Trophy Room and Career pages verified by `menu_flow_smoke` (54; every hub builds and closes). HUD/pause changes re-verified by `display_smoke` (16, including the real Stack Yard swing and settlement) and `menu_flow_smoke` (54); Store and Settings General changes by `menu_flow_smoke` and `economy_smoke`. The Free Demolition selector and localization seam are covered by `sandbox_smoke` (18: the board opens in sandbox, shows the selection page, an exit and Play free site actions, plus the pre-existing save-invariance checks). Final full runner on the finished code: **STANDARD TESTS PASS** — 24 fixtures (`run_standard_tests.ps1`, Jobs 3) plus `check_loop_seams`. Slowest: campaign 293.93s, excavator 167.93s, final contracts 82.75s. No device run for this slice; the new layouts were not re-captured on hardware.

## 0.23.0 excavator fleet and juice tiers · 2026-12-13

Desktop Godot 4.7.2 headless. Temporary probe fixtures (deleted after use, logs in `build/probe_excavator*.log`) tried aimed bucket strokes on 21 candidates with the arm manually equipped: default height, lowered, raised, and drive-left passes. Nine contracts cleared in one stroke at three stars, five two-root contracts completed, and the rest failed honestly (see HANDOVER). Probe round 2 exposed an aim bug in the probe itself — `swipe_swing` sideways is relative to current turret yaw — and a real geometry limit: from spawn, west-root strokes at default height do not contact, and raised hangers (y≈1.7) sit below the bucket's high-hoist tip arc, so strokes hit the dependent deck/hood instead. Round 3 with relative aim and drive-left cleared all five two-root contracts in two swings at three stars, Stack Yard in one patient swing (24-body queue drains before resolution), and Three Swings in three. Narrow Service Lane detached 4/4 but never resolved: rubble settled in the clearance lane and the bucket sweep (SITE|TARGET|PENDING) cannot move settled debris.

Final routes live in `tests/excavator_smoke.gd` through the real gate. Results after the Slice-1 feel edits:

| Fixture | Result |
|---|---|
| `juice_tiers_smoke` | PASS 47/47 (pure tier boundaries + all 26 sound groups exist and route to the right buses) |
| `excavator_smoke` | PASS 69/69 (was 10; +17 routes) |
| `contract_campaign_smoke` | PASS 30/30 three-star (crane routes unchanged) |
| `pendulum_ccd_smoke` | PASS 120/120 |
| `first_swing_smoke` | PASS 13/13 |
| `menu_flow_smoke` | PASS 54/54 |
| `validate_contract_content` | PASS 1,445 checks, 30 contracts |
| `framing_capture --all-sites` | PASS 66/66, sites 30/30 (after briefing font-floor fix; narrow-portrait tiers 3–4 keep previous sizes so Final Shift fits at 360×640; Mark line hidden at tier 4) |
| `mark_smoke` | PASS 30/30 (new; predicate truth table, settle/duplicate, v3→v4 migration) |
| `m3_contract_smoke` | PASS 45/45 (7 medals incl. Full House and King's Mark) |
| `economy_smoke` | PASS 140/140 (stacked-hoist check moved to Final Shift; Old Garden Wall equips the excavator) |
| `bonus_smoke` | PASS 24/24 |
| `daily_smoke` | PASS 21/21 (new; picker determinism/eligibility, bonus once, duplicate, rollback, forward date, migration refill) |
| `yard_smoke` | PASS 17/17 (new; yard tiers, mark capstones, prop visibility) |
| `menu_flow_smoke` | PASS 54/54 (destination list gained Daily job and Free demolition) |
| `sandbox_smoke` | PASS 14/14 (new; real demolition, no resolution past limits, reset, save invariance) |

King's Mark fairness: `contract_campaign_smoke` also asserts the Mark on every baseline route — 30/30 earn it, so only First Swing needed its authored `mark_percent = 25`.

Accessibility re-audit fixes verified by `m2_sites_smoke` (87 checks, protected marker), `display_smoke`, `menu_flow_smoke` and `framing_capture` (66/66 incl. Final Shift at 360×640, 720×400 and 640×360 after the tier-4 compensation above).

WO-01/WO-02 (lighting unification, palette tokens) verified by first_swing/menu_flow/display fixtures, framing 66/66, and the full standard suite below; windowed captures in `build/wo01/`. WO-03 Stack Yard scenery (`stack_yard.glb`, 1,212 tris / 7 materials parsed from the GLB header): content validator PASS (1,445), campaign PASS 30/30 with Stack Yard 37/37 chain 36 (no physics added), windowed captures in `build/wo03/`.

## 0.23.0 S22 install checkpoint · 2026-12-13

Device: Galaxy S22 SM-S901U, Android 15, USB (R5CT62RY8LJ). Battery warm (41–45 °C) with thermal status 3, so only an install-and-launch checkpoint ran:

```powershell
$env:APPDATA="$PWD\.godot\audit-roaming"; $env:LOCALAPPDATA="$PWD\.godot\audit-local"
& $godot --headless --path . --export-debug "Android Debug" build/demolition-king-0.23.0.apk
adb install -r build/demolition-king-0.23.0.apk
adb shell am start -W -n com.nurheli.demolitionking.debug/com.godot.game.GodotAppLauncher
```

- APK SHA-256 `6EAA58B196348625331807878A07C530FBEA9AB2B91F1EFE38018286BE8B62A5`, 36.1 MB; dumpsys confirms versionCode 33, versionName 0.23.0, targetSdk 36, minSdk 24.
- Cold launch Status ok, TotalTime 746 ms; screenshot `build/s22-023/menu-launch.png`.
- Career via `run-as` (both slots): revision 164 (7,418 coins, winch Tier 2, spent 850) / 163, xp 6,535, 30 records, 30 bests, issued 98 — identical to the 0.21.0 records. No attempt or reward added. Schema v3 on disk; v4 fields appear at the next settlement.
- The global Godot profile lacks templates/JDK; exports must use the project-local sandbox above.

Not run (thermal gate): replays, King's Mark/Daily/Free Demolition touch checks, yard/banner verification, audio mix, haptics, collapse profiling, thermal soak. Requires battery ≤ ~35 °C and thermal status ≤ 2.

Phase 3 menu slice verified by menu_flow (54) + display (16) and an on-device install/launch/screenshot round (S22, 0.23.0 reinstalls; screenshots `build/s22-023/menu-redesign{,2}.png`). The owner's own Old Garden Wall replay between installs (revision 166) incidentally verified v3→v4 migration and mark earning on hardware.

Full standard run after all 0.23.0 work: **STANDARD TESTS PASS** — 24 fixtures (run_standard_tests.ps1, Jobs 3) plus `check_loop_seams` (70 fingerprints, 0 changed). Slowest: campaign 291.73s, excavator 164.16s (19 routes), final contracts 77.93s (timings vary with parallel load).

Commands: `& $godot --headless --path . --script res://tests/<fixture>.gd` per fixture. The standard runner (`tests/run_standard_tests.ps1`) now lists 24 fixtures; the full run below supersedes the per-fixture checks. No device run: audio mix, haptic feel and frame times on the S22 remain unverified for 0.23.0.

## 0.22.0 PC checkpoint · 2026-12-13

The standard Godot 4.7.2 suite passed all 19 fixtures and the loop seam check. The campaign produced 30/30 three-star clears with baseline equipment. The new bonus smoke fixture passed 24 checks with isolated careers, including guest settings, wrong tokens and amounts, no grant on close, delayed and duplicated callbacks after reopening, both callback orders, and purchase reconciliation. The fake provider lives in tests only. The game uses the offline provider. There is no Android ad SDK or active placement.

For a rendered guest check, run Godot with `--path . --resolution 1000x500 --audio-driver Dummy --script tests/device/desktop_guest.gd --quit-after 1000 -- --mouse-play`. Require DESKTOP GUEST PASS, since a frame timeout alone can return zero. Captures in build/m7 include guest8, guestTall8, brief8, guide8 and award8.

For each rendered Stack Yard run use `--path . --resolution 1000x500 --audio-driver Dummy --script tests/device/desktop_collapse.gd --quit-after 12000 -- -- 1` and then replace 1 with 2. Save separate logs and run `python tests/device/collapse_report.py build/m7/solo1.log build/m7/solo2.log`. Require SOAK_COMPLETE and 10 complete windows per preset. Desktop may resume a focus pause and logs that event. Android aborts instead. Initial interrupted samples were excluded. Some desktop tests reported WAV playback objects at shutdown. Inspect verbose logs separately from gameplay frame statistics.

The isolated desktop runs at 1000×500 used the AMD Radeon OpenGL compatibility renderer with dummy audio. All 20 clears earned three stars. Each detached and retired all 37 pieces with 24 active at peak, zero escapes and empty ending queues. Median p95 is the median of the ten individual window percentiles. FPS estimates use total frame samples divided by total measured seconds.

| Preset | Target | Observed FPS | Median p95 | Worst frame | Peak draws |
|---|---:|---:|---:|---:|---:|
| Low | 30 | 30.19 | 36.00 ms | 117.64 ms | 76 |
| Medium | 60 | 30.27 | 36.54 ms | 142.35 ms | 170 |

Both worst frames were in the first run. The next nine per preset peaked at 42.49 and 45.15 ms. Medium missed the 60 FPS target. Keep the cold run in reports. No phone inference. The separate screenshot fixture passed a mouse-driven guest First Swing, showed 3 stars and 220 coins and switched back to the untouched fixture owner. It captures PNGs synchronously and had an 847 ms frame, so investigate first-use hitches separately without captures.

A third run with the PC launcher flag `--disable-vsync` retained the 60 FPS engine limit on Medium. In build/m7/uncapped2.log all 10 additional windows passed, averaging 60.08 FPS with median p95 17.05 ms and peak draws 170. The first window still reached 149.41 ms. All subsequent windows stayed below 24 ms. The launcher uses this flag on desktop only. Check for tearing during human play.

For a future S22 test only after owner clearance, run tests/device/build_thermal.py with Python, import build/m7/soak/project and export its Android Debug preset to build/m7/soak/profile.apk. Check the package is com.error302.demolitionking.profile before installing. Use `python tests/device/thermal_s22.py SERIAL ADB_PORT 1 2`. This separate app uses private test saves and a 50-second heartbeat watchdog. Each preset needs a cool baseline, 20 minutes of replays and a complete log. A severe thermal reading, battery at 43 °C, disconnect or loss of focus ends measurement. On this attempt Android reported status 3 and battery 42 °C while cooling, then disconnected before either run. No gameplay thermal conclusions are available.

## 0.21.0 display and purchase isolation · 2026-12-13

All 18 standard desktop fixtures passed, plus audio loop seams. tests/display_smoke.gd checks automatic selection, saved display options, unrelated settings retention, shadows, objective text size, drive cancellation on focus loss and a real Stack Yard swing at both quality settings. Headless ran 16 checks. The rendered 540x1080 desktop run passed 20 including scaling, particle amount and frame limits. Both routes earned three stars and detached 37/37 with peak 24, no escapes and no queued pieces left. Peak visible draws were 76 (Low) and 170 (Medium). A concurrent Android export distorted desktop timing, so do not use those timings for hardware acceptance. Store smoke now has 140 checks, including isolation of the next tier from the receipt.

S22 USB install over 0.19.0 to 0.20.0 then 0.21.0. The 0.20.0 store session resulted in an unexpected extra tier. Owner retained Tier 2 as recorded in HANDOVER.md. On 0.21.0 confirmed app version, cold launch, menu, settings, larger controls switch and Low menu rendering, then restored display defaults and existing Portrait. Settings-screen PSS snapshot 365,926 kB. This is not peak gameplay memory. Captures under build/m7 include baseline, quote, paid, m7home, m7settings, m7low and m7restored. Device contract and soak runs pending.

## 0.20.0 economy · 2026-12-13

Godot 4.7.2 standard desktop run passed 17 fixtures and audio seams, including 30/30 three-star baseline routes, 1,445 content checks, and 54 startup/navigation checks. Additional purchase UI tests exposed a deferred refresh on a detached preview. Guarded tree access and verified 139 economy checks including migration, cancellation, duplicate quote, duplicate receipt after spending, insufficient funds, rejected write, full inventory, handling rates, timed bonus and return to baseline. Godot still reports some ObjectDB instances on exit.

| Simulated stars on every first clear | Coins earned | All items | Left | XP |
|---|---|---|---|---|
| 1 | 4,800 | 4,500 | 300 | 4,800 |
| 2 | 5,400 | 4,500 | 900 | 5,400 |
| 3 | 6,600 | 4,500 | 2,100 | 6,000 |

Simulations settle 30 different job IDs using an isolated career. They test earning and spending, not human difficulty. The separate campaign fixture plays through real physics. After the final splash change the 54 menu checks passed again. Desktop Godot captures in build/m6 include splash.png, widesplash.png, fresh.png, menu.png, site.png, shop.png, shopTall.png, career.png and paint.png. The previous 0.19.0 captures are in build/dozer. Physical Android checks for this version are pending.

## 0.19.0 fleet · 2026-12-13

Godot 4.7.2 standard runner with four workers passed all 16 fixtures plus check_loop_seams. The campaign returned 30/30 three-star results. Content validation passed 1,445 checks. The isolated bulldozer fixture passed 22 checks including locked fallback, one unlock crossing 650 XP, raised blade, reverse, pivot, partial progress, all pieces retired, saved results, duplicate settlement after reload and opting out. Some desktop processes still report ObjectDB warnings at exit.

Galaxy S22 SM-S901U, signed debug update, Portrait, USB ADB touch input through the actual Garage, district selector and briefing. All four replays earned three stars, 64 coins and 40 XP each. Existing 90 stars survived the update. Both dozer windows measured with M2_METRICS in milliseconds.

| Contract | Action | Parked | Peak bodies | p50 | p95 | Worst | Frames |
|---|---|---|---|---|---|---|---|
| Clear the Drive | Forward | 3/3 | 3 | 17.69 | 19.64 | 26.50 | 342 |
| Clear Access | Left pivot then forward | 4/4 | 4 | 17.96 | 20.06 | 25.94 | 332 |

Both ended with zero escaped, pending or active bodies. First Swing reached 25% in one bucket stroke. Loading Bay held at 16% after the right support and fell to 100% after driving left and extending again. Local captures under build/dozer include briefS22, driveS22, turnS22, accessS22, armresult, bridge, bridgeResult and savedGarage (-full.png). Raw timing excerpts in device-metrics.txt. Desktop captures include landscape and portrait with simulated touch UI. Physical fleet landscape, thermal soak, subjective audio and haptics remain unverified.

## Baseline

Before implementation, this directory contained only the master plan. There was no existing game or test runner to execute. Godot CLI and MCP both reported `4.7.2.stable.official.ed1daf0bf`. Blender CLI reported 5.3.0. The installed SDK has platforms 31, 34, 35, 36 and 36.1. Godot used OpenJDK 21.0.13.1 and SDK Build Tools 36.0.0 for debug export.

## Reproduction

Run these from the project root with the Godot 4.7.2 console executable. This machine stores it at `C:/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`.

```powershell
& $godot --headless --path . --editor --import --quit
& $godot --path . --quit-after 100
& $godot --headless --path . --script res://tests/first_swing_smoke.gd
& $godot --headless --path . --export-debug 'Android Debug' build/demolition-king-debug.apk
```

The sandboxed runs used project-local APPDATA and LOCALAPPDATA overrides inside `.godot/` for writable logs and caches. Android export used a project-local editor settings file and matching Android templates extracted from the official archive. Keep those settings and SDK paths local.

- Desktop graphical boot reported OpenGL 3.3 Compatibility on AMD Radeon Graphics.
- Desktop physics smoke passed all eight checks, covering idle, charging, cancellation, qualified contact, body activation, collision layer transition, finite moving debris, and scene reset.
- ARM64 Android debug export exited 0. Godot reported a missing custom launcher icon and used the debug template icon.
- The 0.1.0 baseline APK SHA-256 was `28A8944C4793DD4A93E37B317B4C8AF8866229526B5A38DBC048CC7D650BC87C`.
- Installed via `adb install -r build/demolition-king-debug.apk` on a Galaxy S22 (SM-S901U, Android 15, 1080 × 2340) and launched via `adb shell am start -W -n com.nurheli.demolitionking.debug/com.godot.game.GodotAppLauncher`. The final cold launch reported 1,706 ms. This is Activity launch timing, not measured time to interaction.
- Device touch checks used `adb shell input swipe 910 2205 910 2205 1100` on the fresh scene. The HUD advanced from 0/8 to 1/8 with a missing panel and one debris body. Separate touch drags and holds rotated the crane and raised the ball. Android Back showed Resume and Reset site. Reset returned 1/8 to 0/8 and restored the wall. Returning from Home showed the paused site. Evidence is in local `build/s22-verification.jpg` and `build/s22-controls.jpg`.
- Runtime benchmarking, sustained thermal testing and low-end device coverage remain pending.

## M1 completion

- Ran five headless trials each with `res://tests/pendulum_comparison.gd` on the original wall. Assisted recorded first contact at tick 88, peak cable radius error 0.0001 Godot units and one detached panel in each trial. The fixed-axis PinJoint3D recorded tick 91, error 0.0197 and two detached panels in each trial. Both hit all five times. The comparison measured a centered release on desktop, with a stationary anchor and fixed cable length for the joint. It did not measure Android solver cost.
- Two simultaneous Android touch events on the physical S22 confirmed that raising the aim finger kept the original Swing finger charged at 0/8. Raising Swing then detached one panel. Home mid-charge paused the game and resuming returned the ball without a strike at 0/8. Evidence is in local `build/s22-touch-gate.jpg`.

## 0.2.0 crawler and collapse

```powershell
& $godot --headless --path . --script res://tests/structure_graph_smoke.gd
& $godot --headless --path . --script res://tests/first_swing_smoke.gd
```

- All four graph checks and thirteen integrated checks passed. The integrated fixture uses a real ball strike and checks that one base and one unsupported cap are counted, the cap falls, reset restores the scene, a neutralized gesture cannot strike, and a quick pull can trigger collapse.
- The crawler was generated in Blender 5.3 and imported into Godot. To regenerate, run Blender with `--background --factory-startup --python-exit-code 1 --python source_art/build_crawler_crane.py`. A writable local `BLENDER_USER_RESOURCES` directory keeps Blender's own cache operations separate from the normal user profile. The authoring script writes an editable `.blend` and three material-batched GLBs.
- `tests/device/S22Touch.java` is a shell-only fixture. Compile with `javac --release 8 -classpath <SDK>/platforms/android-35/android.jar`, use SDK D8 to produce `classes.dex`, push under `/data/local/tmp/dk-s22-touch.dex`, then run `adb shell 'CLASSPATH=/data/local/tmp/dk-s22-touch.dex app_process /system/bin S22Touch'` with First Swing foreground on the S22. Add `background` to interrupt a charged pull with Home. Coordinates target the recorded 1080 × 2340 layout.
- The physical S22 showed the new crane, a charged swing held while the other finger drove and then released, and a subsequent two-panel collapse at 2/8. Home mid-pull paused the attempt and manual resume ended at 0/8. See `build/s22-verification-v020.jpg` for the frame sequence.
- Final S22 build `0.2.0`, SHA-256 `06AAD004F02171F075F032F48F9A63D844AEF665809B2FE4C35C50FC28A5D4D7`, installed and launched. From default position, `adb shell input swipe 910 2150 910 2270 550` advanced the HUD from 0/8 to 2/8 with one base and one cap detached. The wall start is offset 0.38 Godot units so a centered swipe meets a panel face.
- Local screenshots, QA logs, test sources and the original supplied logo duplicate are excluded from APK packaging. The chosen logo is loaded from the runtime branding folder.

## M2 acceptance, 2026-12-11

Godot 4.7.2, Compatibility renderer, GodotPhysics3D at 60 Hz, ARM64 debug build 0.3.0. Final APK SHA-256 `84C3972B60C1801C83C47CDD1F26285D98682377D0241184083B1786557209EC`.

The desktop graph fixture passed four checks. First Swing passed thirteen integrated checks. The bridge and tower fixture passed seven reported checks and also asserted finite transforms and unique releases. It verified a clean restart after cap saturation.

Installed with `adb install --no-streaming -r build/demolition-king-debug.apk`. Run the physical profile in PowerShell 7.4 or newer with the S22 unlocked and its authorized ADB connection active:

```powershell
./tests/device/profile_m2_s22.ps1 -Device <adb-device> -ServerPort 5039
```

The script uses actual Android touch gestures on the S22 (SM-S901U, Android 15, 1080 × 2340). Each window records in-game inter-frame intervals from the strike through about six seconds. The windows contained 714 intervals each. Peak physics processing is Godot's monitor; frame interval is separate and is not GPU-only time.

| Run | Released | p95 frame | Worst frame | Peak physics | Peak active | Peak queued | Releases/tick |
|---|---:|---:|---:|---:|---:|---:|---:|
| First Swing, one strike | 2/8 | 11.42 ms | 18.54 ms | 4.67 ms | 2 | 1 | 1 |
| Loading Bay, first support | 1/13 | 11.27 ms | 13.70 ms | 3.31 ms | 1 | 0 | 1 |
| Loading Bay, second support | 13/13 | 12.31 ms | 15.45 ms | 4.90 ms | 12 | 11 | 4 |
| Stack Yard, plinth strike | 37/37 | 11.67 ms | 14.92 ms | 6.37 ms | 24 | 36 | 4 |

All final windows met the master-plan 16.7 ms p95 target on this S22 run. Stack Yard waited at the cap for 90 physics ticks and ended with zero queued or dynamic bodies, 37 retired and zero escaped. Its peak reported collision pairs were 78, and peak graph processing was 2.857 ms. Loading Bay recorded `RightSupport` and then `LeftSupport` as the two direct strikes. The deck held after the first.

The first pre-tuning profile recorded a 1,245.68 ms frame at the first impact. After adding dust warm-up the hitch did not recur during the follow-up profiles. The device's existing shader cache was preserved, so the retest does not isolate the cause or establish behavior on a freshly cleared graphics cache. The short tests did not measure thermal endurance or other phones.

Raw device windows are in `build/m2-s22-frames.log`. Earlier measurements are retained in `build/m2-s22-before-tuning.log`, and final device screenshots are in `build/m2-s22-contact-sheet.jpg`.

## M3 acceptance, 2026-12-11

Tested Godot 4.7.2 with the 0.4.0 ARM64 debug APK on the Galaxy S22. Final SHA-256 `A6103FA94CB1210CA96D5ABF27B385EB096540906C0B79159DBF803A5974383B`. The APK manifest listed no permissions, including no Internet permission. Wi-Fi stayed enabled for wireless ADB.

```powershell
& $godot --headless --path . --script res://tests/m3_contract_smoke.gd
& $godot --headless --path . --script res://tests/structure_graph_smoke.gd
& $godot --headless --path . --script res://tests/first_swing_smoke.gd
& $godot --headless --path . --script res://tests/m2_sites_smoke.gd
./tests/device/verify_m3_s22.ps1 -Device <adb-device> -ServerPort 5039
```

All 47 desktop checks passed across the four fixtures. They include duplicate and stale settlements, checking that an uncommitted staging file is ignored, simulating a blocked save write with an unchanged wallet, retrying the same write successfully, recovering a truncated latest slot, rejecting a newer schema, and waiting for the collapse queue.

The physical S22 runner passed all 18 checks. A first-launch swipe completed First Swing at three stars and saved 220 coins. Result taps left the same receipt and balance. Rapid Replay taps issued one new attempt, and clearing it earned 64 more coins. The next contract opened Loading Bay without issuing a reward. Force-stop and relaunch preserved 284 coins, the paid receipt and best stars. Ending an unfinished attempt saved a zero-reward result, and Retry opened a fresh attempt. Ten subsequent retries advanced the attempt number exactly once each while preserving the balance and last receipt.

This run used the portrait debug layout. It verified process restart after a committed reward; the failed-write and corrupted-slot cases were exercised in the desktop fixture. The dedicated achievement bus and synthesized completion cue are in this build. Audible quality, landscape, and the proposed gesture overhaul need their own physical playtest.

Device evidence is in `build/m3-s22-verification.log` and `build/m3-s22-contact-sheet.jpg`. Manifest output is in `build/m3-apk-permissions.txt`.

## Landscape and gesture acceptance, 2026-12-11

Tested the 0.5.0 ARM64 debug APK on the S22 at 2340 × 1080. Final SHA-256 `F9D9D765CEE70D46C2D89548938E6031012009FFEFBD99B98280FB88062F8D78`. Installed in place under the existing package and signing identity.

```powershell
& $godot --headless --path . --script res://tests/landscape_gesture_smoke.gd
./tests/device/verify_landscape_s22.ps1 -Device <adb-device> -ServerPort 5039
```

Compile and push the `S22Touch.java` fixture using the earlier device instructions. The runner applies Android display rotations 90° and 270° after app startup and restores the prior preferences. The cutout inset moved from 81 px on the left to 81 px on the right. The captured HUD cleared both insets. This is a physical device render test using Android rotation controls.

All nine Android checks passed. A second finger took over a drag already started in Drive. It moved the camera and changed zoom to 0.68 without a drive, height, swing or detachment event. Moving the final finger alone before lifting still dispatched no crane action. Double-tap reset orbit and zoom. A canceled Android swipe committed no swing. Up and down moved the cable targets in opposite directions without adding swings. A fast horizontal swipe released exactly one Loading Bay support. Its short debug measurement window was 10.35 ms p95 and 13.34 ms worst frame.

The initial upgraded launch showed 712 coins, matching the pre-install snapshot. The subsequent controlled run started and ended at 904 coins with the same best stars and latest paid receipt. It used a partial demolition to avoid a test payout. The career schema remains version 1. Gesture sensitivities use a separate local configuration.

All 56 desktop checks passed across the gesture fixture, career, site, First Swing and structure fixtures. The gesture fixture covers signed diagonal bias, fast versus slow input, physical hits from both horizontal directions, camera takeover through final lift, cancellation and reset. Device evidence is in `build/landscape-s22-verification.log`, `build/landscape-s22-gestures.json`, `build/landscape-s22-collapse.log` and `build/landscape-s22-contact-sheet.jpg`.

## 0.6.0 awards and collision acceptance

- Run `--headless --script tests/pendulum_ccd_smoke.gd --fixed-fps N` for N = 20, 30 and 60. Each run registered 120/120 maximum-speed contacts, zero samples beyond intact or pending static boxes and at most 0.027 m cable deviation. This fixture is scoped to static primitives at three thicknesses, including edge strikes. It does not cover moving debris, low/medium material calibration or device thermal soak.
- `m3_contract_smoke.gd` covers precision, atomic XP/coin/medal/best updates, duplicate and stale receipts, write retry and corrupt-slot recovery. `landscape_gesture_smoke.gd` and `m2_sites_smoke.gd` passed with the rigid-body constraint. The former confirms left and right swipes physically strike and two-finger camera motion leaves the crane alone.
- Use the S22 setup in the landscape test, install the new APK in place, read both save slots with `run-as` and compare the highest valid revisions. One rear-area horizontal swipe from (1270,670) to (1700,670) in 240 ms on First Swing earned three stars. Cold relaunch retained the paid receipt, 968 coins and 320 XP. The app data stayed on the phone.
- For Stack Yard, enter Career → Contracts → Stack Yard. Repeat the same swipe at default crane position. The final S22 build released 37/37 pieces and displayed Major Collapse, three stars and the Gold Chain Reaction banner. The receipt granted 64 coins, 40 XP and Foundry Gold. The S22 screenshots are in `build/awards-s22-final-review.jpg`.
- Installed debug APK SHA-256 `9FFB351AC2C9CEC1A31103AC5537363C68461DD68CDB5494087E610C6FB1F385`. The package declares VIBRATE and has no INTERNET permission. The manifest uses the adaptive launcher icon. Award dates in this build use UTC.
- Physical S22 checks toggled reduced motion and vibration on and audio off, cold-launched into the persisted settings, and restored the previous defaults. Both equipment unlocks displayed as equipped and the crane showed its gold finish after relaunch. Vibrator strength and listening quality still need a hands-on playtest.
- The desktop career fixture reached the top rank and all five medal tiers using valid settlements. No duplicate callbacks advanced XP or medal counts.
- Loading Bay held at 1/13 after the first swipe. After a left Drive swipe from (310,1010) to (133,1010) in 285 ms and a second swing, the device reached 13/13 in two swings. The new three-star record granted 84 coins, 40 XP and Platinum Site Master. The saved profile reached 1,116 coins, 400 XP and three perfect sites.

## 0.7.0 contract audit and playtest

The catalog replaced layout and scoring switches with five `ContractSpec` resources. The live briefing displays the authored geometry and supports touch orbit without issuing an attempt. The desktop rendered preview changed orientation without claiming an attempt. The playtest used the real crane, cable constraint, solid contacts, queued structural releases and offline settlement.

| Contract | Scored pieces detached | Swings | Stars | Verified interaction |
|---|---:|---:|---:|---|
| First Swing | 2/8 | 1 | 3 | Base hit and one dependent drop |
| Cedar House | 7/7 | 1 | 3 | Wooden sill and six dependent pieces |
| Loading Bay | 13/13 | 2 | 3 | Deck holds after one support, then falls after repositioning |
| Stack Yard | 37/37 | 1 | 3 | 36 dependent pieces in one tower chain |
| Service Lane | 3/3 | 1 | 3 | Orange barrier hit, two dependent pieces, cabinet intact |

The first Service Lane run struck the high marker for 20% progress. Moving the marker behind the barrier changed the initial physical contact to the intended barrier. Desktop constraint fixtures exercised restricted-zone mastery loss, the three-swing limit, paused deadlines and salvage settlement. The content validator, save tests, keyboard and gesture smoke tests, debris-budget tests and 120-contact CCD rerun passed. Timed and salvage need their first playtested jobs.

The 0.7.0 APK installed in place on the Galaxy S22. Its SHA-256 is `BC9ED077DA7D5F35520502476EAC8807CB7FDED876B8562B6986DA6AB667D8A1`. The Android lock screen blocked this build's touch playtest. Preserve app data and validate briefing orbit, rewards and all five solutions on the phone once unlocked. The 0.6.0 Android test above is historical evidence for the shared controls and first three structures.

## 0.7.1 orientation and S22 campaign pass

The S22 followed requested Android portrait and landscape rotations at 1080 × 2340 and 2340 × 1080. Dragging the live preview changed its view without issuing an attempt or altering coins. The desktop renderer also passed a portrait–landscape–portrait resize without dragging. Android rotation settings were restored after the run.

The S22 player workflow opened each briefing, started each job via its real UI and used swipe controls to earn three stars on all five. Swing counts matched the desktop table. Loading Bay's first swing removed a single support, Drive moved the crane across the bay, and the second swing completed the objective. The resulting save recorded 1,748 coins, 920 XP and all five three-star ratings. No game script errors appeared in the captured log. The existing save format remains version 2.

The final signed 0.7.1 APK with preview redraw is `build/demolition-king-0.7.1-rotation.apk`, SHA-256 `5B8ED156429F7B9AD51F70E26DD4A1FBFEC1FE9684C2763B177A1846E48B381F`.

The final APK also completed a separate portrait First Swing replay by touch. It earned three stars and one normal replay grant of 64 coins and 40 XP, for 1,812 coins and 960 XP after the test.

The S22 saved the in-game Portrait choice across a force-stop and cold relaunch. Follow device was then restored, and the game was relaunched into the briefing.

## 0.8.0 timed and salvage acceptance

The desktop base-crane campaign passed seven three-star results. Old Garden Wall collapsed 5/5 modules in one swing before the mastery limit. Salvage Bay released 3/3 and registered the moving steel crate at rest in the recovery bay in one swing. The same run emitted 47 stone, 3 timber and 4 steel landing cues from actual solver contacts. The field failure test exercises the authored 25-second limit, pause, and a real raised crane strike into the crate. Both failures grant zero coins.

Run `tests/pendulum_ccd_smoke.gd -- --moving-debris` with `--fixed-fps 20`, 30, and 60. Each cadence registered 120/120 moving contacts and momentum transfers, zero observed pre-contact pass-through samples and 4 mm peak rope error. These fixtures use moving boxes with central and edge approaches. They do not model every trajectory a player can produce.

Signed final debug build SHA-256 `EFEE78D3F60E90DA1698AFA32A5E5DEF492354CA249C08BFDA87CEA11466F5E3`.

The final S22 APK installed without clearing data. **More contracts** reached Old Garden Wall, which advanced to the Salvage Bay briefing. Both earned three stars by touch. On a Salvage Bay replay, a vertical swipe raised the cable before the next strike. The damaged-crate result awarded zero stars and left the wallet at 2,252 coins with unchanged XP. The app log covers the run and device rotation settings were restored.

## 0.9.0 Residential contract playtest

The validator accepted all thirteen authored resources. The desktop base-crane regression passed the full set. The new routes were:

| Contract | Detached pieces | Swings | Stars | Route |
|---|---:|---:|---:|---|
| Timber Shed | 5/5 | 1 | 3 | Use a lighter horizontal swipe on the timber brace |
| Keep the Gate | 3/3 | 1 | 3 | Strike the orange pier and preserve the gate and access strip |
| Brick Duplex | 7/7 | 2 | 3 | Strike the right support, Drive left, and strike again |
| Corner Row | 7/7 | 2 | 3 | Clear the two terraces before the mastery deadline |
| Small Storefront | 4/4 | 1 | 3 | Raise the ball by about 0.25 m to strike the bracket above the counter |
| Courtyard House | 9/9 | 2 | 3 | Reposition across both wings and spare the fountain while releasing a five-piece chain |

The save regression confirms the combined Courtyard House mastery loses its third star when the protection condition is breached. The signed APK SHA-256 is `31093FB917F63BEAE8B00B2E0CABC852EBEF89A84B8F96623B0F06C122DE734B`.

The final APK installed over the existing Galaxy S22 career. The portrait run used the saved in-game Portrait choice and left Android rotation settings alone. Timber Shed, Keep the Gate and Small Storefront earned three stars. Brick Duplex reached 3/7 after the first support. Corner Row and Courtyard House were exercised from their actual portrait briefings. The two-swing S22 runs remained incomplete after repositioning. Their desktop golden paths still pass. The next device playtest should measure the commanded drive displacement and verify second-strike alignment while the ball is returning.

## 0.10.0 mobile control and briefing pass

Godot 4.7.2 rendered the full-screen briefing in desktop portrait and landscape. Content validation passed all 13 resources. Gesture checks verify power by pull distance, independent camera and hoist ownership, touch cancellation, pinch isolation and joystick release. The three affected jobs each saved three stars in the desktop portrait-control scene test using two swing releases and one held joystick movement. The measured reposition was about 1.42 m left.

The Blender GLBs contain 1,320 triangles for Brick Duplex, 1,892 for Corner Row and 2,332 for Courtyard House. No scene wiring adds physics bodies for these meshes. Signed APK SHA-256 `BD830D606D4894255941164CB81FDEC4978F0E0A74C6B2D54198568557D8F0C2`.

The final 0.10.0 APK installed over the existing S22 career. The physical portrait run stayed at 1080 × 2340 and used the player's saved Portrait setting. The full-screen briefing changed its view after a camera drag without issuing an attempt. Brick Duplex, Corner Row and Courtyard House each saved three stars in two swings. Logcat recorded a left joystick displacement of about 1.39 m. The next swing reported the same crane position, confirming movement stopped on release. No app settings changed during the run.

## 0.11.0 Commercial contract playtest

The content validator accepted all 16 resources. The real-time desktop portrait-control regression paid three stars for the three new jobs. The save regression checked that demolition alone cannot finish Clear the Drive. It waits for the physical clearance result. Warehouse Row released 14/14 pieces with a 12-piece chain. Clear the Drive removed 3/3 and verified the marked lane. Loading Dock removed 3/3 and recovered the steel crate.

The Blender exports use five material batches and 2,616 triangles for Warehouse Row, six batches and 648 triangles for Clear the Drive, and six batches and 2,464 triangles for Loading Dock. The current signed APK SHA-256 is `745475BBE4E94D95259318A31092960F63B732F7B0198EBFC1BAA705518B8FFD`.

The 0.11.0 APK installed and cold-launched on the Galaxy S22. The playtest used the saved Portrait mode at 1080 × 2340. Dragging the Warehouse Row preview left the attempt counter untouched. Warehouse Row paid three stars in two swings. Clear the Drive and Loading Dock paid three stars in one swing apiece. Their physical clearance and recovery gates settled before the receipt. The before and after settings files matched. The final career held 4,232 coins and 3,160 XP. The existing loading bridge, tower debris cap, release budget and retry smoke checks passed on desktop.

## 0.12.0 Commercial contract playtest

The content validator accepts 19 contracts. The desktop base-crane regression cleared all 19 at three stars. Concrete Office detached 10/10 pieces in two swings, with eight pieces released in the mezzanine chain. Three Swings detached 9/9 in exactly three swings. Glass Annex detached 7/7 in a single raised swing and the physics fixture observed a glass debris contact. The offline regression checks that Three Swings awards zero stars if a frame remains after three swings.

The exported Blender GLBs contain 924 triangles across three material batches for Concrete Office, 1,080 triangles across four batches for Three Swings and 1,188 triangles across six batches for Glass Annex.

The S22 was exercised at 1080 × 2340 using its saved Portrait preference. The briefing camera moved without issuing an attempt. Concrete Office paid three stars in two swings. Three Swings reached the swing limit with the last gate still standing and paid zero. After tuning the last frame, it paid three stars in three swings. On the passing route, the joystick moved 1.42 m left and then returned to 1.08 m right of the start. The ball had about four seconds to settle before the last release.

Glass Annex's first device clear scored two stars after rubble hit the protected sill. After moving the sill to the side of the debris path, a one-swing replay paid three stars. Its saved result awarded 84 coins and 40 XP under the existing replay and mastery rules. The final save contains three-star bests for all three new contracts, with 4,936 coins, 3,780 XP and 19 perfect contracts. The final replay left the orientation and feedback file byte-for-byte identical. The structure graph, debris cap, release budget and offline save regressions passed.

The final signed S22 APK SHA-256 is `9A2BD1EF197346B094B7D152F7D1F815E46B2713C1D0496DB1BD441E93B11064`.

## 0.13.0 Commercial completion

The content validator accepts all 22 contracts. The desktop portrait routes release 4/4 modules in Narrow Service Lane, 9/9 in Split-Level Store and 13/13 in Deadline Depot. Narrow Service Lane waits until the marked lane is clear and debris settles outside it. Split-Level Store records the lower loading pier before the raised gallery hanger. Deadline Depot releases a 12-piece chain from the transfer plinth.

Each Blender export has five material batches. Narrow Service Lane has 1,064 triangles, Split-Level Store has 1,276 and Deadline Depot has 1,576.

The desktop campaign regression earned three stars on all 22 contracts. The idle Deadline Depot fixture stayed active before 26 seconds and settled with zero payout when the clock expired. Offline save and duplicate-reward regression checks passed.

The signed 0.13.0 APK installed on the S22. The device test used the saved 1080 × 2340 Portrait layout. Orbiting the briefing left the attempt count unchanged. Narrow Service Lane's initial route demolished all four modules but did not clear the lane. The shorter, 1.32 m left reposition on the retry delivered three stars in two swings. The six-second impact sample measured 11.18 ms p95 frame time, peaked at two active debris bodies, retired all four and recorded no escaped pieces.

Split-Level Store saved three stars in two swings. Its recorded hoist fraction increased from 0.15 to 0.37 before the second swing. Deadline Depot saved three stars in one swing and its idle replay expired with zero payout. The best, coins and XP survived the expired replay. The before and after orientation and feedback settings matched. The S22 career finished at 5,660 coins, 4,420 XP and 22 perfect contracts.

The final APK SHA-256 is `C20C77F37B4CA5496329E164157412D5262F81472AEBE6AD86A27C1F4C09C24F`.

## 0.14.0 Industrial and commercial visual verification

The thumbnail and results captures in `build/v014-comparison` are actual S22 screenshots. The 0.13.0 Deadline Depot reference shows the raised, walled platform and bottom popup. The 0.14.0 captures show the continuous street, the crane at larger scale, a smaller active HUD and an objectives-based results sheet. The comparison covers the shared presentation systems across representative contracts.

Use the readable machinery silhouettes and distinct work locations in [Construction Simulator 4](https://apps.apple.com/us/app/construction-simulator-4/id1607511516) as a reference for site legibility. The Industrial sites now have recognizable gates, a sorting conveyor and an extraction annex. Across legacy contracts, more structures still need individually modeled facades. For reward feedback, the [Candy Crush completion flow](https://community.king.com/en/candy-crush-saga/discussion/comment/351126) provides a reference for staged scoring and immediate onward navigation. Demolition King uses its own beveled stars, short chimes and actual contract criteria, with Replay and Next available through the reveal.

Godot's desktop campaign cleared all 25 contracts at three stars. The isolated portrait fixture cleared Factory Gatehouse at 7/7 in one swing, Sorting Yard at 4/4 with bin recovery in one swing, and Machinery Annex at 10/10 in two swings with an eight-piece structural chain. The S22 saved the same three-star outcomes in Portrait without modifying its feedback or orientation settings during those runs. Content validation and the offline save and gesture regressions passed.

The shared Blender streetscape uses eight material batches and 2,696 triangles. The new authored sites use 576, 880 and 648 triangles respectively. Godot imports mesh LODs and shadow meshes. The crane chassis uses 1,588 Blender triangles plus two MultiMesh track belts. These scenery changes add no dynamic bodies.

Landscape and Reverse landscape rendered on the S22 at Android rotations 90° and 270°. The 81 px cutout inset moved sides, and both layouts kept controls inside their safe areas. An open-site pinch started over the swing zone and reported zero swings and zero detached pieces. Stack Yard then cleared 37/37 pieces with one direct plinth strike. The reverse-landscape capture measured 416 frames over 4.33 seconds, p95 13.90 ms, p99 17.17 ms and max 25.23 ms. The 24-body cap held, the entire queue drained, all 37 pieces retired and zero escaped.

The Android debug build is 0.14.0, version code 15. The signed branded APK SHA-256 is `7A51833B3F46F3942B1DE35258D6E146553D2595B9677424A2252539F17CCCCB`. Orientation testing used the app's own choices while the system rotation lock remained in place.

## 0.15.0 Late Industrial playtest and facade verification

The real-time desktop campaign earned three stars on all 28 contracts. The new routes also passed the desktop Portrait and Landscape touch fixtures. Twin Towers finished 28/28 in two swings with a 14-piece chain, a peak of 17 active debris bodies, and no escaped pieces. Workshop Strip finished 6/6 in one raised strike. Clear Access finished 4/4 in two swings after the marked approach cleared. The content validator and the offline save and reward checks passed.

The First Swing, Cedar House and Loading Bay asset diff preserved their original positions, shapes, support links, materials, resistances and weights. Godot previewed the new masonry joints, window casing and freight ribs in both orientations. The desktop briefing screenshots are in `build/v015-s22`. The corrected Twin Towers framing uses the top of the authored modules to fit both tower crowns.

The signed framing revision `build/demolition-king-0.15.0-final.apk` installed over the existing build on the physical Galaxy S22. Its SHA-256 is `1D289CBEC094BCE9A2199783F620702DEFC46399052A580AA48FA8E773245107`. Android reported version 0.15.0, code 16. The save stayed at revision 126 through installation, with 25 perfect contracts, 6,448 coins and 5,100 XP.

An ADB touch driver exercised the live Android controls at 1080 × 2340 in Portrait and 2340 × 1080 in Landscape. The playtest covered both Twin Towers footings, Workshop Strip's raised strike and Clear Access's lane-clear requirement. Every run earned three stars. Frame times come from the game’s collapse telemetry.

| Contract | Orientation | Swings | Pieces retired | Peak active debris | p95 frame time | Max frame time | Sample window |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Twin Towers | Portrait | 2 | 28/28 | 20 | 12.41 ms | 22.73 ms | 5.25 s |
| Twin Towers | Landscape | 2 | 28/28 | 16 | 13.26 ms | 16.79 ms | 5.35 s |
| Workshop Strip | Portrait | 1 | 6/6 | 6 | 13.08 ms | 15.94 ms | 2.10 s |
| Workshop Strip | Landscape | 1 | 6/6 | 6 | 14.08 ms | 16.33 ms | 2.09 s |
| Clear Access | Portrait | 2 | 4/4 | 2 | 12.73 ms | 17.41 ms | 6.00 s |
| Clear Access | Landscape | 2 | 4/4 | 2 | 13.81 ms | 16.08 ms | 6.00 s |

No pieces escaped or waited for a debris slot. The largest release rate was four pieces per physics tick. Each Portrait completion awarded 220 coins and 200 XP. Each Landscape replay paid its 64-coin and 40-XP replay reward. The final save held 28 perfect contracts, 7,300 coins and 5,820 XP at revision 138. The cold launch added no attempt or reward, and the original in-game settings and Android Portrait lock were restored. The playtest logs and result screenshots are in `build/v015-s22`.

## 0.16.0 campaign finale, desktop

All results below are desktop runs of Godot 4.7.2 in Compatibility mode at the headless fixed step. No Android device or emulator ran this build. Commands:

```sh
GODOT="C:/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --script res://tests/validate_contract_content.gd
"$GODOT" --headless --path . --script res://tests/final_contracts_smoke.gd
"$GODOT" --headless --path . --script res://tests/contract_campaign_smoke.gd
"$GODOT" --headless --path . --script res://tests/portrait_contract_controls_smoke.gd -- --finale
"$GODOT" --headless --path . --script res://tests/portrait_contract_controls_smoke.gd -- --finale --landscape
"$GODOT" --path . --script res://tests/framing_capture.gd -- --site=28 --mode=briefing --size=540x1170 --out=<file>
```

| Fixture | Result |
|---|---|
| Content validator | 30 contracts accepted. Final Shift 18 modules, King's Contract 15. |
| Full campaign, real time | 30/30 at three stars, exit 0. |
| Final Shift, golden route | 18/18, 100%, 2 swings, 3 stars, chain 16, 4.41 s active. |
| King's Contract, golden route | 15/15, 100%, 2 swings, 3 stars, chain 13, 6.69 s active, approach clear. |
| Final Shift, three swings | 2 stars and a reduced replay payout. |
| King's Contract, idle | Timer expiry, zero stars, zero coins, best preserved. |
| Settlement | First mastery 220 coins, duplicate settlement leaves 220, distinct two-star replay pays 56. |
| Final result sheet | Shows "Campaign complete" and its primary action returns to First Swing. |
| First Swing, structure graph, M2 sites | 13, 4 and 7 checks pass. |
| M3 save and reward fixture | 43 checks pass. |
| Gesture and field failures | 10 and 3 checks pass. |
| CCD contacts at 20 and 60 fixed FPS | 120/120 impacts, zero pass-through, 0.027 m peak cable error. |

Authored routes, from the real crane and the touch fixture:

- Final Shift: a normal-height swing on the concrete `ForgeFoot`, a 72-tick left drive (about 1.42 m), a short upward hoist drag of 0.25, then a full swing on the steel `ChargingHanger`. The gantry stays up until both supports release.
- King's Contract: a normal-height swing on `CrownAbutmentEast`, the same left drive, then a full swing on `CrownAbutmentWest`. The crown span and its frame fall as one chain and settle outside the marked approach.

Collapse telemetry for the finale fixture, headless:

| Contract | Peak active debris | Peak queued | Releases per tick | Retired | Escaped | p95 frame | Max frame |
|---|---:|---:|---:|---:|---:|---:|---:|
| Final Shift | 17 | 16 | 4 | 17 | 0 | 7.67 ms | 21.03 ms |
| King's Contract | 14 | 13 | 4 | 13 | 0 | 7.71 ms | 21.09 ms |

Campaign material landings were 113 stone, 26 timber, 85 steel and 6 glass contacts. The Final Shift window reported a 589 ms physics monitor peak in one portrait run while its worst frame was 21 ms, so that monitor value is treated as a headless artifact and needs a device measurement.

The briefing and live-site captures in both orientations used `tests/framing_capture.gd` at 540 × 1170 and 1170 × 540. The breakable structures, protected props and the marked approach are inside the frame. The approach marking sits to the left of the crane because the crane body hides any marking placed directly under it.

Scene fixtures no longer share a career. Each one sets `ContractSave.override_path` to a random `user://test-<name>-<id>` path before it loads a scene and removes its files at exit. Two fixtures can now run at the same time. The old shared-save failure (one false Clear Access result in a combined run) came from two writers on `user://career`; the override removes that cause.

## 0.17.0 startup and menu

```powershell
& $godot --headless --path . --script res://tests/menu_flow_smoke.gd
& $godot --path . --script res://tests/framing_capture.gd -- --mode=scene --scene=res://scenes/ui/main_menu.tscn --size=540x1170 --out=<file>.png
```

- `menu_flow_smoke.gd` passes 38 checks. It confirms the splash loads the main menu, the menu offers exactly the five implemented destinations, the primary action is Continue career or Start career, every hub opens its requested tab, the back label reads Main menu, and each hub returns to the menu.
- Startup is covered end to end in headless mode only. The splash holds for at least 1.5 s while the menu scene loads on a worker thread.
- Captures at 540 × 1170 and 1170 × 540 show the 3D site, the crane, the hanging ball, the sky and the textured ground with the menu panel. The panel no longer overflows the frame after the reference canvas was fixed to 1080 × 1600 and 1920 × 1080.
- Regression fixtures still pass: first swing, structure graph, portrait contract controls, landscape gestures, content validator (30 resources).

## 0.17.1 Final Shift brace

```powershell
& $godot --headless --path . --script res://tests/final_contracts_smoke.gd
& $godot --headless --path . --script res://tests/validate_contract_content.gd
```

- The content validator now checks that every `braced` entry names two scored modules and that the held module is not its own pin. Final Shift validates with its new entry.
- `final_contracts_smoke.gd` adds a blocked-first route. Driving left, hoisting and striking the hanger first spends one swing, records at least one brace block, keeps the hanger on the target layer and detaches nothing.
- The same fixture confirms the golden route still clears 18/18 in two swings with a 16-piece chain and three stars, and that dropping the forge foot empties `braced_until`.
- A close-up capture put a temporary camera next to the brace midpoint and showed the steel strut between the foot and the hanger. The temporary script was deleted.

## 0.17.2 King's Contract approach measurement

A temporary headless probe (deleted after the run) opened `kings_contract.tscn`, ran one route, waited 12 s for the debris to settle and printed every settled debris rectangle and the lane intersection count.

| Route | Detached | Swings | Stars | Lane pieces |
|---|---:|---:|---:|---:|
| Authored: east, left drive, west | 15/15 | 2 | 3 | 0 |
| Extra swing 1.4 s after the second | 15/15 | 3 | 2 | 0 |
| Third swing after driving left / forward / into the pile | 15/15 | 3 | 2 | 0 |
| Lower second strike | 15/15 | 2 | 3 | 0 |
| Wide left drive | 14/15 | 2 | 0 | 0 |
| Reversed order | 1/15 | 2 | 0 | 0 |
| First strike on the span | 0/15 | 1 | 0 | 0 |

The extra swings produced no new direct hit, so the ball never reached the rubble. A grid search of 1.6 × 1.2 m lanes over x −3.6..0.8 and z −2.6..2.6 found zero lanes that the authored route keeps clear and a careless route fouls with two or more pieces.

`final_contracts_smoke.gd` keeps the authored route at three stars and now asserts that settled debris stays at least 0.5 m outside the lane. The measured gap is 0.87 m. Rerun the probe before changing the abutments, the span supports or the cascade drift.

## 0.17.3 isolated test careers

```powershell
& $godot --headless --path . --script res://tests/contract_campaign_smoke.gd
& $godot --headless --path . --script res://tests/final_contracts_smoke.gd
& $godot --headless --path . --script res://tests/menu_flow_smoke.gd
```

- `tests/contract_campaign_smoke.gd`: 30/30 contracts at three stars, exit 0. Material contacts: 115 stone, 29 timber, 86 steel and 5 glass.
- `tests/final_contracts_smoke.gd`: `FINALE FAILURES: 0`.
- `tests/menu_flow_smoke.gd`: 38 checks pass. Because the fixture now starts with a new career, the first menu button is "Start career" rather than "Continue career".
- `tests/first_swing_smoke.gd`: 13 checks pass. `tests/m2_sites_smoke.gd`: 7 checks pass. `tests/landscape_gesture_smoke.gd`: 10 checks pass.
- Parallel check: First Swing and the M2 sites fixture ran at the same time. Both exited 0 and no `user://test-...` files remained afterwards.

This change only affects test fixtures. The real game still writes to `user://career`.

## Standard test run

Run `tests/run_standard_tests.ps1` from the project root. It runs all 14 fixtures headless, each in its own process, and does not stop at the first failure. The briefing layout check runs for all 30 contracts at 1170x540 and 540x1170 (`framing_capture -- --all-sites`), and the portrait fixture runs with `--finale`. After the Godot tests it runs `tests/check_loop_seams.py`, which checks each sound loop for a click or silence at the seam. Logs are in `build/standard-tests/`.

Each fixture prints one exact verdict line, `TEST PASS <fixture> checks=<n> failures=0`, and the runner passes a test only on exit 0 plus that line. Campaign also prints `contracts=<n> three_star=<n>` and framing prints `sites=<n>/<total>`; the runner checks those counts match. On failure the runner prints the last 20 lines of the test log. Each test has a time limit (`-TestTimeoutSeconds`, default 600); a hanging test is killed and counts as a failure, so it cannot block the run. Up to 3 tests run at the same time (`-Jobs`); each fixture uses its own save file. Set `-Jobs 1` to run one at a time.

The runner also fails if a `.gd` test file in `tests/` is not in its list, so a new test cannot be forgotten. The run exits 1 if any fixture or the seam check fails.

The standard run is headless only and draws no picture. For the windowed PNG path, run the slow check by hand: `tests/run_slow_capture.ps1`. It draws one briefing at 1170x540 in a real window and passes only if the PNG is written.

## 0.17.5 review verification

The full desktop campaign earned three stars on all 30 contracts. Final Shift released 18/18 modules in two swings with a 16-piece chain. King's Contract released 15/15 in two swings with a 13-piece chain. The 34-check finale fixture also verified an actual low strike can foul the lane. A separate controlled obstruction kept King's Contract active at 100% demolition with zero stars. The menu smoke checked the Error302 Studios splash and that a two-star clear advances Continue to the next uncleared briefing.

The content validator accepted 30 contracts. The save, portrait and landscape gestures, CCD, debris budget and briefing layout fixtures passed. Layout checks covered all 30 briefings in both main orientations, plus six compact cases. Actual desktop renders of the menu and both finale briefings are in `build/review-menu-*` and `build/review-briefing-*` at 1170 × 540 and 540 × 1170. Six audio loop seams and 43 asset fingerprints passed the local Python check. The headless menu fixture passed but emitted ObjectDB warnings at exit. Device audio and sustained memory usage still need measurement.

The standard runner passed all 14 Godot fixtures and its Python audio check. The Android export `build/demolition-king-0.17.5-review.apk` reports version 0.17.5 and code 23. Signed APK SHA-256 is `F26894235D1BEF14E7300EF0636C65E97E48194B95A0BB89E36A40F2D991E586`. The package and signing certificate match the 0.15.0 S22 build, and the only declared permission is vibration. Installation, Android safe-area behavior and frame times on the S22 remain pending.

## 0.17.7 overhaul verification

The 0.17.5 checkpoint is `7954507`. The desktop comparison used Godot 4.7.2, a temporary project override and the same authored scenes. The table records peak cable radial error at 30 fixed render FPS before the manifold change. Each cell represents 120 impacts with zero pass-through samples, and all 120 moving cases transferred momentum in each run.

| Backend | Physics ticks per second | Solid targets | Moving debris |
| --- | ---: | ---: | ---: |
| Godot Physics | 60 | 27 mm | 4 mm |
| Godot Physics | 120 | 13 mm | 1 mm |
| Jolt | 60 | 16 mm | 3 mm |
| Jolt | 120 | 7 mm | 1 mm |

After the manifold change, both backends passed 120 solid, 120 oblique and 120 moving-target contacts at each of 20, 30 and 60 fixed render FPS with 60 physics ticks per second. The oblique test uses a 28° wall angle and a 24° swing angle in the opposite direction. It checks crossing in the panel's local frame and allows movement around the edge. Peak radial error in that fixture was 16 mm for Godot Physics and 11 mm for Jolt. The solid and moving-target 60 Hz peaks stayed at the corresponding table values. The initial oblique probe began partly inside thick targets and used an unrotated crossing plane. The reported results use the corrected geometry.

Both backends passed the bridge support and Stack Yard body-budget tests. At fixed 60 render FPS, Godot Physics cleared 30/30 at three stars and Jolt cleared 26/30 at three stars. Jolt recorded zero stars on Three Swings and King's Contract, and two stars on Split-Level Store and Twin Towers after protected objects were breached. The shipping backend stays at Godot Physics 60 Hz. These fixtures provide no mobile CPU, GPU or thermal comparison.

For repeatable coverage, run `tests/pendulum_ccd_smoke.gd` normally, with `-- --oblique` and with `-- --moving-debris`. For backend or tick comparisons, use an isolated `override.cfg` under `[physics]` with `3d/physics_engine="Jolt Physics"` or `"GodotPhysics3D"` and `common/physics_ticks_per_second=60` or `120`. Remove the local override before exporting. Raw comparisons and final results are under `build/overhaul/`.

The final campaign passed 30/30 again with brick added to the physical material contact check. The validator accepted 30 contracts, the gesture fixture passed 16 checks, and the reward, finale, debounce, bridge, debris and menu checks passed. The left-handed tests cover tall Portrait and wide Landscape safe areas, swipe direction, hoist direction and pinch isolation. The desktop visual probe used a real Stack Yard strike and recorded a 36-piece chain, 37 total releases, peak shake of about 56 mm, and a return to zero. Disabling shake kept camera offset at zero through the second collapse. A separate render verified dust, brick chips, shards and sparks, and the isolated settings probe preserved legacy portrait/master-audio values and reloaded the new preferences. No Android device was online during this pass.

Signed ARM64 debug build `build/demolition-king-0.17.7.apk` reports code 25 and declares only vibration permission. `apksigner` verified the same debug certificate as 0.17.5. APK SHA-256 is `1A4EC83BFC995E8AF69D9E6EE8D8FC290DB476A3C6E576027445B12962C218B1`. Physical installation, haptics, audio balance, thermal behavior and before/after device frame times remain open. The fixed-FPS desktop runs are functional evidence.

## 0.17.8 desktop review · 2026-12-12

Ran `./tests/run_standard_tests.ps1 -Jobs 3` with the Godot 4.7.2 console path and isolated user data. STANDARD TESTS PASS across 14 Godot fixtures and check_loop_seams. Campaign 30/30 three stars. Final Shift released 18/18 and King's Contract 15/15 in two swings each. Menu 42/42 including dispatch payout, partial and perfected replays. Briefings 66/66 after correcting two 640×360 clipping failures. Rechecked menu and captured both orientations after final slider styling.

Desktop OpenGL captures in local `build/ui-review/` include 960×480 and 420×860 home, catalog, settings, briefing, King's Contract and Stack Yard. The before directory has the original four UI screens. Also reviewed 540×720 tablet framing. A separate isolated save with 30 perfect jobs and one replay showed 30 unique clears, direct replay navigation and a completed Commercial filter at 33/33. Reopening Settings restored 140% swipe and 70% camera. Godot still reported ObjectDB exit warnings in some test processes. A verbose menu run listed 12 RefCounted objects at exit. Device memory and touch behavior remain unverified.

Android Debug export signed and verified. Version 0.17.8 code 26, ARM64, VIBRATE only, same certificate as 0.17.7. APK SHA-256 `9658A897F075FA2D500182B8EBE553EB4AFC88F6DFA531A424FFD169B380B162`. No device listed by `adb -P 5039 devices -l`.

## 0.17.9 S22 tests · 2026-12-12

APK SHA-256 B975E11B86750ED1E53BE74C5FB8C43B83478A595DE4A9B0327F691D2F6240B7. SM-S901U, code 27 confirmed via ADB. Three-star runs using Android touch input and the project S22Touch driver. Values in ms come from M2_METRICS and include only its strike windows.

| Site | Orientation | Pieces | Swings | p95 | Worst | Peak active |
| --- | --- | --- | --- | --- | --- | --- |
| Final Shift | Portrait | 18/18 | 2 | 19.27 | 31.72 | 17 |
| King's Contract | Portrait | 15/15 | 2 | 18.21 | 26.96 | 14 |
| Final Shift | Landscape | 18/18 | 2 | 20.61 | 37.50 | 17 |
| King's Contract | Landscape | 15/15 | 2 | 19.15 | 31.01 | 14 |
| Stack Yard | Landscape | 37/37 | 1 | 20.93 | 31.55 | 24 |

Earlier King runs included an interrupted one-star clear and a two-star clear with full demolition while waiting for lane settlement. Neither counts as a mastery pass. Replay improved the stored rating and the cold launch retained 30 perfect jobs and 7,820 coins. After the three landscape replays the latest receipt was revision 154 with 8,012 coins and 6,375 XP. Portrait restored in-game. No Android system setting change. Neither sustained 60 FPS nor the subjective audio/haptics review is signed off.

Local captures and logs live in build/fracture, including before.png and after.png for the Final Shift briefing, portrait-forge.png, king-retry.png, wide-forge.png, wide-king.png and stack-live.png. The desktop standard suite passed all 14 fixtures, 30/30 three-star routes and the audio check. M2 now asserts 85 checks. Final lighting and facade cleanup received an additional rendered desktop check. The short capture helper reported resource warnings at exit.

## 0.18.0 · 2026-12-13

Standard runner passed 15 Godot fixtures plus the audio loop check. Crane campaign 30/30 three-star routes. The new excavator_smoke passed 10 checks with independent test preference and career paths. It verifies the XP gate, unlock, disabled crane ball, overlapping input rejection, one-hit wall, two-support bridge, saved results and fallback to crane. Desktop captures confirmed the garage initially rendered a blank swatch on selection. Refreshing after layout and a side camera fixed it. Reran 66 briefing checks, 10 excavator checks and 42 menu checks after that fix. Fast fixed-FPS startup originally exhausted the test's simulated frame limit before the real splash hold. The fixture now uses a real 12-second deadline and passed at normal speed and fixed FPS. Some Godot exit warnings persist.

Signed build 28, arm64-v8a, VIBRATE only, unchanged package and signer. Final SHA-256 543D35330F20601051E49E3901A25B5DCD4BECAED74AF519AB7EDA00C6603188. Device tests still apply only to code 27.

### Provisional owner-brief review

Internal evidence scale from 0 (absent) through 5 (functional with evident gaps) to 9 (commercial target verified on the device matrix) and 10 (target exceeded). These are development judgments. The phone observations use 0.17.9 and the new fleet views are desktop-only.

| Area | Score | Evidence and limitation |
| --- | --- | --- |
| Machinery | 6 | Both tracked models render and articulate. Bucket lacks full linkage and dozer is absent. |
| Gestures | 7 | Both S22 finale routes passed in both layouts. Pager friction observed and fix awaits phone. |
| Physics | 7 | CCD regression and 37-body collapse passed. Late settlement can cost timed mastery. |
| Puzzle design | 7 | 30 perfect desktop routes and protected and blocked-lane negative tests. Independent difficulty tests pending. |
| Environment | 4 | Stack Yard phone image shows sparse distant ground and repetitive neighbors. |
| Audio | 5 | Loop checks pass. Headphone and phone mix comparisons pending. |
| HUD | 6 | Counters visible with phone safe areas. Small briefing and reward copy. |
| Navigation | 6 | 42 menu checks and cold launch passed. Actual S22 list navigation exposed a hidden pager. |
| Rewards | 5 | Phone results show earned tiers and correct payouts. Boxed presentation and small objective rows persist. |
| Progression | 6 | Persisted 90 stars on S22, verified excavator unlock on desktop. Fleet incomplete. |
| Optimization | 5 | Debris budget held, measured landscape p95 19.15–20.93 ms misses 16.67 ms. |
| Commercial finish | 4 | First Swing is still a work in progress. No wider visual approval or release readiness. |
