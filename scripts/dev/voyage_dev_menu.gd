extends CanvasLayer
## Optional local/host testing tools. The Ship Inspector switch gates UI and actions.
@onready var ship: Ship = get_parent()
var panel: VBoxContainer
var options: VBoxContainer
var status: Label
var buttons: Array[Button] = []
var speed_buttons: Dictionary = {}
var normal_speeds: Dictionary = {}
const SPEED_MULTIPLIER := 8.0

func _ready() -> void:
	layer = 12
	panel = VBoxContainer.new()
	panel.position = Vector2(12, 12)
	panel.add_theme_constant_override("separation", 3)
	add_child(panel)
	var toggle := Button.new()
	toggle.text = "Dev tools"
	toggle.custom_minimum_size = Vector2(180, 30)
	toggle.focus_mode = Control.FOCUS_NONE
	panel.add_child(toggle)
	options = VBoxContainer.new()
	options.add_theme_constant_override("separation", 3)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(260, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	scroll.hide()
	scroll.add_child(options)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.pressed.connect(func() -> void: scroll.visible = not scroll.visible)
	for entry in [["Nearest island", "nearest"], ["Paradise", "Paradise"], ["Bronze key", "Key_bronze"], ["Silver key", "Key_silver"], ["Gold key", "Key_gold"], ["Random island", "random"]]:
		var button := Button.new()
		button.text = "TP · " + str(entry[0])
		button.custom_minimum_size = Vector2(180, 28)
		button.add_theme_font_size_override("font_size", 14)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(teleport.bind(str(entry[1])))
		options.add_child(button)
		buttons.append(button)
	for property in ["walk_speed", "swim_speed"]:
		normal_speeds[property] = ship.player.get(property)
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(180, 28)
		button.add_theme_font_size_override("font_size", 14)
		speed_buttons[property] = button
		button.toggled.connect(set_speed_boost.bind(property))
		options.add_child(button)
		buttons.append(button)
		update_speed_label(property, false)
	var biome_heading := Label.new()
	biome_heading.text = "Explore biomes"
	options.add_child(biome_heading)
	for biome in IslandHabitat.NAMES.size():
		var button := Button.new()
		button.text = "TP | " + IslandHabitat.NAMES[biome]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(teleport_biome.bind(biome))
		options.add_child(button)
		buttons.append(button)
	var heading := Label.new()
	heading.text = "Play minigame | art status"
	options.add_child(heading)
	var listed: Array[String] = []
	for island in ship.get_islands():
		if island.scene.is_empty() or island.scene in listed: continue
		listed.append(island.scene)
		var button := Button.new()
		var title: String = {"island": "Coconut Island", "skull_rock": "Skull Rock Ruins"}.get(island.scene.get_file().get_basename(), island.scene.get_file().get_basename().capitalize())
		button.text = title + (" [art ready]" if MinigameArt.has_art(island.scene) else " [review art]")
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(play_minigame.bind(str(island.name)))
		options.add_child(button)
		buttons.append(button)
	status = Label.new()
	status.custom_minimum_size.x = 180
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 12)
	options.add_child(status)
	GameWindow.preferences_changed.connect(_process.bind(0.0))
	_process(0)

func tools_enabled() -> bool:
	return ship.developer_tools_enabled and GameWindow.preferences.get("developer_tools",false)

func available() -> bool:
	return tools_enabled() and (not NetworkSession.online or multiplayer.is_server()) and ship._state != Ship.State.ROWING and not IslandChallenges.local_active() and ship.player.health > 0 and not PauseMenu.is_paused() and not MapState.map_open

func _process(_delta: float) -> void:
	if not tools_enabled():
		for property in speed_buttons:
			if speed_buttons[property].button_pressed: set_speed_boost(false, property)
	panel.visible = tools_enabled() and not MapState.map_open and not IslandChallenges.local_active()
	for button in buttons: button.disabled = not available()

func set_speed_boost(enabled: bool, property: String) -> void:
	if not normal_speeds.has(property): return
	if enabled and not available():
		speed_buttons[property].set_pressed_no_signal(false)
		return
	ship.player.set(property, float(normal_speeds[property]) * (SPEED_MULTIPLIER if enabled else 1.0))
	speed_buttons[property].set_pressed_no_signal(enabled)
	update_speed_label(property, enabled)

