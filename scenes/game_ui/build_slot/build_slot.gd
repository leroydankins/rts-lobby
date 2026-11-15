class_name BuildSlot
extends Control

## Subscribers: [InputGUI] [br]
signal slot_pressed(slot: int);

@export var slot_num: int = 0;
@onready var button: Button = $MarginContainer/Button
@onready var texture_rect: TextureRect = $MarginContainer/TextureRect
@export var default_texture: Texture2D;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	button.pressed.connect(on_press);
	pass # Replace with function body.

func on_press() -> void:
	slot_pressed.emit(slot_num);

func update_texture(texture: Texture2D) -> void:
	button.disabled = false;
	texture_rect.texture = texture;

## Reverts back to pre-established texture. If no texture is loaded, goes blank.
func remove_texture() ->void:
	if(default_texture):
		texture_rect.texture = default_texture;
	else:
		texture_rect.texture = null;
	button.disabled = true;


func has_texture() -> bool:
	if texture_rect.texture != null:
		return true;
	else:
		return false;
