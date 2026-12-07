extends Node2D

const player_start := Vector2(150, 555)
const cam_start := Vector2(576, 324)
const SPIKE = preload("res://assets/arcade/spike.png")
var spikes: Array[Sprite2D] = []
var spike_time = 3.0
const ENEMY = preload("res://assets/arcade/enemy.svg")
const BULLET = preload("res://assets/arcade/bullet.svg")
const GUNNER = preload("res://assets/arcade/player.svg")
const HOSTILE = preload("res://assets/arcade/platform.svg")
var enemy_bullets: Array[Sprite2D] = []
var rails: Array[StaticBody2D] = []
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
var slime_textures = []
var shooter_textures = []
var targets: Array[Sprite2D] = []
var bullets: Array[Sprite2D] = []
var audio: AudioStreamPlayer
var sounds = {}
var hud: Label
var message: Label
@onready var player = $player
@onready var camera = $Camera2D

func _ready():
	player.position = player_start
	previous_player_position = player.position
	for i in range(6):
		slime_textures.append(load("res://assets/arcade/slime_%d.png" % i))
		shooter_textures.append(load("res://assets/arcade/shooter_%d.png" % i))
	make_rails()
	$PlatformSpawner.update_platforms(camera.position.x)
	camera.position = cam_start
	player.flipped.connect(func(): sound("flip"))
	player.damaged.connect(func(): sound("hit"))
	if FileAccess.file_exists("user://highscore.txt"):
		var file = FileAccess.open("user://highscore.txt", FileAccess.READ)
		if file != null:
			best = int(file.get_as_text())
	audio = AudioStreamPlayer.new()
	add_child(audio)
	sounds["shoot"] = tone(740, 0.07, 0.16)
	sounds["flip"] = tone(390, 0.12, 0.18)
	sounds["hit"] = tone(100, 0.22, 0.35)
	sounds["kill"] = tone(950, 0.12, 0.2)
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
	message.text = "G-DASH ARCADE\nENTER to start | SPACE to flip | F to shoot | R to reload\nESC to pause | Spikes at 350 | Armed enemies at 500"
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
		state = "paused" if state == "playing" else "playing"
		player.active = state == "playing"
		$PlatformSpawner/Timer.paused = not player.active
		message.text = "PAUSED\nESC to resume"
		message.visible = not player.active

func _physics_process(delta):
	if state != "playing":
		return
	elapsed += delta
	speed = minf(1050, 330 + elapsed * 12)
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
	# Camera keeps moving even if the player hits the side of a platform.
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
		reload_time = maxf(0, reload_time - delta)
		if reload_time == 0:
			ammo = 15
	if Input.is_physical_key_pressed(KEY_F) and cooldown <= 0 and reload_time == 0 and ammo > 0:
		ammo -= 1
		var shot = make_sprite(BULLET, player.position + Vector2(50, 0), 3)
		bullets.append(shot)
		cooldown = 0.23
		sound("shoot")
		if ammo == 0:
			start_reload()
	spawn_left -= delta
	if spawn_left <= 0:
		var top = randf() < 0.5
		spawn_enemy(Vector2(camera.position.x + 690, 93 if top else 555), top, false)
		spawn_left = maxf(1.2, 4.0 - elapsed * 0.045)
	for shot in bullets.duplicate():
		shot.position.x += (speed + 850) * delta
		if shot.position.x > camera.position.x + 750:
			bullets.erase(shot)
			shot.queue_free()
			continue
		for target in targets.duplicate():
			if absf(shot.position.x - target.position.x) < float(target.get_meta("hit_x")) and absf(shot.position.y - target.position.y) < float(target.get_meta("hit_y")):
				targets.erase(target)
				target.queue_free()
				bullets.erase(shot)
				shot.queue_free()
				kills += 1
				sound("kill")
				break
	for target in targets.duplicate():
		var gravity = player.gravity_direction
		var distance_y = (target.position.y - player.position.y) * gravity
		var old_distance_y = (target.position.y - previous_player_position.y) * gravity
		var hit_x = float(target.get_meta("hit_x")) + 12
		var hit_y = float(target.get_meta("hit_y")) + 15
		var close_x = absf(target.position.x - player.position.x) < hit_x
		var armed = target.get_meta("armed", false)
		# Stomp only when moving toward the slime from its exposed side.
		if not armed and close_x and old_distance_y >= hit_y and distance_y <= hit_y and distance_y >= 0 and (player.position.y - previous_player_position.y) * gravity > 0:
			player.velocity.y = -gravity * 850
			kills += 1
			sound("kill")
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
		if armed and target.position.x < camera.position.x + 570 and target.position.x > player.position.x + 120:
			var delay = float(target.get_meta("delay")) - delta
			if delay <= 0:
				var shot = make_sprite(HOSTILE, target.position - Vector2(50, 0), 3)
				shot.set_meta("direction", (player.position - shot.position).normalized())
				enemy_bullets.append(shot)
				delay = 1.4
			target.set_meta("delay", delay)
	for shot in enemy_bullets.duplicate():
		shot.position += shot.get_meta("direction") * 480 * delta
		if absf(shot.position.x - player.position.x) < 48 and absf(shot.position.y - player.position.y) < 45:
			player.take_damage()
			enemy_bullets.erase(shot)
			shot.queue_free()
		elif absf(shot.position.x - camera.position.x) > 1000 or shot.position.y < 0 or shot.position.y > 648:
			enemy_bullets.erase(shot)
			shot.queue_free()
	previous_player_position = player.position
	update_hud()
	if player.lives <= 0:
		end_game()
	queue_redraw()

func spawn_spike(pos: Vector2, top: bool):
	var spike = make_sprite(SPIKE, pos, 3)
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
	var texture = shooter_textures.pick_random() if armed else slime_textures.pick_random()
	var size = 3.0 if armed else 2.0
	# Keep smaller slimes resting on the same surface.
	if not armed:
		pos.y += -15 if top else 15
	var target = make_sprite(texture, pos, size)
	target.set_meta("hit_x", 48.0 if armed else 29.0)
	target.set_meta("hit_y", 50.0 if armed else 30.0)
	target.set_meta("armed", armed)
	target.flip_v = top
	target.set_meta("delay", 0.8)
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
	best = maxi(best, int(elapsed * 10))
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

func tone(hz: float, duration: float, volume: float) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data = PackedByteArray()
	var count = int(duration * wav.mix_rate)
	data.resize(count * 2)
	for i in range(count):
		var t = float(i) / wav.mix_rate
		var sample = sin(TAU * hz * t) * (1.0 - float(i) / count) * volume
		data.encode_s16(i * 2, int(sample * 32767))
	wav.data = data
	return wav

func sound(which: String):
	audio.stream = sounds[which]
	audio.play()
