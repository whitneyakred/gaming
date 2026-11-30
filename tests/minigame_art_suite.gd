extends Node
var failures := 0
var checks := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func frames(count: int = 4) -> void:
	for i in count: await get_tree().physics_frame
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	GameWindow.preferences.pause_unfocused = false
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await frames(10)
	var ship := get_tree().current_scene as Ship
	var menu := ship.get_node("VoyageDevMenu")
	var manager := ship.get_node("IslandChallenges") as IslandChallenges
	var seen: Array[String] = []
	for island in ship.get_islands():
		if island.scene.is_empty() or island.scene in seen: continue
		seen.append(island.scene)
		check(menu.play_minigame(str(island.name)), "Dev launch: " + island.scene)
		await frames()
		var game := manager.game
		check(is_instance_valid(game), "Game exists")
		if not is_instance_valid(game): continue
		if island is GeneratedIsland:
			var boundary: Vector2 = game.get_node("Terrain").clearing_half_size
			for corner in [-boundary,boundary,Vector2(-boundary.x,boundary.y),Vector2(boundary.x,-boundary.y)]:
				check(Geometry2D.is_point_in_polygon(island.to_local(manager.arena.to_global(corner)),island.terrain.clearing_polygon),"Minigame physics boundary fits visible generated court")
		if MinigameArt.has_art(island.scene):
			var terrain := game.get_node("Terrain") as IslandTerrain
			check(terrain.clearing, "Concept island backdrop is hidden")
			check(terrain.contains_point(game.player.global_position), "Player spawns on new land")
			if game is TreasureIsland:
				for marker in game.get_node("TreasureSpots").get_children():
					check(terrain.contains_point(marker.global_position), "Treasure spot reachable: " + str(marker.name))
				game.player.global_position = game.treasure_position
				game.dig()
				check(game.treasure_found, "Treasure art preserves successful digging")
			elif game is CrabCove:
				for crab in game.crabs: check(terrain.contains_point(crab.global_position), "Crab starts outside tide pools")
			elif game is ParrotPoint:
				for bush in game._bushes:
					check(terrain.contains_point(bush.global_position), "Fruit plant is reachable")
					bush.picked()
			if "--capture" in OS.get_cmdline_user_args():
				game.hud.hide_message()
				ship._view.camera.global_position = manager.arena.global_position
				ship._view.camera.reset_smoothing()
				manager._viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				await RenderingServer.frame_post_draw
				manager._viewport.get_texture().get_image().save_png("res://output/art-"+island.scene.get_file().get_basename()+".png")
				get_viewport().get_texture().get_image().save_png("res://output/clearing-"+island.scene.get_file().get_basename()+".png")
		manager._finished_local(false)
		await frames()
		check(not IslandChallenges.local_active() and not ship.player.island_challenge, "Leaving restores crew")
	check(seen.size() == 19, "Every minigame can be launched")
	print("MINIGAME ART: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)


