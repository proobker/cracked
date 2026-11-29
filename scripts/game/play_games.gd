extends Node
## Google Play Games: sign-in, the player's gamer name, and level progress
## kept in a cloud save, through the godot-play-game-services plugin
## (addons/GodotPlayGameServices). Autoloaded as `PlayGames`.
##
## Off until configured (README, "Google Play Games"). It turns itself on
## only on Android, with the plugin enabled and its singleton present. Until
## then every call here does nothing and the game runs offline as before.
## The plugin is reached by node path and loaded scripts, never by name, so
## this file compiles while the plugin is disabled.

signal signed_in_changed

const PLUGIN_DIR := "res://addons/GodotPlayGameServices/scripts/"
## The cloud save holding Progress.
const SAVE_NAME := "progress"
## Configure a new board before publishing expansion scores.
const LEADERBOARD_ID := ""
var _upload_delay := -1.0
## From Play Console → Play Games Services → Leaderboards. Empty = off.
## Scores submitted: the sum of the best score on every level.
const LEGACY_LEADERBOARD_ID := "CgkIt_aIjdgTEAIQBw"
## Level number → achievement ID, unlocked on that level's first clear.
## Empty IDs are skipped. 100 is "Galaxy Conquered" (icon:
## store/play-games/ach_100.png).
const ACHIEVEMENTS := {10: "CgkIt_aIjdgTEAIQAw", 25: "CgkIt_aIjdgTEAIQBA", 50: "CgkIt_aIjdgTEAIQBQ", 99: "CgkIt_aIjdgTEAIQBg", 100: "CgkIt_aIjdgTEAIQCA"}
## Furthest wave reached in the endless level. Empty = off.
const ENDLESS_LEADERBOARD_ID := ""

const PROFILE_PATH := "user://play_games_profile.cfg"

## True once the plugin is up; the menu offers SIGN IN while not signed in.
var available := false
var signed_in := false
var player_name := ""

var _sign_in: Node
var _players: Node
var _snapshots: Node
var _leaderboards: Node
var _achievements: Node
var _loaded := false # never upload before the cloud copy has been merged in


func _ready() -> void:
	if Progress.isolated:
		return
	_load_local_profile()
	if OS.get_name() == "Android":
		# The plugin's autoload is registered after this one.
		_start.call_deferred()
	else:
		available = true
		signed_in_changed.emit()


func sign_in() -> void:
	if _sign_in:
		_sign_in.sign_in()
	else:
		# Offline / desktop developer fallback: allows testing login flow directly
		signed_in = not signed_in
		if signed_in and player_name.is_empty():
			player_name = "Player_01"
		_save_local_profile()
		signed_in_changed.emit()


func sign_out() -> void:
	signed_in = false
	player_name = ""
	_save_local_profile()
	signed_in_changed.emit()


func _load_local_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_PATH) == OK:
		player_name = cfg.get_value("profile", "player_name", "")
		signed_in = cfg.get_value("profile", "signed_in", false)


func _save_local_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "player_name", player_name)
	cfg.set_value("profile", "signed_in", signed_in)
	cfg.save(PROFILE_PATH)


## A level was cleared with this score; Progress has already recorded it.
func level_cleared(level: int, _score: int) -> void:
	if not signed_in:
		return
	if LEADERBOARD_ID != "":
		var total := 0
		for n: int in Progress.best:
			total += Progress.best[n]
		_leaderboards.submit_score(LEADERBOARD_ID, total)
	var id: String = ACHIEVEMENTS.get(level, "")
	if id != "":
		_achievements.unlock_achievement(id)


## An endless run ended on this wave.
func endless_ended(wave: int) -> void:
	if signed_in and ENDLESS_LEADERBOARD_ID != "":
		_leaderboards.submit_score(ENDLESS_LEADERBOARD_ID, wave)


func _start() -> void:
	var core := get_node_or_null("/root/GodotPlayGameServices")
	if core == null or core.initialize() != 0:
		return
	_sign_in = _client("sign_in/sign_in_client.gd")
	_players = _client("players/players_client.gd")
	_snapshots = _client("snapshots/snapshots_client.gd")
	_leaderboards = _client("leaderboards/leaderboards_client.gd")
	_achievements = _client("achievements/achievements_client.gd")
	_sign_in.user_authenticated.connect(_on_authenticated)
	_players.current_player_loaded.connect(_on_player_loaded)
	if core.android_plugin:
		core.android_plugin.currentPlayerLoaded.connect(_on_android_player_loaded_json)
	_snapshots.game_loaded.connect(_on_cloud_loaded)
	_snapshots.conflict_emitted.connect(_on_conflict)
	Progress.changed.connect(_schedule_upload)
	available = true
	_sign_in.is_authenticated()


