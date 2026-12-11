# Demolition King

An offline demolition puzzle game and contractor career simulator. The debug build opens in the First Swing briefing. Drag the 3D site preview to inspect the structure, then choose **Begin contract** or **Replay contract**. **Career → Contracts** lists all thirteen playable jobs, their districts and your best stars. Open **Career → Career → Screen orientation** to follow the device or choose Portrait or Landscape.

Open `project.godot` with Godot 4.7.2 and press F6 with the contract scene open or F5 from anywhere.

| Action | Desktop | Android |
|---|---|---|
| Drive | I / J / K / L or left stick | Start a swipe on Drive and release |
| Aim | A / D, Left / Right, or right stick | Diagonal swing swipes bias the aim toward that side |
| Change height | Q / E or shoulders | Swipe up to raise and down to lower |
| Swing | Hold then release Space or A | Swipe left or right and release |
| Camera | Default follow view | Drag with two fingers to orbit, pinch to zoom, or double-tap open space to reset |
| Pause | Esc or Pause button | Back or Pause button |
| Reset | R | Pause, then Retry |

Swipe faster for a stronger swing. Use Pause to adjust swipe and camera sensitivity. Each contract has a demolition target, an efficiency objective and a site-specific mastery objective. Aim at the supported base of the practice wall, Cedar House’s timber sill, both blue supports in Loading Bay, Stack Yard’s transfer plinth, Service Lane’s barrier, Old Garden Wall’s central pier, or Salvage Bay’s timber cradle. The Service Lane cabinet and striped zone are protected for mastery.

Results appear after queued pieces release. Coins are saved automatically. **Replay** starts a new attempt and earns the displayed replay reward when completed. Retrying or leaving an unfinished site discards that attempt.

The crawler is editable in `source_art/crawler_crane.blend`. The runtime GLBs contain visual meshes. The game controller owns movement, pivots, cable length and collisions.

The ARM64 Android debug preset uses an isolated `.debug` package. Export with matching [Godot templates](https://godotengine.org/download/archive/4.7.2-stable/) and the [Android export setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). The local build output is `build/demolition-king-debug.apk`.

See [STATUS.md](STATUS.md), [testing](docs/TESTING.md) and [handover](docs/HANDOVER.md) for verification and open gates.

To validate authored content, run `godot --headless --path . --script tests/validate_contract_content.gd`. The campaign base-crane regression is in `tests/contract_campaign_smoke.gd`.
