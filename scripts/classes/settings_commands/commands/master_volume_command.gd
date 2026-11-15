class_name MasterVolumeCommand
extends SettingsCommand

var master_volume: int;
var previous_volume: int;

func _init(p_volume: int) -> void:
	if(p_volume < 0): p_volume = 0;
	elif(p_volume > 100): p_volume = 100;
	master_volume = p_volume;

func _execute() ->void:
	previous_volume = UserConfig.master_volume;
	UserConfig.master_volume = master_volume;

func _save() ->void:
	UserConfig.config.set_value("audio","master_volume",master_volume);

func _undo() ->void:
	UserConfig.master_volume = previous_volume;
