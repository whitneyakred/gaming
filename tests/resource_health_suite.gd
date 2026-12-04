extends Node
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks+=1
	if not value:
		failures+=1
		push_error(message)
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	GameWindow.set_preference("pause_unfocused",false)
	VoyageState.reset()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	await get_tree().process_frame
	var ship: Ship = get_tree().current_scene
	ship.set_physics_process(false)
	ship.survival.set_physics_process(false)
	var forest := ship.foliage
	var service: InventoryService = ship.get_node("InventorySystem")
	var player := ship.player
	service.inventory.max_inv_space = 5
	service.inventory.try_add(&"pickaxe")
	var slots := {}
	for i in service.local_slots.size(): slots[service.local_slots[i].get("id",&"")]=i
	player.set_overboard(true)
	check(forest.damage_reset_seconds==4.0,"Default damage timeout is four seconds")
	for kind in [0,7,8]:
		var id: String = forest.trees.keys().filter(func(key): return forest.trees[key].kind==kind)[0]
		var entry: Dictionary = forest.trees[id]
		player.global_position = entry.point+Vector2(0,40)
		player.update_land(true)
		for item in [&"",&"axe",&"pickaxe",&"fishing_rod",&"spyglass"]:
			forest.changes.erase(id)
			forest.cooldowns.clear()
			check(forest.chop(service,entry.point,slots[item],Vector2.UP),"Every tool and empty hand can strike resources")
			var expected := IslandFoliage.strike_damage(entry,item)
			check(forest.changes[id].damage==mini(expected,IslandFoliage.max_health(entry)),"Damage follows resource/tool pairing")
			check(player.chop_item==item,"Animation captures the actual held item")
			if forest.changes[id].hits!=3:
				check(forest.health_fraction(entry)>0 and forest.health_fraction(entry)<1,"Damaged resource shows remaining health")
				check(not forest.capture_save().has(id),"Partial damage never enters saves")
			forest.cooldowns.clear()
		forest.changes.erase(id)
		var before := service.drops.size()
		for hit in IslandFoliage.max_health(entry):
			forest.cooldowns.clear()
			forest.chop(service,entry.point,slots[&""],Vector2.UP)
		check(forest.changes[id].hits==3,"Enough one-damage punches break the resource")
		check(service.drops.size()==before+1,"Break awards one loot stack")
		check(forest.health_fraction(entry)<0,"Broken resource has no active health ring")
		forest.cooldowns.clear()
		forest.chop(service,entry.point,slots[&""],Vector2.UP)
		check(service.drops.size()==before+1,"Repeated hits cannot duplicate loot")
		forest.changes.erase(id)
		forest.cooldowns.clear()
		forest.chop(service,entry.point,slots[&""],Vector2.UP)
		forest.changes[id].until=forest.time_now()-0.01
		forest._process(0.01)
		check(not forest.changes.has(id) and forest.health_fraction(entry)<0,"Expiry removes partial damage and its ring")
		forest.cooldowns.clear()
		forest.chop(service,entry.point,slots[&""],Vector2.UP)
		check(forest.changes[id].damage==1,"Next strike starts from full health")
		check(not forest.chop(service,entry.point,slots[&""],Vector2.UP),"Host cooldown rejects rapid repeated damage")
	check(not IslandFoliage.valid({"fake":{"hits":1,"damage":"bad","until":5.0}}),"Malformed damage is rejected")
	check(not IslandFoliage.valid({"fake":{"hits":1,"damage":100,"until":5.0}}),"Impossible damage is rejected")
	check(IslandFoliage.valid({"old":{"hits":3,"until":50.0}}),"Old saved stumps stay compatible")
	GameWindow.shutdown_audio()
	print("RESOURCE HEALTH: ",checks," checks, ",failures," failures")
	get_tree().quit(failures)
