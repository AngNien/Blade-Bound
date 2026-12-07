## Everything that talks to Talo (https://trytalo.com). Screens and game.gd only use this node. Without an access key the game works as before, offline.
extends Node

## Emitted after the player registers, logs in or out, deletes the account, or Talo identifies a player.
signal account_changed
## Emitted when submitting a leaderboard score to Talo fails.
signal score_failed

## Maps each mode id to the name of its Talo leaderboard.
const BOARDS := {"endless": "bb_endless", "daily": "bb_daily", "timed": "bb_timed"}
## Each friend costs one request when the friends ranking loads.
const MAX_FRIENDS := 30
## Minimum accepted password length, in characters.
const MIN_PASSWORD := 8
## Message shown when a request to Talo fails.
const OFFLINE_TEXT := "Couldn't reach the server. Try again."


## Listens for Talo identifying a player.
func _ready() -> void:
	Talo.players.identified.connect(_on_identified)


## Forwards Talo's [code]identified[/code] signal as [signal account_changed].
func _on_identified(_alias) -> void:
	account_changed.emit()


## Returns [code]true[/code] if a Talo access key is set, i.e. online features are available.
func is_configured() -> bool:
	return not Talo.settings.access_key.is_empty()


## Returns [code]true[/code] if online is configured and the current player is logged in with a Talo username account.
func is_signed_in() -> bool:
	return is_configured() and Talo.has_identity() and Talo.current_alias.service == "talo"


## Returns the signed-in username, or an empty string when not signed in.
func username() -> String:
	return Talo.current_alias.identifier if is_signed_in() else ""


## Returns [param text] trimmed and in lower case. Usernames are stored in lower case, so "Vey" and "vey" are the same player.
func clean_name(text: String) -> String:
	return text.strip_edges().to_lower()


## Checks a cleaned username: returns an error message unless it is 3 to 16 letters, numbers or underscores, otherwise an empty string.
func _name_problem(text: String) -> String:
	var pattern := RegEx.create_from_string("^[a-z0-9_]{3,16}$")
	if pattern.search(text) == null:
		return "Usernames are 3 to 16 letters, numbers or _"
	return ""


# ---------------------------------------------------------------- account
# These return "" on success, or a message to show.

## Creates a Talo account with [param player_name] and [param password]. Returns an empty string on success, or a message to show.
func register(player_name: String, password: String) -> String:
	if not is_configured():
		return "Online isn't set up yet"
	var clean := clean_name(player_name)
	var problem := _name_problem(clean)
	if problem != "":
		return problem
	if password.length() < MIN_PASSWORD:
		return "Use a password of at least %d characters" % MIN_PASSWORD
	var result = await Talo.player_auth.register(clean, password)
	if not result.success:
		return _auth_message(result.error)
	account_changed.emit()
	return ""


## Logs in with [param player_name] and [param password]. Returns an empty string on success, or a message to show. Accounts needing email verification are rejected.
func log_in(player_name: String, password: String) -> String:
	if not is_configured():
		return "Online isn't set up yet"
	var clean := clean_name(player_name)
	if clean == "" or password == "":
		return "Enter your username and password"
	var result = await Talo.player_auth.login(clean, password)
	if not result.success:
		return _auth_message(result.error)
	if result.verification_required:
		return "This account needs email verification, which the game doesn't support"
	account_changed.emit()
	return ""


## Logs the current player out and emits [signal account_changed].
func log_out() -> void:
	await Talo.player_auth.logout()
	account_changed.emit()


## Deletes the signed-in account after confirming with [param password]. Returns an empty string on success, or a message to show.
func delete_account(password: String) -> String:
	if password == "":
		return "Enter your password to delete the account"
	var result = await Talo.player_auth.delete_account(password)
	if not result.success:
		return _auth_message(result.error)
	account_changed.emit()
	return ""


## Turns a Talo authentication [param error] into a player-facing message.
func _auth_message(error) -> String:
	match error.code:
		TaloPlayerAuthError.ErrorCode.INVALID_CREDENTIALS:
			return "Wrong username or password"
		TaloPlayerAuthError.ErrorCode.IDENTIFIER_TAKEN:
			return "That username is taken"
		TaloPlayerAuthError.ErrorCode.IDENTIFIER_PROFANITY:
			return "Please choose another username"
		TaloPlayerAuthError.ErrorCode.API_ERROR:
			return OFFLINE_TEXT
		_:
			return error.message


# ---------------------------------------------------------------- scores

