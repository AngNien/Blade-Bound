## All story levels and dialogue. This file is only content, edit freely. Every level is a [Dictionary] with these keys.
## [codeblock]
## goal    "clear", "survive", "hunt" or "boss"
## tier    difficulty, works like a wave number
## picks   fewest free power-ups chosen at the start
## waves   wave texts like "crawler:4 gunner:2"
## pool    same format; the numbers are spawn weights
## alive   most enemies at once (survive and hunt)
## elite   chance that an enemy has +1 health
## new     an enemy whose tip is shown at the start
## bonus   two extra stars: time, misses, multi or combo
## intro / outro   lines of [speaker, text]
## [/codeblock]
## Never rename an [code]id[/code]: saved stars use it.
extends Node

## Dialogue name colors, as [code]speaker name: Color[/code].
const SPEAKERS := {
	"VEY": Color(0.2, 0.9, 1.0),
	"ECHO": Color(0.65, 0.35, 1.0),
	"WARDEN": Color(1.0, 0.55, 0.15),
	"RONIN": Color(1.0, 0.25, 0.3),
	"HIVE MOTHER": Color(0.55, 1.0, 0.35),
	"PRISM": Color(0.65, 0.95, 1.0),
	"TITAN": Color(1.0, 0.75, 0.3),
	"VOID WEAVER": Color(0.8, 0.45, 1.0),
	"OVERLORD": Color(1.0, 0.2, 0.55),
}

