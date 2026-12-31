extends Node

@export var player: CharacterBody2D
@export var run_time : float = 0.0
@export var total_run_time : float = 0.0

@export var max_enemies : int = 300

@export var enemy_scene : PackedScene
@export var enemy_frequency : float = 1.0

@onready var spawn_timer : Timer = $EnemyTimer

var started_spawning_bigger_elites = false
var started_spawning_faster_elites = false

var visible_offset: float = 50.0 # how far outside the camera to spawn enemies

enum EnemyClass {
	BASE,
	ELITE_BIG, 
	ELITE_FAST,
}
var enemy_spawn: Array[EnemyClass] = [ EnemyClass.BASE ]

func free_all_enemies() -> void:
	for child in get_children():
		if (child is CharacterBody2D):
			child.queue_free()

func _on_restart_game() -> void:
	free_all_enemies()

func _ready() -> void:
	EventBus.restart_game.connect(_on_restart_game)
	spawn_timer.wait_time = enemy_frequency
	spawn_timer.start()

func get_enemy_spawn_position() -> Vector2:
	var camera = get_viewport().get_camera_2d()

	var center_y = camera.get_target_position().y
	var height = get_viewport().get_visible_rect().size.y
	var camera_y_top = center_y - height/2
	var camera_y_bottom = center_y + height/2
	
	var center_x = camera.get_target_position().x
	var width = get_viewport().get_visible_rect().size.x
	var camera_x_left = center_x - width/2
	var camera_x_right = center_x + width/2
	# print("CAMERA COORDS\nTOP:" + str(camera_y_top) + "\nBOTTOM:" + str(camera_y_bottom) + "\nLEFT:" + str(camera_x_left) + "\nRIGHT:" + str(camera_x_right))

	"""
	Choose edge to spawn on
	 ----1----
	|         |
	4         2
	|         |
	 ----3----
	"""
	
	var edge = randi_range(1,4)
	# print(edge)
	var enemy_pos: Vector2
	match edge:
		1: # top (camera_y_top, range(camera_x_left, camera_x_right))
			enemy_pos = Vector2(randf_range(camera_x_left, camera_x_right), camera_y_top - visible_offset) 
		2: # right (range(camera_y_top, camera_y_bottom), camera_x_right)
			enemy_pos = Vector2(camera_x_right + visible_offset, randf_range(camera_y_top, camera_y_bottom),)
		3: # bottom (camera_y_bottom, range(camera_x_left, camera_x_right))
			enemy_pos = Vector2(randf_range(camera_x_left, camera_x_right), camera_y_bottom + visible_offset)
		4: # left (range(camera_y_top, camera_y_bottom), camera_x_left)
			enemy_pos = Vector2(camera_x_left - visible_offset, randf_range(camera_y_top, camera_y_bottom))
	return enemy_pos

func _on_enemy_timer_timeout() -> void:
	var enemy = enemy_scene.instantiate() as CharacterBody2D
	
	enemy_spawn.shuffle()
	enemy.spawn_enemy(enemy_spawn[0])

	enemy.global_position = get_enemy_spawn_position()
	add_child(enemy)

func _physics_process(delta):
	run_time += delta
	total_run_time += delta
	if run_time >= 30:
		run_time = 0
		enemy_frequency = enemy_frequency * 0.9
		spawn_timer.wait_time = enemy_frequency

	if (total_run_time >= 30 && !started_spawning_faster_elites):
		started_spawning_faster_elites = true

		# 75% chance spawn base, 25% chance spawn elite fast
		enemy_spawn = [EnemyClass.BASE, EnemyClass.BASE, EnemyClass.BASE, EnemyClass.ELITE_FAST] 
	
	if (total_run_time >= 60 && !started_spawning_bigger_elites):
		started_spawning_bigger_elites = true

		# 50% chance spawn base, 25% chance spawn elite fast, 25% chance spawn elite big
		enemy_spawn = [EnemyClass.BASE, EnemyClass.BASE, EnemyClass.ELITE_FAST, EnemyClass.ELITE_BIG] 

	var spawned_enemies = get_children().filter(func(child):
		return child is CharacterBody2D
	).size()
	
	if (spawned_enemies >= max_enemies && !spawn_timer.is_stopped()):
		spawn_timer.stop()
	
	if (spawned_enemies < max_enemies && spawn_timer.is_stopped()):
		spawn_timer.start()
