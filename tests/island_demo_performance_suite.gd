extends Node
var report := {}
func sample(label: String, walking := false) -> void:
	var frames: Array[float] = []
	for i in 60:
		if walking:
			Input.action_press("move_right" if i < 30 else "move_left")
			Input.action_release("move_left" if i < 30 else "move_right")
		var start := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		frames.append((Time.get_ticks_usec()-start)/1000.0)
	Input.action_release("move_left")
	Input.action_release("move_right")
	var first := frames[0]
	frames.sort()
	report[label]={"first_ms":first,"median_ms":frames[30],"p95_ms":frames[57],"max_ms":frames.back(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
	print("DEMO PROFILE ",label," ",JSON.stringify(report[label]))
func _ready() -> void:
	get_tree().create_timer(180).timeout.connect(func() -> void: get_tree().quit(1))
	GameWindow.preferences.pause_unfocused=false
	GameWindow.preferences.fullscreen=false
	GameWindow.apply_preferences()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	get_window().size=Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var ship: Ship=get_tree().current_scene
	ship.rebuild_world(12345)
	ship.foliage.rebuild()
	ship.anchor_deployed=true
	await get_tree().process_frame
	var decorations := 0
	var decoration_ms := 0.0
	var generated: Array[GeneratedIsland]=[]
	for island in ship.get_islands():
		if island is GeneratedIsland:
			generated.append(island)
			decoration_ms+=island.terrain.decoration_ms
	report["world"]={"generation_ms":ship.generation_ms,"decoration_ms":decoration_ms,"decoration_sprites":decorations,"nodes":get_tree().get_node_count()}
	print("DEMO PROFILE world ",JSON.stringify(report.world))
	await sample("deck")
	ship.player.set_overboard(true)
	ship.player.global_position=generated[0].global_position+Vector2(800,500)
	ship.player.update_land(true)
	await sample("teleport")
	await sample("island_walk",true)
	ship.player.global_position=generated[1].global_position+Vector2(800,500)
	await sample("second_teleport")
	await check_rendering(ship, generated)
	print("DEMO PROFILE COMPLETE ",JSON.stringify(report))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.demoProfileDone=true")
	else:
		get_viewport().get_texture().get_image().save_png("res://.godot/demo-natural-island.png")
		GameWindow.shutdown_audio()
		get_tree().quit()

func check_rendering(ship: Ship, islands: Array[GeneratedIsland]) -> void:
	for island in islands:
		assert(island.terrain.land.get_parent() == island.terrain)
		assert(island.terrain.find_children("*", "SubViewport", true, false).is_empty())
		assert(island.terrain.find_children("*", "Sprite2D", true, false).is_empty())
	ship.set_physics_process(false)
	ship.player.set_physics_process(false)
	ship._view.set_process(false)
	var patch: Dictionary = ship.foliage.patches.filter(func(value: Dictionary)->bool: return value.center==islands[0].global_position)[0]
	var point: Vector2 = patch.plants[0].point
	var camera: Camera2D = ship._view.camera
	ship.player.global_position = point + Vector2(80,60)
	camera.global_position = point
	camera.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	var redraws := 0
	for visual in ship.foliage.visuals: redraws += visual.redraws
	await get_tree().create_timer(0.3).timeout
	var later_redraws := 0
	for visual in ship.foliage.visuals: later_redraws += visual.redraws
	assert(redraws == later_redraws, "Idle foliage must retain drawing commands")
	if not OS.has_feature("web"):
		get_viewport().get_texture().get_image().save_png("res://.godot/demo-natural-close.png")
	camera.global_position += Vector2(205,193)
	camera.zoom *= 0.65
	camera.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	if not OS.has_feature("web"):
		get_viewport().get_texture().get_image().save_png("res://.godot/demo-natural-wide.png")
	camera.global_position = islands[0].global_position
	camera.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	await sample("clearing_joins")
	if not OS.has_feature("web"):
		get_viewport().get_texture().get_image().save_png("res://.godot/demo-clearing-joins.png")
	if not OS.has_feature("web"):
		for index in [1,3]:
			camera.global_position = islands[index].global_position
			camera.reset_smoothing()
			await get_tree().create_timer(0.2).timeout
			get_viewport().get_texture().get_image().save_png("res://.godot/demo-clearing-%s.png" % index)
	var key_island: QuestIsland = ship.get_islands().filter(func(island): return island is QuestIsland and not island.paradise)[0]
	camera.global_position = key_island.global_position
	camera.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	if not OS.has_feature("web"):
		get_viewport().get_texture().get_image().save_png("res://.godot/demo-key-scenery.png")
	await check_rock_wind(islands[0].terrain.cover.material)
	print("DIRECT TERRAIN checks PASS; idle foliage redraws=",later_redraws-redraws)

func check_rock_wind(paint: ShaderMaterial) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(400,100)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var batch := MultiMeshInstance2D.new()
	batch.material = paint.duplicate()
	batch.material.set_shader_parameter("wind_strength",1.0)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh.mesh = quad
	mesh.instance_count = 5
	for i in 5:
		mesh.set_instance_transform_2d(i,Transform2D(Vector2(64,0),Vector2(0,64),Vector2(40+78*i,50)))
		mesh.set_instance_custom_data(i,Color([5,8,9,10,0][i],0,0,0))
	batch.multimesh = mesh
	view.add_child(batch)
	await RenderingServer.frame_post_draw
	var first := view.get_texture().get_image()
	var plant_moved := false
	for i in 3:
		await get_tree().create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		var later := view.get_texture().get_image()
		assert(first.get_region(Rect2i(0,0,312,100)).get_data()==later.get_region(Rect2i(0,0,312,100)).get_data(),"All rock variants must remain still in wind")
		plant_moved = plant_moved or first.get_region(Rect2i(312,0,88,100)).get_data()!=later.get_region(Rect2i(312,0,88,100)).get_data()
	assert(plant_moved,"Plants still sway with wind enabled")
	print("ROCK WIND checks PASS; four static variants and moving plants")
	view.queue_free()
