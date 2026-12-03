extends Node
var results := {}
func sample(label: String) -> void:
	await get_tree().create_timer(1.0).timeout
	var times: Array[float] = []
	for i in 60:
		var start := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		times.append((Time.get_ticks_usec()-start)/1000.0)
	times.sort()
	results[label]={"median":times[30],"p95":times[57],"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
	print("PROFILE ",label," ",results[label])
func _ready() -> void:
	get_tree().create_timer(180).timeout.connect(func() -> void: get_tree().quit(1))
	GameWindow.preferences.pause_unfocused = false
	GameWindow.preferences.fullscreen = false
	GameWindow.apply_preferences()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	get_window().size=Vector2i(1920,1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var ship: Ship=get_tree().current_scene
	ship.rebuild_world(12345)
	ship.foliage.rebuild()
	await get_tree().process_frame
	ship.anchor_deployed=true
	var island: GeneratedIsland
	for candidate in ship.get_islands():
		if candidate is GeneratedIsland:
			candidate.terrain.ground_cache.enabled=false
			if island==null: island=candidate
	ship.player.set_overboard(true)
	ship.player.global_position=island.global_position+Vector2(800,500)
	ship.player.update_land(true)
	await sample("raw_ground")
	if "--capture" in OS.get_cmdline_user_args(): get_viewport().get_texture().get_image().save_png("res://.godot/island-raw.png")
	island.terrain.ground_cache.enabled=true
	await sample("cached_ground")
	if "--capture" in OS.get_cmdline_user_args(): get_viewport().get_texture().get_image().save_png("res://.godot/island-cached.png")
	var cache: IslandGroundCache=island.terrain.ground_cache
	print("CACHE state ",cache.bakes," ",cache.buffer.size," ",cache.pending)
	assert(cache.buffer.size.x<=2048 and cache.buffer.size.y<=2048)
	assert(cache.buffer.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	assert(island.terrain.land.get_viewport() == cache.buffer)
	var old_bakes:=cache.bakes
	await get_tree().create_timer(1).timeout
	assert(cache.bakes==old_bakes)
	ship.player.global_position+=Vector2(-800,0)
	await sample("moving_cached_ground")
	assert(cache.bakes>old_bakes)
	var camera := get_viewport().get_camera_2d()
	var original_zoom := camera.zoom
	var before_zoom := cache.bakes
	camera.zoom *= 0.65
	await get_tree().create_timer(0.5).timeout
	assert(cache.bakes > before_zoom)
	assert(cache.buffer.size.x <= 2048 and cache.buffer.size.y <= 2048)
	camera.zoom = original_zoom
	await get_tree().create_timer(0.5).timeout
	assert(cache.sampling_pixel == 1.25)
	ship.player.global_position=ship.global_position
	await get_tree().create_timer(3).timeout
	assert(not is_instance_valid(cache.buffer))
	assert(island.terrain.land.get_parent() == island.terrain)
	print("CACHE checks PASS ",JSON.stringify(results))
	GameWindow.shutdown_audio()
	get_tree().quit()