## Submits a score to the mode's leaderboard. [param entry] comes from online_entry() in modes/ with the keys [code]mode[/code], [code]score[/code] and [code]props[/code]. Does nothing when empty, signed out or the score is not positive; emits [signal score_failed] on failure. Talo keeps each player's best score.
func submit(entry: Dictionary) -> void:
	if entry.is_empty() or not is_signed_in() or int(entry["score"]) <= 0:
		return
	var props: Dictionary[String, Variant] = {}
	for key in entry["props"]:
		props[key] = entry["props"][key]
	var result = await Talo.leaderboards.add_entry(BOARDS[entry["mode"]], float(entry["score"]), props)
	if not result.success:
		score_failed.emit()


## Returns leaderboard query options. For the [code]daily[/code] board it filters by the date string [param day], since that board holds one best score per player for each date.
func _options(mode_id: String, day: String):
	var options = LeaderboardsAPI.GetEntriesOptions.new()
	if mode_id == "daily":
		options.prop_key = "day"
		options.prop_value = day
	return options


## Builds one ranking row dictionary with [code]rank[/code], [code]name[/code], [code]score[/code] and [code]mine[/code] (whether it is the current player).
func _row(rank: int, player_name: String, score: int, mine: bool) -> Dictionary:
	return {"rank": rank, "name": player_name, "score": score, "mine": mine}


## Fetches the first page of the global ranking for [param mode_id] (and date [param day] on the daily board). If [param include_own] is [code]true[/code] and the player is below that page, their own row is appended. Returns [code]{"error": String, "rows": Array}[/code]; a rank of 0 means unknown.
func global_ranking(mode_id: String, day: String, include_own := true) -> Dictionary:
	if not is_configured():
		return {"error": "Online isn't set up yet", "rows": []}
	var my_id: String = Talo.current_player.id if is_signed_in() else ""
	var page = await Talo.leaderboards.get_entries(BOARDS[mode_id], _options(mode_id, day))
	if page == null:
		return {"error": OFFLINE_TEXT, "rows": []}
	var rows: Array = []
	var found_me := false
	for i in page.entries.size():
		var entry = page.entries[i]
		var mine: bool = entry.player_alias.player.id == my_id
		found_me = found_me or mine
		rows.append(_row(i + 1, entry.player_alias.identifier, int(entry.score), mine))
	# Show your own line even when it is below the first page.
	if include_own and my_id != "" and not found_me:
		var options = _options(mode_id, day)
		options.player_id = my_id
		var own = await Talo.leaderboards.get_entries(BOARDS[mode_id], options)
		if own != null and not own.entries.is_empty():
			# Talo's rank for one player ignores the date filter, so hide it for daily.
			var rank: int = 0 if mode_id == "daily" else own.entries[0].position + 1
			rows.append(_row(rank, username(), int(own.entries[0].score), true))
	return {"error": "", "rows": rows}


## Ranks the player and up to [constant MAX_FRIENDS] friends for [param mode_id] and [param day]. Talo has no friends-only ranking, so each friend's best is fetched and sorted here. Returns [code]{"error": String, "rows": Array}[/code]; a score of -1 means no score yet.
func friends_ranking(mode_id: String, day: String) -> Dictionary:
	if not is_signed_in():
		return {"error": "Sign in to compare with friends", "rows": []}
	var lists: Dictionary = await friend_lists()
	if lists["error"] != "":
		return {"error": lists["error"], "rows": []}
	var people: Array = [{"name": username(), "player_id": Talo.current_player.id, "mine": true}]
	people.append_array(lists["friends"].slice(0, MAX_FRIENDS))
	var rows: Array = []
	for person in people:
		var options = _options(mode_id, day)
		options.player_id = person["player_id"]
		var page = await Talo.leaderboards.get_entries(BOARDS[mode_id], options)
		if page == null:
			return {"error": OFFLINE_TEXT, "rows": []}
		var score := -1
		if not page.entries.is_empty():
			score = int(page.entries[0].score)
		rows.append(_row(0, person["name"], score, person.get("mine", false)))
	rows.sort_custom(func(a, b): return a["score"] > b["score"])
	for i in rows.size():
		if rows[i]["score"] >= 0:
			rows[i]["rank"] = i + 1
	return {"error": "", "rows": rows}


## Finds the friend to chase after a run that scored [param score] in [param mode_id] (on the date [param day] for the daily board). Returns an empty [Dictionary] when signed out, offline or without friends with a score. Otherwise [code]{"name", "score", "gap"}[/code] for the friend with the lowest score above yours, or [code]{"beat_all": true, "name", "score"}[/code] with your best friend's score when you are ahead of everyone.
func rival(mode_id: String, day: String, score: int) -> Dictionary:
	if not is_signed_in() or not BOARDS.has(mode_id):
		return {}
	var ranking: Dictionary = await friends_ranking(mode_id, day)
	if ranking["error"] != "":
		return {}
	var target := {}
	var top := {}
	for row in ranking["rows"]:
		if row["mine"] or row["score"] < 0:
			continue
		if top.is_empty() or row["score"] > top["score"]:
			top = row
		if row["score"] > score and (target.is_empty() or row["score"] < target["score"]):
			target = row
	if not target.is_empty():
		return {"name": target["name"], "score": target["score"], "gap": target["score"] - score}
	if not top.is_empty():
		return {"beat_all": true, "name": top["name"], "score": top["score"]}
	return {}


