extends Node
var failures: int = 0
var checks: int = 0
var role: String
var last_phase: String = ""
var client_seen_fish: bool = false
var shared_grill_key: int = -1
var started_msec := 0
var traffic: Dictionary = {}
func _process(_delta: float) -> void:
	var transport := multiplayer.multiplayer_peer as HarborPeer
	if transport: traffic[transport.get_instance_id()] = {"packets": transport.packets_sent, "bytes": transport.bytes_sent}
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(role + ": " + message)
func _ready() -> void:
	run.call_deferred()
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
func phase(value: String) -> void:
	var file := FileAccess.open("res://.godot/network-phase.txt", FileAccess.WRITE)
	file.store_string(value)
	file.close()
func read_phase() -> String:
	return FileAccess.get_file_as_string("res://.godot/network-phase.txt") if FileAccess.file_exists("res://.godot/network-phase.txt") else ""
func run() -> void:
	started_msec = Time.get_ticks_msec()
	get_tree().create_timer(100).timeout.connect(func() -> void:
		push_error("Network test timed out in phase: " + read_phase())
		get_tree().quit(1))
	GameWindow.set_preference("pause_unfocused", false)
	GameWindow.set_preference("fullscreen", false)
	get_window().size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	role = "host" if "--test-host" in args else ("Alpha" if "--test-alpha" in args else "Beta")
	if role == "host":
		phase("")
		if "--settings-test" in args: VoyageSaves.clear_slot(0)
		if "--relay-test" in args:
			NetworkSession.local_name = "Captain"
			await HarborService.host("Relay smoke", "test")
			var room_file := FileAccess.open("res://.godot/network-room.txt",FileAccess.WRITE)
			room_file.store_string(HarborService.current_room)
			room_file.close()
		else:
			NetworkSession.host_session("Captain", 24678, "test", false)
		if "--resource-health-test" in args: await resource_health_tests()
		elif "--island-perf-test" in args: await island_performance_tests()
		elif "--foliage-test" in args: await foliage_network_tests()
		elif "--ambient-fish-test" in args: await ambient_fish_tests()
		else: await host_tests()
	else:
		await wait(1 if role == "Alpha" else 2)
		await join_test()
		if "--resource-health-test" in args: await resource_health_tests()
		elif "--island-perf-test" in args: await island_performance_tests()
		elif "--foliage-test" in args: await foliage_network_tests()
		elif "--ambient-fish-test" in args: await ambient_fish_tests()
		else: await client_tests()
	if multiplayer.multiplayer_peer is HarborPeer:
		var transport := multiplayer.multiplayer_peer as HarborPeer
		traffic[transport.get_instance_id()] = {"packets": transport.packets_sent, "bytes": transport.bytes_sent}
		var packets := 0
		var bytes := 0
		for sample: Dictionary in traffic.values():
			packets += sample.packets
			bytes += sample.bytes
		var elapsed := maxf(1.0, (Time.get_ticks_msec() - started_msec) / 1000.0)
		var packet_rate := packets / elapsed
		check(packet_rate < (NetworkSession.snapshot_hz + 8.0 if role == "host" else 28.0), "Actual Godot relay traffic stays bounded, including reconnects and batched movement/fishing")
		print("RELAY TRAFFIC ", role, ": ", packets, " packets, ", bytes, " bytes, ", snappedf(packet_rate, 0.01), " packets/s")
	check(NetworkSession.invalid_packets == 0, "Normal gameplay never rejects valid protocol packets")
	if "--network-diagnostics" in args and NetworkSession.online:
		print(NetworkSession.diagnostics.report())
		if role != "host": check(NetworkSession.diagnostics.rtt_ms >= 0, "Diagnostics measure a round trip to the host")
	print("NETWORK ", role, ": ", checks, " checks, ", failures, " failures")
	if NetworkSession.online:
		NetworkSession.leave()
	await wait(0.2)
	GameWindow.shutdown_audio()
	await wait(0.1)
	get_tree().quit(0 if failures == 0 else 1)

