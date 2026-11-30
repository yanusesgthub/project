extends Node2D

const player_start := Vector2(150, 485)
const cam_start := Vector2(576, 324)

var speed: float = 500.0 # Speed in pixels per second
var screen_size: Vector2

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	screen_size = get_window().size
	new_game()

func new_game():
	$player.position = player_start
	
	# Only set velocity if $player is a CharacterBody2D
	if "velocity" in $player:
		$player.velocity = Vector2.ZERO
		
	$Camera2D.position = cam_start
	# Note: Camera2D has no 'velocity' property, so that line was removed.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Camera2D.position.x += speed * delta
	$player.position.x += speed * delta
