## The original endless mode: survive as many waves as possible. The wave schedule lives in [code]wave_director.gd[/code].
extends Mode
class_name EndlessMode


## Hands wave spawning over to the wave director.
func update_waves(dt: float) -> void:
	Field.waves.update_waves(dt)


## Returns how many times the boss list has been completed at the current wave, as counted by the wave director.
func boss_cycle() -> int:
	return Field.waves.boss_cycle(Run.wave)


## Returns the leaderboard entry: the score, with the reached wave as a property.
func online_entry() -> Dictionary:
	return {"mode": "endless", "score": Run.score, "props": {"wave": str(Run.wave)}}


## Updates the best score and best wave in the save data, and sets [member Run.new_best] if the score is a new record.
func bank() -> void:
	Run.new_best = Run.score > Save.best
	Save.best = maxi(Save.best, Run.score)
	Save.best_wave = maxi(Save.best_wave, Run.wave)


## Adds the best-score line to the end screen text.
func results() -> Dictionary:
	var info := super()
	info["best"] = "NEW BEST!" if Run.new_best else "BEST  %d" % Save.best
	return info
