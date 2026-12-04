extends Node
var failures := 0
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	GameWindow.set_preference("pause_unfocused",false)
	VoyageState.reset()
	get_tree().change_scene_to_file("res://scenes/ship.tscn")
	await get_tree().scene_changed
	var player = get_tree().current_scene.player
	var sprite: CrewSprite=player.idle_sprite
	sprite.set_physics_process(false)
	var view := SubViewport.new()
	view.size=Vector2i(128,128)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	var anchor := Node2D.new()
	anchor.position=Vector2(64,90)
	view.add_child(anchor)
	sprite.reparent(anchor,false)
	player.chop_item=&""
	for direction in 4:
		sprite.facing=direction
		player.chop_direction=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP][direction]
		player.chop_visual=0
		sprite.refresh(0)
		await RenderingServer.frame_post_draw
		var idle := view.get_texture().get_image().get_data()
		for remaining in [0.48,0.01,0.0]:
			player.chop_visual=remaining
			sprite.refresh(0)
			await RenderingServer.frame_post_draw
			if view.get_texture().get_image().get_data()!=idle:
				failures+=1
				push_error("Punch start/recovery must exactly match original idle pixels: "+str(direction))
		player.chop_visual=0.25
		sprite.refresh(0)
		await RenderingServer.frame_post_draw
		if view.get_texture().get_image().get_data()==idle:
			failures+=1
			push_error("Punch must articulate the original arm")
		view.get_texture().get_image().save_png("res://.godot/original-punch-"+str(direction)+".png")
	print("PUNCH VISUAL: 16 checks, ",failures," failures")
	GameWindow.shutdown_audio()
	get_tree().quit(failures)
