# Menus and HUD. Every button drawn here registers itself in game.buttons.
extends RefCounted

const Data = preload("res://data.gd")
const SCREEN := Vector2(720, 1280)
const CYAN := Color(0.2, 0.9, 1.0)
const PINK := Color(1.0, 0.2, 0.55)
const VIOLET := Color(0.65, 0.35, 1.0)
const GOLD := Color(1.0, 0.85, 0.3)
const DIM := Color(1, 1, 1, 0.65)


static func text(g, content: String, x: float, y: float, size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER, width := 720.0) -> void:
	var left := x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		left = x - width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		left = x - width
	var font: Font = ThemeDB.fallback_font
	g.draw_string_outline(font, Vector2(left, y), content, align, width, size, 6, Color(0, 0, 0, color.a * 0.7))
	g.draw_string(font, Vector2(left, y), content, align, width, size, color)


static func button(g, rect: Rect2, label: String, action: String, color: Color, size := 34) -> void:
	g.draw_rect(rect, Color(0.14, 0.07, 0.28, 0.95))
	g.draw_rect(rect, color, false, 3.0)
	text(g, label, rect.get_center().x, rect.get_center().y + size * 0.36, size, color)
	g.buttons.append({"rect": rect, "action": action})


static func shade(g, alpha: float) -> void:
	g.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.02, 0.0, 0.06, alpha))


static func header(g, title: String) -> void:
	shade(g, 0.88)
	text(g, title, 360, 80, 50, CYAN)
	text(g, "GOLD  %d" % g.save.gold, 360, 135, 30, GOLD)


static func menu(g) -> void:
	text(g, "BLADEBOUND", 360, 300, 84, CYAN)
	text(g, "BLINK & STRIKE", 360, 360, 40, PINK)
	text(g, "GOLD  %d" % g.save.gold, 360, 450, 32, GOLD)
	button(g, Rect2(150, 520, 420, 130), "PLAY", "play", CYAN, 54)
	button(g, Rect2(150, 685, 420, 100), "ARMORY", "go:armory", VIOLET)
	button(g, Rect2(150, 810, 420, 100), "UPGRADES", "go:upgrades", GOLD)
	button(g, Rect2(150, 935, 420, 100), "SETTINGS", "go:settings", DIM)
	var blade: Dictionary = Data.BLADES[g.save.equipped]
	text(g, "Equipped: %s" % blade["name"], 360, 1100, 26, blade["color"])
	text(g, "Best %d   •   Wave %d" % [g.save.best, g.save.best_wave], 360, 1145, 24, DIM)


static func armory(g) -> void:
	header(g, "ARMORY")
	for i in Data.BLADE_ORDER.size():
		var id: String = Data.BLADE_ORDER[i]
		var info: Dictionary = Data.BLADES[id]
		var rect := Rect2(50, 170 + i * 196, 620, 180)
		var color: Color = info["color"]
		var label := "BUY  %d" % info["cost"]
		if g.save.equipped == id:
			label = "EQUIPPED"
		elif g.save.owned.has(id):
			label = "EQUIP"
		g.draw_rect(rect, Color(0.12, 0.06, 0.24, 0.95))
		g.draw_rect(rect, color, false, 4.0 if g.save.equipped == id else 1.5)
		text(g, info["name"], 360, rect.position.y + 46, 34, color)
		text(g, info["desc"], 360, rect.position.y + 86, 23, Color.WHITE)
		var affordable: bool = g.save.owned.has(id) or g.save.gold >= info["cost"]
		button(g, Rect2(210, rect.position.y + 106, 300, 58), label, "blade:" + id,
			color if affordable else Color(0.5, 0.5, 0.55), 28)
	button(g, Rect2(210, 1170, 300, 80), "BACK", "go:title", CYAN)


static func upgrades(g) -> void:
	header(g, "UPGRADES")
	for i in Data.UPGRADE_ORDER.size():
		var id: String = Data.UPGRADE_ORDER[i]
		var info: Dictionary = Data.UPGRADES[id]
		var y := 162.0 + i * 99.0
		var owned: int = g.save.level_of(id)
		g.draw_rect(Rect2(30, y, 660, 90), Color(0.12, 0.06, 0.24, 0.95))
		text(g, "%s   %d/%d" % [info["name"], owned, info["max"]], 48, y + 36, 27, Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT, 430)
		var detail: String = info["desc"]
		if id == "vitality":
			detail = "%d more for +1 max health" % (5 - owned % 5) if owned < int(info["max"]) else "+3 max health"
		text(g, detail, 48, y + 70, 21, DIM, HORIZONTAL_ALIGNMENT_LEFT, 430)
		if owned >= int(info["max"]):
			text(g, "MAX", 600, y + 56, 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 160)
		else:
			var price: int = g.save.price_of(id)
			button(g, Rect2(510, y + 14, 165, 62), str(price), "buy:" + id,
				GOLD if g.save.gold >= price else Color(0.5, 0.5, 0.55), 28)
	button(g, Rect2(210, 1175, 300, 80), "BACK", "go:title", CYAN)


