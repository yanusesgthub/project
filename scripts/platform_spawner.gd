extends Node

@export var spawn_distance: float = 600.0
@onready var marker: Marker2D = $Marker2D
@onready var timer: Timer = $Timer
var spawned: Array[Node2D] = []
var next_x = 900.0
const TILE = preload("res://assets/images/tilemap/+unFZg.png")

func _ready():
	timer.stop()
	# Distance-based spawning keeps gaps consistent as speed increases.

func update_platforms(camera_x: float):
	while next_x < camera_x + 1400:
		_spawn_platform()
	for platform in spawned.duplicate():
		if platform.position.x < camera_x - 1800:
			spawned.erase(platform)
			platform.queue_free()

func _spawn_platform():
	var width = randi_range(4, 7) * 48
	var y = [185, 270, 378, 463].pick_random()
	marker.position = Vector2(next_x, y)
	var platform = StaticBody2D.new()
	add_child(platform)
	platform.position = marker.position
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width, 24)
	collision.shape = shape
	collision.position = Vector2(width / 2.0, 0)
	platform.add_child(collision)
	# Reuse the original tile atlas, with a solid collision rectangle.
	for i in range(int(width / 48.0)):
		var tile = Sprite2D.new()
		tile.texture = TILE
		tile.region_enabled = true
		tile.region_rect = Rect2(16, 240, 16, 16)
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tile.scale = Vector2(3, 1.5)
		tile.position = Vector2(i * 48 + 24, 0)
		platform.add_child(tile)
	spawned.append(platform)
	var main = get_parent()
	#if main.elapsed * 10 >= 350 and randf() < 0.55:
		#var spike_x = next_x + 48
		#main.spawn_spike(Vector2(spike_x, y - 36), false)
		#if randf() < 0.35:
			#main.spawn_spike(Vector2(next_x + width - 48, y + 36), true)
	#if main.elapsed * 10 >= 500 and randf() < 0.65:
		#main.spawn_enemy(Vector2(next_x + width / 2.0, y - 60), false, true)
	#elif main.elapsed * 10 >= 50 and randf() < (0.12 if main.elapsed * 10 < 350 else 0.22):
		#var top = randf() < 0.5
		#main.spawn_enemy(Vector2(next_x + width / 2.0, y + 60 if top else y - 60), top, false)
	next_x += width + randf_range(260, 460)
