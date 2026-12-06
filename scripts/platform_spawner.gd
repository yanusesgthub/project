extends Node2D

var platform_scenes: Array[PackedScene] = [
	preload("res://scenes/diffplatforms/platform_a.tscn"),
	preload("res://scenes/diffplatforms/platform_b.tscn"),
	preload("res://scenes/diffplatforms/platform_c.tscn"),
	preload("res://scenes/diffplatforms/platform_d.tscn")
]

var next_spawn_x: float = 1280.0
var platform_width: float = 600.0 

func _process(_delta: float) -> void:
	if %player and %player.position.x + 1280 > next_spawn_x - 600:
		spawn_platform()

func spawn_platform() -> void:
	var random_scene = platform_scenes.pick_random()
	var platform_instance = random_scene.instantiate()
	
	platform_instance.position = Vector2(next_spawn_x, 500)
	add_child(platform_instance)
	
	next_spawn_x += platform_width
