# Screen specifications — premium UI/UX overhaul

Baselines: desktop captures `build/wo01/`, device menu `build/s22-023/menu-launch.png`,
design references `docs/design_references/` (concepts only — never ship as UI).
All values bind to live save/contract data; reference numbers (7,418 coins etc.)
must never be hardcoded.

| Screen | Current implementation | Target (brief §) | Phase |
|---|---|---|---|
| Boot / loading | `boot.gd` procedural sky + threaded menu load, 1.5 s min hold, no retry on failure | Studio splash → branded loading with real progress + tips; Retry on failure (§5) | 3 |
| Main menu | 3D diorama + bottom sheet/left panel, transparent-background logo emblems (340 px hero), rank/XP/coins, Continue, 6-button grid, Daily + Free rows | Portrait-first balanced layout: logo top-center, counters top-left, profile/settings top-right, hero 3D yard center, rank bar + featured primary mid-screen, illustrated nav cards, Today's Job featured card (§6) | 3 |
| Contracts | Single-row hub tabs, illustrated district cards (clean contract renders with site/star counts), per-district completion bar, fixed-aspect thumbnail rows with stars, derived difficulty, coin/XP ranges, Play/Replay, Missing-stars filter and pager | Illustrated district tabs, completion bar, thumbnail cards (real renders), stars, difficulty derived from spec, reward ranges, state Play/Replay (§7–8) | 4 |
| Briefing | Full-screen orbit preview, tier-fitted objective rows with tinted stars, real restriction chips, best-record line, Mark + Daily lines, earnings, GameButton Begin | Keep + objective icons, client line, best-performance line, restriction chips (§9) | 4 |
| Garage | Indoor workshop preview (platform, paneled walls, cabinets, gantry), Machinery/Skins/Upgrades sub-tabs, machine cards with real site counts and lock states, all real equipment toggles | Showroom platform, Machinery/Skins/Upgrades tabs, honest derived stats, machine cards with real lock states (§10) | 5 |
| Trophy Room | Featured trophy plate with progress, tier filters, 2-column medal cards with progress, per-medal detail view | Featured trophy, completion %, tier filters, 2-col medal cards with progress + detail view; rarity from tier (§11) | 5 |
| Career | Rank header card, stat tiles, district roads with framed contract-render stops, Today's Job panel, milestone panel | Rank header card, stat tiles, illustrated district progression, Today's Job + milestones panels (§12) | 5 |
| Store | Earned-coins workshop list with section rules, preview, badges, review + receipt screens | Keep transaction model; cosmetic categories only when skins exist; no billing UI until platform-approved (§13) | 7 |
| Free Demolition | Dedicated free-play selector: status plate with exit, crane finish preview, machine cards (crane ready; excavator/dozer career-only with real site counts), district filter, thumbnail site rows with target/protected facts, pager | Dedicated selection cards (site/machine/finish previews) once skins exist (§14) | 7 (selector done; sandbox machines deferred) |
| Settings | Sectioned Display/Audio/Feedback/Controls plus General (version, local-data note, Reset settings) | Sectioned cards: Audio volumes + test sounds, Controls, Graphics segments, General incl. Language (after M7 Phase 1), Privacy/About/Reset (§15) | 4 core + 7 done; language deferred |
| HUD | Objective plate, progress bar, limits with protection/crate/approach status, coach, large raised touch controls (112 px visual joystick, taller hoist rail) | Same identity as menus; compact objective + % + limits + protection status; no career chrome (§16) | 6 |
| Pause | Sheet with Resume, sandbox-aware Retry/Next/End, sensitivity, shake/reduced toggles | Same sheet restyled; sandbox labels retained (§16) | 6 |
| Results | Showcase camera, stars/co count-up, 3–4 evaluation rows, medals queue | Full celebration sequence per brief §17 (exists in spine; restyle + third-star emphasis) | 6 |
| Banners | Priority banner + punch + stings | Medal entrance + rank-up sequence per §18 (queue exists via priorities) | 6 |

## Binding rules

- Contract names, rewards (`Rules.reward`), stars, marks, daily pick, XP/ranks/machines
  all read from `ContractCatalog`/`ContractSave` at render time.
- Difficulty (contracts ref) is derived, never authored fake data: from swing par,
  mastery kind, restrictions and piece count — formula documented with the contracts slice.
- Machine stats (garage ref) derive from implemented constants only (see garage design report).
- Medal rewards shown must be "none" today — medals grant no coins/XP in code; do not
  invent payouts to match reference chips.
- Portrait is the design target for menu-family screens; landscape keeps adaptive
  variants (existing safe-area/anchor system). Fresh-profile orientation default stays
  landscape per master plan unless the owner reverses OD decision.