func _on_player_loaded(player: Variant) -> void:
	if player:
		var name_found := ""
		if "display_name" in player and not str(player.display_name).is_empty():
			name_found = str(player.display_name)
		elif "title" in player and not str(player.title).is_empty():
			name_found = str(player.title)
		if not name_found.is_empty():
			player_name = name_found
			_save_local_profile()
	signed_in_changed.emit()


func _on_android_player_loaded_json(json_str: String) -> void:
	var parser := JSON.new()
	if parser.parse(json_str) == OK and parser.data is Dictionary:
		var d: Dictionary = parser.data
		var tag: String = str(d.get("displayName", d.get("display_name", "")))
		if not tag.is_empty():
			player_name = tag
			_save_local_profile()
			signed_in_changed.emit()


func _client(script: String) -> Node:
	var node: Node = load(PLUGIN_DIR + script).new()
	add_child(node)
	return node


func _on_authenticated(is_authenticated: bool) -> void:
	signed_in = is_authenticated
	signed_in_changed.emit()
	if signed_in:
		_players.load_current_player(true)
		_snapshots.load_game(SAVE_NAME, true)


## Cloud and phone are merged by keeping the further of each (Progress.merge),
## so neither side can lose a clear; the result goes back up.
## A null snapshot or empty content means no prior cloud save — treat as fresh
## so we immediately upload local progress instead of blocking indefinitely.
func _on_cloud_loaded(snapshot: RefCounted) -> void:
	if snapshot and "metadata" in snapshot and snapshot.metadata and "owner" in snapshot.metadata:
		var owner: Variant = snapshot.metadata.owner
		if owner and "display_name" in owner and not str(owner.display_name).is_empty():
			if player_name.is_empty() or player_name == "Player":
				player_name = str(owner.display_name)
				_save_local_profile()
				signed_in_changed.emit()
	var bytes := _extract_bytes(snapshot)
	if not bytes.is_empty() and not _merge_bytes(bytes):
		# Unreadable data — pause uploads to avoid clobbering the cloud copy.
		_loaded = false
		return
	_loaded = true
	_upload()


func _on_conflict(conflict: RefCounted) -> void:
	if conflict.server_snapshot:
		var bytes := _extract_bytes(conflict.server_snapshot)
		if not bytes.is_empty() and not _merge_bytes(bytes):
			_loaded = false
			return
	if conflict.conflicting_snapshot:
		var bytes := _extract_bytes(conflict.conflicting_snapshot)
		if not bytes.is_empty() and not _merge_bytes(bytes):
			_loaded = false
			return
	_loaded = true
	_upload()


func _extract_bytes(snapshot: RefCounted) -> PackedByteArray:
	if snapshot == null or not ("content" in snapshot) or snapshot.content == null:
		return PackedByteArray()
	var raw: Variant = snapshot.content
	if raw is PackedByteArray:
		return raw
	if raw is Array:
		return PackedByteArray(raw)
	if raw is String:
		return (raw as String).to_utf8_buffer()
	return PackedByteArray()


func _merge_bytes(bytes: PackedByteArray) -> bool:
	var parser := JSON.new()
	var error := parser.parse(bytes.get_string_from_utf8())
	var data: Variant = parser.data
	if error != OK or not data is Dictionary or not Progress._valid_data(data):
		Progress._fail("Cloud save could not be read. Upload is paused to preserve it.")
		return false
	Progress.merge(data)
	return Progress.writable and Progress.last_error.is_empty()


func _upload() -> void:
	if not signed_in or not _loaded or not Progress.writable or Progress.isolated:
		return
	var text := JSON.stringify(Progress.to_dict())
	_snapshots.save_game(SAVE_NAME, "Charted to " + Levels.name_for(Progress.unlocked), text.to_utf8_buffer(), 0, Progress.unlocked)

func _schedule_upload() -> void:
	_upload_delay = 2.0

func _process(delta: float) -> void:
	if _upload_delay < 0.0:
		return
	_upload_delay -= delta
	if _upload_delay <= 0.0:
		_upload_delay = -1.0
		_upload()