func resource_health_tests() -> void:
	for i in 150:
		if NetworkSession.world_ready and NetworkSession.players.size()==3: break
		await wait(0.1)
	check(NetworkSession.players.size()==3,"Three peers joined resource health test")
	if NetworkSession.players.size()!=3: return
	var forest: IslandFoliage = NetworkSession.ship.foliage
	var id: String = forest.trees.keys().filter(func(key): return forest.trees[key].kind==8)[0]
	var entry: Dictionary = forest.trees[id]
	if role=="host":
		for guest in ["Alpha","Beta"]: resource_ack(guest,"")
		for player in NetworkSession.players.values():
			player.set_overboard(true)
			player.global_position = entry.point+Vector2(0,40)
			player.update_land(true)
		await wait(1)
		phase("resource_ready")
		await resource_wait_acks("ready")
		phase("resource_hit")
		for i in 100:
			if forest.changes.has(id): break
			await wait(0.1)
		check(forest.changes.get(id,{}).get("damage",0)==1,"Host applies guest punch damage")
		phase("resource_seen")
		await resource_wait_acks("seen")
		await wait(5)
		check(not forest.changes.has(id),"Host forgets inactive partial damage")
		phase("resource_reset")
		await resource_wait_acks("reset")
		phase("resource_finish")
		await wait(9)
		check(forest.changes.get(id,{}).get("hits",0)==3,"Two guests cooperatively break the rock")
		var drops: Dictionary = NetworkSession.services[1].drops
		check(drops.values().filter(func(drop): return drop.id==&"stone").size()==1,"Simultaneous finish creates exactly one stone stack")
		phase("resource_done")
		await resource_wait_acks("done")
		await wait(1)
	else:
		for i in 150:
			if read_phase()=="resource_ready": break
			await wait(0.1)
		resource_ack(role,"ready")
		for i in 150:
			if read_phase() in ["resource_hit","resource_seen"]: break
			await wait(0.1)
		var service: InventoryService = NetworkSession.services[NetworkSession.local_id]
		var slot := -1
		for index in service.local_slots.size():
			if service.local_slots[index].is_empty(): slot=index
		check(slot>=0,"Guest has empty hand slot")
		if role=="Alpha": NetworkSession.command("chop",{"point":entry.point,"direction":Vector2.UP,"index":slot})
		for i in 100:
			if read_phase()=="resource_seen": break
			await wait(0.1)
		await wait(0.3)
		check(is_equal_approx(forest.health_fraction(entry),19.0/20.0),"Both guests see authoritative remaining health")
		check(NetworkSession.players.values().any(func(player): return player.chop_serial>0 and player.chop_item==&""),"Punch animation item replicates")
		resource_ack(role,"seen")
		for i in 100:
			if read_phase()=="resource_reset": break
			await wait(0.1)
		await wait(0.3)
		check(not forest.changes.has(id) and forest.health_fraction(entry)<0,"Guests remove expired health and ring")
		resource_ack(role,"reset")
		for i in 50:
			if read_phase()=="resource_finish": break
			await wait(0.1)
		for hit in 11:
			NetworkSession.command("chop",{"point":entry.point,"direction":Vector2.UP,"index":slot})
			await wait(0.7)
		for i in 100:
			if read_phase()=="resource_done": break
			await wait(0.1)
		await wait(0.3)
		check(forest.changes.get(id,{}).get("hits",0)==3,"Guests share destroyed resource state")
		check(forest.health_fraction(entry)<0,"Destroyed resource hides health ring")
		resource_ack(role,"done")
		await wait(0.5)

func resource_ack(guest: String, stage: String) -> void:
	var file := FileAccess.open("res://.godot/resource-"+guest+".txt",FileAccess.WRITE)
	file.store_string(stage)
	file.close()

func resource_wait_acks(stage: String) -> void:
	for i in 150:
		if FileAccess.get_file_as_string("res://.godot/resource-Alpha.txt")==stage and FileAccess.get_file_as_string("res://.godot/resource-Beta.txt")==stage: return
		await wait(0.1)
	check(false,"Guests acknowledged resource phase "+stage)

