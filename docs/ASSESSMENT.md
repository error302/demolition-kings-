# Quality assessment, build 0.17.0

The scores below are for the build in this branch, not the target. Evidence is
the captures in `docs/screenshots/0.17.0/`, the headless fixtures in `tests/`
and the measurements recorded in [TESTING.md](TESTING.md). Device scores are
held low because the Galaxy S22 has not run this build.

| Category | Score | Evidence |
|---|---:|---|
| Machinery modelling | 7.0 | The crawler crane, ball and cable are original Blender GLBs with material batching. Tracks are animated meshes. No hydraulic parts, no excavator, no bulldozer. |
| Gesture controls | 7.0 | Pull-and-release, held drive, hoist, two-finger camera ownership and cancellation pass the portrait and landscape fixtures. Touch responsiveness on hardware is not measured for this build. |
| Destruction physics | 7.0 | CCD pendulum, 120/120 maximum-speed contacts with zero pass-through, bounded release queue and a 24-body cap. Cascading collapse works. Known tunneling and handling risks stay in [PHYSICS_RELIABILITY.md](PHYSICS_RELIABILITY.md). |
| Contract and puzzle design | 7.6 | 30 authored contracts with distinct routes, objectives and mastery goals. Final Shift now uses a material-order lock (concrete pin before steel hanger) instead of another two-support job. Several contracts still share a mechanic family. King's Contract's marked approach is a measured guarantee line, not a second puzzle. |
| Environment quality | 5.5 | New: CC0 sky, triplanar concrete ground, shared street dressing, site backdrops. Still: graybox mass in the breakable structures and flat lighting contrast. |
| Sound design | 3.5 | Project-authored synthesized cues and two machinery loops only. No 80–120 sound library, no bus mix, no music. |
| Gameplay HUD | 6.0 | Barlow typography, live readout, wallet, swing and aim feedback. Portrait and landscape layouts pass. No animated tutorials. |
| Main menu and navigation | 7.0 | Splash, threaded load, 3D site with drifting camera and hanging ball, rank and coins, five implemented destinations, hub wrappers, safe-area layout, back to menu. No menu music, no transition art beyond a fade. |
| Achievement presentation | 6.0 | Five medal tiers, banners and a trophy room. Stars are hand-drawn UI art, not engraved metal renders. |
| Career progression | 7.0 | XP, ranks, coins, best stars, equipment unlocks and a save that survives relaunch. Rewards come only from saved clears. |
| Mobile optimization | 5.0 | Compatibility renderer, static scenery, shared materials, debris and audio caps, headless p95 frame times of 7.6–7.7 ms on collapse windows. No profiling on this build and no budget-device run. |
| Commercial visual polish | 4.5 | Cohesive palette, typography and menu, but placeholder audio, graybox mass and no VFX library keep it short of a store-ready look. |

Overall: **6.4 / 10**. The target was 9.0–9.5. The gap is mostly in audio, VFX,
environment art and device verification, and this build did not attempt those
phases.

What this build improved: the startup flow, the menu, the shared theme fonts and
the CC0 sky and concrete material. What it did not: phases 2, 3, 5–10 of the
directive.
