class_name InteractionPrompt
extends Label
## Local-only guidance for the existing interact command. Gameplay remains authoritative.

@export var ship: Ship

func _ready() -> void:
	if not is_instance_valid(ship):
		ship = get_parent().get_parent() as Ship
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(_delta: float) -> void:
	var message := _message()
	text = message
	visible = not message.is_empty()

func _message() -> String:
	var crew := _local_crew()
	if not _can_show_for(crew):
		return ""
	var challenges := ship.get_node_or_null("IslandChallenges") as IslandChallenges
	if challenges != null:
		var island := challenges.nearest(crew)
		if island != null:
			var reservation: Dictionary = challenges.locks.get(str(island.name), {})
			if reservation.is_empty():
				return _press("start the totem challenge")
			return "Totem unavailable"
	if crew.is_overboard: return ""
	var service := _local_service()
	if service != null:
		if service.near_crafting():
			return _press("use the workbench")
		if service.grill_is_nearest():
			return _press("use the cooking station")
		if service.chest_is_nearest():
			return _press("open the ship's chest")
	var nearest: ShipStation
	var distance := INF
	for node in ship.get_children():
		var station := node as ShipStation
		if station != null and station.can_interact(crew):
			var gap: float = station.global_position.distance_to(crew.global_position)
			if gap < distance:
				nearest = station
				distance = gap
	if nearest == null:
		return ""
	if is_instance_valid(nearest.operator):
		return "%s occupied" % str(nearest.name).capitalize()
	return _press(nearest.prompt_label().to_lower())

func _local_crew() -> CharacterBody2D:
	if not is_instance_valid(ship):
		return null
	if NetworkSession.online:
		if not NetworkSession.world_ready or NetworkSession.dedicated:
			return null
		return NetworkSession.players.get(NetworkSession.local_id) as CharacterBody2D
	return ship.player if is_instance_valid(ship.player) else null

func _local_service() -> InventoryService:
	if NetworkSession.online:
		return NetworkSession.services.get(NetworkSession.local_id) as InventoryService
	return ship.get_node_or_null("InventorySystem") as InventoryService

func _can_show_for(crew: CharacterBody2D) -> bool:
	return GameWindow.preferences.get("show_prompts", true) and is_instance_valid(ship) and is_instance_valid(crew) and crew.health > 0 and crew.access_motion == &"" and (not crew.is_overboard or crew.on_land) and crew.is_physics_processing() and not crew.using_station and not crew.fishing_active and not crew.inventory_open and not crew.island_challenge and not IslandChallenges.local_active() and not PauseMenu.is_paused() and not MapState.map_open and not VoyageTutorial.is_open(get_tree())

func _press(action: String) -> String:
	var keys: Array[String] = []
	for event in InputMap.action_get_events(&"interact"):
		var key := ""
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			key = OS.get_keycode_string(code)
		else:
			key = event.as_text()
		if not key.is_empty() and not keys.has(key):
			keys.append(key)
	return "Press %s to %s" % [" / ".join(keys), action] if not keys.is_empty() else "Interact to " + action
