class_name Player
extends CharacterBody2D

@export var speed := 200
@onready var sprite = $AnimatedSprite2D
@onready var gun = $GunPivot/Gun
@onready var bullet_scene = preload("res://Bullet/bullet.tscn")
@onready var ghost_scene = preload("res://Ghost/ghost.tscn")
@onready var dash_bar = $HUD/DashBar
@onready var respawn_label = $HUD/RespawnLabel
@export var acceleration := 0.4
@export var friction := 0.2
@export var dash_speed := 600.0
@export var dash_duration := 0.2
@export var dash_cooldown := 2.0
@onready var world: World = get_parent()

@onready var health_display = $HealthDisplay
const HEART_SOURCE_ID = 0
const FULL_HEART_COORDS = Vector2i(15, 7)
const EMPTY_HEART_COORDS = Vector2i(15, 6)
const MAX_HEALTH = 3
var is_invincible := false
var is_locked := false

@onready var sfx_node = $AudioStreamPlayer2D
@onready var dash_sound = preload("res://assets/172206__fins__teleport.wav")
@onready var damage_sound = preload("res://assets/playerhit.mp3")

var is_dashing := false
var can_dash := true
var health = MAX_HEALTH

func _enter_tree() -> void:
	set_multiplayer_authority(int(str(name)))

func _ready() -> void:
	if !is_multiplayer_authority():
		sprite.modulate = Color.MAROON
		$Camera2D.enabled = false
		$HUD.visible = false
	else:
		$Camera2D.enabled = true
		$HUD.visible = true
		dash_bar.max_value = dash_cooldown
		dash_bar.value = dash_cooldown
	
	update_health_display(health)
	start_spawn_protection()
	gun.bullet_fired.connect(_on_gun_bullet_fired)
	

func _process(delta):
	if !is_multiplayer_authority() or is_locked: 
		return
	if not can_dash:
		dash_bar.value += delta
	else:
		dash_bar.value = dash_bar.max_value

func _physics_process(delta):
	if !is_multiplayer_authority():
		return
		
	if is_locked:
		velocity = velocity.lerp(Vector2.ZERO, friction * delta * 60)
		move_and_slide()
		return
		
	if is_dashing:
		move_and_slide()
		return
	
	var mouse_pos = get_global_mouse_position()
	$GunPivot.look_at(mouse_pos)
	if mouse_pos.x < global_position.x:
		gun.get_node("GunSprite").flip_v = true
	else:
		gun.get_node("GunSprite").flip_v = false
	
	
	var direction = Vector2.ZERO

	#mvmt keys
	if Input.is_action_pressed("right"):
		direction.x += 1
		sprite.flip_h = false
	if Input.is_action_pressed("left"):
		direction.x -= 1
		sprite.flip_h = true
	if Input.is_action_pressed("down"):
		direction.y += 1
	if Input.is_action_pressed("up"):
		direction.y -= 1
	if Input.is_action_just_pressed("dash") and can_dash:
		start_dash()
		
	direction = direction.normalized()
	if direction != Vector2.ZERO:
		var target_velocity = direction * speed
		velocity = velocity.lerp(target_velocity, acceleration * delta * 60)
	else:
		velocity = velocity.lerp(Vector2.ZERO, friction * delta * 60)
	
	if Input.is_action_pressed("shoot"):
		gun.shoot.rpc(multiplayer.get_unique_id())
	
	move_and_slide()

	if !is_locked:
		if velocity.length() > 0.3:
			sprite.play("moving")
		else:
			sprite.play("idle")

func start_dash():
	can_dash = false
	is_dashing = true
	play_sfx(dash_sound, -12)
	dash_bar.value = 0
	# get direction of the mouse
	var mouse_pos = get_global_mouse_position()
	var dash_direction = (mouse_pos - global_position).normalized()

	velocity = dash_direction * dash_speed

	_spawn_ghost_trail()
	await get_tree().create_timer(dash_duration).timeout
	is_dashing = false
	await get_tree().create_timer(dash_cooldown).timeout
	can_dash = true

func _spawn_ghost_trail():
	while is_dashing:
		add_ghost()
		await get_tree().create_timer(0.03).timeout

func add_ghost():
	var ghost = ghost_scene.instantiate()

	ghost.global_transform = global_transform
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.flip_h = sprite.flip_h

	get_parent().add_child(ghost)

func respawn():
	health = MAX_HEALTH
	update_health_display.rpc(health)
	global_position = world.get_random_spawnpoint()
	sprite.play("idle")
	start_spawn_protection()
	
func start_spawn_protection():
	is_invincible = true
	var blink_tween = create_tween().set_loops(5)
	blink_tween.tween_property(sprite, "modulate:a", 0.0, 0.1)
	blink_tween.tween_property(sprite, "modulate:a", 1.0, 0.1)
	await get_tree().create_timer(1.0).timeout
	is_invincible = false
	sprite.modulate.a = 1.0

@rpc("any_peer", "call_local", "reliable")
func take_damage(amount, attacker_id):
	if not is_multiplayer_authority() and not multiplayer.is_server():
		return
	
	if is_invincible:
		return
		
	health -= amount
	play_sfx(damage_sound)
	update_health_display.rpc(health)
	if health <= 0:
		world.add_score.rpc(attacker_id)
		sprite.play("dead")
		await lock_player(3);
		respawn()
		
func lock_player(duration: float = 3.0):
	is_locked = true
	velocity = Vector2.ZERO
	if is_multiplayer_authority():
		respawn_label.visible = true
		var time_left = duration
		while time_left > 0:
			respawn_label.text = "Respawning in: " + str(int(time_left))
			await get_tree().create_timer(1.0).timeout
			time_left -= 1 
		respawn_label.visible = false
	is_locked = false

func _on_gun_bullet_fired(spawn_transform, shooter_id):
	var bullet = bullet_scene.instantiate()
	bullet.shooter_id = shooter_id
	bullet.global_transform = spawn_transform
	get_parent().add_child(bullet)

@rpc("any_peer", "call_local", "reliable")
func update_health_display(current_health: int):
	health_display.clear()
	for i in range(MAX_HEALTH):
		var atlas_coords = FULL_HEART_COORDS if i < current_health else EMPTY_HEART_COORDS
		health_display.set_cell(0, Vector2i(i, 0), HEART_SOURCE_ID, atlas_coords)
		
func update_local_score_ui(new_score: int):
	if is_multiplayer_authority():
		$HUD/ScoreLabel.text = "Score: " + str(new_score)
	
func play_sfx(sound: AudioStream, volume_offset: float = 0.0):
	sfx_node.stream = sound
	sfx_node.volume_db = volume_offset 
	sfx_node.pitch_scale = randf_range(0.9, 1.1)
	sfx_node.play()
