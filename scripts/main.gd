extends Node2D

const player_start = Vector2(150, 555)
const cam_start = Vector2(576, 324)
const SPIKE = preload("res://assets/arcade/spike.png")
var spikes = []
var spike_time = 3.0
const ENEMY = preload("res://assets/arcade/enemy.svg")
const BULLET = preload("res://assets/arcade/bullet.svg")
var rails = []
var speed: float = 300.0
var elapsed = 0.0
var best = 0
var kills = 0
var state = "menu"
var spawn_left = 4.0
var cooldown = 0.0
var ammo = 15
var reload_time = 0.0
var previous_player_position = Vector2.ZERO
var shooter_textures = []
var targets = []
var bullets = []
var hud: Label
var message: Label
@onready var player = $player
@onready var camera = $Camera2D

func _ready():
	player.position = player_start
	previous_player_position = player.position
	for i in range(6):
		shooter_textures.append(load("res://assets/arcade/shooter_%d.png" % i))
	make_rails()
	$PlatformSpawner.update_platforms(camera.position.x)
	camera.position = cam_start
	if FileAccess.file_exists("user://highscore.txt"):
		var file = FileAccess.open("user://highscore.txt", FileAccess.READ)
		if file != null:
			best = int(file.get_as_text())
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 8)
	hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 8)
	layer.add_child(hud)
	message = Label.new()
	message.position = Vector2(176, 235)
	message.size = Vector2(800, 180)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 32)
	message.add_theme_color_override("font_outline_color", Color.BLACK)
	message.add_theme_constant_override("outline_size", 12)
	layer.add_child(message)
	message.text = "G-DASH ARCADE\nENTER to start | SPACE to flip | F to shoot | R to reload\nESC to pause | Spikes at 200 | Armed enemies at 500"
	update_hud()

func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ENTER and state == "menu":
		state = "playing"
		player.active = true
		message.hide()
	elif event.keycode == KEY_R and state == "over":
		get_tree().reload_current_scene()
	elif event.keycode == KEY_R and state == "playing":
		start_reload()
	elif event.keycode == KEY_ESCAPE and state in ["playing", "paused"]:
		if state == "playing":
			state = "paused"
		else:
			state = "playing"
		player.active = state == "playing"
		$PlatformSpawner/Timer.paused = not player.active
		message.text = "PAUSED\nESC to resume"
		message.visible = not player.active

func _physics_process(delta):
	if state != "playing":
		return
	elapsed += delta
	speed = 330 + elapsed * 12
	if speed > 1050:
		speed = 1050
	player.run_speed = speed
	spike_time -= delta
	if int(elapsed * 10) >= 200 and spike_time <= 0:
		var top_spike = randf() < 0.5
		spawn_spike(Vector2(camera.position.x + 780, 72 if top_spike else 576), top_spike)
		spike_time = randf_range(2.0, 3.6)
	for spike in spikes.duplicate():
		if spike.position.x < camera.position.x - 800:
			spikes.erase(spike)
			spike.queue_free()
		elif absf(spike.position.x - player.position.x) < 48 and absf(spike.position.y - player.position.y) < 48:
			player.take_damage()

	camera.position.x += speed * delta
	for rail in rails:
		rail.position.x = camera.position.x
	$PlatformSpawner.update_platforms(camera.position.x)
	if player.position.x < camera.position.x - 550:
		player.take_damage()
		player.position = Vector2(camera.position.x - 426, 555 if player.gravity_direction == 1 else 93)
		player.velocity = Vector2.ZERO
	cooldown -= delta
	if reload_time > 0:
		reload_time -= delta
		if reload_time <= 0:
			reload_time = 0
			ammo = 15
	if Input.is_physical_key_pressed(KEY_F) and cooldown <= 0 and reload_time == 0 and ammo > 0:
		ammo -= 1
		var shot = make_sprite(BULLET, player.position + Vector2(50, 0), 3)
		bullets.append(shot)
		cooldown = 0.23
		if ammo == 0:
			start_reload()
	spawn_left -= delta
	if spawn_left <= 0:
		var top = randf() < 0.5
		spawn_enemy(Vector2(camera.position.x + 690, 93 if top else 555), top, false)
		spawn_left = 4.0 - elapsed * 0.045
		if spawn_left < 1.2:
			spawn_left = 1.2

	for shot in bullets.duplicate():
		shot.position.x += (speed + 850) * delta

		for enemy in targets.duplicate():
			if abs(shot.position.x - enemy.position.x) < 40:
				if abs(shot.position.y - enemy.position.y) < 45:
					targets.erase(enemy)
					enemy.queue_free()
					bullets.erase(shot)
					shot.queue_free()
					kills += 1
					break
	for target in targets.duplicate():
		var gravity = player.gravity_direction
		var distance_y = (target.position.y - player.position.y) * gravity
		var old_distance_y = (target.position.y - previous_player_position.y) * gravity
		var armed = target.scale.x > 2.5
		var hit_x = 41.0
		var hit_y = 45.0
		if armed:
			hit_x += 60.0
			hit_y += 65.0
		
		var close_x = absf(target.position.x - player.position.x) < hit_x
		

		if not armed and close_x and old_distance_y >= hit_y and distance_y <= hit_y and distance_y >= 0 and (player.position.y - previous_player_position.y) * gravity > 0:
			player.velocity.y = -gravity * 850
			kills += 1
			targets.erase(target)
			target.queue_free()
			continue
		if close_x and absf(distance_y) < hit_y:
			player.take_damage()
			targets.erase(target)
			target.queue_free()
			continue
		if target.position.x < camera.position.x - 700:
			targets.erase(target)
			target.queue_free()
			continue
	previous_player_position = player.position
	update_hud()
	if player.lives <= 0:
		end_game()
	queue_redraw()