static func settings(g) -> void:
	header(g, "SETTINGS")
	button(g, Rect2(110, 350, 500, 110), "SOUND FX: %s" % ("ON" if g.save.sfx else "OFF"), "sfx", CYAN)
	button(g, Rect2(110, 500, 500, 110), "MUSIC: %s" % ("ON" if g.save.music else "OFF"), "music", VIOLET)
	text(g, "Music playback was rebuilt after the crash.", 360, 670, 24, DIM)
	text(g, "If the game closes, turn it off here.", 360, 705, 24, DIM)
	button(g, Rect2(210, 1170, 300, 80), "BACK", "go:title", CYAN)


static func hud(g) -> void:
	text(g, str(g.score), 360, 58, 46, Color.WHITE)
	text(g, "WAVE %d" % g.wave, 24, 40, 22, DIM, HORIZONTAL_ALIGNMENT_LEFT, 200)
	text(g, "LV %d" % g.level, 24, 72, 22, DIM, HORIZONTAL_ALIGNMENT_LEFT, 200)
	text(g, "GOLD %d" % g.run_gold, 600, 40, 22, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	if g.state == "play":
		button(g, Rect2(624, 52, 72, 54), "II", "pause", DIM, 24)
	for i in g.max_hp:
		var at := Vector2(40 + i * 30, 98)
		g.draw_circle(at, 10.0, PINK if i < g.hp else Color(1, 1, 1, 0.15))
	if g.combo >= 2:
		text(g, "COMBO %d   x%d" % [g.combo, g.multiplier()], 360, 96, 24, GOLD)
		g.draw_rect(Rect2(290, 104, 140.0 * clampf(g.combo_timer / g.combo_time(), 0.0, 1.0), 4), GOLD)
	g.draw_rect(Rect2(24, 118, 672.0 * float(g.xp) / g.xp_needed(), 6), VIOLET)
	g.draw_rect(Rect2(24, 1260, 672, 8), Color(1, 1, 1, 0.1))
	g.draw_rect(Rect2(24, 1260, 672.0 * g.focus, 8), CYAN)
	if g.banner_time > 0.0:
		var alpha := minf(1.0, g.banner_time * 2.0)
		text(g, g.banner, 360, 400, 52, Color(1, 1, 1, alpha))
		text(g, g.banner_tip, 360, 448, 27, Color(GOLD, alpha))
	if g.wave <= 1 and g.kills < 4:
		text(g, "DRAG BACK  •  RELEASE  •  BLINK", 360, 1180, 28, CYAN)
		text(g, "Miss, and your blade must recharge.", 360, 1218, 23, DIM)


static func perk_screen(g) -> void:
	shade(g, 0.86)
	text(g, "LEVEL UP", 360, 300, 60, GOLD)
	text(g, "Choose one", 360, 350, 26, DIM)
	for i in g.choices.size():
		var id: String = g.choices[i]
		var rect := Rect2(60, 400 + i * 210, 600, 170)
		var rank: int = g.perk(id)
		button(g, rect, "", "perk:" + id, CYAN)
		text(g, Data.PERKS[id]["name"], 360, rect.position.y + 55, 36, CYAN)
		text(g, Data.PERKS[id]["desc"], 360, rect.position.y + 98, 24, Color.WHITE)
		text(g, "Level %d / %d" % [rank + 1, Data.MAX_PERK], 360, rect.position.y + 132, 20, GOLD)
		for pip in Data.MAX_PERK:
			g.draw_rect(Rect2(200 + pip * 33, rect.position.y + 146, 27, 8),
				GOLD if pip <= rank else Color(1, 1, 1, 0.15))


static func pause_screen(g) -> void:
	shade(g, 0.86)
	text(g, "PAUSED", 360, 380, 64, CYAN)
	button(g, Rect2(150, 520, 420, 110), "RESUME", "resume", CYAN)
	button(g, Rect2(150, 660, 420, 110), "END RUN", "quit_run", PINK)
	text(g, "Your gold is kept.", 360, 830, 24, DIM)


static func game_over(g) -> void:
	shade(g, clampf(g.state_time * 1.4, 0.0, 0.8))
	if g.state_time < 0.35:
		return
	text(g, "SHATTERED", 360, 380, 72, PINK)
	text(g, str(g.score), 360, 510, 90, Color.WHITE)
	text(g, "NEW BEST!" if g.new_best else "BEST  %d" % g.save.best, 360, 570, 30, GOLD)
	text(g, "Wave %d   •   %d kills   •   Level %d" % [g.wave, g.kills, g.level], 360, 650, 28, DIM)
	text(g, "+%d GOLD" % g.run_gold, 360, 720, 40, GOLD)
	if g.state_time > 0.6:
		button(g, Rect2(150, 800, 420, 120), "RETRY", "play", CYAN, 46)
		button(g, Rect2(150, 950, 420, 100), "MAIN MENU", "go:title", VIOLET)
