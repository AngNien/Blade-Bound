## The Perk Lab: a practice run where you can't die and nothing is saved. Set any perk to any level, make or undo any fusion, and equip any weapon, so you can test a build without playing for it. Three tabs, each paged.
extends Control

## Emitted to ask the game to run [param action] with [param arg]. The lab uses [code]lab_perk[/code], [code]lab_fusion[/code], [code]lab_blade[/code], [code]lab_clear[/code] and [code]lab_play[/code].
signal command(action: String, arg: String)

## How many rows one page shows.
const PAGE_SIZE := 20
## The row scene.
const RowScene := preload("res://ui/lab/lab_row.tscn")
## The tabs in order.
const TABS := ["perks", "fusions", "weapons"]

## The tab shown: one of [constant TABS].
var tab := "perks"
## Index of the page shown on the current tab, from 0.
var page := 0
## The tab and page the rows were built for, like [code]"perks:0"[/code]. Rows are only rebuilt when it changes, so the list keeps its scroll position when a value changes.
var built := ""


## Shows the current page. The game argument is unused.
func refresh(_game) -> void:
	var ids := _ids()
	var pages := maxi(1, ceili(ids.size() / float(PAGE_SIZE)))
	page = clampi(page, 0, pages - 1)
	var key := "%s:%d" % [tab, page]
	if key != built:
		built = key
		for row in $Scroll/List.get_children():
			row.queue_free()
		for id in ids.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE):
			var row: Panel = RowScene.instantiate()
			row.changed.connect(_on_row_changed)
			$Scroll/List.add_child(row)
			row.item_id = id
		$Scroll.scroll_vertical = 0
	for row in $Scroll/List.get_children():
		if not row.is_queued_for_deletion():
			_fill(row)
	$PageLabel.text = "%d / %d" % [page + 1, pages]
	$PrevButton.disabled = page == 0
	$NextButton.disabled = page >= pages - 1
	$PerksTab.disabled = tab == "perks"
	$FusionsTab.disabled = tab == "fusions"
	$WeaponsTab.disabled = tab == "weapons"
	$Count.text = "PERKS %d   FUSIONS %d   WEAPON: %s" % [Run.perks.size(), Run.fusions.size(), Data.blades[Stats.blade_id()]["name"]]


## Returns the ids listed on the current tab.
func _ids() -> Array:
	match tab:
		"fusions":
			return Data.fusion_order
		"weapons":
			return Data.blade_order
	return Data.perk_order


## Fills [param row] from the run's current state.
func _fill(row: Panel) -> void:
	var id: String = row.item_id
	match tab:
		"perks":
			var level: int = Run.perk(id)
			var taken: int = Run.taken(id)
			var shown := "%d / %d" % [level, Data.MAX_PERK] if level == taken else "%d / %d  (%d +%d)" % [level, Data.MAX_PERK, taken, level - taken]
			row.setup(id, Data.perks[id]["name"], Data.perk_text(id, maxi(level, 1)), shown, Palette.CYAN, level > 0, "-", "+")
		"fusions":
			var made := Run.fused(id)
			row.setup(id, Data.fusions[id]["name"], "%s + %s\n%s" % [Data.perks[Data.fusions[id]["perks"][0]]["name"], Data.perks[Data.fusions[id]["perks"][1]]["name"], Data.fusions[id]["desc"]],
				"FUSED" if made else "NOT FUSED", Palette.GOLD, made, "UNDO" if made else "", "" if made else "FUSE")
		"weapons":
			var info: Dictionary = Data.blades[id]
			var equipped: bool = Stats.blade_id() == id
			row.setup(id, info["name"], info["desc"], "EQUIPPED" if equipped else "", info["color"], equipped, "", "" if equipped else "EQUIP")


## Handles a row's buttons: changes a perk level, makes or undoes a fusion, or equips a weapon.
func _on_row_changed(id: String, delta: int) -> void:
	match tab:
		"perks":
			command.emit("lab_perk", "%s|%d" % [id, delta])
		"fusions":
			command.emit("lab_fusion", id)
		"weapons":
			command.emit("lab_blade", id)


## Switches to the tab [param name].
func _on_tab_pressed(name: String) -> void:
	tab = name
	page = 0
	refresh(null)


## Moves [param step] pages.
func _on_page_pressed(step: int) -> void:
	page += step
	refresh(null)


## Removes every perk and fusion.
func _on_clear_pressed() -> void:
	command.emit("lab_clear", "")


## Goes back to the run.
func _on_play_pressed() -> void:
	command.emit("lab_play", "")
