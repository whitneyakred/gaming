extends Node
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	GameWindow.set_preference("pause_unfocused", false)
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	var ship := get_tree().current_scene as Ship
	ship.set_physics_process(false)
	var helm := ship.get_node("Helm") as HelmStation
	var prompt := ship.get_node("HUD/PromptLabel") as InteractionPrompt
	var map_hint := ship.get_node("HUD/MapHint") as Label
	var map_close_hint := ship.get_node("MapUI/CloseMapHint") as Label
	var view := ship.get_node("SailingDemo")
	var remote := CharacterBody2D.new()
	ship.add_child(remote)
	helm.operator = remote
	view._process(0.0)
	check(not view.helm_wheel.visible, "Remote helm operator must not show local steering overlay")
	helm.operator = null
	ship.player.position = helm.position
	prompt._process(0.0)
	check(prompt.visible and prompt.text.contains("E") and prompt.text.contains("steer the helm"), "Nearby station shows the current interact key and action")
	await capture("prompts-helm")
	helm.operator=remote
	prompt._process(0.0)
	check(prompt.text.contains("occupied"),"Occupied station is identified without claiming it")
	helm.operator=null
	ship.player.inventory_open=true
	prompt._process(0.0)
	check(not prompt.visible,"Inventory hides interaction prompts")
	ship.player.inventory_open=false
	ship.player.access_motion=&"climb"
	prompt._process(0.0)
	check(not prompt.visible,"Climbing hides misleading nearby station prompts")
	ship.player.access_motion=&""
	GameWindow.set_preference("show_prompts", false)
	prompt._process(0.0)
	check(not prompt.visible, "Disabled gameplay prompts hide station guidance")
	GameWindow.set_preference("show_prompts", true)
	for station_name in ["Sail","Anchor"]:
		ship.player.position=ship.get_node(station_name).position
		prompt._process(0.0)
		check(prompt.visible and prompt.text.contains(station_name.to_lower()),"Prompt identifies "+station_name)
	ship.player.position=ship.get_node("Crafting").position
	prompt._process(0.0)
	check(prompt.visible and prompt.text.contains("workbench"),"Workbench prompt matches interaction priority")
	ship.player.position=ship.get_node("Cooking").position
	prompt._process(0.0)
	check(prompt.visible and prompt.text.contains("cooking"),"Cooking prompt matches interaction priority")
	var service: InventoryService=ship.get_node("InventorySystem")
	ship.player.position=service.storage_position
	prompt._process(0.0)
	check(prompt.visible and prompt.text.contains("chest"),"Chest prompt matches interaction priority")
	var challenges: IslandChallenges=ship.get_node("IslandChallenges")
	var prompt_island: WorldIsland=ship.get_islands().filter(func(value): return value.has_node("MinigameTotem"))[0]
	ship.player.set_overboard(true)
	ship.player.global_position=prompt_island.get_node("MinigameTotem").global_position+Vector2(0,25)
	ship.player.update_land(true)
	prompt._process(0.0)
	check(prompt.visible and prompt.text.contains("totem challenge"),"Available totem shows local guidance")
	challenges.locks[str(prompt_island.name)]={"player":1,"seconds":5.0}
	prompt._process(0.0)
	check(prompt.text=="Totem unavailable","Reserved totem does not invite a rejected challenge")
	challenges.locks.clear()
	ship.player.set_overboard(false)
	ship.player.position=helm.position
	check(helm.try_take_control(ship.player), "Local sailor can claim helm")
	prompt._process(0.0)
	check(not prompt.visible, "Station prompt hides while the sailor is operating it")
	view._process(0.0)
	check(view.helm_wheel.visible, "Local helm operator sees steering overlay")
	NetworkSession.players[NetworkSession.local_id] = ship.player
	ship.get_node("MapUI").call("open_map")
	check(not NetworkSession._map_blocks_movement(), "Map leaves occupied station controls enabled for network input")
	var before := ship.wheel_angle_degrees
	Input.action_press("move_right")
	helm._physics_process(0.1)
	Input.action_release("move_right")
	check(ship.wheel_angle_degrees > before and ship.player.active_station == helm, "Steering continues with map open")
	helm.release_control()
	map_hint._process(0.0)
	check(not map_hint.visible and map_close_hint.visible and map_close_hint.text.contains("M") and map_close_hint.text.contains("close map"), "Map overlay shows an undimmed close-map hint")
	await capture("prompts-map")
	GameWindow.set_preference("show_prompts", false)
	check(not map_close_hint.visible, "Disabled gameplay prompts hide map guidance")
	GameWindow.set_preference("show_prompts", true)
	check(map_close_hint.visible, "Re-enabled gameplay prompts restore map guidance")
	check(NetworkSession._map_blocks_movement(), "Map still blocks walking when not using a station")
	ship.get_node("MapUI").call("close_map")
	map_hint._process(0.0)
	check(map_hint.visible and map_hint.text.contains("M"), "Bottom-right map hint returns with the current map key")
	NetworkSession.players.clear()
	remote.queue_free()
	# Clients rebuild an already populated world when they receive the host seed.
	for seed_value in [71021, 71022]:
		ship.rebuild_world(seed_value)
		for island in ship.get_islands():
			var totem := island.get_node_or_null("MinigameTotem") as MinigameTotem
			if totem == null: continue
			var labels := totem.find_children("*", "Label", false, false)
			check(labels.size() == 1, "Rebuilt totem must have exactly one caption")
			totem.set_occupied(true)
			check(totem.caption.text.contains("Occupied") and not totem.caption.text.contains("Play challenge"), "Occupied caption replaces idle prompt")
			check(totem.global_scale.is_equal_approx(Vector2.ONE), "Rebuilt totem retains consistent scale")
	# Exercise the real online input path, including the host's release logic.
	check(NetworkSession.host_session("UI test", 24719, "", false) == OK, "Local test host starts")
	for frame in 20: await get_tree().physics_frame
	ship = NetworkSession.ship
	helm = ship.get_node("Helm") as HelmStation
	ship.player.position = helm.position
	check(helm.try_take_control(ship.player), "Online host claims helm")
	MapState.map_open = true
	before = ship.wheel_angle_degrees
	Input.action_press("move_right")
	for frame in 10: await get_tree().physics_frame
	Input.action_release("move_right")
	check(ship.player.active_station == helm and ship.wheel_angle_degrees > before, "Online map input keeps station claimed and steers")
	MapState.map_open = false
	NetworkSession.leave()
	await get_tree().create_timer(0.2).timeout
	GameWindow.shutdown_audio()
	await get_tree().create_timer(0.2).timeout
	print("Playtest UI: %d failure(s)" % failures)
	get_tree().quit.call_deferred(1 if failures else 0)

func capture(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.godot/"+label+".png")
