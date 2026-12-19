# Demolition King — UI Design System

Phase 2 foundation: the shared theme (`assets/ui/industrial_theme.tres`) and
reusable components in `scripts/ui/components/`. No screen consumes the new
components yet; screens keep working because every pre-existing theme
variation name and role is preserved. Portrait mockups in
`docs/design_references/` are the visual target; where this document and a
mockup disagree, the written brief wins and the gap is listed under
"Honest notes".

## Colour tokens

Brief palette (§3). Use these names/hexes in new screen code instead of
inventing local colour literals.

| Token | Hex | Role |
| --- | --- | --- |
| Royal Gold | `#FFD43B` | Primary-button fill, Title text, gold borders/accents |
| Construction Yellow | `#FFC107` | Primary-button pressed fill, slider fill |
| Deep Amber | `#F59E0B` | Primary/special bottom bevel border, coin outline |
| Impact Orange | `#FF7526` | `GameButtonSpecial` fill, default-button pressed border |
| Deep Navy | `#1B3A5C` | Panel and secondary-button fill (replaced `#202B38` charcoal in the 0.24 polish pass) |
| Midnight Blue | `#142334` | Pressed fills, progress-bar track, dark text on bright buttons |
| Sky Rim | `#7FB8E0` | Panel/button borders, hover rims, slider rail (replaced `#40566B` steel) |
| Warm White | `#FFF5DF` | Primary text colour |
| Success Green | `#35D98B` | Progress-bar fill, `GameButtonSuccess`, checked states |
| Experience Blue | `#46A5FF` | XP icon/accents (currency counter hexagon) |
| Rare Purple | `#A66CFF` | Reserved: rare/legendary rarity accents. No theme role yet |
| Warning Red | `#EF5350` | `GameButtonDestructive` border/tints |
| Sky Blue | `#54BDF5` | XP hexagon inner fill, sky/info accents |
| Grass Green | `#70C94B` | Reserved green accent (success family) |

Derived tints actually baked into the theme (blends of the tokens above —
hover lightens toward Warm White, pressed darkens toward Midnight Blue):

| Derived | Hex | Used for |
| --- | --- | --- |
| Charcoal hover | `#283645` | Secondary-button hover fill |
| Steel-light border | `#707E88` | Secondary-button hover border |
| Gold hover | `#FFDB5C` | Primary-button hover fill |
| Orange hover | `#FF8C47` | Special-button hover fill |
| Amber-dark border | `#B45309` | Special-button pressed border |
| Success hover | `#53DD9B` | Success-button hover fill |
| Success dark | `#29996C` | Success-button border / pressed fill |
| Locked fill | `#2A3C4F` (`#33485E` hover) | `GameButtonLocked` |
| Disabled fill / border | `#1A2733` / `#2A3D50` | All disabled states |
| Disabled text | `#8C9699` | All `font_disabled_color` roles |
| Destructive tint | `#56313C` → `#763540` → `#B84749` | Destructive normal/hover/pressed fills |

### Old → new mapping (what changed in Phase 2)

| Role | Old (Phase 1) | New (Phase 2) |
| --- | --- | --- |
| Gold accent | `#EAB83F` | Royal Gold `#FFD43B` |
| Primary pressed fill | `#CC9934`-ish amber brown | Construction Yellow `#FFC107` |
| Primary bevel border | `#E36012` | Deep Amber `#F59E0B` |
| Text | `#F2EFE6` | Warm White `#FFF5DF` |
| Panel fill | `#182129` | Industrial Charcoal `#202B38` |
| Panel/button border | `#394851` | Steel Blue `#40566B` |
| Button fill (was blue) | `#105788` | Industrial Charcoal `#202B38` |
| Button pressed fill | `#121A21`-ish | Midnight Blue `#142334` |
| Button pressed border | `#E97625` | Impact Orange `#FF7526` |
| Progress fill / checked green | `#65C993` | Success Green `#35D98B` |
| Slider fill | `#65C993` (shared with progress) | Construction Yellow `#FFC107` (own stylebox) |
| Slider rail | `#34434B` | Steel Blue `#40566B` |
| Corner radius | 19 | 16 (buttons, panels, focus, tracks) |
| Bevel | bottom border only on some styles | 2 px all round, heavy bottom (5–7 px), thin on pressed |

