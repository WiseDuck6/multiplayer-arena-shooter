extends CanvasLayer

@onready var label: Label = $Label

func _ready() -> void:
	visible = false

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_debug"):
		visible = !visible
		return

	if not visible:
		return

	label.text = get_debug_text(delta)

func get_debug_text(delta: float) -> String:
	var fps := Engine.get_frames_per_second()
	var frame_ms := delta * 1000.0
	var memory_mb := OS.get_static_memory_usage() / 1024.0 / 1024.0
	var tick_rate = Engine.get_physics_ticks_per_second()
	

	return "FPS: %d\nFrame time: %.2f ms\nMemory: %.2f MB\nPhysics FPS: %d\nTick rate: %.d\n" % [
		fps,
		frame_ms,
		memory_mb,
		Engine.physics_ticks_per_second,
		tick_rate
	]
	
