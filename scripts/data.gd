extends RefCounted
## Static rules tables for Bonewager: Crown of Dice. Single source of truth for UI, tests and docs.

const GAME_TITLE := "BONEWAGER"
const GAME_SUB := "CROWN OF DICE"
const VERSION := "1.0"
const RUN_DICE := 5
const BASE_REROLLS := 2
const FATE_MAX := 10
const ACT_COUNT := 3
const STEPS_PER_ACT := 3
const RUN_SEED_SALT := 417

const HAND_ORDER := ["five", "four", "full_house", "straight", "three", "two_pair", "pair", "high"]

const HANDS := {
	"high": {"name": "HIGH CARD", "short": "HIGH", "dmg": 4, "block": 2, "fate": 0, "heal": 0, "color": "#b9b2a4"},
	"pair": {"name": "PAIR", "short": "PAIR", "dmg": 8, "block": 4, "fate": 1, "heal": 0, "color": "#4fd1c5"},
	"two_pair": {"name": "TWO PAIR", "short": "TWO PAIR", "dmg": 12, "block": 8, "fate": 2, "heal": 0, "color": "#6ea8fe"},
	"three": {"name": "THREE OF A KIND", "short": "TRIPLE", "dmg": 18, "block": 6, "fate": 2, "heal": 0, "color": "#c084fc"},
	"straight": {"name": "STRAIGHT", "short": "STRAIGHT", "dmg": 20, "block": 10, "fate": 3, "heal": 0, "color": "#8fe8ff"},
	"full_house": {"name": "FULL HOUSE", "short": "FULL HOUSE", "dmg": 26, "block": 14, "fate": 4, "heal": 2, "color": "#ffc857"},
	"four": {"name": "FOUR OF A KIND", "short": "FOUR", "dmg": 34, "block": 14, "fate": 5, "heal": 0, "color": "#ff8a3d"},
	"five": {"name": "BONEWAGER", "short": "BONEWAGER", "dmg": 50, "block": 28, "fate": 8, "heal": 3, "color": "#ff5d73"},
}

const STANCE_ORDER := ["strike", "balance", "ward"]
const STANCES := {
	"strike": {"name": "STRIKE", "short": "STRIKE", "desc": "Damage x1.5, Block x0.5", "dmg_mul": 1.5, "block_mul": 0.5, "color": "#ff5d73", "glyph": "sword"},
	"balance": {"name": "HOLD", "short": "HOLD", "desc": "Balanced damage and block", "dmg_mul": 1.0, "block_mul": 1.0, "color": "#ffc857", "glyph": "coin"},
	"ward": {"name": "WARD", "short": "WARD", "desc": "Damage x0.5, Block x1.5", "dmg_mul": 0.5, "block_mul": 1.5, "color": "#4fd1c5", "glyph": "shield"},
}

const GAMBLER_ORDER := ["vesper", "maddox", "lumen"]
const GAMBLERS := {
	"vesper": {
		"name": "VESPER", "epithet": "The Even Hand", "hp": 74, "rerolls": 2,
		"trait": "Start each fight with +2 Fate. Straights and Full Houses grant +1 Fate.",
		"desc": "A calm countersharp who reads a table like a ledger. No weakness, no excess.",
		"palette": "#ffc857", "unlock": "",
	},
	"maddox": {
		"name": "MADDOX", "epithet": "The Loaded Die", "hp": 44, "rerolls": 3,
		"trait": "STRIKE deals +6% damage; WARD blocks -50%.",
		"desc": "Three rerolls and a short fuse. Win the turn before the turn wins you.",
		"palette": "#ff5d73", "unlock": "reach_act2",
	},
	"lumen": {
		"name": "SISTER LUMEN", "epithet": "The Wax Vow", "hp": 74, "rerolls": 2,
		"trait": "WARD heals 1 HP and grants +12% Block.",
		"desc": "A candle-keeping nun who bets like she is shielding someone else.",
		"palette": "#4fd1c5", "unlock": "win_run",
	},
}