func update_speed_label(property: String, enabled: bool) -> void:
	var title := "Super walk" if property == "walk_speed" else "Super swim"
	speed_buttons[property].text = title + (" · ON (8x)" if enabled else " · OFF")

func teleport(target: String) -> bool:
	if not available(): return false
	var islands := ship.get_islands()
	var island: WorldIsland
	if target == "random":
		island = islands.pick_random()
	elif target == "nearest":
		var distance := INF
		for candidate in islands:
			var gap := candidate.get_nearest_coast_point(ship.global_position).distance_to(ship.global_position)
			if gap < distance:
				distance = gap
				island = candidate
	else:
		island = ship.get_island(StringName(target))
	if island == null: return false
	var landing := safe_arrival(island)
	if not landing.is_finite():
		status.text = "No safe water beside this island."
		return false
	# Bring everyone aboard, including a sailor currently swimming or ashore.
	var crew := ship.survival.crew()
	for id in crew:
		if crew[id].island_challenge:
			status.text = "Leave island challenges first."
			return false
	for id in crew:
		ship.survival.stop_actions(id)
		var player: CharacterBody2D = crew[id]
		player.set_overboard(false)
		player.update_land(false)
		player.position = Vector2(0, 70)
		player.velocity = Vector2.ZERO
		player.swim_time = 0
		player.danger_time = 0
		player.respawn_serial += 1
	ship.global_position = landing
	ship.global_rotation = 0
	ship.speed = 0
	ship.turn_rate = 0
	ship.set_sail_level(0)
	ship.set_wheel_angle(0)
	ship._leaving_island = null
	ship._aground_island = null
	ship.aground = false
	ship._anchor_at(island)
	ship.anchor_deployed = true
	ship.stations_enabled = true
	ship.survival.ship_danger = 0
	if ship._view != null:
		ship._view.view_offset = Vector2.ZERO
		ship._view._focus_offset = Vector2.ZERO
		ship._view.camera.global_position = landing
		ship._view.camera.reset_smoothing()
	MapState.discover_island(str(island.name), island.display_name, island.global_position)
	MapState.update_player_position(landing)
	status.text = "Arrived: " + island.display_name
	if NetworkSession.online: NetworkSession.save_world()
	return true

func safe_arrival(island: WorldIsland) -> Vector2:
	# Start south of the coast; search around it if another island blocks the hull.
	# Full hull collision checks avoid teleporting into land, even on large islands.
	for margin in [230.0, 330.0, 430.0]:
		for step in 32:
			var direction := Vector2.DOWN.rotated(step * TAU / 32.0)
			var shore := island.get_nearest_coast_point(island.global_position + direction * 5000)
			var candidate: Vector2 = shore + direction * float(margin)
			if not WorldLayout.danger(candidate) and not ship._is_pose_blocked(candidate, 0): return candidate
	return Vector2.INF

## Host-only shortcut through the normal reservation and completion flow.
func play_minigame(island_id: String) -> bool:
	if not available(): return false
	var island := ship.get_island(StringName(island_id))
	if island == null or not island.has_node("MinigameTotem"): return false
	var challenges := ship.get_node("IslandChallenges") as IslandChallenges
	var reservation: Dictionary = challenges.locks.get(island_id, {})
	if int(reservation.get("player", 0)) != 0:
		status.text = "This minigame is in use."
		return false
	if not teleport(island_id): return false
	# Testing can replay a completed totem without waiting five minutes.
	challenges.locks.erase(island_id)
	var crew := ship.player
	crew.set_overboard(true)
	crew.update_land(true)
	crew.global_position = island.get_node("MinigameTotem").global_position
	crew.velocity = Vector2.ZERO
	var id := NetworkSession.local_id if NetworkSession.online else 1
	return challenges.try_start(id, island_id)

func teleport_biome(biome: int) -> bool:
	if not available(): return false
	for island in ship.get_islands():
		if island is GeneratedIsland and IslandHabitat.biome(island.terrain_seed) == biome:
			var arrived := teleport(str(island.name))
			if arrived: status.text += " | " + IslandHabitat.NAMES[biome]
			return arrived
	status.text = "This voyage has no island of that biome."
	return false
