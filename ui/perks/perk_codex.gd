## Every perk and fusion in the game, and the ones you have discovered. Two tabs, each paged, with entries made from one scene per kind when the page changes.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## How many entries one page shows.
const PAGE_SIZE := 25

## The entry scene for perks.
const PerkEntryScene := preload("res://ui/perks/perk_entry.tscn")
## The entry scene for fusions.
const FusionEntryScene := preload("res://ui/perks/synergy_entry.tscn")

## [code]true[/code] while the fusions tab is shown.
var fusions_tab := false
## Index of the page shown on the current tab, from 0.
var page := 0


## Shows the current page and the discovered counts. The game argument is unused.
func refresh(_game) -> void:
	var ids: Array = Data.fusion_order if fusions_tab else Data.perk_order
	var pages := maxi(1, ceili(ids.size() / float(PAGE_SIZE)))
	page = clampi(page, 0, pages - 1)
	for child in $Scroll/List.get_children():
		child.queue_free()
	for id in ids.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE):
		var entry: Control = FusionEntryScene.instantiate() if fusions_tab else PerkEntryScene.instantiate()
		if fusions_tab:
			entry.synergy_id = id
		else:
			entry.perk_id = id
		$Scroll/List.add_child(entry)
		entry.refresh(Save)
	$Scroll.scroll_vertical = 0
	$PageLabel.text = "%d / %d" % [page + 1, pages]
	$PrevButton.disabled = page == 0
	$NextButton.disabled = page >= pages - 1
	$PerksTab.disabled = not fusions_tab
	$FusionsTab.disabled = fusions_tab
	$Count.text = "PERKS  %d / %d   •   FUSIONS  %d / %d" % [Save.discovered_perks.size(), Data.perk_order.size(),
		Save.discovered_fusions.size(), Data.fusion_order.size()]


## Switches to the fusions tab if [param fusions] is [code]true[/code], else the perks tab.
func _on_tab_pressed(fusions: bool) -> void:
	fusions_tab = fusions
	page = 0
	refresh(null)


## Moves [param step] pages.
func _on_page_pressed(step: int) -> void:
	page += step
	refresh(null)


## Emits [signal command] to go back to the [code]"more"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "more")
