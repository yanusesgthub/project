extends CharacterBody2D

@export var gravity_strength: float = 2200.0
@export var flip_boost: float = 500.0
var gravity_direction: int = 1
var run_speed: float = 0.0
var active = false
var lives = 3
var invincible = 0.0
signal flipped
signal damaged

func _ready():
	process_physics_priority = -1
	$CollisionShape2D.position = Vector2.ZERO
	$CollisionShape2D.shape = RectangleShape2D.new()
	$CollisionShape2D.shape.size = Vector2(24, 30)
	$AnimatedSprite2D.pause()

func _physics_process(delta: float) -> void:
	if not active:
		return
	invincible = maxf(0.0, invincible - delta)
	# Only flip when standing on a surface in the current gravity direction.
	if Input.is_physical_key_pressed(KEY_SPACE) and not space_held and is_on_floor():
		gravity_direction *= -1
		up_direction = Vector2(0, -gravity_direction)
		$AnimatedSprite2D.flip_v = gravity_direction == -1
		velocity.y = flip_boost * gravity_direction
		flipped.emit()
	space_held = Input.is_physical_key_pressed(KEY_SPACE)
	velocity.y += gravity_strength * gravity_direction * delta
	velocity.x = run_speed
	move_and_slide()
	if is_on_floor():
		$AnimatedSprite2D.play("run")
	else:
		$AnimatedSprite2D.pause()
	$AnimatedSprite2D.modulate.a = 0.4 if invincible > 0 and int(invincible * 12) % 2 == 0 else 1.0

var space_held = false

func take_damage():
	if invincible > 0 or lives <= 0:
		return
	lives -= 1
	invincible = 1.0
	damaged.emit()