Rare Purple and Grass Green have no pre-existing theme role to map onto, so
they are documented tokens for future rarity/success-family use rather than
forced into current roles. Experience Blue's theme-level job is the XP
counter icon; the XP progress bar fill stays Success Green, matching the
reference mockups.

## Typography

Two primary families. Rajdhani is an accent, never a UI voice.

| Variation | Font | Size | Colour | Use |
| --- | --- | --- | --- | --- |
| `Display` | Barlow Condensed Bold | 86 | Warm White | Hero titles, rank/player name, page-header titles |
| `Title` | Barlow Condensed Bold | 44 | Royal Gold | Section headings, dispatch eyebrows |
| *(default / `Label`)* | Rubik Regular | 26 | Warm White | Body copy, descriptions |
| `Button` (all button variations) | Rubik SemiBold | 26 by default | per variant | Button labels; screens override to 32 (secondary) / 42 (primary) at menu scale |
| `Stats` | Rajdhani Bold | 30 | Warm White | **Machine-stat numerals only** (power, weight, capacity…) |

Rules:

- Barlow Condensed Bold for display/headings, Rubik for body/UI. Do not add
  a third text family; Barlow Regular/SemiBold files remain in the repo but
  the theme no longer references them.
- Rajdhani Bold (`Stats`) is reserved for machine-stat numerals in the
  garage. Never for sentences, buttons, or headings. Tint it per stat
  (e.g. Experience Blue for XP-adjacent values) with a screen-level
  `font_color` override.
- Body/UI text must stay ≥ 24 units at the reference canvas (1080×1600
  portrait, 1920×1080 landscape). The theme default is 26; the currency
  counter label is 28. Screens that shrink text below that for layout
  reasons are bugs, not styling.

## Buttons

All variants are theme variations (`theme_type_variation`), so a plain
`Button` in code or a `.tscn` opts in with one line. Every variant defines
normal/hover/pressed/disabled styleboxes plus per-state font colours and
shares the Warm White 2 px focus ring. Bright fills (gold, orange, green)
take charcoal text; the green pressed state is dark enough to flip its
label to Warm White. Pressed states drop the heavy bottom border (7 px → 2)
so the button visually sinks.

| Variation | Fill / text | Usage rule |
| --- | --- | --- |
| `PrimaryButton` | Royal Gold, charcoal text, Deep Amber bevel | The **one** main action per screen: Continue career, Start job, confirm purchase. Never on menu tiles or secondary choices |
| *(plain `Button` / `GameButtonSecondary`)* | Charcoal, Warm White text, Steel Blue border | Default navigation and secondary actions; back/close/cancel. Plain `Button` already looks like this — `GameButtonSecondary` is the explicit alias |
| `GameButtonSpecial` | Impact Orange, charcoal text | One featured secondary emphasis per screen (Daily Job, limited offer). If it sits next to `PrimaryButton`, it must be clearly the lesser action |
| `GameButtonSuccess` | Success Green, charcoal text | Unambiguously good outcomes only: claim reward, collect, confirm a win. Never for destructive or spend confirmations |
| `GameButtonLocked` | Muted steel (`#2A3C4F`), muted text | Locked content. Always pair with `disabled = true` and a text reason ("Unlocks at 7,000 XP"); the variation alone does not communicate the lock |
| `GameButtonDestructive` | Dark red tint, Warning Red border, Warm White text | Irreversible actions (delete, reset, abandon). Deliberate placement, never the primary slot; pair with a confirmation step in the screen |

`CheckButton`, `HSlider`, `ProgressBar`, `PanelContainer` and `OptionButton`
keep their Phase 1 roles/styles under the new tokens (checked green is now
Success Green; the slider fill is Construction Yellow on a Steel Blue rail).

