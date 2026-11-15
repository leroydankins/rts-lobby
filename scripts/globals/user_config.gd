extends Node
signal data_set();
signal healthbar_updated(toggle_on: bool);
## "user://user_config.cfg" [br]
## Used in [method save_to_config] and called in _ready() to load and save the config file
const file_path: String = "user://user_config.cfg"
## private user config file reference initialized at start-up (but later delayed to login?) [br]
## Only accessed internally by user_config, settings are updated through the Node interface in the autoload [br]
## May actually be accessible by commands too in setting command pattern?
var config: ConfigFile = ConfigFile.new();


## Global settings managed here and saved in settings_file;
# Game settings
## Can later be changed to be just selected, all, or none
var show_healthbars: bool
# Audio settings
var music_enabled: bool
var sound_fx_enabled: bool
var master_volume: int = 50;

var command_arr: Array[SettingsCommand];

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var err: Error = config.load(file_path);
	if err != OK:
		# Initialize standard settings (default settings area already in the variables
		initialize_config();
		err = config.save(file_path);
		if (!err):
			print("ruh_roh scoobs, couldnt save the initial config file! nothing will get saved")
		return;
	print("loaded!")
	show_healthbars = config.get_value("game", "show_healthbars", show_healthbars);
	music_enabled = config.get_value("audio","music_enabled", music_enabled);
	print("the music enabled bool is set to ", music_enabled)
	sound_fx_enabled = config.get_value("audio", "sound_fx_enabled", sound_fx_enabled);
	master_volume = config.get_value("audio", "master_volume", master_volume);


## Initializes the current settings (in bulk) to the config file at [member file_path] [br]
## Does not save it
func initialize_config()->void:
	print("init config is getting written and fucking verything up")
	# UI settings
	config.set_value("ui", "show_healthbars", show_healthbars);
	# Audio settings
	config.set_value("audio", "music_enabled", music_enabled);
	config.set_value("audio", "sound_fx_enabled", sound_fx_enabled);
	config.set_value("audio", "master_volume", master_volume);

func take_cmd(command: SettingsCommand) ->void:
	command_arr.append(command);
	command._execute()

func save_settings()->void:
	# Iterate forwards to maintain order of what was changed
	for i: int in command_arr.size():
		command_arr[i]._save();
	command_arr.clear();
	print("saving the file, music enabled is currently ", music_enabled);
	var _n : int = config.save(file_path);
	if (_n == Error.OK):
		print("successfully saved the config file")

func revert_settings()->void:
	# Iterate backwards to maintain order of what was changed
	for i: int in range(command_arr.size() -1, -1, -1):
		command_arr[i]._undo();
	command_arr.clear();

func default_settings()->void:
	master_volume = 50;
	sound_fx_enabled = true;
	music_enabled = true;
	show_healthbars = true;
	initialize_config();
