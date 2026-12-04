class_name AxeAction
extends Node2D
var service: InventoryService
var timer := 0.0
var cooldown := 0.0
var seen := 0
var direction := Vector2.RIGHT
var held: Sprite2D
var punching := false
var fist := Vector2.ZERO

func _ready() -> void:
	held = Sprite2D.new()
	held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held.visible = false
	add_child(held)
	z_index = 5

func local_control() -> bool:
	return not NetworkSession.online or service.network_id == NetworkSession.local_id

func _unhandled_input(event: InputEvent) -> void:
	try_strike(event)

func try_strike(event: InputEvent, near_only := false) -> bool:
	if not local_control(): return false
	var tapped: bool = event is InputEventScreenTouch and event.pressed
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if not tapped and not clicked: return false
	if not service.can_handle_items() or service.player.inventory_open or service.player.fishing_active or get_viewport().gui_is_dragging(): return false
	var slot: int = service.hud.selected
	if slot < 0 or slot >= service.local_slots.size(): return false
	var item: StringName = service.local_slots[slot].get("id",&"")
	if not IslandFoliage.strike_item_allowed(item): return false
	if (service.player.is_overboard and not service.player.on_land) or service.player.access_motion != &"": return false
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	direction = service.player.idle_sprite.facing_direction(movement)
	var forest: IslandFoliage = service.get_parent().foliage
	if near_only or item in [&"fishing_rod",&"spyglass"]:
		if not service.player.on_land or forest.target_in_front(service.player.global_position,direction).is_empty(): return false
	get_viewport().set_input_as_handled()
	if cooldown > 0: return true
	var point: Vector2 = service.player.global_position + direction * IslandFoliage.REACH
	service.player.chop_item = item
	start_swing()
	cooldown = IslandFoliage.COOLDOWN
	if NetworkSession.online:
		NetworkSession.command("chop",{"point":point,"direction":direction,"index":slot})
	else: forest.chop(service,point,slot,direction)
	return true

func start_swing() -> void:
	var item: StringName = service.player.chop_item
	punching = item == &""
	held.texture = null if punching else PixelItemIcons.get_icon(item)
	if held.texture: held.scale = Vector2.ONE*30.0/maxf(held.texture.get_width(),held.texture.get_height())
	timer = 0.48
	service.player.chop_visual = 0.48
	service.player.chop_direction = direction
	service.get_parent().foliage.sound("axe_swing",service.player.global_position)

func _process(delta: float) -> void:
	cooldown = maxf(0,cooldown-delta)
	var serial: int = service.player.chop_serial
	if serial != seen:
		seen = serial
		if not local_control():
			direction = service.player.chop_direction
			start_swing()
	var was_active := timer>0
	timer = maxf(0,timer-delta)
	service.player.chop_visual = timer
	held.visible = not punching and timer > 0 and service.player.health > 0
	if timer<=0:
		if was_active: queue_redraw()
		return
	var t := 1.0-timer/0.48
	if punching:
		# A directional jab extends then retracts; the body uses the same facing.
		fist = Vector2(0,-14)+direction*(8.0+19.0*sin(PI*clampf(t/0.75,0,1)))
	else:
		var arc := lerpf(-1.5,1.0,smoothstep(0.08,0.8,t))
		var angle := direction.angle()+arc
		held.position = Vector2(0,-13)+Vector2.from_angle(angle)*19.0
		held.rotation = angle+PI/4
	z_index = -1 if direction.y < -0.6 else 5
	queue_redraw()

func _draw() -> void:
	if timer <= 0 or service.player.health<=0: return
	if punching:
		var hand := fist.round()
		draw_line(Vector2(0,-14),hand,Color("775943"),5)
		draw_rect(Rect2(hand-Vector2(4,4),Vector2(8,8)),Color("5c4034"))
		draw_rect(Rect2(hand-Vector2(3,3),Vector2(6,5)),Color("dfaa77"))
		draw_rect(Rect2(hand-Vector2(2,3),Vector2(4,2)),Color("f0c490"))
		return
	var hand := held.position+Vector2(-3,3).rotated(held.rotation)
	draw_line(Vector2(0,-14),hand,Color("775943"),5)
	draw_circle(hand,2.5,Color("dfaa77"))
	if timer > 0.13 and timer < 0.29:
		draw_arc(Vector2(0,-13),25,direction.angle()-0.6,direction.angle()+0.6,8,Color(1,0.9,0.65,0.35),2)
