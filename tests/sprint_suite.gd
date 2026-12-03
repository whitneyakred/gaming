extends Node
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	GameWindow.set_preference("fullscreen", false)
	GameWindow.set_preference("pause_unfocused", false)
	VoyageState.reset()
	MapState.reset()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await get_tree().scene_changed
	await get_tree().process_frame
	var ship: Ship = get_tree().current_scene.get_node("Ship")
	var player := ship.player
	get_tree().current_scene.get_node("VoyageTutorial").close_button.pressed.emit()
	player.set_physics_process(false)
	ship.survival.set_physics_process(false)
	player.position = Vector2.ZERO
	player.move_crew(Vector2.RIGHT, 0.01, true)
	check(absf(player.velocity.length() - 217.5) < 0.02, "Sprint is 1.5x walk speed")
	player.move_crew(Vector2.ZERO, 0.01, true)
	check(not player.is_sprinting, "Holding Shift while idle does not sprint")
	player.inventory_open = true
	player.move_crew(Vector2.RIGHT, 0.01, true)
	check(not player.is_sprinting and player.velocity == Vector2.ZERO, "Open inventory blocks sprint")
	player.inventory_open = false
	player.set_overboard(true)
	player.global_position = Vector2(1500, 0)
	player.update_land(false)
	player.move_crew(Vector2.RIGHT, 0.01, true)
	check(not player.is_sprinting and absf(player.velocity.length() - 65.0) < 0.02, "Water uses swim speed")
	player.update_land(true)
	player.move_crew(Vector2.RIGHT, 0.01, true)
	check(player.is_sprinting and absf(player.velocity.length() - 217.5) < 0.02, "Land allows sprint")
	player.hunger = 15
	player.hunger_clock = 0
	ship.survival.advance_metabolism(1, 60)
	check(player.hunger == 14, "Sprint consumes one food point per minute")
	player.set_overboard(false)
	player.update_land(false)
	var buffer := CrewInputBuffer.new()
	check(not buffer.append([{"sequence": 1, "move": Vector2.RIGHT, "held": false, "blocked": false, "sprint": "yes"}]), "Reject malformed sprint input")
	check(buffer.append([{"sequence": 1, "move": Vector2.RIGHT, "held": false, "blocked": false, "sprint": true}]), "Accept valid sprint input")
	check(buffer.take(0.02)[0].sprint, "Playback preserves sprint")
	print("SPRINT: ", failures, " failures")
	get_tree().quit(1 if failures else 0)
