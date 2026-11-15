extends Node
var debug_mode: bool = false
var ignore_unit_team: bool = false;
## True means the camera bounds are enabled, false means the camera does not have in game bounds
var ignore_camera_limit: bool = false;


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("master_control"):
		if(!debug_mode):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE;
			debug_mode = true;
			ignore_unit_team = true;
			ignore_camera_limit = true;
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED;
			debug_mode = false;
			ignore_unit_team = false;
			ignore_camera_limit = false;
