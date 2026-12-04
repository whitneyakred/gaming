extends Node
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	GameWindow.set_preference("pause_unfocused", false)
	VoyageState.reset()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	await get_tree().process_frame
	var ship := get_tree().current_scene as Ship
	var player := ship.player
	player.idle_sprite.set_physics_process(false)
	var service: InventoryService = ship.get_node("InventorySystem")
	service.inventory.max_inv_space = 5
	service.inventory.try_add(&"pickaxe")
	var axe: AxeAction
	for child in player.presentation.get_children():
		if child is AxeAction: axe = child
	var directions := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
	var actions := ["move_down", "move_left", "move_right", "move_up"]
	for tool in [&"", &"axe", &"pickaxe"]:
		var slot := -1
		for index in service.local_slots.size():
			if service.local_slots[index].get("id",&"") == tool: slot = index
		check(slot >= 0, "Test inventory includes tool")
		if slot < 0: continue
		service.hud.select_slot(slot)
		for index in 4:
			player.idle_sprite.facing = (index + 2) % 4
			Input.action_press(actions[index])
			axe.cooldown = 0
			ship.foliage.cooldowns.clear()
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			axe._unhandled_input(click)
			Input.action_release(actions[index])
			check(axe.direction == directions[index] and player.chop_direction == directions[index], "Click captures the current turn for both animation and harvest")
			player.idle_sprite.facing = index
			check(player.idle_sprite.facing_direction() == directions[index], "Standing still preserves facing")
			if tool==&"":
				for remaining in [0.47,0.38,0.25,0.08]:
					player.chop_visual=remaining
					player.idle_sprite.refresh(0)
					check((player.idle_sprite._punch_atlas==player.character_appearance.walk_atlas if player.idle_sprite._punch_parts else player.idle_sprite.texture==player.character_appearance.walk_atlas),"Punch reuses original character pixels")
					check(player.idle_sprite.facing==index and player.idle_sprite.flip_h==(index==2),"Punch poses face the captured direction")
				player.chop_visual=0
				player.idle_sprite.refresh(0)
				check(player.idle_sprite.texture==player.character_appearance.walk_atlas and not player.idle_sprite._punch_parts,"Punch returns cleanly to walking atlas")
		ship.foliage.cooldowns.clear()
		ship.foliage.chop(service, player.global_position + Vector2.LEFT * 50, slot, Vector2.UP)
		check(player.chop_direction == Vector2.UP, "Host uses captured direction despite movement since the click")
		check(not ship.foliage.chop(service, Vector2.ZERO, slot, Vector2(INF, 0)), "Malformed network swing is rejected")
	GameWindow.shutdown_audio()
	print("TOOL FACING: %d checks, %d failures" % [checks, failures])
	get_tree().quit(failures)
