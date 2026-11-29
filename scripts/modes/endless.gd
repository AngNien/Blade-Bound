# The original mode. The wave schedule lives in wave_director.gd.
extends Mode


func update_waves(game, dt: float) -> void:
	game.waves.update_waves(game, dt)


func boss_cycle(game) -> int:
	return game.waves.boss_cycle(game.wave)


func online_entry(game) -> Dictionary:
	return {"mode": "endless", "score": game.score, "props": {"wave": str(game.wave)}}


func bank(game) -> void:
	game.new_best = game.score > game.save.best
	game.save.best = maxi(game.save.best, game.score)
	game.save.best_wave = maxi(game.save.best_wave, game.wave)


func results(game) -> Dictionary:
	var info := super(game)
	info["best"] = "NEW BEST!" if game.new_best else "BEST  %d" % game.save.best
	return info
