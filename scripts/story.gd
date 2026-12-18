class_name EverwoodStory
extends RefCounted

## Everwood Defense v2.0 — the words of the watch, in one place.
## Prologue panels, the companions' voices, the bosses' arrivals and
## falls, the endless watch's omens and the Vaelith fragments it gives
## up. Data only: main.gd decides when each line is spoken.

## The prologue: four panels over the valley before the first watch.
## "scene" names what main.gd draws behind the words.
const PROLOGUE := [
	{"scene": "pass", "head": "A HUNDRED YEARS SEALED",
		"text": "The pass fell in the old king's time. Everwood grew quiet behind the rockfall — orchards, a mill, a stockade nobody thought to mend."},
	{"scene": "cave", "head": "THE CHILD AND THE CAVE",
		"text": "This spring a child chased a goat into a crack in the cliff, and came back with a stone that glowed like river-light. Then she went back for more."},
	{"scene": "halls", "head": "THE HALLS OF THE VAELITH",
		"text": "The crack opened on stairs. The stairs went down to halls no one had walked since the Vaelith vanished — halls that were not as empty as they looked."},
	{"scene": "march", "head": "THEY MARCH AT NIGHTFALL",
		"text": "Now, every dusk, the deep comes up in ranks. Someone has to stand on the stockade with a bow until the sun returns. Tonight, that is you."},
]

## The companions (v2.0 gives them faces and voices). colour drives the
## medallion; emblem names the glyph portraits.gd carves on it.
const COMPANIONS := {
	"serra": {"name": "SERRA", "role": "the wright", "color": "#c98a4b", "emblem": "axe"},
	"pell": {"name": "PELL", "role": "the lamp-keeper", "color": "#e8d27a", "emblem": "lamp"},
	"thal": {"name": "THAL", "role": "the root-speaker", "color": "#7fc28a", "emblem": "leaf"},
	"bram": {"name": "BRAM", "role": "the old bowman", "color": "#b8644a", "emblem": "bow"},
	"edwin": {"name": "EDWIN", "role": "the sky-reader", "color": "#8fb4e8", "emblem": "eye"},
}

## What each companion says between waves, by situation. main.gd picks
## the most pressing situation, then the companion with the most to say
## about it. %s is the captain's name wherever it appears.
const LINES := {
	"stockade": {
		"serra": ["Two of those stockades are more hole than wall. Give me the hour and my crew.", "I can hear the logs complaining from here, %s.", "Splinters and good intentions. Let me haul timber."],
		"bram": ["Cover's thin. Shoot from behind what's left of it."],
	},
	"fallen": {
		"pell": ["We lost one of ours tonight. I'll light a lamp — and bless the next who stands.", "The watch is thinner, %s. Let me put a spare body on the wall.", "Don't look at the empty place. Look at the next wave."],
		"bram": ["Keep your feet moving. A still archer is a dead one."],
	},
	"boss": {
		"edwin": ["Something heavy is moving under the pass. It walks alone, but not for long.", "The stars over the cave have gone out, %s. Something big is coming up.", "The next one leads the rest. Put it down and the pack breaks."],
		"bram": ["Big ones wear plate. Chip it off first; the meat comes after."],
	},
	"streak": {
		"bram": ["That was proper shooting, %s. My old captain would have wept.", "Not one arrow wasted. Keep that rhythm and they'll break.", "You've the eye. Now find the patience."],
	},
	"fast": {
		"thal": ["They come faster each wave. The roots can hold their feet a while.", "Let me speak to the ground under them. Slow is a mercy.", "Patience, %s. I can buy you time if you let me."],
	},
	"dragon": {
		"edwin": ["The dragon crossed again. Its scales are stamped like coins — every one.", "Shoot the gold-wing when it passes. The pack train takes nothing else.", "I can read its hoard before it lands in your hands."],
	},
	"quiet": {
		"serra": ["Quiet hour. Good. Quiet is how walls get mended."],
		"pell": ["Breathe. The lamps are lit. Dawn is closer than it was."],
		"thal": ["The valley listens. It knows you're holding."],
		"bram": ["Wax the string, check the fletching. Then rest your eyes."],
		"edwin": ["The gems in the cliff pulse slower tonight. I don't know what that means."],
	},
}

