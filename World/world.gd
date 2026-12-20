class_name World
extends Node

@onready var multiplayer_ui = $UI/Multiplayer
var scores = {}
const WIN_SCORE = 3

var peer = NodeTunnelPeer.new()

func _ready():
	multiplayer.multiplayer_peer = peer
	peer.connect_to_relay("relay.nodetunnel.io", 9998)
	
	await peer.relay_connected
	
	$UI/Multiplayer/GridContainer/OnlineID.text = peer.online_id
	$MultiplayerSpawner.spawn_function = add_player

func _on_host_pressed() -> void:
	peer.host()
	
	await peer.hosting
	DisplayServer.clipboard_set(peer.online_id) # online id that can be sent to friends
	
	multiplayer.peer_connected.connect(
		func(id):
			print(str(id) + " joined.")
			$MultiplayerSpawner.spawn(id)
	)
	$MultiplayerSpawner.spawn(multiplayer.get_unique_id())
	multiplayer_ui.hide()

func _on_join_pressed() -> void:
	peer.join($UI/Multiplayer/GridContainer/HostOnlineID.text)
	await peer.joined
	multiplayer_ui.hide()
	
func add_player(id) -> Player:
	var player = preload("res://Player/player.tscn").instantiate()
	player.name = str(id)
	var spawn_index = get_child_count() % $Level/Spawnpoints.get_child_count()
	player.global_position = $Level/Spawnpoints.get_child(spawn_index).global_position
	return player

func get_random_spawnpoint():
	return $Level/Spawnpoints.get_children().pick_random().global_position
	

@rpc("any_peer", "call_local", "reliable")
func add_score(attacker_id):
	if not multiplayer.is_server():
		return
	
	if not scores.has(attacker_id):
		scores[attacker_id] = 0
	scores[attacker_id] += 1
	
	update_scoreboard_ui.rpc(scores)
	if scores[attacker_id] >= WIN_SCORE:
		end_game.rpc(attacker_id)
		
@rpc("any_peer", "call_local", "reliable")
func update_scoreboard_ui(all_scores):
	var my_id = multiplayer.get_unique_id()
	var my_player = get_node_or_null(str(my_id))
	if my_player:
		my_player.update_local_score_ui(all_scores.get(my_id, 0))

@rpc("any_peer", "call_local", "reliable")
func end_game(winner_id: int):
	get_tree().paused = true
	var my_id = multiplayer.get_unique_id()
	var my_player = get_node_or_null(str(my_id))

	if my_player:
		var hud = my_player.get_node("HUD")
		var win_panel = hud.get_node("VictoryPanel")
		var win_label = win_panel.get_node("EndGameLabel") 
		win_panel.visible = true
		if winner_id == my_id:
			win_label.text = "VICTORY!"
			win_label.modulate = Color.GREEN