const RELIC_ORDER := [
	"brass_knuckles", "grave_lantern", "wax_seal", "skull_chip", "thorn_rosary", "gilded_spur",
	"bone_saw", "moth_heart", "counterfeit_crown", "old_ledger", "second_coin", "black_candle",
]
const RELICS := {
	"brass_knuckles": {"name": "Brass Knuckles", "desc": "Pair and Two Pair deal +4 damage.", "palette": "#ffc857", "icon": "fist"},
	"grave_lantern": {"name": "Grave Lantern", "desc": "Start every fight with 8 Block.", "palette": "#4fd1c5", "icon": "lantern"},
	"wax_seal": {"name": "Wax Seal", "desc": "+1 reroll every turn.", "palette": "#ff8a3d", "icon": "seal"},
	"skull_chip": {"name": "Skull Chip", "desc": "Every hand grants +1 Fate.", "palette": "#c084fc", "icon": "skull"},
	"thorn_rosary": {"name": "Thorn Rosary", "desc": "In WARD, reflect 4 damage.", "palette": "#ff5d73", "icon": "rosary"},
	"gilded_spur": {"name": "Gilded Spur", "desc": "STRIKE deals +15% damage.", "palette": "#ffc857", "icon": "spur"},
	"bone_saw": {"name": "Bone Saw", "desc": "Triple, Full House and Four deal +4 damage.", "palette": "#f3e6cc", "icon": "saw"},
	"moth_heart": {"name": "Moth Heart", "desc": "Full House heals +3 HP.", "palette": "#c084fc", "icon": "moth"},
	"counterfeit_crown": {"name": "Counterfeit Crown", "desc": "Straight and Full House grant +5 Block.", "palette": "#8fe8ff", "icon": "crown"},
	"old_ledger": {"name": "Old Ledger", "desc": "Each fight won grants +2 Crowns.", "palette": "#d8b78a", "icon": "book"},
	"second_coin": {"name": "Second Coin", "desc": "Once per fight, survive lethal damage at 1 HP.", "palette": "#4fd1c5", "icon": "coin"},
	"black_candle": {"name": "Black Candle", "desc": "Each Crownbreak deals +6 damage.", "palette": "#ff8a3d", "icon": "candle"},
}

const PACTS_ORDER := ["blood", "iron", "fate", "mercy", "fortune", "edge"]
const PACT_MAX := 5
const PACT_COSTS := [20, 70, 140, 240, 380]
const PACTS := {
	"blood": {"name": "IRON BLOOD", "desc": "+2 max HP per level.", "palette": "#ff5d73", "icon": "heart"},
	"iron": {"name": "GRAVE PLATE", "desc": "Start every fight with +1 Block per 2 levels.", "palette": "#4fd1c5", "icon": "shield"},
	"fate": {"name": "TALLOW FATE", "desc": "Start every fight with +1 Fate per 3 levels.", "palette": "#c084fc", "icon": "crown"},
	"mercy": {"name": "MERCY WAX", "desc": "Heal 1 extra HP after every two levels.", "palette": "#f3e6cc", "icon": "lantern"},
	"fortune": {"name": "CROOKED COIN", "desc": "+10% Crowns earned per level.", "palette": "#ffc857", "icon": "coin"},
	"edge": {"name": "WHETTED EDGE", "desc": "+1% damage per 2 levels.", "palette": "#ff8a3d", "icon": "sword"},
}

const ACT_ORDER := ["pauper", "masquerade", "hollow"]
const ACTS := [
	{"id": "pauper", "name": "ACT I", "title": "THE PAUPER'S WAKE", "subtitle": "A cheap room. A cheaper corpse. The dice already know.", "color": "#b9b2a4",
	 "enemies": ["tallow_thug", "pale_gravedigger", "coin_moth", "bone_picker"], "boss": "tallow_knight"},
	{"id": "masquerade", "name": "ACT II", "title": "THE BRASS MASQUERADE", "subtitle": "Everyone is smiling behind the gold. Count their teeth.", "color": "#ffc857",
	 "enemies": ["masked_croupier", "gilded_mannequin", "wax_orchestra", "brass_hound"], "boss": "gilded_widow"},
	{"id": "hollow", "name": "ACT III", "title": "THE HOLLOW CROWN", "subtitle": "The throne is empty. It is still waiting for a head.", "color": "#c084fc",
	 "enemies": ["crown_serpent", "empty_courtier", "bone_choir", "clockwork_regent"], "boss": "unlit_regent"},
]

