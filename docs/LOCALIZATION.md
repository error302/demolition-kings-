# Localization

Current state: one seam, not a full translation pipeline.

`scripts/ui/localization.gd` holds a keyed English table (`TEXT`) with
`text(key)` and `format(key, values)`. Screens use keys instead of literals; a
missing key returns the key itself, so gaps are visible in play instead of
silently disappearing. Adopted so far: the Free Demolition selection page.

## Rules

- One sentence per value. Never concatenate translated fragments in code.
- Placeholders are printf-style (`%d`, `%s`) and may be reordered per locale.
- Keys are stable and namespaced: `area.thing` (`free.title`, `settings.audio`).
- English lives in the table today; the key is the contract, not the text.

## Next step

When a locale is commissioned: import a CSV with the same keys as Godot
`Translation` resources, register them with `TranslationServer`, and
reimplement `text()` as `tr(key)`. Call sites do not change.

Open questions for that pass: right-to-left layout mirroring, font coverage
(Barlow Condensed, Rubik and Rajdhani do not cover CJK), and text baked into
textures or 3D signage.
