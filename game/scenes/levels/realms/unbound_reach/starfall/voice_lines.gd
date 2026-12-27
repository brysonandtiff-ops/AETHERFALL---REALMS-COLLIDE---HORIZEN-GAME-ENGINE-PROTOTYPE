extends RefCounted
## Temporary lines and casting. Text and voices await owner approval and are
## meant to be replaced: drop a recording at the same path to recast a hero.
const FOLDER := "res://audio/voice/heroes/"
const LINES := {
	"KRAIT": {"ult":"No one gets left behind!","kill":"Stay down.","back":"Shields up. Moving out."},
	"Nyxara": {"ult":"The moon goes dark.","kill":"Swallowed whole.","back":"Night returns."},
	"Solsera": {"ult":"Let the sky burn gold!","kill":"Clean shot.","back":"The sun rises again."},
	"Syphra": {"ult":"Hear me, and fall silent.","kill":"Your heartbeat gave you away.","back":"Back on the wing."},
	"Symbion": {"ult":"We are one!","kill":"You were alone. We were not.","back":"The bond holds."},
	"Temporis": {"ult":"Once more, from the beginning.","kill":"Out of time.","back":"I have stood here before."},
	"Murkfin": {"ult":"Down you go. All of you.","kill":"Another in the net.","back":"Water's rising."},
	"Tidebreaker": {"ult":"Let the harbour break!","kill":"Crushed.","back":"The tide comes back."},
	"Lockjaw": {"ult":"[Long snarl]","kill":"[Snap]","back":"[Low growl]"},
	"Voltex": {"ult":"Storm's overhead!","kill":"Circuit closed.","back":"Power restored."},
	"Orion": {"ult":"Aurora online. Stay close!","kill":"Target resolved.","back":"Back to work."},
	"Noxis": {"ult":"Drink deep, friends!","kill":"A bitter dose.","back":"Fresh batch."},
}

static func path(hero: String, event: String) -> String:
	return FOLDER+hero+"_"+event+".wav"
