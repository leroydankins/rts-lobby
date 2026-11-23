extends AudioStreamPlayer
const mouse_db: int = -6;
const click_db: int = 0;
@export
var mouse_over_audio: AudioStream
@export
var click_audio: AudioStream
@onready var parent: BaseButton = get_parent();

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var _n: int
	if(!parent):
		print("didnt")
		return;
	_n = parent.mouse_entered.connect(on_mouse_entered)
	_n = parent.pressed.connect(on_button_pressed)
	pass # Replace with function body.

func on_mouse_entered()->void:
	#stream = mouse_over_audio;
	#volume_db = mouse_db;
	#if(playing):
	#	stop();
	#play();
	pass;

func on_button_pressed()->void:
	stream = click_audio;
	volume_db = click_db;
	if(playing):
		stop();
	play();
	pass;