## Components (`scripts/ui/components/`)

No `class_name`s by design: screens preload the scripts so the foundation
can evolve without global-type churn. All three build their children in
`_init()`, so they can be configured before entering the tree.

### `game_button.gd` — press-feel button

Drop-in `Button` subclass: button-down squashes to 0.96 over 80 ms
(pivot auto-centred on resize), release settles back to 1.0 over 150 ms
with a back-ease overshoot, and button-down plays
`assets/audio/lib_ui_confirm.wav` on its own `AudioStreamPlayer` routed to
the `Interface` bus (the bus mute/volume therefore applies automatically).
**Do not also play `ui_confirm` in the screen's `pressed` handler** — that
doubles the sound. `reduced` (set from the player's motion preference)
disables the tweens only; the sound still plays.

```gdscript
const GameButton := preload("res://scripts/ui/components/game_button.gd")

var start_button := GameButton.new()
start_button.text = "Continue career"
start_button.theme_type_variation = &"PrimaryButton"
start_button.reduced = _preferences.reduced
stack.add_child(start_button)
start_button.pressed.connect(_on_start_pressed)  # no ui_confirm here
```

### `currency_counter.gd` — coins / XP pill readout

`Control` that draws its icon in `_draw()` (gold coin pile for coins; blue
hexagon with "XP" for XP) next to a thousands-separated Warm White value
(Rubik, 28). Display-only (`MOUSE_FILTER_IGNORE` throughout).
`set_coins(n, animate)` / `set_xp(n, animate)` switch mode and value;
with `animate = true` the number counts up over 0.45 s unless `reduced`
is set. Call with `animate = true` only after adding the counter to the
tree, otherwise the value is set instantly. `get_value()` /
`is_xp_mode()` read state back. The counter sizes itself to its text
(minimum height 56); give it `SIZE_EXPAND_FILL` in a row if the layout
should stretch it — there is no pill shell/chevron art yet (see Honest
notes), so place it on a charcoal panel row like the reference headers do.

```gdscript
const Counter := preload("res://scripts/ui/components/currency_counter.gd")

var coins := Counter.new()
coins.reduced = _preferences.reduced
header_row.add_child(coins)
coins.set_coins(_save.coins(), true)

var xp := Counter.new()
header_row.add_child(xp)
xp.set_xp(int(profile.xp))
```

### `page_header.gd` — screen header plate

`PanelContainer` with the charcoal/gold-border plate built in: left back
button slot, centred `Display`-variation title, and a same-width spacer so
the title stays centred even when the button is hidden. `set_title(text)`
updates the label (safe to call before entering the tree); connect
`back_button.pressed` in the owning screen. Hide `back_button` when a
screen has no back action. No counters are built in — compose them into
the screen's own top row next to the header, as the mockups do.

```gdscript
const Header := preload("res://scripts/ui/components/page_header.gd")

var header := Header.new()
add_child(header)
header.set_title("Career")
header.back_button.pressed.connect(_on_back_pressed)
# header.back_button.visible = false   # screens without a back action
```

## Panel and header rules (from the references)

- Plates are Industrial Charcoal with a Steel Blue border on content
  panels, a Royal Gold border on the page header; radius 16, content
  margins 24×12 (panels) / 10 (header), heavier bottom border, one soft
  drop shadow. No sharp corners, no outer glow.
- Gold is for the primary action, achievements, and thin accent borders —
  not for every panel fill. Section tabs in the mockups are gold-filled
  plates; until a tab component exists, prefer a charcoal plate with a
  `Title`-variation gold heading over an ad-hoc gold label.
- Counters are dark pills: icon left, white tabular value, gold-family
  accent only in the icon (coin gold, XP blue). No `+` button until the
  store flow is adopted.
- Hazard chevrons/stripes in the mockups are decoration in their art. In
  engine UI they are approximated by the heavy bottom bevel border; do
  not fake them with text glyphs.

## Do / don't

Do:

- Pick colours/fonts from the tables above; use theme variations before
  per-node `add_theme_*_override` calls.
- Keep one `PrimaryButton` per screen; reserve gold fills for primary and
  achievement actions.
- Set `reduced` on `GameButton`/counters from the existing motion
  preference, and give locked buttons a written reason.
- Use SVG icons from `assets/ui/` (existing menu set) at the left of
  primary buttons / centred on tiles, following `main_menu.gd._action`.

Don't:

- Ship the default Godot look: no unthemed buttons, labels, sliders, or
  panels, and no default-font text anywhere.
- Use emoji or text glyphs as icons (no "🪙", stars, or arrows-as-text
  beyond the header's `<` back chevron, which is a font glyph, not an icon).
- Spray glow: no emissive-style bright fills, no stacked shadows, no gold
  on passive elements. One accent per element.
- Override font sizes below 24 for body/UI text, or use Rajdhani for
  anything except machine-stat numerals.
- Play `ui_confirm` from a screen that uses `game_button.gd`.

## Incremental adoption plan

Phase 2 (this foundation) changes only the theme and adds components/docs.
Existing hard-coded colours in screens (e.g. `Color("#eab83f")` in
`main_menu.gd`) still override the theme until each screen is adopted.

1. **Phase 3 — main menu:** `_action()` builds `game_button.gd` buttons
   (primary keeps `PrimaryButton`; tiles stay plain/`GameButtonSecondary`),
   profile-row coin/XP labels become `currency_counter.gd` with
   `reduced` wired, and the hard-coded gold literals in `main_menu.gd` are
   replaced by `#FFD43B`. Gate: `menu_flow_smoke`.
2. **Phase 4 — hubs:** `career_board.gd` hub screens adopt `page_header.gd`
   (title + `back_button` wired to the existing close flow) and put
   counters in the top row. Gate: `menu_flow_smoke`, `display_smoke`.
3. **Phase 5 — briefing/result:** `first_swing.gd`, `contract_briefing.gd`,
   `contract_result.gd` adopt button variants (primary start, success
   claim/collect, destructive only where an irreversible action exists)
   and counters for rewards. Gate: full gameplay fixtures.
4. **Phase 6 — garage & settings:** `Stats` variation on machine-stat
   numerals; settings sliders/toggles verified against the new
   Construction Yellow fill. Gate: `display_smoke`.

One screen per phase, fixtures green before moving on.

## Honest notes

- The mockups' chevron-ended buttons, hazard stripes, and bevel highlights
  are **approximated** with `StyleBoxFlat` borders, radius, and shadow.
  There is no NinePatch/texture button art yet; if Phase 3+ needs the
  chevron silhouette, that is new art under `assets/ui/`, not more theme
  properties.
- `page_header.gd` is charcoal with a gold border (per brief). Several
  mockup headers ("Career", "Settings") are instead gold-filled plates
  with charcoal text; that variant is not built yet and would be a
  `header_style` option on the component, not a screen-level hack.
- `currency_counter.gd` draws simple primitives (circles, a hexagon). It
  has no pill shell, gold chevron end-cap, or `+` button from the mockups;
  those arrive with the Phase 3/4 header composition or dedicated art.
- Derived tints (`#283645`, `#707E88`, `#FFDB5C`, …) are blends defined in
  the token table above; they are the only off-palette colours the theme
  introduces, so hover/pressed states stay in-family.
- `GameButtonLocked` is a look, not behaviour: the screen must set
  `disabled = true` and explain the lock in text.
- Unused-by-theme fonts (Barlow Regular/SemiBold, Rubik Medium/Bold) stay
  in `assets/fonts/`; removing them is a separate cleanup, not Phase 2.

## Verification

After theme/component changes, from the repo root:

```powershell
$g = "C:\Users\user\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $g --headless --path . --script res://tests/menu_flow_smoke.gd
& $g --headless --path . --script res://tests/display_smoke.gd
```

Both fixtures must report PASS before a phase is considered done.
