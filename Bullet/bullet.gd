extends Area2D

var SPEED = 1200
var shooter_id: int

func _physics_process(delta: float) -> void:
	position += transform.x * SPEED * delta
	
func _on_body_entered(body):
	if not multiplayer.is_server():
		return
	if body is Player and body.name == str(shooter_id):
		return
	if body is Player:
		body.take_damage.rpc_id(body.get_multiplayer_authority(), 1, shooter_id)
		
	remove_bullet.rpc()
	
@rpc("call_local")
func remove_bullet():
	queue_free()
