class_name MapHint
extends Label
## Local-only reminder for the existing map toggle action.

@export var ship: Ship

func _ready() -> void:
	if not is_instance_valid(ship):
		ship = get_parent().get_parent() as Ship
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	text = _text()
	visible = not text.is_empty()

func _text() -> String:
	var crew := _local_crew()
	if not GameWindow.preferences.get("show_prompts", true) or not is_instance_valid(crew) or crew.health <= 0 or crew.inventory_open or crew.island_challenge or MapState.map_open or PauseMenu.is_paused() or IslandChallenges.local_active() or VoyageTutorial.is_open(get_tree()):
		return ""
	var keys: Array[String] = []
	for event in InputMap.action_get_events(&"toggle_map"):
		var key := ""
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			key = OS.get_keycode_string(code)
		else:
			key = event.as_text()
		if not key.is_empty() and not keys.has(key):
			keys.append(key)
	return "Press %s to open map" % " / ".join(keys) if not keys.is_empty() else "Open map"

func _local_crew() -> CharacterBody2D:
	if not is_instance_valid(ship):
		return null
	if NetworkSession.online:
		if not NetworkSession.world_ready or NetworkSession.dedicated:
			return null
		return NetworkSession.players.get(NetworkSession.local_id) as CharacterBody2D
	return ship.player if is_instance_valid(ship.player) else null