func foliage_network_tests() -> void:
	for i in 150:
		if NetworkSession.world_ready and NetworkSession.players.size()==3: break
		await wait(0.1)
	check(NetworkSession.players.size()==3,"Three peers joined forestry test")
	if NetworkSession.players.size()!=3: return
	var forest: IslandFoliage = NetworkSession.ship.foliage
	var mining := "--mining-test" in OS.get_cmdline_user_args()
	var tree_id: String = forest.trees.keys().filter(func(id: String)->bool: return forest.trees[id].kind==(8 if mining else 0))[0]
	var point: Vector2 = forest.trees[tree_id].point
	if role=="host":
		var alpha := 0
		for id in NetworkSession.identities:
			if NetworkSession.identities[id].name=="Alpha": alpha=id
		var service: InventoryService = NetworkSession.services[alpha]
		if mining: service.inventory.try_add(&"pickaxe")
		service.player.set_overboard(true)
		service.player.update_land(true)
		service.player.global_position = point+Vector2(0,40)
		for guest in ["Alpha","Beta"]:
			var ack := FileAccess.open("res://.godot/foliage-"+guest+".txt",FileAccess.WRITE)
			ack.store_string("")
			ack.close()
		await wait(0.6)
		phase("chop_ready")
		for i in 150:
			if forest.changes.get(tree_id,{}).get("hits",0)==3: break
			await wait(0.1)
		check(forest.changes.get(tree_id,{}).get("hits",0)==3,"Guest validated commands break host resource")
		check(service.inventory.get_quantity(&"wood")==0,"Loot is on ground, not client awarded")
		check(service.drops.values().any(func(drop: Dictionary)->bool: return drop.id==(&"stone" if mining else &"wood") and drop.quantity in [2,3] and drop.world),"Host owns one wood stack")
		check_resource_collision(forest,tree_id,true)
		phase("stump")
		for i in 150:
			if FileAccess.get_file_as_string("res://.godot/foliage-Alpha.txt")=="seen" and FileAccess.get_file_as_string("res://.godot/foliage-Beta.txt")=="seen": break
			await wait(0.1)
		forest.changes[tree_id].until = forest.time_now()-1
		await wait(0.5)
		check_resource_collision(forest,tree_id,false)
		phase("regrown")
		await wait(5)
	else:
		for i in 150:
			if read_phase()=="chop_ready": break
			await wait(0.1)
		if role=="Alpha":
			var service: InventoryService = NetworkSession.services[NetworkSession.local_id]
			var slot := -1
			for i in service.local_slots.size():
				if service.local_slots[i].get("id")==(&"pickaxe" if mining else &"axe"): slot=i
			check(slot>=0,"Guest receives harvesting tool")
			NetworkSession.command("marker",{"point":point+Vector2(100,100)})
			for hit in (4 if mining else 3):
				NetworkSession.command("chop",{"point":point,"index":slot})
				await wait(0.8)
		for i in 150:
			if read_phase()=="stump": break
			await wait(0.1)
		await wait(0.3)
		check(forest.changes.get(tree_id,{}).get("hits",0)==3,"Guest sees same stump")
		check_resource_collision(forest,tree_id,true)
		check(NetworkSession.players.values().any(func(player: Node)->bool: return player.chop_serial==(4 if mining else 3)),"Remote swing serial arrives")
		var marker_id := 0
		for id in NetworkSession.identities:
			if NetworkSession.identities[id].name=="Alpha": marker_id=id
		check(MapState.crew_markers.get(marker_id)==point+Vector2(100,100),"Both guests see Alpha marker")
		check(MapState.marker_name(marker_id)=="Alpha","Shared marker resolves its owner name")
		var ack := FileAccess.open("res://.godot/foliage-"+role+".txt",FileAccess.WRITE)
		ack.store_string("seen")
		ack.close()
		for i in 100:
			if read_phase()=="regrown": break
			await wait(0.1)
		await wait(0.3)
		check(not forest.changes.has(tree_id),"Guest sees authoritative regrowth")
		check_resource_collision(forest,tree_id,false)

func check_resource_collision(forest: IslandFoliage, id: String, broken: bool) -> void:
	var entry: Dictionary = forest.trees[id]
	var rock: bool = entry.kind >= 8
	var radius: float = ((10.0 if broken else 23.0) if rock else (6.0 if broken else 9.0))*entry.size+PropCollision.CREW_RADIUS
	var end := forest.collision.move(entry.point-Vector2(50,0),Vector2(100,0),forest.changes)
	check(absf(end.x-(entry.point.x-radius)) < 0.02,"Replicated resource state gives matching collision radius")

func ambient_fish_tests() -> void:
	for i in 150:
		if NetworkSession.world_ready and NetworkSession.players.size() == 3: break
		await wait(0.1)
	check(NetworkSession.world_ready and NetworkSession.players.size() == 3, "Three peers joined fish synchronization test")
	if not NetworkSession.world_ready or NetworkSession.players.size() != 3: return
	var field: OceanFish = NetworkSession.ship.ocean_fish
	if role == "host":
		var sample_time := field.shared_time()
		var school := FishSchool.create(field.world_seed, Vector2i(-2, 3))
		var reference := FileAccess.open("res://.godot/fish-network-reference.bin", FileAccess.WRITE)
		reference.store_var({"seed": field.world_seed, "time": sample_time, "pose": FishSchool.pose(school, school.members[0], sample_time)})
		reference.close()
		phase("ambient")
		await wait(5.0)
		phase("done")
	else:
		for i in 100:
			if read_phase() == "ambient" and field._has_clock: break
			await wait(0.1)
		check(field._has_clock, "Guest initializes fish clock from actual host snapshots")
		check(field.world_seed == int(NetworkSession._last_snapshot.get("seed", -1)), "Guest fish share received world seed")
		check(absf(field.shared_time()-float(NetworkSession._last_snapshot.get("time", -999))) < 0.5, "Guest clock tracks host timeline")
		var reference := FileAccess.open("res://.godot/fish-network-reference.bin", FileAccess.READ)
		var data: Dictionary = reference.get_var()
		reference.close()
		var school := FishSchool.create(field.world_seed, Vector2i(-2, 3))
		check(field.world_seed == int(data.seed), "Host and guest share school seed")
		check(FishSchool.pose(school, school.members[0], data.time) == data.pose, "Independently reconstructed guest fish exactly matches host transform")
		await wait(3.0)

