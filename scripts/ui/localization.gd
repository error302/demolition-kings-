extends RefCounted

# Central English table for UI strings that are ready to translate.
# Call sites use stable keys instead of literals, so switching the backend
# to Godot's CSV translation pipeline (TranslationServer / tr) later is a
# backend swap, not a rewrite of every screen.
#
# Rules for translators:
# - Keep one sentence per value; do not concatenate fragments in code.
# - Placeholders are printf-style (%d, %s) and may be reordered per locale.
# - A missing key returns the key itself, which makes gaps visible in play.

const TEXT := {
	"free.title": "Free Demolition",
	"free.note": "No clock, no limits, no settlement. Swing as long as you like.",
	"free.exit": "Exit free play",
	"free.machine": "Machine",
	"free.finish": "Finish",
	"free.ready": "Ready",
	"free.career_only": "Career only",
	"free.play": "Play free",
	"free.all_districts": "All districts",
	"free.sites": "%d sites",
	"free.crane_note": "Free play uses the crane. Excavator and bulldozer stay career-only.",
	"free.standard": "Standard finish",
	"free.foundry": "Foundry Gold",
	"free.coastal": "Coastal Works",
	"free.hazard": "Hazard Stripe",
}


static func text(key: String) -> String:
	return str(TEXT.get(key, key))


static func format(key: String, values: Array) -> String:
	return text(key) % values
