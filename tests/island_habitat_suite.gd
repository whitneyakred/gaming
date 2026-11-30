extends Node
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func _ready() -> void: run.call_deferred()
func run() -> void:
	GameWindow.preferences.pause_unfocused = false
	GameWindow.preferences.fullscreen = false
	GameWindow.apply_preferences()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	await get_tree().process_frame
	var ship := get_tree().current_scene as Ship
	ship.set_physics_process(false)
	ship.survival.set_physics_process(false)
	ship.rebuild_world(34729)
	ship.foliage.rebuild()
	var fingerprints := {}
	var biomes := {}
	var decoration_ms := 0.0
	for island in ship.get_islands():
		if not island is GeneratedIsland: continue
		var ground := island.terrain as IslandGround
		biomes[ground.biome_index] = island
		check(not ground.trails.is_empty() and ground.trails.size()<=3,"Bounded exploration routes")
		check(ground.cover.locations.size()>60 and ground.cover.locations.size()<=IslandHabitat.MAX_COVER,"Distributed cover has a bounded population")
		check(ground.cover.get_child_count()==1,"Cover uses one batch and one ambient batch, no per-plant nodes")
		var old_grid_rows := 0
		var sectors := PackedInt32Array([0,0,0,0,0,0,0,0])
		for point in ground.cover.locations:
			if absf(fposmod(point.x+2400.0+52.5,105.0)-52.5)<=21: old_grid_rows += 1
			sectors[posmod(int(floor(point.angle()/TAU*8)),8)] += 1
			check(Geometry2D.is_point_in_polygon(point,island.coast_points),"Ground cover stays on land")
			check(not Geometry2D.is_point_in_polygon(point,ground.clearing_polygon),"Game court stays clear")
			check(IslandHabitat.trail_distance(point,ground.trails)>=62,"Paths stay readable")
		check(old_grid_rows < ground.cover.locations.size()*0.65,"Groundcover no longer lines up with the old grid")
		check(Array(sectors).filter(func(count): return count>3).size()>=6,"Cover spans the island while allowing open sectors")
		for trail in ground.trails:
			check(trail[0]==Vector2.ZERO,"Paths connect at the game clearing")
			for point in trail: check(Geometry2D.is_point_in_polygon(point,island.coast_points),"Routes stay on the island")
		fingerprints[str(island.name)] = [ground.biome_index,ground.trails.duplicate(true),ground.cover.locations.duplicate()]
		decoration_ms += ground.decoration_ms
	check(biomes.size()==5,"Voyage contains five distinct visual biomes")
	print("HABITAT BUILD: ",decoration_ms," ms for 30 islands; static meshes and local shader animation")
	if "--capture" in OS.get_cmdline_user_args():
		get_window().size = Vector2i(1280,800)
		ship.get_node("VoyageDevMenu").hide()
		var camera := Camera2D.new()
		ship.add_child(camera)
		camera.make_current()
		ship.player.set_physics_process(false)
		ship.player.set_overboard(true)
		ship.player.update_land(true)
		for index in range(5):
			var island: GeneratedIsland = biomes[index]
			camera.global_position = island.global_position
			camera.zoom = Vector2.ONE*0.22
			ship.player.global_position = island.global_position+Vector2(0,120)
			for i in 8: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://output/habitat-%d-overview.png" % index)
			camera.zoom = Vector2.ONE
			camera.global_position = island.global_position+Vector2(700,450)
			ship.player.global_position = camera.global_position
			for i in 8: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://output/habitat-%d-close.png" % index)
		# Measure a settled visible island; no networking or generation in this sample.
		await get_tree().create_timer(2.0).timeout
		var timings: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in 90:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			timings.append((now-last)/1000.0)
			last = now
		timings.sort()
		print("HABITAT NATIVE FRAME INTERVAL: median ",timings[45]," ms, p95 ",timings[85]," ms")
	ship.rebuild_world(34730)
	ship.foliage.rebuild()
	ship.rebuild_world(34729)
	ship.foliage.rebuild()
	for island in ship.get_islands():
		if not island is GeneratedIsland: continue
		var ground := island.terrain as IslandGround
		check(fingerprints[str(island.name)]==[ground.biome_index,ground.trails,ground.cover.locations],"Seed reproduces exact biome, paths and plants")
	GameWindow.preferences.reduced_motion = true
	GameWindow.preferences_changed.emit()
	for island in ship.get_islands():
		if not island is GeneratedIsland: continue
		check(island.terrain.cover.material.get_shader_parameter("wind_strength")==0.0 and not island.terrain.cover.motes.visible,"Reduced motion stops ambient movement")
	print("ISLAND HABITAT: %d checks, %d failures" % [checks,failures])
	GameWindow.shutdown_audio()
	get_tree().quit(1 if failures else 0)