## All chapters in play order. Each entry has [code]name[/code], [code]blurb[/code], [code]color[/code] and [code]levels[/code], an array of level dictionaries with [code]id[/code], [code]name[/code], [code]goal[/code], [code]tier[/code], [code]picks[/code], [code]bonus[/code], [code]intro[/code] and [code]outro[/code], plus the goal specific keys [code]waves[/code], [code]pool[/code], [code]alive[/code], [code]seconds[/code], [code]kills[/code], [code]boss[/code], [code]elite[/code] and [code]new[/code]. The [code]goal[/code] decides which are needed: [code]"clear"[/code] beat every wave in [code]waves[/code]; [code]"survive"[/code] stay alive for [code]seconds[/code] while [code]pool[/code] spawns; [code]"hunt"[/code] get [code]kills[/code] kills from [code]pool[/code] before [code]seconds[/code] run out; [code]"boss"[/code] beat [code]waves[/code] (may be empty), then the boss file named in [code]boss[/code]. A [code]bonus[/code] entry is one of [code]["time", seconds][/code], [code]["misses", most allowed][/code], [code]["multi", multi-kills needed][/code] or [code]["combo", combo needed][/code].
const CHAPTERS: Array = [
	{"name": "THE SEALED GATE", "blurb": "The city is locked inside the Lattice.", "color": Color(0.2, 0.9, 1.0), "levels": [
		{"id": "1-1", "name": "First Blink", "goal": "clear", "tier": 1, "picks": 0, "new": "crawler",
			"waves": ["crawler:3", "crawler:5", "crawler:6"],
			"bonus": [["time", 60], ["misses", 4]],
			"intro": [["ECHO", "Wake up, Vey. The Lattice closed over the city an hour ago."],
				["VEY", "And you're the only blade that still works?"],
				["ECHO", "I'm the only one that can take you with it. Throw me. I'll pull you after."]],
			"outro": [["ECHO", "Good. You blink like you were made for it."],
				["VEY", "Let's find the way out."]]},
		{"id": "1-2", "name": "Gate Patrol", "goal": "survive", "tier": 3, "picks": 0, "new": "gunner",
			"seconds": 45, "pool": "crawler:6 gunner:2 dasher:1", "alive": 6,
			"bonus": [["combo", 8], ["misses", 6]],
			"intro": [["VEY", "Patrols. A lot of them."],
				["ECHO", "The gate only opens between shift changes. Stay alive until then."]],
			"outro": [["ECHO", "The gate is moving. So is whatever guards it."]]},
		{"id": "1-3", "name": "The Warden", "goal": "boss", "tier": 5, "picks": 1, "boss": "warden",
			"waves": ["crawler:4 gunner:1 bomber:1"],
			"bonus": [["time", 120], ["misses", 8]],
			"intro": [["WARDEN", "No one leaves. The Overlord's order."],
				["VEY", "Then he can come and tell me himself."]],
			"outro": [["WARDEN", "That blade... he has been looking for it."],
				["VEY", "Looking for you, Echo?"],
				["ECHO", "...Keep moving."]]},
	]},
	{"name": "THE RED ROAD", "blurb": "A sworn swordsman holds the only bridge.", "color": Color(1.0, 0.25, 0.3), "levels": [
		{"id": "2-1", "name": "Split Traffic", "goal": "clear", "tier": 6, "picks": 1, "new": "splitter",
			"waves": ["crawler:4 splitter:2", "splitter:3 dasher:2", "crawler:4 splitter:3 gunner:2"],
			"bonus": [["multi", 3], ["time", 75]],
			"intro": [["VEY", "You went quiet back there."],
				["ECHO", "I was remembering. It's slow when half of you is missing."]],
			"outro": [["ECHO", "The bridge is ahead. Its outer guns are not asleep."]]},
		{"id": "2-2", "name": "Toll of Blades", "goal": "hunt", "tier": 8, "picks": 1, "new": "brute",
			"seconds": 60, "kills": 25, "pool": "crawler:5 dasher:3 sentry:1 brute:1", "alive": 7,
			"bonus": [["combo", 12], ["multi", 3]],
			"intro": [["ECHO", "The bridge counts the fallen. Give it enough and it lowers."],
				["VEY", "That's a horrible way to build a bridge."]],
			"outro": [["ECHO", "It's down. He is waiting in the middle."]]},
		{"id": "2-3", "name": "Crimson Ronin", "goal": "boss", "tier": 9, "picks": 2, "boss": "ronin",
			"waves": ["dasher:4"],
			"bonus": [["time", 150], ["misses", 8]],
			"intro": [["RONIN", "I served the last one who carried that blade."],
				["VEY", "Who was it?"],
				["RONIN", "Beat me, and you earn the name."]],
			"outro": [["RONIN", "His name was Aurel. Now they call him the Overlord."],
				["VEY", "Echo?"],
				["ECHO", "It's true. I was his."]]},
	]},
	{"name": "THE NEST", "blurb": "Something is growing under the old market.", "color": Color(0.55, 1.0, 0.35), "levels": [
		{"id": "3-1", "name": "Minefield Market", "goal": "clear", "tier": 10, "picks": 2, "new": "miner",
			"waves": ["miner:2 crawler:5", "miner:2 gunner:3 splitter:2", "miner:3 dasher:3 crawler:4"],
			"bonus": [["misses", 7], ["time", 90]],
			"intro": [["VEY", "You should have told me."],
				["ECHO", "You'd have left me in that alley."],
				["VEY", "Maybe. Talk while we walk."]],
			"outro": [["ECHO", "Aurel built the Lattice to keep the city safe. Then he decided safe meant still."]]},
		{"id": "3-2", "name": "Crossed Wires", "goal": "survive", "tier": 12, "picks": 2, "new": "interceptor",
			"seconds": 55, "pool": "crawler:6 interceptor:1 sniper:1 miner:1 bomber:2", "alive": 8, "elite": 0.04,
			"bonus": [["combo", 15], ["multi", 4]],
			"intro": [["ECHO", "These ones can swat me out of the air. Pick your angle."]],
			"outro": [["VEY", "The walls are breathing."],
				["ECHO", "We're close to the Mother."]]},
		{"id": "3-3", "name": "Hive Mother", "goal": "boss", "tier": 13, "picks": 3, "boss": "hive",
			"waves": ["crawler:6 sniper:1", "splitter:4 miner:1"],
			"bonus": [["time", 180], ["multi", 3]],
			"intro": [["HIVE MOTHER", "SHE CARRIES THE SHARD. GIVE IT. GIVE IT TO THE CHILDREN."],
				["VEY", "What shard?"],
				["ECHO", "Part of me. It ate part of me."]],
			"outro": [["ECHO", "I have it back. I remember more now."],
				["ECHO", "When Aurel stopped listening, I broke myself so he couldn't use me."]]},
	]},
	{"name": "GLASS QUARTER", "blurb": "Every mirror here is watching.", "color": Color(0.65, 0.95, 1.0), "levels": [
		{"id": "4-1", "name": "Reflections", "goal": "clear", "tier": 14, "picks": 3, "new": "weaver",
			"waves": ["weaver:3 crawler:4", "shotgunner:2 weaver:2 gunner:2", "orbiter:2 weaver:3 crawler:5"],
			"bonus": [["multi", 4], ["time", 100]],
			"intro": [["VEY", "How many pieces of you are there?"],
				["ECHO", "Enough to matter. He gave each one to a guard."]],
			"outro": [["ECHO", "Something is copying our moves."]]},
		{"id": "4-2", "name": "Hall of Ghosts", "goal": "hunt", "tier": 16, "picks": 3, "new": "phantom",
			"seconds": 70, "kills": 35, "pool": "crawler:5 phantom:3 orbiter:2 shotgunner:1", "alive": 8, "elite": 0.05,
			"bonus": [["combo", 20], ["misses", 8]],
			"intro": [["ECHO", "Ghosts fade in and out. Strike while they're solid."]],
			"outro": [["VEY", "I see a light. It keeps moving."],
				["ECHO", "That's the Prism."]]},
		{"id": "4-3", "name": "The Prism", "goal": "boss", "tier": 17, "picks": 4, "boss": "prism",
			"waves": ["phantom:3 weaver:3"],
			"bonus": [["time", 160], ["misses", 10]],
			"intro": [["PRISM", "I have seen how this ends. You hand him the blade."],
				["VEY", "Did you see this part?"]],
			"outro": [["PRISM", "A thousand reflections... and in none of them you stopped."],
				["ECHO", "Another shard. One thing is clear now: the Lattice runs through him."]]},
	]},
	{"name": "THE FOUNDRY", "blurb": "Where the Lattice is forged.", "color": Color(1.0, 0.65, 0.25), "levels": [
		{"id": "5-1", "name": "Assembly Line", "goal": "clear", "tier": 18, "picks": 4, "new": "blinker",
			"waves": ["blinker:3 crawler:5", "mortar:2 blinker:2 brute:2", "spinner:2 mortar:2 splitter:4", "blinker:4 sentry:2 crawler:6"],
			"bonus": [["time", 130], ["multi", 5]],
			"intro": [["VEY", "So we cut him and the sky opens?"],
				["ECHO", "We cut the Throne. What happens to him... that's yours to decide."]],
			"outro": [["ECHO", "The furnace is waking. We need to hold the lift."]]},
		{"id": "5-2", "name": "Hold the Lift", "goal": "survive", "tier": 20, "picks": 4, "new": "mortar",
			"seconds": 65, "pool": "crawler:7 mortar:1 spinner:1 blinker:2 brute:1", "alive": 9, "elite": 0.07,
			"bonus": [["combo", 25], ["misses", 9]],
			"intro": [["ECHO", "One minute. Don't let them pin you."]],
			"outro": [["VEY", "The lift's here. And it's... heavy."],
				["ECHO", "That isn't the lift."]]},
		{"id": "5-3", "name": "Siege Titan", "goal": "boss", "tier": 21, "picks": 5, "boss": "titan",
			"waves": ["spinner:2 brute:2", "mortar:2 blinker:3"],
			"bonus": [["time", 180], ["multi", 3]],
			"intro": [["TITAN", "UNIT SEVEN. PURPOSE: NOTHING PASSES."],
				["VEY", "Unit seven, meet gap in your armor."]],
			"outro": [["ECHO", "Four shards. I'm almost whole."],
				["ECHO", "Vey... if I get all of me back, he may be able to call me."],
				["VEY", "Then I'll hold on tighter."]]},
	]},
	{"name": "THE HOLLOW", "blurb": "The space between the city and its cage.", "color": Color(0.8, 0.45, 1.0), "levels": [
		{"id": "6-1", "name": "No Floor", "goal": "clear", "tier": 22, "picks": 5, "new": "guardian",
			"waves": ["guardian:2 crawler:6", "leech:2 guardian:1 phantom:3", "summoner:1 leech:2 dasher:4", "guardian:2 summoner:2 crawler:6"],
			"bonus": [["time", 140], ["misses", 10]],
			"intro": [["VEY", "Where are we?"],
				["ECHO", "The seam. He left it unfinished."]],
			"outro": [["ECHO", "Something here is sewing it shut behind us."]]},
		{"id": "6-2", "name": "Unravelling", "goal": "hunt", "tier": 24, "picks": 5, "new": "summoner",
			"seconds": 80, "kills": 50, "pool": "crawler:7 summoner:1 leech:2 guardian:1 weaver:3", "alive": 9, "elite": 0.08,
			"bonus": [["combo", 30], ["multi", 6]],
			"intro": [["ECHO", "Cut the threads faster than they're woven."]],
			"outro": [["VOID WEAVER", "Little knife. Little hand. Come and be stitched."]]},
		{"id": "6-3", "name": "Void Weaver", "goal": "boss", "tier": 25, "picks": 6, "boss": "void_weaver",
			"waves": ["leech:3 summoner:1", "guardian:2 phantom:4"],
			"bonus": [["time", 200], ["misses", 12]],
			"intro": [["VOID WEAVER", "He asked me to keep you. Forever is a long thread."],
				["VEY", "Good thing I brought something sharp."]],
			"outro": [["ECHO", "That was the last shard."],
				["VEY", "How do you feel?"],
				["ECHO", "Whole. And I can hear him."]]},
	]},
	{"name": "THE THRONE", "blurb": "He is calling the blade home.", "color": Color(1.0, 0.2, 0.55), "levels": [
		{"id": "7-1", "name": "Royal Guard", "goal": "clear", "tier": 26, "picks": 6, "new": "mender",
			"waves": ["mender:2 brute:3 crawler:5", "laser:2 mender:1 shotgunner:3", "juggernaut:1 mender:2 crawler:8", "juggernaut:2 laser:2 phantom:4"],
			"bonus": [["time", 160], ["multi", 6]],
			"intro": [["OVERLORD", "Echo. You've been gone a long time. Come home."],
				["ECHO", "...He's very loud."],
				["VEY", "Listen to me instead."]],
			"outro": [["ECHO", "I'm still with you."]]},
		{"id": "7-2", "name": "Last Stair", "goal": "survive", "tier": 28, "picks": 6, "new": "laser",
			"seconds": 75, "pool": "crawler:8 laser:1 juggernaut:1 mender:1 sniper:1 blinker:2 splitter:2", "alive": 10, "elite": 0.1,
			"bonus": [["combo", 35], ["misses", 10]],
			"intro": [["ECHO", "He's sending everything he has left."],
				["VEY", "Then there's nothing behind it. Climb."]],
			"outro": [["VEY", "Ready?"],
				["ECHO", "No. Throw me anyway."]]},
		{"id": "7-3", "name": "The Overlord", "goal": "boss", "tier": 29, "picks": 7, "boss": "overlord",
			"waves": ["juggernaut:1 guardian:2 mender:1", "laser:2 summoner:2 blinker:3"],
			"bonus": [["time", 260], ["misses", 12]],
			"intro": [["OVERLORD", "Outside the Lattice is chaos. I gave them a city where nothing is lost."],
				["VEY", "Nothing changes, either."],
				["OVERLORD", "You'll understand when you've buried enough. Give me my blade."],
				["ECHO", "I was never yours to keep, Aurel."]],
			"outro": [["OVERLORD", "I only wanted... to keep them."],
				["ECHO", "I know."],
				["VEY", "The sky's opening."],
				["ECHO", "So, bearer. Where do we blink next?"]]},
	]},
]


