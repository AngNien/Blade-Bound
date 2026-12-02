# The original mode. The wave schedule lives in wave_director.gd.
extends Mode
class_name EndlessMode


func update_waves(dt: float) -> void:
	Field.waves.update_waves(dt)


func boss_cycle() -> int:
	return Field.waves.boss_cycle(Run.wave)


func online_entry() -> Dictionary:
	return {"mode": "endless", "score": Run.score, "props": {"wave": str(Run.wave)}}


func bank() -> void:
	Run.new_best = Run.score > Save.best
	Save.best = maxi(Save.best, Run.score)
	Save.best_wave = maxi(Save.best_wave, Run.wave)


func results() -> Dictionary:
	var info := super()
	info["best"] = "NEW BEST!" if Run.new_best else "BEST  %d" % Save.best
	return info
