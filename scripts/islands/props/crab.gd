class_name IslandCrab
extends CharacterBody2D

## A beach crab for Crab Cove. It wanders on its own and scuttles away from
## `threat` (the player) when they come close, which is what lets you herd it.
## Uses the shared crab pack for idle, scuttle and panic animations.

@export var wander_speed: float = 35.0
@export var flee_speed: float = 125.0
## The crab starts running when the player is closer than this.
@export var flee_radius: float = 120.0
@export var color: Color = Color8(214, 86, 52)

var threat: Node2D
var penned: bool = false

var _wander_direction: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# Crabs live on layer 2 so they never block the player; they still bump
	# into the island's edge (layer 1).
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	add_child(shape)
	_time = randf() * 10.0


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if penned:
		velocity = Vector2.ZERO
		return

	var away := Vector2.ZERO
	if is_instance_valid(threat):
		away = global_position - threat.global_position

	if away != Vector2.ZERO and away.length() < flee_radius:
		# Run away, zig-zagging sideways like a crab. Closer = faster.
		var urgency := 1.0 - away.length() / flee_radius * 0.5
		var direction := away.normalized().rotated(sin(_time * 7.0) * 0.45)
		velocity = direction * flee_speed * urgency
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(0.8, 2.2)
			_wander_direction = Vector2.ZERO if randf() < 0.35 else Vector2.from_angle(randf() * TAU)
		velocity = _wander_direction * wander_speed

	move_and_slide()
	# Pinned against the shore: slip sideways instead of sticking forever.
	if is_on_wall() and velocity.length() > 0.0:
		var normal := get_wall_normal()
		velocity = normal.orthogonal() * signf(normal.orthogonal().dot(velocity) + 0.01) * flee_speed * 0.6
		move_and_slide()


func _draw() -> void:
	var state := "idle"
	var frames := 2
	if not penned and velocity.length() > 1:
		state = "panic" if is_instance_valid(threat) and global_position.distance_to(threat.global_position) < flee_radius else "scuttle"
		frames = 4
	var variant: String = ["pink", "coral", "blue"][get_index() % 3]
	MinigameArt.draw(self, "crab_cove_island/2_crabs/crab_%s_%s_%df_26x22.png" % [variant,state,frames], Vector2(-16.25,-13.75), 1.25, frames, int(_time * 10))
