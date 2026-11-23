extends Node3D
## Camera controller must be a child of a [GameScene] to properly work [br]
## Calls [method get_parent] to get GameScene instead of group call, but we can swap later

@onready var camera: Camera3D = $Camera3D;
var state_manager: StateManager;
var game_scene: GameScene
@export var START_POS: Vector3 = Vector3(-50,50, 0);

@export var speed_multiplier: float = 1.5;
@export_category("Camera movement")
@export var camera_speed: float = 6.0
@export var test: bool = false;
# =========================
# Edge scrolling settings
# =========================
@export_category("Edge scrolling")
@export var edge_scroll_margin: float = 20.0
@export var edge_scroll_speed: float = 15.0  # reserved if you want separate edge weighting later

var wasd_enabled: bool = false;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	state_manager = get_parent().get_node("StateManager")
	game_scene = (get_parent() as GameScene);
	camera.position = START_POS
	if(test):
		camera.look_at(position);




# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if(state_manager.is_in_menu()):
		return;
	var movement : Vector3 = Vector3.ZERO
	# Edge scrolling
	var mouse_pos : Vector2 = get_viewport().get_mouse_position()

	var viewport_size: Vector2i  = get_viewport().size
	#if Input.is_action_pressed("shift"):
		#speed_multiplier = 2.0

	if (wasd_enabled):
		# Keyboard movement
		if Input.is_action_pressed("camera_right"):
			movement.z += 1
		if Input.is_action_pressed("camera_left"):
			movement.z -= 1
		if Input.is_action_pressed("camera_up"):
			movement.x += 1
		if Input.is_action_pressed("camera_down"):
			movement.x -= 1


	if mouse_pos.x < edge_scroll_margin:
		movement.z -= 1
	elif mouse_pos.x > viewport_size.x - edge_scroll_margin:
		movement.z += 1
	if mouse_pos.y < edge_scroll_margin:
		movement.x += 1
	elif mouse_pos.y > viewport_size.y - edge_scroll_margin:
		movement.x -= 1

	# Move root in camera's yaw frame
	if movement.length() > 0.0:
		movement = movement.normalized();
		position += movement * camera_speed * speed_multiplier * delta
		position.x = clampf(position.x,0,game_scene.MAP_SIZE.x)
		position.z = clampf(position.z,0,game_scene.MAP_SIZE.y);
