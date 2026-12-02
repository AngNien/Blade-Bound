# Asks GitHub for the newest release once, when the game starts. Offline or on
# any error it stays quiet: the game never depends on it.
extends HTTPRequest
class_name UpdateCheck

## status is "update" (a newer release exists) or "latest".
signal checked(status: String, version: String)

const RELEASES_PAGE := "https://github.com/AngNien/Blade-Bound/releases/latest"
const API := "https://api.github.com/repos/AngNien/Blade-Bound/releases/latest"


func _ready() -> void:
	timeout = 8.0
	request_completed.connect(_on_completed)
	request(API, ["Accept: application/vnd.github+json", "User-Agent: BladeBound"])


# The version of this build, set in Project Settings > Application > Config.
static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


# "v1.4.0" becomes [1, 4, 0]. An empty Array means it isn't a version number.
static func numbers(version: String) -> Array:
	var text := version.strip_edges().trim_prefix("v").trim_prefix("V")
	var parts := text.split(".")
	if parts.size() > 3:
		return []
	var result: Array = [0, 0, 0]
	for i in parts.size():
		if not parts[i].is_valid_int():
			return []
		result[i] = parts[i].to_int()
	return result


static func is_newer(other: Array, mine: Array) -> bool:
	for i in 3:
		if other[i] != mine[i]:
			return other[i] > mine[i]
	return false


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var tag := str(json.data.get("tag_name", ""))
	var latest := numbers(tag)
	var mine := numbers(current())
	if latest.is_empty() or mine.is_empty():
		return
	if is_newer(latest, mine):
		checked.emit("update", tag.trim_prefix("v").trim_prefix("V"))
	elif latest == mine:
		checked.emit("latest", current())
