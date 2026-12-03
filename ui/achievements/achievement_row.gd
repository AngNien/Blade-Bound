## One achievement in the list, with its name, description, reward and progress bar.
extends Panel

## Must match an "id" in Data.ACHIEVEMENTS.
@export var achievement_id := "kill1"


## Finds the entry for [member achievement_id] and shows its progress from [param save], dimmed until unlocked.
func refresh(save) -> void:
	for entry in Data.ACHIEVEMENTS:
		if entry["id"] != achievement_id:
			continue
		var done: bool = save.unlocked.has(achievement_id)
		var goal: int = entry["goal"]
		var current: int = goal if done else mini(save.stat(entry["stat"]), goal)
		$Title.text = entry["name"]
		$Description.text = entry["desc"]
		$Reward.text = "DONE" if done else "+%d gold" % entry["gold"]
		$Count.text = "%d / %d" % [current, goal]
		$Progress.value = float(current) / goal
		modulate = Color.WHITE if done else Color(0.7, 0.7, 0.78)
