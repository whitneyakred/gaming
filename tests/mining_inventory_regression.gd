extends SceneTree
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ship = main.get_node("Ship")
	ship.set_physics_process(false)
	var service = ship.get_node("InventorySystem")
	service.set_physics_process(false)
	var player = service.player
	ship.get_node("SwimAccess").set_physics_process(false)
	player.set_overboard(true)
	player.update_land(true)
	player.global_position = Vector2(10000, 10000)
	for initial in [18, 28, 30, 188]:
		service.drops.clear()
		service.pickup_inside.clear()
		var bag: Array[Dictionary] = [{"id": &"axe", "quantity": 1, "durability": 10}, {"id": &"pickaxe", "quantity": 1, "durability": 1}, {"id": &"stone", "quantity": initial}, {"id": &"coal", "quantity": 30}]
		service.inventory.restore(bag)
		for id in [700, 701]:
			service.drops[id] = {"id": &"stone", "quantity": 2 if id == 700 else 3, "position": player.global_position, "world": true}
		service.server_pickups()
		var before: int = service.inventory.get_quantity(&"stone")
		service.wear_tool(1)
		check(service.inventory.get_quantity(&"stone") == before, "Breaking tool preserves existing stone")
		service.server_pickups()
		check(service.inventory.get_quantity(&"stone") == initial + 5, "Freed tool slot collects nearby multi-item overflow without walking away: %d" % initial)
		check(service.inventory.get_quantity(&"coal") == 30 and service.inventory.get_quantity(&"axe") == 1, "Other items survive")
		check(service.drops.is_empty(), "All accepted floor amounts removed exactly once")
		service.server_pickups()
		check(service.inventory.get_quantity(&"stone") == initial + 5, "Repeated pickup cannot duplicate or reset stacks")
		check(service.local_slots == service.inventory.capture(), "HUD receives exact quantities")
	# Large pickup fills only available capacity and leaves the exact remainder.
	service.drops.clear()
	service.pickup_inside.clear()
	var capped: Array[Dictionary] = [{"id": &"axe", "quantity": 1, "durability": 10}, {"id": &"pickaxe", "quantity": 1, "durability": 1}, {"id": &"stone", "quantity": 30}, {"id": &"coal", "quantity": 30}]
	service.inventory.restore(capped)
	service.drops[702] = {"id": &"stone", "quantity": 100, "position": player.global_position, "world": true}
	service.server_pickups()
	service.wear_tool(1)
	service.server_pickups()
	check(service.inventory.get_quantity(&"stone") == 60 and service.drops[702].quantity == 70, "Stack cap leaves exact excess on floor")
	service.server_pickups()
	check(service.inventory.get_quantity(&"stone") + service.drops[702].quantity == 130, "Repeated partial pickup conserves total")
	# Exercise the real final mining strike with a one-durability pickaxe.
	service.drops.clear()
	service.pickup_inside.clear()
	var mining_bag: Array[Dictionary] = [{"id": &"axe", "quantity": 1, "durability": 10}, {"id": &"pickaxe", "quantity": 1, "durability": 1}, {"id": &"stone", "quantity": 188}, {"id": &"coal", "quantity": 30}]
	service.inventory.restore(mining_bag)
	var forest = ship.foliage
	var rock_id: String = forest.trees.keys().filter(func(id): return forest.trees[id].kind == 8)[0]
	var rock: Dictionary = forest.trees[rock_id]
	player.global_position = rock.point + Vector2(0, 20)
	forest.changes[rock_id] = {"hits": 2, "until": 0.0}
	forest.cooldowns.clear()
	check(forest.chop(service, rock.point, 1), "Final mining hit accepted")
	check(service.inventory.get_quantity(&"pickaxe") == 0, "Final hit breaks pickaxe")
	check(service.inventory.get_quantity(&"stone") == 188, "Final hit does not overwrite stone")
	var drop: Dictionary = service.drops.values().back()
	var mined: int = drop.quantity
	drop.spawn_time = forest.time_now() - 2.0
	player.global_position = drop.position
	service.server_pickups()
	check(service.inventory.get_quantity(&"stone") == 188 + mined, "Final hit loot adds to preserved total")
	check(service.inventory.slots[2].quantity == 188 and service.inventory.slots[1].quantity == mined, "Oversized saved stack retained while new stack uses broken tool slot")
	check(service.local_slots == service.inventory.capture(), "Post-mining HUD agrees with inventory")
	for sound in get_nodes_in_group("water_splashes"): sound.queue_free()
	print("MINING INVENTORY: %d failures" % failures)
	for voice in main.find_children("*", "AudioStreamPlayer", true, false): voice.stop()
	for voice in main.find_children("*", "AudioStreamPlayer2D", true, false): voice.stop()
	await process_frame
	main.queue_free()
	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	quit(1 if failures else 0)
