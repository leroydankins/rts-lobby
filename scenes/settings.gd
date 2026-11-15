class_name Settings
extends Control

signal close_settings;

@onready var close_button: TextureButton = $CloseButton

@onready var master_volume_slider: HSlider = $PanelContainer/VBoxContainer/TabContainer/Audio/VBoxContainer/HBoxContainer5/MasterVolumeSlider
@onready var music_toggle: CheckButton = $PanelContainer/VBoxContainer/TabContainer/Audio/VBoxContainer/HBoxContainer/MusicToggle
@onready var sfx_toggle: CheckButton = $PanelContainer/VBoxContainer/TabContainer/Audio/VBoxContainer/HBoxContainer4/SFXToggle
@onready var show_health_toggle: CheckButton = $PanelContainer/VBoxContainer/TabContainer/Game/VBoxContainer/HBoxContainer/ShowHealthToggle
@onready var save_button: Button = $SaveButton

func _ready() -> void:
	var _n: int = close_button.pressed.connect(Callable(on_close));
	_n = show_health_toggle.toggled.connect(Callable(on_health_toggle))
	_n = music_toggle.toggled.connect(Callable(on_music_toggle));
	_n = save_button.pressed.connect(on_save);
	_n = master_volume_slider.value_changed.connect(on_master_volume);
	# Sets the UI to match what the config file has
	music_toggle.set_pressed_no_signal(UserConfig.music_enabled);

func on_close()->void:
	close_settings.emit();

# Game
func on_health_toggle(toggled_on: bool)->void:
	var update_healthbar_cmd: ShowHealthCommand = ShowHealthCommand.new(toggled_on)
	UserConfig.take_cmd(update_healthbar_cmd);

# Audio
func on_music_toggle(toggled_on: bool)->void:
	#toggle music here
	var toggle_music_cmd: ToggleMusicCommand = ToggleMusicCommand.new(toggled_on)
	UserConfig.take_cmd(toggle_music_cmd);
	pass;

func on_sfx_toggle(toggled_on: bool)->void:
	var toggle_sfx_cmd: ToggleSFXCommand = ToggleSFXCommand.new(toggled_on);
	UserConfig.take_cmd(toggle_sfx_cmd);
	pass;

func on_master_volume(new_val: int)->void:
	var master_volume_cmd: MasterVolumeCommand = MasterVolumeCommand.new(new_val);
	UserConfig.take_cmd(master_volume_cmd)
	pass;

func on_save() ->void:
	UserConfig.save_settings();

func on_data_set()->void:
	print("we get called")
	music_toggle.button_pressed = UserConfig.music_enabled;
