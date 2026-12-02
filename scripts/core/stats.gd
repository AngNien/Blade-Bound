# The numbers behind the blade: its width, speed, range and so on. They depend on
# perks, upgrades, the blade you chose and the rules of the mode.
class_name Stats


static func blade_id() -> String:
	var forced: String = Run.mode.forced_blade()
	if forced != "":
		return forced
	if OS.is_debug_build() and TestOptions.test_blade != "saved":
		return TestOptions.test_blade
	return Save.equipped


static func blade_color() -> Color:
	return Data.BLADES[blade_id()]["color"]


static func blade_width() -> float:
	return Tuning.blade_radius + 1.6 * Run.perk("edge") + (16.0 if blade_id() == "reaper" else 0.0)


static func shock_radius() -> float:
	return Tuning.base_shock_radius + 6.0 * Run.perk("shock")


static func blade_speed() -> float:
	var value: float = Tuning.base_blade_speed * (1.0 + 0.02 * Run.upgrade("speed")) + 90.0 * Run.perk("swift")
	if blade_id() == "reaper":
		value *= 0.85
	return value * (1.3 if Run.boost > 0.0 else 1.0) * momentum()


static func momentum() -> float:
	return 1.0 + 0.0015 * Run.perk("momentum") * mini(Run.combo, 15)


static func bounces() -> int:
	var count := (Run.perk("bounce") + 2) / 3
	if Run.mode.has_mod("bouncy"):
		count += 2
	return count + (1 if blade_id() == "phantom" else 0)


static func orbit_count() -> int:
	return 0 if Run.perk("orbit") == 0 else 1 + (Run.perk("orbit") - 1) / 4


static func orbit_offset(i: int) -> Vector2:
	return Vector2.from_angle(Run.clock * 2.6 + TAU * i / maxi(orbit_count(), 1)) * 62.0


static func slow_scale() -> float:
	return Tuning.slowmo * (1.0 - 0.05 * Run.upgrade("slow"))


static func focus_duration_bonus() -> float:
	return (1.0 + 0.05 * Run.upgrade("focus")) * (1.0 + 0.08 * Run.perk("focus"))


static func miss_time() -> float:
	var time: float = Tuning.miss_recharge + Tuning.miss_stack * mini(Run.miss_streak - 1, Tuning.max_miss_stack)
	if Run.mode.has_mod("heavy"):
		time *= 1.8
	return time * (1.0 - 0.035 * Run.perk("recover")) * (1.0 - 0.02 * Run.upgrade("recover"))


static func max_range() -> float:
	var value: float = (Tuning.base_max_range + 18.0 * Run.perk("swift") + 14.0 * Run.perk("bounce")) * (1.0 + 0.02 * Run.upgrade("reach"))
	if blade_id() == "reaper":
		value *= 0.75
	if Run.mode.has_mod("short"):
		value *= 0.75
	return value * (1.15 if Run.boost > 0.0 else 1.0) * momentum()


static func range_for(drag: Vector2) -> float:
	# Higher sensitivity: a shorter drag reaches full range.
	var full_drag: float = Tuning.max_drag / Save.aim_sensitivity
	var power := clampf((drag.length() - Tuning.min_drag) / (full_drag - Tuning.min_drag), 0.0, 1.0)
	return lerpf(Tuning.min_range, max_range(), power)