# ---------------------------------------------------------------- friends

## Builds a person dictionary (name, alias id, player id and subscription id) from a Talo [param subscription] and the other player's [param alias].
func _person(subscription, alias) -> Dictionary:
	return {"name": alias.identifier, "alias_id": alias.id, "player_id": alias.player.id,
		"subscription_id": subscription.id}


## Reads every page (up to 5) of one relationship list. If [param incoming] is [code]true[/code] these are requests other players sent you, otherwise ones you sent; [param confirmed] selects accepted or pending entries. Returns an Array of person dictionaries, or [code]null[/code] on a network error.
func _read_list(incoming: bool, confirmed: bool):
	var result: Array = []
	for number in 5:
		var options
		if incoming:
			options = PlayerRelationshipsAPI.GetSubscribersOptions.new()
		else:
			options = PlayerRelationshipsAPI.GetSubscriptionsOptions.new()
		options.page = number
		if confirmed:
			options.confirmed = PlayerRelationshipsAPI.ConfirmedFilter.CONFIRMED
		else:
			options.confirmed = PlayerRelationshipsAPI.ConfirmedFilter.UNCONFIRMED
		var page
		if incoming:
			page = await Talo.player_relationships.get_subscribers(options)
		else:
			page = await Talo.player_relationships.get_subscriptions(options)
		if page == null:
			return null
		for subscription in page.subscriptions:
			var other = subscription.subscriber if incoming else subscription.subscribed_to
			result.append(_person(subscription, other))
		if page.is_last_page:
			break
	return result


## Loads all friend data. Returns [code]{"error", "friends", "incoming", "outgoing"}[/code], where [code]error[/code] is empty on success.
func friend_lists() -> Dictionary:
	var lists := {"error": "", "friends": [], "incoming": [], "outgoing": []}
	if not is_signed_in():
		lists["error"] = "Sign in to add friends"
		return lists
	var friends = await _read_list(false, true)
	var incoming = await _read_list(true, false)
	var outgoing = await _read_list(false, false)
	if friends == null or incoming == null or outgoing == null:
		lists["error"] = OFFLINE_TEXT
		return lists
	lists["friends"] = friends
	lists["incoming"] = incoming
	lists["outgoing"] = outgoing
	return lists


## Sends a friend request to [param player_name], or accepts a matching incoming request. Returns the message to show.
func add_friend(player_name: String) -> String:
	var clean := clean_name(player_name)
	var problem := _name_problem(clean)
	if problem != "":
		return problem
	if clean == username().to_lower():
		return "That's you"
	var lists: Dictionary = await friend_lists()
	if lists["error"] != "":
		return lists["error"]
	for person in lists["friends"]:
		if person["name"].to_lower() == clean:
			return "You're already friends"
	for person in lists["outgoing"]:
		if person["name"].to_lower() == clean:
			return "Request already sent"
	for person in lists["incoming"]:
		if person["name"].to_lower() == clean:
			return await accept(person["subscription_id"])
	# Talo's search matches parts of names and returns one page, so pick the exact one.
	var found = await Talo.players.search(clean)
	if found == null:
		return OFFLINE_TEXT
	for player in found.players:
		for alias in player.aliases:
			if alias.service == "talo" and alias.identifier.to_lower() == clean:
				var result = await Talo.player_relationships.subscribe_to(
					alias.id, TaloPlayerAliasSubscription.RelationshipType.BIDIRECTIONAL)
				return "Request sent to %s" % clean if result.success else "Couldn't send the request"
	return "Player not found. Check the spelling"


## Accepts the friend request with [param subscription_id]. Returns the message to show.
func accept(subscription_id: int) -> String:
	var result = await Talo.player_relationships.confirm_subscription_by_id(subscription_id)
	return "Friend added" if result != null else "Couldn't accept the request"


## Declines a received request. Talo can't delete a request you received, so it accepts the request ([param subscription_id]) and removes the friend ([param alias_id]) at once. Returns the message to show.
func decline(subscription_id: int, alias_id: int) -> String:
	var result = await Talo.player_relationships.confirm_subscription_by_id(subscription_id)
	if result == null:
		return "Couldn't decline the request"
	if await Talo.player_relationships.unsubscribe_from(alias_id):
		return "Request declined"
	return "Couldn't finish declining. Remove them from your friends"


## Removes a friend, or cancels a request you sent, by revoking the subscription [param subscription_id].
func remove(subscription_id: int) -> void:
	await Talo.player_relationships.revoke_subscription(subscription_id)