const ENEMY_ORDER := [
	"tallow_thug", "pale_gravedigger", "coin_moth", "bone_picker", "tallow_knight",
	"masked_croupier", "gilded_mannequin", "wax_orchestra", "brass_hound", "gilded_widow",
	"crown_serpent", "empty_courtier", "bone_choir", "clockwork_regent", "unlit_regent",
]
const ENEMIES := {
	"tallow_thug": {"name": "Tallow Thug", "act": 0, "boss": false, "hp": 53, "shape": "brute", "palette": "#d8a45c",
		"intents": [{"t": "attack", "v": 10}, {"t": "guard", "v": 7}, {"t": "attack", "v": 14}],
		"lore": "A candle-peddler who sold his shadow for a knife. He still guards the change."},
	"pale_gravedigger": {"name": "Pale Gravedigger", "act": 0, "boss": false, "hp": 60, "shape": "hood", "palette": "#9fb8c8",
		"intents": [{"t": "attack", "v": 9}, {"t": "attack", "v": 12}, {"t": "guard", "v": 6}],
		"lore": "He digs one grave ahead of the burial list. Never says whose."},
	"coin_moth": {"name": "Coin Moth", "act": 0, "boss": false, "hp": 49, "shape": "moth", "palette": "#ffc857",
		"intents": [{"t": "drain", "v": 7}, {"t": "guard", "v": 9}, {"t": "attack", "v": 10}],
		"lore": "Its wings are stamped with coins that were never minted in this city."},
	"bone_picker": {"name": "Bone Picker", "act": 0, "boss": false, "hp": 65, "shape": "bird", "palette": "#c9c2b2",
		"intents": [{"t": "attack", "v": 12}, {"t": "guard", "v": 7}, {"t": "attack", "v": 15}],
		"lore": "It takes only what was left unburied. The rest, it bets."},
	"tallow_knight": {"name": "The Tallow Knight", "act": 0, "boss": true, "hp": 135, "shape": "knight", "palette": "#ffc857",
		"intents": [{"t": "attack", "v": 15}, {"t": "guard", "v": 14}, {"t": "attack", "v": 20}, {"t": "charge"}],
		"lore": "A suit of armor filled with candle wax. It melts and reforms around every oath."},
	"masked_croupier": {"name": "Masked Croupier", "act": 1, "boss": false, "hp": 90, "shape": "mask", "palette": "#e0a83e",
		"intents": [{"t": "attack", "v": 15}, {"t": "guard", "v": 12}, {"t": "attack", "v": 18}],
		"lore": "He deals from a deck of debts. Every card has the player's name on it."},
	"gilded_mannequin": {"name": "Gilded Mannequin", "act": 1, "boss": false, "hp": 102, "shape": "statue", "palette": "#d9a45c",
		"intents": [{"t": "guard", "v": 18}, {"t": "attack", "v": 18}, {"t": "attack", "v": 15}],
		"lore": "A dress form from a forgotten atelier, plated in a thousand unpaid favors."},
	"wax_orchestra": {"name": "Wax Orchestra", "act": 1, "boss": false, "hp": 84, "shape": "choir", "palette": "#b98b6a",
		"intents": [{"t": "drain", "v": 14}, {"t": "attack", "v": 16}, {"t": "guard", "v": 12}],
		"lore": "Ten musicians welded into one wick. They only play while they burn."},
	"brass_hound": {"name": "Brass Hound", "act": 1, "boss": false, "hp": 94, "shape": "hound", "palette": "#c9963f",
		"intents": [{"t": "attack", "v": 14}, {"t": "attack", "v": 14}, {"t": "guard", "v": 10}],
		"lore": "It smells fear through the walls. It has never once been wrong."},
	"gilded_widow": {"name": "The Gilded Widow", "act": 1, "boss": true, "hp": 203, "shape": "widow", "palette": "#ffc857",
		"intents": [{"t": "attack", "v": 20}, {"t": "guard", "v": 20}, {"t": "drain", "v": 18}, {"t": "charge"}, {"t": "attack", "v": 25}],
		"lore": "She buried seven husbands in seven currencies. The eighth is a wager."},
	"crown_serpent": {"name": "Crown Serpent", "act": 2, "boss": false, "hp": 135, "shape": "serpent", "palette": "#a78bfa",
		"intents": [{"t": "attack", "v": 20}, {"t": "drain", "v": 16}, {"t": "attack", "v": 24}],
		"lore": "A crown that learned to crawl. It still expects to be worn."},
	"empty_courtier": {"name": "Empty Courtier", "act": 2, "boss": false, "hp": 131, "shape": "courtier", "palette": "#8f86b8",
		"intents": [{"t": "buff", "v": 3}, {"t": "attack", "v": 23}, {"t": "guard", "v": 18}],
		"lore": "His coat is full of moths. His mouth is full of titles."},
	"bone_choir": {"name": "Bone Choir", "act": 2, "boss": false, "hp": 148, "shape": "choir", "palette": "#d8c9b0",
		"intents": [{"t": "guard", "v": 21}, {"t": "attack", "v": 18}, {"t": "attack", "v": 24}],
		"lore": "They sing the names of everyone who ever wagered a year and lost."},
	"clockwork_regent": {"name": "Clockwork Regent", "act": 2, "boss": false, "hp": 152, "shape": "clock", "palette": "#c9a15a",
		"intents": [{"t": "charge"}, {"t": "attack", "v": 26}, {"t": "guard", "v": 18}, {"t": "attack", "v": 21}],
		"lore": "It rules the empty hours between midnight and the knock at the door."},
	"unlit_regent": {"name": "The Unlit Regent", "act": 2, "boss": true, "hp": 288, "shape": "crown", "palette": "#c084fc",
		"intents": [{"t": "attack", "v": 25}, {"t": "guard", "v": 24}, {"t": "buff", "v": 3}, {"t": "drain", "v": 23}, {"t": "charge"}, {"t": "attack", "v": 34}],
		"lore": "The throne was never empty. It was holding its breath for you."},
}

