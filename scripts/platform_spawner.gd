
extends Node

@export var RandPlatform: Array[PackedScene]
@export var spawn_distance: float = 600.0

@onready var marker: Marker2D = $Marker2D


func _ready() -> void:
	pass


func _on_timer_timeout() -> void:
	# Make sure there are platforms available to spawn.
	if RandPlatform.is_empty():
		return

	# Pick a random platform.
	var random_platform: PackedScene = RandPlatform.pick_random()

	# Create an instance of the selected platform.
	var random_platform_instance: Node2D = random_platform.instantiate() as Node2D

	if random_platform_instance == null:
		return

	# Add the platform to the scene.
	add_child(random_platform_instance)

	# Place the platform at the marker's global position.
	random_platform_instance.global_position = marker.global_position

	# Move the marker forward for the next platform.
	marker.global_position.x += spawn_distance