func join_test() -> void:
	if "--relay-test" in OS.get_cmdline_user_args():
		NetworkSession.local_name = role
		# Use this run's room, never a cached listing from a previous test.
		for attempt in 80:
			var room := FileAccess.get_file_as_string("res://.godot/network-room.txt") if FileAccess.file_exists("res://.godot/network-room.txt") else ""
			if not room.is_empty():
				await HarborService.join_crew(room, "test")
				check(NetworkSession.online,"Guest connects to this test run's relay room")
				return
			await wait(0.1)
		check(false,"Host did not publish test room")
	else:
		NetworkSession.join_session("127.0.0.1", 24678, role, "test")
func host_tests() -> void:
	for i in 100:
		if NetworkSession.players.size() == 3:
			break
		await wait(0.1)
	check(NetworkSession.players.size() == 3, "Three peers joined (status: %s)" % NetworkSession.status)
	if NetworkSession.players.size() != 3:
		phase("done")
		return
	var alpha: int = 0
	var beta: int = 0
	for id: int in NetworkSession.identities:
		if NetworkSession.identities[id].name == "Alpha": alpha = id
		if NetworkSession.identities[id].name == "Beta": beta = id
	var a: InventoryService = NetworkSession.services[alpha]
	var b: InventoryService = NetworkSession.services[beta]
	var ship: Node2D = NetworkSession.ship
	a.player.position = Vector2(-30, 90)
	await wait(0.4)
	phase("move")
	# CI hosts three processes on fewer cores. Hold the input until the host
	# observes movement, with a bounded deadline rather than a short pulse.
	for attempt in 60:
		if a.player.position.x > -10: break
		await wait(0.05)
	check(a.player.position.x > -10, "Client movement input advances server-owned player")
	phase("move_done")
	for attempt in 40:
		if NetworkSession.inputs[alpha].move == Vector2.ZERO: break
		await wait(0.05)
	check(NetworkSession.inputs[alpha].move == Vector2.ZERO, "Host receives released movement before next phase")
	await wait(0.2)
	a.player.position = a.storage_position
	b.player.position = b.storage_position
	VoyageState.get_ship_storage().restore([]) # Isolate the chest race from starter fuel.
	VoyageState.get_ship_storage().try_add(&"fish_cod") if VoyageState.get_ship_storage().has_method("try_add") else VoyageState.get_ship_storage().add_items(ItemDatabase.get_item(&"fish_cod"), 1)
	await wait(0.5)
	phase("chest")
	await wait(1)
	check(a.hud.storage_open and b.hud.storage_open, "Both clients can view chest")
	phase("race")
	await wait(1)
	check(a.inventory.get_quantity(&"fish_cod") + b.inventory.get_quantity(&"fish_cod") == 1, "Contended chest item awarded exactly once")
	check(VoyageState.get_ship_storage().capture()[0].is_empty(), "Shared chest emptied consistently")
	# Keep partial-transfer assertions independent of the guest's saved inventory.
	a.inventory.restore([{"id": &"fishing_rod", "quantity": 1}, {"id": &"spyglass", "quantity": 1}, {}, {}])
	VoyageState.get_ship_storage().add_items(ItemDatabase.get_item(&"coal"),21)
	await wait(0.4)
	phase("split_one")
	for attempt in 60:
		if a.inventory.get_quantity(&"coal") == 1: break
		await wait(0.05)
	check(a.inventory.get_quantity(&"coal")==1 and int(a.storage.slots[0].quantity)==20,"Guest takes exactly one from shared chest")
	phase("split_half")
	for attempt in 60:
		if a.inventory.get_quantity(&"coal") == 11: break
		await wait(0.05)
	check(a.inventory.get_quantity(&"coal")==11 and int(a.storage.slots[0].quantity)==10,"Guest splits shared chest stack in half")
	phase("split_invalid")
	await wait(0.6)
	check(a.inventory.get_quantity(&"coal")==11 and int(a.storage.slots[0].quantity)==10,"Host rejects oversized partial transfer")
	a.inventory.try_remove(&"coal",11)
	a.storage.clear()
	a.hud.close()
	b.hud.close()
	var grill: ShipGrill = ship.get_node("Cooking")
	a.player.position = grill.position + Vector2(-16, 12)
	b.player.position = grill.position + Vector2(-16, 12)
	a.inventory.try_add(&"fish_cod", 1)
	a.inventory.try_add(&"wood", 1)
	await wait(0.4)
	phase("markers")
	await wait(0.6)
	check(NetworkSession.crew_markers.size() == 2, "Host receives both player-owned waypoints")
	phase("grill_open")
	await wait(0.6)
	check(a.hud.grill_open and b.hud.grill_open, "Both clients open the same grill")
	phase("grill_place")
	await wait(0.8)
	check(grill.active_id == a.network_id, "Client reserves shared galley and spends one fish")
	phase("grill_wait")
	await wait(0.8)
	check(grill.cooking(), "Client starts shared galley activity")
	grill.started -= 8000
	await wait(0.4)
	phase("grill_inspect")
	await wait(0.6)
	phase("grill_collect")
	await wait(0.8)
	check(not grill.cooking() and a.inventory.get_quantity(&"dried_fish") + b.inventory.get_quantity(&"dried_fish") == 1, "Two clients collecting one fish receive exactly one meal")
	a.inventory.try_remove(&"dried_fish", 1)
	b.inventory.try_remove(&"dried_fish", 1)
	a.hud.close()
	b.hud.close()
	b.player.position = Vector2(-25, 120)
	# The earlier chest race has a nondeterministic winner. Reserve pickup space
	# explicitly; this phase tests replicated drops, not whichever bag won it.
	b.inventory.restore([{"id":&"fishing_rod","quantity":1},{"id":&"spyglass","quantity":1},{"id":&"axe","quantity":1},{}])
	await wait(0.5)
	var drop_fixture := FileAccess.open("res://.godot/network-drop-revision.txt",FileAccess.WRITE)
	drop_fixture.store_string(str(a.view_revision))
	drop_fixture.close()
	phase("drop")
	for attempt in 60:
		if a.drops.size()==1: break
		await wait(0.05)
	check(a.drops.size() == 1 and a.inventory.get_quantity(&"fishing_rod") == 0, "Client drop removes one canonical item: drops=%s bag=%s rev=%s" % [a.drops,a.inventory.capture(),a.view_revision])
	phase("inspect_drop")
	await wait(1.0)
	b.player.position = a.player.position
	await wait(0.5)
	check(a.drops.is_empty() and b.inventory.get_quantity(&"fishing_rod") == 2, "Other client picks up shared dropped rod: drops=%s bag=%s" % [a.drops,b.inventory.capture()])
	# Station contention.
	a.player.position = ship.get_node("Helm").position
	b.player.position = a.player.position
	await wait(0.4)
	phase("helm")
	await wait(0.8)
	check((a.player.using_station and not b.player.using_station) or (b.player.using_station and not a.player.using_station), "Only one client owns helm")
	ship.get_node("Helm").release_control()
	# Give Alpha a rod back to test server fishing and observers.
	a.inventory.try_add(&"fishing_rod")
	a.hud.selected = 0
	b.player.position = Vector2(-25, 120)
	a.player.position = Vector2(-20, 50)
	await wait(0.5)
	phase("fish")
	await wait(0.8)
	var fish: RodFishing = a.get_node("Fishing")
	check(fish.state != RodFishing.State.IDLE, "Remote cast accepted and simulated on server")
	phase("inspect_fish")
	await wait(0.7)
	ship.global_position += Vector2(400, 250)
	ship.global_rotation = 0.4
	await wait(0.6)
	check(fish.state != RodFishing.State.IDLE, "Moving shared boat keeps client cast alive")
	# Place an actual deterministic school member at the cast for the fight fixture.
	var field: OceanFish = ship.ocean_fish
	var key := Vector2i((fish.bobber_position()/FishSchool.CELL_SIZE).floor())
	var school := FishSchool.create(ship.world_seed,key)
	school.center += fish.bobber_position()-FishSchool.pose(school,school.members[0],field.shared_time()).origin
	school["water"] = true
	school["period"] = 100000.0
	school["phase"] = 30.0
	field.fishing_schools[key] = school
	var fish_before: int = a.inventory.get_quantity(&"fish_cod") + a.inventory.get_quantity(&"rope")
	phase("fight")
	for i in 250:
		if fish.state == RodFishing.State.IDLE:
			break
		await wait(0.1)
	check(a.inventory.get_quantity(&"fish_cod") + a.inventory.get_quantity(&"rope") == fish_before + 1, "Remote client wins authoritative fishing minigame and receives catch (state=%d replay=%d clock=%.1f)" % [fish.state, fish.replay_frame, fish.clock])
	fish.cancel()
	# No scene switch at island coast. Enter, walk, then re-enter water.
	a.player.set_overboard(true)
	var island: WorldIsland = ship.get_islands()[0]
	var coast := island.get_coast()
	var inside := Vector2.ZERO
	for point in coast: inside += point
	inside /= coast.size()
	a.player.global_position = inside
	ship.get_node("SwimAccess").update_crew(a.player)
	check(a.player.on_land and a.player.is_overboard, "Swimmer walks on island in the same world")
	var old_scene := get_tree().current_scene
	a.player.move_crew(Vector2.RIGHT, 0.1)
	check(a.player.global_position.distance_to(inside) > 10, "Land movement uses walking speed")
	# A random island can occupy (9000, 9000). Select water beyond every coast
	# instead of assuming a fixed coordinate is water for every world seed.
	var water_x := 0.0
	for world_island in ship.get_islands():
		for point in world_island.get_coast(): water_x = maxf(water_x, point.x)
	a.player.global_position = Vector2(water_x + 500.0, 0)
	ship.get_node("SwimAccess").update_crew(a.player)
	check(not a.player.on_land and old_scene == get_tree().current_scene, "Leaving island returns to swimming without a scene change")
	phase("land")
	await wait(0.6)
	PauseMenu.pause()
	check(not get_tree().paused, "Host menu does not pause the server")
	PauseMenu.resume()
	NetworkSession.save_world()
	check(FileAccess.file_exists(NetworkSession.save_path()), "Hosted voyage saved")
	var token: String = NetworkSession.identities[alpha].token
	var inventory := a.inventory.capture()
	phase("reconnect")
	var restored: InventoryService
	# Rejoining includes loading the voyage; wait for the service, not a fixed delay.
	for attempt in 100:
		for id: int in NetworkSession.identities:
			if id != alpha and NetworkSession.identities[id].token == token and NetworkSession.services.has(id): restored = NetworkSession.services[id]
		if restored != null:
			var buffer := NetworkSession._crew_buffers.get(restored.network_id) as CrewInputBuffer
			if buffer != null and buffer.received >= 0: break
			restored = null # The host spawned this crew, but the guest is still loading.
		await wait(0.1)
	check(restored != null and restored.inventory.capture() == inventory, "Reconnect restores inventory without duplicating starter tools")
	if restored == null:
		phase("done")
		return
	var survival: SurvivalWorld = ship.survival
	restored.player.set_overboard(true)
	restored.player.global_position = Vector2(1500,0)
	restored.player.swim_time = 11
	survival.damage(restored.network_id, 1)
	await wait(0.3)
	phase("survival")
	await wait(0.7)
	restored.player.set_overboard(false)
	restored.player.position=Vector2(0,70)
	restored.inventory.restore([])
	restored.inventory.try_add(&"fish_cod",1)
	restored.hud.selected=0
	restored.player.hunger=11
	await wait(0.3)
	phase("eat")
	await wait(0.7)
	check(restored.player.hunger==12 and restored.inventory.get_quantity(&"fish_cod")==0,"Guest eating is host-authoritative")
	restored.player.health = 3
	restored.inventory.try_add(&"medpack")
	await wait(0.3)
	phase("medpack")
	await wait(2.8)
	check(restored.player.health==15 and restored.inventory.get_quantity(&"medpack")==0,"Guest medpack hold heals once on host")
	ship.player.splash_serial += 1
	ship.player.splash_position = ship.global_position+Vector2(250,0)
	await wait(0.1)
	phase("splash")
	await wait(0.3)
	restored.player.set_overboard(false)
	restored.player.position = Vector2(0,150)
	restored.inventory.clear()
	restored.inventory.try_add(&"coal",3)
	var previous_drops := restored.drops.size()
	survival.damage(restored.network_id, 15)
	check(restored.drops.size()==previous_drops+1,"Guest deck death creates shared loot once")
	await wait(0.3)
	phase("death_drop")
	await wait(0.3)
	check(restored.player.health == 0, "Guest waits for respawn")
	NetworkSession._handle_command(restored.network_id, "respawn", {})
	check(restored.player.health == 15 and not restored.player.is_overboard, "Host respawns dead guest")
	check(restored.inventory.capture().all(func(slot): return slot.is_empty()), "Guest death empties carried inventory")
	phase("done")
	await wait(0.6)
