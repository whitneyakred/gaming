extends Node
var failures: int = 0
var checks: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func frames(count: int = 3) -> void:
	for _i in count:
		await get_tree().process_frame

func capture(name: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.godot/tutorial-%s.png" % name)

func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames()
	event = InputEventAction.new()
	event.action = action
	Input.parse_input_event(event)
	await frames()

func run() -> void:
	get_tree().create_timer(60).timeout.connect(func() -> void: get_tree().quit(1))
	GameWindow.set_preference("fullscreen", false)
	GameWindow.set_preference("pause_unfocused", false)
	GameWindow.set_preference("reduced_motion", true)
	get_window().size = Vector2i(1280, 720)
	get_tree().change_scene_to_file("res://scenes/menus/title_screen.tscn")
	await get_tree().scene_changed
	var title: Control = get_tree().current_scene
	title.play_button.pressed.emit()
	check(title.crew_menu.visible, "Play retains the existing voyage mode picker")
	title.crew_menu.play_solo.pressed.emit()
	await get_tree().scene_changed
	await frames()
	var main := get_tree().current_scene
	var tutorial := main.get_node("VoyageTutorial") as VoyageTutorial
	var player: CharacterBody2D = main.get_node("Ship/Player")
	var service: InventoryService = main.get_node("Ship/InventorySystem")
	check(tutorial.visible and player.tutorial_open, "Play-to-voyage opens tutorial and locks the local player")
	check(not get_tree().paused, "Tutorial does not pause the world or co-op peers")
	check(not service.can_handle_items(), "Popup clicks cannot use inventory items behind the tutorial")
	var expected: PackedStringArray = ["goal.png", "set_sail.png", "steering.png", "survive.png"]
	check(tutorial.pages.size() == 4, "Four image pages are configured")
	for i in 4:
		check(tutorial.pages[i].resource_path.get_file() == expected[i], "Uploaded images retain exact requested order")
	check(tutorial.previous_button.disabled and not tutorial.finish_button.visible, "First page has no previous action or finish button")
	var start := player.position
	Input.action_press("move_right")
	for _i in 6:
		await get_tree().physics_frame
	Input.action_release("move_right")
	player.move_crew(Vector2.RIGHT, 0.1)
	check(player.position == start and player.velocity == Vector2.ZERO, "Held movement and replay-style movement remain locked")
	await press(&"pause")
	check(not PauseMenu.is_paused() and tutorial.visible, "Tutorial consumes pause keys rather than stacking menus")
	for dimensions in [Vector2i(800, 450), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		get_window().size = dimensions
		await frames(5)
		var view := get_viewport().get_visible_rect()
		check(view.encloses(tutorial.card.get_global_rect()), "Popup fits the viewport at %s" % dimensions)
		check(tutorial.card.size.x < view.size.x * 0.9 and tutorial.card.size.y < view.size.y * 0.9, "Popup stays compact at %s" % dimensions)
	get_window().size = Vector2i(1280, 720)
	await frames(5)
	await capture("goal")
	tutorial.next_button.pressed.emit()
	check(tutorial.page_index == 1 and tutorial.page_image.texture == tutorial.pages[1], "Next displays To Set Sail")
	await capture("set-sail")
	tutorial.previous_button.pressed.emit()
	check(tutorial.page_index == 0, "Previous returns to Goal")
	tutorial.next_button.pressed.emit()
	tutorial.next_button.pressed.emit()
	check(tutorial.page_index == 2, "Third page is Steering")
	await capture("steering")
	tutorial.next_button.pressed.emit()
	check(tutorial.page_index == 3 and tutorial.indicator.text == "4 / 4", "Final page is Survive with page indicator")
	check(tutorial.finish_button.visible and tutorial.next_button.disabled, "Only the last page offers Let's Sail")
	await capture("survive")
	tutorial.finish_button.pressed.emit()
	check(not tutorial.visible and not player.tutorial_open, "Let's Sail dismisses and unlocks movement")
	player.move_crew(Vector2.LEFT, 0.05)
	check(player.velocity.length() > 0 and player.position != start, "Movement works after completing the tutorial")
	tutorial.open()
	check(player.tutorial_open and tutorial.page_index == 0, "Reopening starts at the first page with movement locked")
	tutorial.close_button.pressed.emit()
	check(not tutorial.visible and not player.tutorial_open, "X dismisses and unlocks movement without completing all pages")
	var before_move := player.position
	player.move_crew(Vector2.LEFT, 0.05)
	check(player.position != before_move, "Movement also works after closing with X")
	check(not VoyageTutorial.requested, "Menu request is consumed once")
	# A co-op peer may spawn after the popup. Lock only that peer, never others.
	var saved_players: Dictionary = NetworkSession.players.duplicate()
	var saved_local_id: int = NetworkSession.local_id
	var peer: CharacterBody2D = load("res://scenes/player.tscn").instantiate()
	NetworkSession.online = true
	NetworkSession.local_id = 101
	NetworkSession.players.clear()
	tutorial.open()
	NetworkSession.players[101] = player
	NetworkSession.players[202] = peer
	tutorial._process(0)
	check(player.tutorial_open and not peer.tutorial_open, "Late co-op spawn locks only the local crew member")
	tutorial.close_button.pressed.emit()
	check(not player.tutorial_open and not peer.tutorial_open, "Closing releases the local co-op lock without changing other crew")
	NetworkSession.players = saved_players
	NetworkSession.local_id = saved_local_id
	NetworkSession.online = false
	peer.free()
	tutorial.open()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await get_tree().scene_changed
	await frames()
	check(not VoyageTutorial.is_open(get_tree()), "Direct scene loads do not unexpectedly repeat the tutorial")
	print("VOYAGE TUTORIAL: %d checks, %d failures" % [checks, failures])
	GameWindow.shutdown_audio()
	get_tree().quit(0 if failures == 0 else 1)