## Bosses (v2.0): an epithet for the name card, a line as they arrive and
## a line as they fall.
const BOSSES := {
	"greymaw": {"epithet": "Alpha of the Deep Roads", "arrive": "A howl rolls up the valley. The pack answers.", "fall": "Greymaw falls, and the pack forgets which way it was running."},
	"matriarch": {"epithet": "Mother of the Brood", "arrive": "The sky fills with wings. She screams once; the young scream back.", "fall": "The Matriarch drops out of the dark, and her brood scatters to the caves."},
	"warden": {"epithet": "Guardian of the Sealed Door", "arrive": "Something heavy walks in step with a bell no one is ringing.", "fall": "The Warden kneels. The bell stops. The door behind it is still shut."},
	"custodian": {"epithet": "Setter of the Gems", "arrive": "It does not look at you. It looks at the gems in the cliff, as if counting them.", "fall": "The setting is not finished."},
}

## The endless watch's omens (v2.0). Rolled per ordinary wave from 13.
const OMENS := {
	"fog": {"name": "FOG ON THE VALLEY", "text": "Their bolts hide in the mist until they're close."},
	"gale": {"name": "THE CROSSWIND", "text": "A wind off the cliffs bends every arrow."},
	"bloodmoon": {"name": "BLOOD MOON", "text": "Their bolts fly faster — and every kill is worth half again."},
	"swarm": {"name": "THE SWARM", "text": "They march faster, hungrier. Kills are worth a quarter more."},
	"starless": {"name": "STARLESS NIGHT", "text": "No falling sparks tonight. The dragon's gold comes double."},
}

## What the Custodian gives up each time it falls in the endless watch
## (wave 24, 36, ...). Read to the captain by Edwin.
const LORE := [
	"Under the plate, a line of Vaelith script: THE VALLEY IS A LOCK. THE GEMS ARE ITS PINS.",
	"The gems it set are warm, Edwin says, the way a hand is warm. They were never meant to light anything.",
	"A second line, deeper cut: WHAT SLEEPS BENEATH MUST NOT BE COUNTED AWAKE.",
	"The Custodians were not guards. They were gardeners. The gems were seeds.",
	"Pell found the child's first stone on the stockade at dawn, gone dark. Something in the deep had answered it.",
]

## Names offered when the captain asks for one (v2.0 name panel).
const NAMES: Array[String] = ["ARIN", "BRENNA", "CAEL", "DARA", "EDDA", "FENN", "GWEN", "HOLT", "ISOLD", "JORAH", "KESTRA", "LOWEN", "MAREK", "NESSA", "ORREN", "PIRA", "ROWAN", "SABLE", "TAMSIN", "WREN"]

## Ordinal names for the watches of the night (wave 1..12 within a night).
const WATCH_NAMES: Array[String] = ["FIRST", "SECOND", "THIRD", "FOURTH", "FIFTH", "SIXTH", "SEVENTH", "EIGHTH", "NINTH", "TENTH", "ELEVENTH", "LAST"]

static func watch_name(wave: int) -> String:
	return WATCH_NAMES[(wave - 1) % 12]

## Pick the line for this intermission. Returns {id, text}. situation
## keys are tried in the order given; the first with lines wins.
static func pick_line(situations: Array, rng: RandomNumberGenerator, captain: String) -> Dictionary:
	for sit in situations:
		if not LINES.has(sit):
			continue
		var pool: Dictionary = LINES[sit]
		var ids: Array = pool.keys()
		var id: String = str(ids[rng.randi_range(0, ids.size() - 1)])
		var lines: Array = pool[id]
		var text: String = str(lines[rng.randi_range(0, lines.size() - 1)])
		if text.find("%s") >= 0:
			text = text % captain.capitalize()
		return {"id": id, "text": text}
	return {"id": "pell", "text": "Breathe. The lamps are lit."}
