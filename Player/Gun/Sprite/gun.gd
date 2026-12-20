extends Node2D

signal bullet_fired(spawn_transform, shooter_id)
@export var fire_rate := 0.4
@onready var sfx_shoot = $AudioStreamPlayer2D
var can_shoot := true

@onready var muzzle = $Marker2D

@rpc("any_peer", "call_local", "reliable")
func shoot(id):
	if not can_shoot:
		return
		
	sfx_shoot.pitch_scale = randf_range(1.7, 2)
	sfx_shoot.play()
	can_shoot = false
	bullet_fired.emit(muzzle.global_transform, id)

	await get_tree().create_timer(fire_rate).timeout
	can_shoot = true