func client_tests() -> void:
	var rejoined := false
	for i in 1300:
		await wait(0.05)
		var current := read_phase()
		if current == last_phase or current.is_empty():
			continue
		last_phase = current
		if current == "done": return
		if not NetworkSession.services.has(NetworkSession.local_id):
			check(false, "Local crew available in phase " + current)
			continue
		var service: InventoryService = NetworkSession.services[NetworkSession.local_id]
		match current:
			"eat":
				if role=="Alpha": NetworkSession.command("eat",{"index":0,"revision":service.view_revision})
			"survival":
				check(NetworkSession.ship.get_islands().size() == WorldLayout.ISLAND_COUNT + 4, "Guest has ordinary islands plus three key islands and Paradise")
				check(NetworkSession.ship.world_seed == int(NetworkSession._last_snapshot.seed), "Guest shares host seed")
				check(NetworkSession.ship.layout_version==WorldLayout.VERSION,"Guest shares host terrain generator version")
				var island := NetworkSession.ship.get_island("Island_00") as GeneratedIsland
				check(island != null and island.coast_points==GeneratedIsland.outline(NetworkSession.ship.world_seed*31+17),"Guest reconstructs matching generated coastline")
				check(NetworkSession.ship.ocean_fish.world_seed == NetworkSession.ship.world_seed, "Guest fish use host world seed")
				check(NetworkSession.ship.ocean_fish._has_clock, "Guest fish receive host clock through existing snapshots")
				check(absf(NetworkSession.ship.ocean_fish.shared_time() - float(NetworkSession._last_snapshot.time)) < 0.5, "Guest school movement stays on host timeline")
				check(NetworkSession.ship.survival.sharks.any(func(shark): return shark.active), "Guests see host sharks")
				if role == "Alpha": check(service.player.health == 14, "Guest receives third-heart damage")
			"move":
				if role == "Beta":
					for selection in 80: service.hud.select_slot(selection % 4)
					service.hud.select_slot(2)
					check(service.hud.selected == 2, "Scroll burst selects locally before network round trip")
				if role == "Alpha":
					# Wait for the host's fixture teleport and its correction to settle.
					# With injected stalls this can arrive after the phase-file signal.
					for settle in 30:
						if service.player.position.distance_to(Vector2(-30, 90)) < 2.0 and NetworkSession._prediction_error.length() < 0.2: break
						await wait(0.05)
					var before: Vector2 = service.player.position
					NetworkSession._predict_local(Vector2.RIGHT, 1.0 / 60.0)
					check(service.player.position.x > before.x, "Local movement responds before a host snapshot")
					Input.action_press("move_right")
					for attempt in 80:
						if read_phase() != "move": break
						await wait(0.05)
					Input.action_release("move_right")
			"chest":
				if role == "Beta":
					# The phase file can advance before this client's next host snapshot.
					for attempt in 40:
						var entry: Dictionary = NetworkSession._last_snapshot.get("crew", {}).get(NetworkSession.local_id, {})
						if int(entry.get("selected", -1)) == 2: break
						await wait(0.05)
					check(service.hud.selected == 2, "Local selection survives intervening host snapshots")
					check(NetworkSession._last_snapshot.crew[NetworkSession.local_id].selected == 2, "Coalesced scroll selection reaches the host")
					service.hud.select_slot(0)
				check(NetworkSession.players.size() == 3, "Late join sees entire crew")
				NetworkSession.command("interact")
			"race":
				NetworkSession.command("transfer", {"action": "take", "index": 0, "revision": service.view_revision})
			"split_one", "split_half", "split_invalid":
				if role == "Alpha":
					if current == "split_one":
						for attempt in 40:
							if service.hud.storage_open and service.storage_view[0].get("id", &"") == &"coal" and int(service.storage_view[0].get("quantity", 0)) == 21: break
							await wait(0.05)
						service.hud.pick_cursor(0, true)
						check(not service.hud.cursor_data.is_empty(), "Guest receives chest stock before selecting stack")
						if not service.hud.cursor_data.is_empty(): service.hud._place_one(service.hud.buttons[3])
					else:
						if current == "split_half":
							for attempt in 40:
								if not service.hud.cursor_data.is_empty() and service.hud.cursor_data.amount == 20: break
								await wait(0.05)
							check(not service.hud.cursor_data.is_empty() and service.hud.cursor_data.amount == 20, "Host acknowledgement keeps remaining stack on guest cursor")
							service.hud.cancel_cursor()
						NetworkSession.command("drag", {"index":0,"storage":true,"destination":3,"amount":10 if current=="split_half" else 9999,"revision":service.view_revision})
			"markers": MapState.set_destination(Vector2(1000, 2000) if role == "Alpha" else Vector2(2000, 1000))
			"death_drop": check(service.drops.values().any(func(e): return e.id==&"coal" and e.quantity==3 and not e.world),"Death loot reaches both guests")
			"splash": check(not get_tree().get_nodes_in_group("water_splashes").is_empty(),"Guest sees another sailor splash")
			"medpack":
				if role == "Alpha":
					NetworkSession.command("medpack",{"action":"start","index":0})
					await wait(2.05)
					NetworkSession.command("medpack",{"action":"finish","index":0})
			"grill_open":
				check(MapState.crew_markers.size() == 2, "Both crew waypoints replicate to guest")
				NetworkSession.command("interact")
			"grill_place":
				if role == "Alpha":
					var item := &"fish_cod"
					for slot in service.local_slots.size():
						if service.local_slots[slot].get("id") == item:
							NetworkSession.command("grill", {"action": "start", "index": slot, "revision": service.view_revision, "point": Vector2(0.3, 0.4)})
							break
			"grill_inspect":
				var grill: ShipGrill = NetworkSession.ship.get_node("Cooking")
				check(grill.cooking(), "Shared galley ownership reaches both clients")
				shared_grill_key = grill.token
			"grill_collect":
				NetworkSession.command("grill", {"action": "finish", "token": shared_grill_key})
			"drop":
				if role == "Alpha":
					var expected := int(FileAccess.get_file_as_string("res://.godot/network-drop-revision.txt"))
					for attempt in 50:
						if service.view_revision==expected: break
						await wait(0.05)
					NetworkSession.command("drag", {"index": 0, "storage": false, "destination": -1, "revision": service.view_revision})
			"inspect_drop":
				# Phase files are immediate; reliable shared state arrives on the
				# next host snapshot. Assert the received state, not the file timing.
				for attempt in 14:
					if service.drops.size()==1: break
					await wait(0.05)
				check(service.drops.size() == 1, "Dropped item visible to each client")
			"helm": NetworkSession.command("interact")
			"fish":
				if role == "Alpha":
					NetworkSession.command("fish", {"point": service.player.global_position + Vector2(230, 0)})
			"inspect_fish":
				var found := false
				for value in NetworkSession.services.values():
					if value.get_node("Fishing").state != RodFishing.State.IDLE: found = true
				check(found, "Other players receive rod and bobber state")
				if "--capture" in OS.get_cmdline_user_args():
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("res://.godot/network-" + role + ".png")
			"fight":
				if role == "Alpha":
					var hooked := false
					for frame in 500:
						await wait(0.05)
						var fishing: RodFishing = service.get_node("Fishing")
						if fishing.state == RodFishing.State.BITE and not hooked:
							hooked = true
							NetworkSession.command("fish")
							check(fishing.local_reeling, "Hook starts locally without awaiting host")
							var tension_before := fishing.fight.tension
							fishing.tick_local_fight(1.0 / 60.0)
							check(fishing.fight.tension > tension_before, "Reel responds on the local frame")
						elif fishing.state == RodFishing.State.REELING:
							var event := InputEventMouseButton.new()
							event.button_index = MOUSE_BUTTON_LEFT
							event.position = Vector2(1000, 300)
							event.pressed = fishing.fight.tension < fishing.fight.green_center
							Input.parse_input_event(event)
						elif hooked and fishing.state == RodFishing.State.IDLE:
							break
					var release := InputEventMouseButton.new()
					release.button_index = MOUSE_BUTTON_LEFT
					release.pressed = false
					Input.parse_input_event(release)
			"land":
				await wait(0.3)
				var found := false
				for player in NetworkSession.players.values():
					if player.is_overboard: found = true
				check(found, "Off-ship positions synchronized")
			"reconnect":
				if role == "Alpha" and not rejoined:
					rejoined = true
					NetworkSession.leave()
					await wait(0.4)
					await join_test()
	check(false, "Test timed out")

