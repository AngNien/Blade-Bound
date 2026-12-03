## Asks GitHub for the newest release once, when the game starts. Offline or on any error it stays quiet: the game never depends on it.
extends HTTPRequest
class_name UpdateCheck

## status is "update" (a newer release exists) or "latest".
signal checked(status: String, version: String)

## URL of the page listing the latest release.
const RELEASES_PAGE := "https://github.com/AngNien/Blade-Bound/releases/latest"
## GitHub API endpoint that returns the latest release.
const API := "https://api.github.com/repos/AngNien/Blade-Bound/releases/latest"


## Configures an 8 second timeout and sends the release request.
func _ready() -> void:
	timeout = 8.0
	request_completed.connect(_on_completed)
	request(API, ["Accept: application/vnd.github+json", "User-Agent: BladeBound"])


## Returns the version of this build, set in Project Settings > Application > Config.
static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Parses [param version] such as "v1.4.0" into [code][1, 4, 0][/code]. Missing parts are 0. Returns an empty Array if it isn't a version number.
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


## Returns [code]true[/code] if the version [param other] is newer than [param mine]. Both are three-element arrays from [method numbers].
static func is_newer(other: Array, mine: Array) -> bool:
	for i in 3:
		if other[i] != mine[i]:
			return other[i] > mine[i]
	return false


## Parses the GitHub response and emits [signal checked] with [code]"update"[/code] or [code]"latest"[/code]; stays silent on any failure.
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