const ACHIEVEMENTS := {
	"first_blood": {"name": "First Blood", "desc": "Defeat an Act boss."},
	"crownbreaker": {"name": "Crownbreaker", "desc": "Win a full wager."},
	"fate_spinner": {"name": "Fate Spinner", "desc": "Trigger Crownbreak 10 times."},
	"relic_hunter": {"name": "Relic Hunter", "desc": "Hold 6 relics in one run."},
}

const TIPS := [
	"Tap a die to HOLD it before you reroll.",
	"STRIKE wins damage races. WARD survives big attacks.",
	"Fate fills from named hands. At 10, Crownbreak hits for 12 + 2 per Act.",
	"A locked die stays put. You may play your hand at any time.",
	"Bosses gather power before their heaviest blow. Hold your WARD.",
]

const HELP_PAGES := [
	{"title": "ROLL & HOLD", "lines": [
		"Each turn you roll five bone dice. Tap any die to HOLD it; tap ROLL to reroll the rest.",
		"You may reroll twice by default, and you can stop early to play your hand.",
		"Held dice are outlined in gold and sealed with a wax HOLD tag."]},
	{"title": "HANDS & STANCES", "lines": [
		"Your five dice form a poker hand: Pair, Two Pair, Triple, Straight, Full House, Four of a Kind, or the five-die BONEWAGER.",
		"Every hand deals damage and grants Block. Then choose a stance: STRIKE x1.5 damage, HOLD balanced, WARD x1.5 Block.",
		"Block absorbs enemy damage this turn, then melts away."]},
	{"title": "FATE & CROWNBREAK", "lines": [
		"Named hands also fill the Fate crown. When it reaches 10, Crownbreak deals 12 + 2 per Act and resets.",
		"Enemy intent is shown above its health bar with exact numbers. Match your stance to what is coming.",
		"After each fight, choose one relic. Relics change how hands, stances and rerolls work."]},
	{"title": "THE WAGER", "lines": [
		"Three Acts, three fights each. Every Act ends with a boss.",
		"Win to unlock Sister Lumen; reach Act II to unlock Maddox.",
		"Every run earns Crowns for permanent Pacts in the Vault. Daily Wager uses the same board for everyone each day, with no Pacts."]},
]

const METADATA_COPY := {
	"subtitle": "Roll bones. Break fate.",
	"keywords": "dice roguelike,poker roguelite,offline rpg,turn based dungeon,crown,skeleton",
	"promo": "A one-thumb dice-crafting roguelite: hold, reroll, choose your stance and break the Hollow Crown.",
}


static func hand_color(id: String) -> String:
	return String(HANDS.get(id, HANDS["high"]).get("color", "#ffc857"))


static func enemy(id: String) -> Dictionary:
	return ENEMIES.get(id, ENEMIES["tallow_thug"])


static func relic(id: String) -> Dictionary:
	return RELICS.get(id, RELICS["brass_knuckles"])


static func gambler(id: String) -> Dictionary:
	return GAMBLERS.get(id, GAMBLERS["vesper"])


static func act(index: int) -> Dictionary:
	return ACTS[clampi(index, 0, ACTS.size() - 1)]


static func pact(id: String) -> Dictionary:
	return PACTS.get(id, PACTS["blood"])


static func date_seed(date_str: String) -> int:
	var digits := 0
	for ch in date_str:
		if ch >= "0" and ch <= "9":
			digits = digits * 10 + int(ch)
	var folded := 0
	while digits > 0:
		folded += digits % 10000
		digits /= 10000
	return (folded * 97 + 13 + RUN_SEED_SALT) % 2147483
