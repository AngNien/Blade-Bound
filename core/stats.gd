## The numbers behind the blade: its width, speed, range and so on. They depend on perks, upgrades, the blade you chose and the rules of the mode. All functions are static.
class_name Stats


## Returns the id of the blade in use: the mode's forced blade, else the debug test blade, else the equipped one.
static func blade_id() -> String:
	if Run.lab and Run.lab_blade != "":
		return Run.lab_blade
	var forced: String = Run.mode.forced_blade()
	if forced != "":
		return forced
	if OS.is_debug_build() and TestOptions.test_blade != "saved":
		return TestOptions.test_blade
	return Save.equipped


## Returns the tweak of the blade in use ([code]"wide"[/code], [code]"long"[/code], [code]"fast"[/code], [code]"quick"[/code], [code]"bounce"[/code]), or an empty string for none. Only generated weapons have one.
static func blade_tweak() -> String:
	return Data.blades[blade_id()].get("tweak", "")


## Returns the color of the blade in use, from [constant Data.blades].
static func blade_color() -> Color:
	return Data.blades[blade_id()]["color"]


## Returns the colour of you, your trail and your blasts: the equipped skin's colour, or the blade's colour for the default skin. Prismatic cycles through every colour. Only for looks.
static func trail_color() -> Color:
	var info: Dictionary = Data.SKINS.get(Save.skin, Data.SKINS["default"])
	if Save.skin == "default":
		return blade_color()
	if info.get("rainbow", false):
		return Color.from_hsv(fmod(Run.clock * 0.35, 1.0), 0.7, 1.0)
	return info["color"]


## Returns the blade's width in pixels: base radius plus the Wide Edge perk, and extra for the Reaper.
static func blade_width() -> float:
	return Tuning.blade_radius + 1.6 * Run.perk("edge") + (16.0 if blade_id() == "reaper" else 0.0) + _tweak_width()


## Returns the blade width change in pixels from the weapon's tweak.
static func _tweak_width() -> float:
	match blade_tweak():
		"wide":
			return 10.0
		"long":
			return -2.0
	return 0.0


## Returns the landing shockwave radius in pixels, grown by the Blink Strike perk.
static func shock_radius() -> float:
	return Tuning.base_shock_radius + 6.0 * Run.perk("shock")


## Returns the blade's speed in pixels per second, from upgrades, perks, blade type, speed boost and [method momentum].
static func blade_speed() -> float:
	var value: float = Tuning.base_blade_speed * (1.0 + 0.02 * Run.upgrade("speed")) + 90.0 * Run.perk("swift")
	if blade_id() == "reaper":
		value *= 0.85
	match blade_tweak():
		"fast":
			value *= 1.2
		"quick":
			value *= 0.9
	return value * (1.3 if Run.boost > 0.0 else 1.0) * momentum()


## Returns the speed and range multiplier from the Momentum perk, which grows with the combo up to 15.
static func momentum() -> float:
	return 1.0 + 0.0015 * Run.perk("momentum") * mini(Run.combo, 15)


## Returns how many times the blade ricochets, from the Ricochet perk, the "bouncy" mod and the Phantom blade.
static func bounces() -> int:
	var count := (Run.perk("bounce") + 2) / 3
	if Run.mode.has_mod("bouncy"):
		count += 2
	if Run.map == "mirror":
		count += 1
	return count + (1 if blade_id() == "phantom" or blade_tweak() == "bounce" else 0)


## Returns how many orbiting daggers the player has, from the Orbit Daggers perk.
static func orbit_count() -> int:
	return 0 if Run.perk("orbit") == 0 else 1 + (Run.perk("orbit") - 1) / 4


## Returns [code]true[/code] while Blade Storm makes the orbit daggers wider and faster (10+ combo).
static func blade_storm() -> bool:
	return Run.combo >= 10 and Run.fused("blade_storm")


## Returns where orbiting dagger [param i] is, as an offset in pixels from the player. The daggers spread evenly around a circle that turns with the run clock.
static func orbit_offset(i: int) -> Vector2:
	var reach := 100.0 if blade_storm() else 62.0
	return Vector2.from_angle(Run.clock * 2.6 + TAU * i / maxi(orbit_count(), 1)) * reach


## Returns the chance from 0.0 to 1.0 that Phase Step lets the blade slip through a shield or interceptor.
static func phase_chance() -> float:
	return 0.08 * Run.perk("ghost")


## Returns how far Gravity Well reaches from the landing point, in pixels.
static func pull_radius() -> float:
	return (180.0 + 8.0 * Run.perk("magnet")) * (2.0 if Run.fused("singularity") else 1.0)


## Returns how many shards Split Shot fires: 2, plus 1 every 2 levels, doubled by Razor Bloom.
static func shard_count() -> int:
	var count := 2 + Run.perk("shards") / 2
	return count * (2 if Run.fused("razor_bloom") else 1)


## Returns how many kills Stopwatch needs before it stops time.
static func chrono_needed() -> int:
	return 32 - 2 * Run.perk("chrono")


## Returns how long a time stop lasts, in seconds.
static func time_stop_length() -> float:
	return (1.2 + 0.08 * Run.perk("chrono")) * (2.0 if Run.fused("time_fracture") else 1.0)


## Returns the game speed while aiming, from [member Tuning.slowmo] and the Stillness upgrade.
static func slow_scale() -> float:
	return Tuning.slowmo * (1.0 - 0.05 * Run.upgrade("slow"))


## Returns a multiplier for how long focus lasts, from the Deep Focus upgrade and the Time Dilation perk.
static func focus_duration_bonus() -> float:
	return (1.0 + 0.05 * Run.upgrade("focus")) * (1.0 + 0.08 * Run.perk("focus"))


## Returns the recharge time in seconds after a miss, which grows with the miss streak and shrinks with recovery perks and upgrades.
static func miss_time() -> float:
	var time: float = Tuning.miss_recharge + Tuning.miss_stack * mini(Run.miss_streak - 1, Tuning.max_miss_stack)
	if Run.mode.has_mod("heavy"):
		time *= 1.8
	match blade_tweak():
		"fast":
			time *= 1.15
		"quick":
			time *= 0.75
	return time * (1.0 - 0.035 * Run.perk("recover")) * (1.0 - 0.02 * Run.upgrade("recover"))


## Returns the longest throw distance in pixels, from perks, upgrades, blade type, mods, speed boost and [method momentum].
static func max_range() -> float:
	var value: float = (Tuning.base_max_range + 18.0 * Run.perk("swift") + 14.0 * Run.perk("bounce")) * (1.0 + 0.02 * Run.upgrade("reach"))
	if blade_id() == "reaper":
		value *= 0.75
	match blade_tweak():
		"wide":
			value *= 0.85
		"long":
			value *= 1.2
		"bounce":
			value *= 0.9
	if Run.mode.has_mod("short"):
		value *= 0.75
	return value * (1.15 if Run.boost > 0.0 else 1.0) * momentum()


## Returns the throw distance in pixels for a drag of the vector [param drag]. Longer drags reach further, up to [method max_range].
static func range_for(drag: Vector2) -> float:
	# Higher sensitivity: a shorter drag reaches full range.
	var full_drag: float = Tuning.max_drag / Save.aim_sensitivity
	var power := clampf((drag.length() - Tuning.min_drag) / (full_drag - Tuning.min_drag), 0.0, 1.0)
	return lerpf(Tuning.min_range, max_range(), power)
