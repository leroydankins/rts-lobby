@tool
class_name HealthComponent
extends Node3D



const HEALTHBAR_RESOURCE_FILL: String = "uid://bskkp8d15ek8w";
const HEALTHBAR_RESOURCE_BG: String = "uid://13cokopx1lfh"
const GREEN_COLOR: Color = Color("58ff78cb");
const RED_COLOR: Color = Color("f01800cb")
const YELLOW_COLOR: Color = Color("#f1c232cb");
const HEALTH_COLORS: Array[Color] = [GREEN_COLOR, RED_COLOR, YELLOW_COLOR]
enum HealthColors
{
	GREEN,
	RED,
	YELLOW,
}
@onready var health_bar: ProgressBar = $SubViewport/Healthbar
@onready var hp_sprite: Sprite3D = $HPSprite
@onready var subview: SubViewport = $SubViewport

@export_category("Config Paramters")
## Only edit this in the engine! Directly edit subview.size in game, this is only for visualizing edits without making editable children!
@export var subview_size: Vector2i = Vector2i(96, 8):
	set(value):
		if(Engine.is_editor_hint()):
			if (value.x < 32):
				value.x = 32;
			if (value.y < 4):
				value.y = 4;
			set_health_size(value)
		subview_size = value;
@export_group("Pre-view color")
## Only edit this in the engine!
@export var default_color: HealthColors = 0 as HealthColors:
	set(value):
		if (Engine.is_editor_hint()):
			set_health_color(value);
		default_color = value;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if Engine.is_editor_hint():
		var view_texture: ViewportTexture = hp_sprite.texture;
		view_texture.viewport_path = "SubViewport";
		health_bar.add_theme_stylebox_override("background", ResourceLoader.load(HEALTHBAR_RESOURCE_BG,"Resource",ResourceLoader.CacheMode.CACHE_MODE_IGNORE))
		health_bar.add_theme_stylebox_override("fill", ResourceLoader.load(HEALTHBAR_RESOURCE_FILL,"Resource",ResourceLoader.CacheMode.CACHE_MODE_IGNORE))
	else:
		#TODO
		if(UserConfig.show_healthbars):
			visible = true;
		pass
	set_health_color(default_color)
	set_health_size(subview_size);

func set_health_color(color_int: int) ->void:
	var color_res: StyleBoxFlat = health_bar.get_theme_stylebox("fill",)
	color_res.bg_color = HEALTH_COLORS[color_int]

func set_health_size(size: Vector2i) ->void:
	var p_subview: SubViewport = $SubViewport
	p_subview.size = size;

func show_health() ->void:
	hp_sprite.set_deferred("visible", true);

## Does not check settings for show_healthbars setting
func hide_health() ->void:
	hp_sprite.set_deferred("visible", false);