func spawn_spike(pos: Vector2, top: bool):
	var spike_size = 5.0
	if randf() < 0.65:
		spike_size = 3.0
	var spike = make_sprite(SPIKE, pos, spike_size)
	spike.flip_v = top
	spikes.append(spike)

func make_sprite(texture: Texture2D, pos: Vector2, size: float) -> Sprite2D:
	var sprite = Sprite2D.new()
	if texture == null:
		texture = ENEMY  
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(size, size)
	add_child(sprite)
	sprite.position = pos
	return sprite
	
func spawn_enemy(pos: Vector2, top: bool, armed: bool):
	var texture
	if armed:
		texture = shooter_textures.pick_random()
	else:
		texture = shooter_textures.pick_random()
	var size = 2.0
	if armed:
		size = 3.0

	if not armed:
		pos.y += -15 if top else 15
	var target = make_sprite(texture, pos, size)
	target.flip_v = top
	targets.append(target)

func make_rails():
	for y in [36.0, 612.0]:
		var rail = StaticBody2D.new()
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(4000, 24)
		collision.shape = shape
		rail.add_child(collision)
		add_child(rail)
		rail.position = Vector2(576, y)
		rails.append(rail)

func start_reload():
	if ammo < 15 and reload_time == 0:
		reload_time = 1.5

func update_hud():
	hud.text = "Score: %d    Lives: %d    Kills: %d    Best: %d" % [int(elapsed * 10), player.lives, kills, best]
	hud.text += "    Ammo: %d/15" % ammo
	if reload_time > 0:
		hud.text += "  RELOADING %.1fs" % reload_time
	if elapsed * 10 >= 500:
		hud.text += "    ARMED ENEMIES"
	elif elapsed * 10 >= 350:
		hud.text += "    PLATFORM SPIKES"

func end_game():
	state = "over"
	player.active = false
	$PlatformSpawner/Timer.stop()
	if int(elapsed * 10) > best:
		best = int(elapsed * 10)
	var file = FileAccess.open("user://highscore.txt", FileAccess.WRITE)
	if file != null:
		file.store_string(str(best))
	update_hud()
	message.text = "GAME OVER\nScore: %d | Best: %d\nR to restart" % [int(elapsed * 10), best]
	message.show()

func _draw():
	var x = camera.position.x if is_instance_valid(camera) else 576.0
	for y in [48.0, 600.0]:
		draw_rect(Rect2(x - 700, y - 5, 1400, 10), Color("243c50"))
		draw_line(Vector2(x - 700, y), Vector2(x + 700, y), Color("56e6df"), 3)