func island_performance_tests() -> void:
	for i in 150:
		if NetworkSession.world_ready and NetworkSession.players.size()==3: break
		await wait(0.1)
	check(NetworkSession.players.size()==3,"Three sailors joined island performance test")
	if NetworkSession.players.size()!=3: return
	var ship: Ship = NetworkSession.ship
	var islands := ship.get_islands().filter(func(island): return island is GeneratedIsland)
	var build_times: Array[float] = []
	var apply_times: Array[float] = []
	for separate in [false,true]:
		if role=="host":
			var index := 0
			for player in NetworkSession.players.values():
				player.set_overboard(true)
				player.global_position = islands[index if separate else 0].global_position + Vector2(200+index*40,100)
				player.update_land(true)
				index+=1
		await wait(1)
		for i in 180:
			Input.action_press("move_right" if i%60<30 else "move_left")
			Input.action_release("move_left" if i%60<30 else "move_right")
			await get_tree().physics_frame
			build_times.append(NetworkSession.snapshot_build_ms)
			apply_times.append(NetworkSession.snapshot_apply_ms)
		Input.action_release("move_left")
		Input.action_release("move_right")
		check(NetworkSession.players.size()==3,"Crew remains connected on same/separate islands")
		check(get_tree().get_node_count()<2000,"Remote sailors do not duplicate island presentation nodes")
		check(NetworkSession.players.values().all(func(player): return player.on_land),"All sailors stay on their islands")
	build_times.sort()
	apply_times.sort()
	print("ISLAND NETWORK PROFILE ",role," build p95 ms=",build_times[int(build_times.size()*0.95)]," apply p95 ms=",apply_times[int(apply_times.size()*0.95)]," nodes=",get_tree().get_node_count())
	# Let slower peers finish their measurement before any peer leaves.
	await wait(5)
