# Demolition King

An offline demolition puzzle game and contractor career simulator. **Continue career** opens the briefing for the next unfinished contract. Drag the 3D preview to inspect the structure, then begin the job. **Contracts** lists all 30 playable contracts with district filters and personal bests. New profiles start in Landscape. **Settings → Screen orientation** also offers Portrait, Reverse landscape and Follow device.

Open `project.godot` with Godot 4.7.2 and press F6 with the contract scene open or F5 from anywhere.

| Action | Desktop | Android |
|---|---|---|
| Drive | I / J / K / L or left stick | Press and drag the floating joystick. Release to stop |
| Aim | A / D, Left / Right, or right stick | Pull the swing control sideways to bias the aim |
| Change height | Q / E or shoulders | Slide up or down on the separate hoist |
| Swing | Hold then release Space or A | Swipe over the right half of the site and release |
| Camera | Default follow view | Drag on the left, pinch anywhere over the site, or double-tap the left side to reset |
| Pause | Esc or Pause button | Back or Pause button |
| Reset | R | Pause, then Retry |

Pull farther for a stronger swing. Use Pause to adjust swipe and camera sensitivity. Each contract has a demolition target, an efficiency objective and a site-specific mastery objective. Aim at the supported base of the practice wall, Cedar House’s timber sill, both blue supports in Loading Bay, Stack Yard’s transfer plinth, Service Lane’s barrier, Old Garden Wall’s central pier, or Salvage Bay’s timber cradle. The Service Lane cabinet and striped zone are protected for mastery.

Results appear after queued pieces release. Coins are saved automatically. **Replay** starts a new attempt and earns the displayed replay reward when completed. Retrying or leaving an unfinished site discards that attempt.

The crawler is editable in `source_art/crawler_crane.blend`. The runtime GLBs contain visual meshes. The game controller owns movement, pivots, cable length and collisions.

The ARM64 Android debug preset uses an isolated `.debug` package. Export with matching [Godot templates](https://godotengine.org/download/archive/4.7.2-stable/) and the [Android export setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). The local build output is `build/demolition-king-debug.apk`.

See [STATUS.md](STATUS.md), [testing](docs/TESTING.md) and [handover](docs/HANDOVER.md) for verification and open gates.

For the standard test run, use `tests/run_standard_tests.ps1`. It runs all 14 fixtures headless in their own processes (3 at a time by default), including the briefing layout check for all 30 contracts and the sound-loop seam check. Each test has a 600 second time limit. Logs go to `build/standard-tests/`; on failure the runner prints the last 20 log lines. The run exits 1 if any test fails.

For the windowed picture path, run `tests/run_slow_capture.ps1` by hand. It draws one briefing in a real window and saves a PNG.

To validate authored content, run `godot --headless --path . --script tests/validate_contract_content.gd`. The campaign base-crane regression is in `tests/contract_campaign_smoke.gd`. The standard run in `tests/run_standard_tests.ps1` runs the validator, all 14 fixtures and the all-30 briefing layout check. Logs go to `build/standard-tests/`.
