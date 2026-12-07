## The original endless mode: survive as many waves as possible. The wave schedule lives in [code]wave_director.gd[/code]. Curses picked before the run make it harder for more score and gold, and the arena map changes after every boss.
extends Mode
class_name EndlessMode

## Seconds between falling bombs while the Bombardment curse is on.
const BOMB_EVERY := 6.0

## Ids of the curses of this run, copied from [member Save.curses] when the run is created.
var curses: Array = []
## The map that comes with the next wave, picked when a boss dies. Empty when the map stays.
var next_map := ""
## Seconds until the next bomb falls (Bombardment curse).
var bomb_timer := BOMB_EVERY


## Copies the curses picked on the curse screen.
func _init() -> void:
	curses = Save.curses.duplicate()


## Returns the total heat of this run's curses.
func heat() -> int:
	var total := 0
	for curse in curses:
		total += int(Data.CURSES[curse]["heat"])
	return total


## Returns [code]true[/code] if the curse [param name] is on for this run.
func has_mod(name: String) -> bool:
	return curses.has(name)


## Returns the gold multiplier from curse heat.
func gold_bonus() -> float:
	return 1.0 + Data.CURSE_GOLD * heat()


## Returns the final score multiplier from curse heat.
func score_bonus() -> float:
	return 1.0 + Data.CURSE_SCORE * heat()


## Drops a bomb on the player every [constant BOMB_EVERY] seconds while the Bombardment curse is on and enemies are present. [param dt] is the game-time delta.
func update(dt: float, _real: float) -> void:
	if not has_mod("bombs") or Field.enemies.is_empty():
		return
	bomb_timer -= dt
	if bomb_timer <= 0.0:
		bomb_timer = BOMB_EVERY
		Field.add_bomb(Field.player.position, 1.3, Tuning.bomb_radius, false)


## Picks the next arena map when a boss dies. It arrives with the next wave.
func on_kill(enemy) -> void:
	if enemy.is_boss and next_map == "":
		next_map = Field.map.random_other(Run.map)


## Hands wave spawning over to the wave director, and switches the arena map when a new wave starts after a boss.
func update_waves(dt: float) -> void:
	var before: int = Run.wave
	Field.waves.update_waves(dt)
	if Run.wave != before and next_map != "":
		Field.map.set_map(next_map)
		next_map = ""
		var info: Dictionary = Data.MAPS[Run.map]
		Run.notice.emit("NEW ARENA: %s" % info["name"], info["desc"])
		Field.effects.ring(Field.player.position, 600.0, info["color"], 0.6)


## Returns how many times the boss list has been completed at the current wave, as counted by the wave director.
func boss_cycle() -> int:
	return Field.waves.boss_cycle(Run.wave)


## Returns the HUD goal line: the curse heat, and the arena map when it isn't the plain grid.
func hud_goal() -> String:
	var parts: Array = []
	if heat() > 0:
		parts.append("HEAT %d" % heat())
	if Run.map != "grid":
		parts.append(Data.MAPS[Run.map]["name"])
	return "  •  ".join(parts)


## Returns the leaderboard entry: the score, with the reached wave and the curse heat as properties.
func online_entry() -> Dictionary:
	return {"mode": "endless", "score": Run.score, "props": {"wave": str(Run.wave), "heat": str(heat())}}


## Updates the best score and best wave in the save data, and sets [member Run.new_best] if the score is a new record. Reaching wave 15 records the heat for the curse achievements.
func bank() -> void:
	Run.new_best = Run.score > Save.best
	Save.best = maxi(Save.best, Run.score)
	Save.best_wave = maxi(Save.best_wave, Run.wave)
	if Run.wave >= 15:
		Save.stat_max("best_heat", heat())


## Adds the best-score line and, for a cursed run, the curse bonus to the end screen text.
func results() -> Dictionary:
	var info := super()
	info["best"] = "NEW BEST!" if Run.new_best else "BEST  %d" % Save.best
	if heat() > 0:
		info["detail"] = "HEAT %d  •  CURSE BONUS +%d SCORE" % [heat(), Run.curse_bonus]
	return info