## Returns every level in play order as dictionaries with [code]chapter[/code] (index from 0) and [code]level[/code].
func all_levels() -> Array:
	var result: Array = []
	for c in CHAPTERS.size():
		for level in CHAPTERS[c]["levels"]:
			result.append({"chapter": c, "level": level})
	return result


## Returns the play-order position of the level with the id [param id], or [code]-1[/code] if there is none.
func index_of(id: String) -> int:
	var list := all_levels()
	for i in list.size():
		if list[i]["level"]["id"] == id:
			return i
	return -1


## Returns the short goal description of [param level] shown in the start banner.
func goal_text(level: Dictionary) -> String:
	match level["goal"]:
		"clear":
			return "Defeat all %d waves" % level["waves"].size()
		"survive":
			return "Survive for %d seconds" % level["seconds"]
		"hunt":
			return "Get %d kills in %d seconds" % [level["kills"], level["seconds"]]
		_:
			return "Defeat the boss"


## Returns the description of the bonus star condition [param bonus] ([code][kind, value][/code]).
func bonus_text(bonus: Array) -> String:
	var value: int = bonus[1]
	match bonus[0]:
		"time":
			return "Finish within %d seconds" % value
		"misses":
			return "Miss %d throws or fewer" % value
		"multi":
			return "Make %d multi-kills" % value
		_:
			return "Reach a %d combo" % value
