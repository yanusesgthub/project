extends CharacterBody2D

@export var move_speed: float = 400.0
@export var gravity_strength: float = 1200.0

var gravity_direction: int = 1 # 1 = Normal (Down), -1 = Inverted (Up)

func _physics_process(delta: float) -> void:
	# 1. Check for input to flip gravity (only works when touching a floor or ceiling)
	if Input.is_action_just_pressed("switch_gravity") and (is_on_floor() or is_on_ceiling()):
		gravity_direction *= -1
		scale.y *= -1 # Flips the character sprite upside down
		
		# Update Godot's internal "up" direction so is_on_floor() and is_on_ceiling() stay accurate
		up_direction = Vector2(0, -gravity_direction)

	# 2. Auto-move forward constantly
	velocity.x = move_speed

	# 3. Apply custom directional gravity
	velocity.y += gravity_strength * gravity_direction * delta

	# 4. Execute movement and collisions
	move_and_slide()
