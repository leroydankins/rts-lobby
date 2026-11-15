class_name ToggleSFXCommand
extends SettingsCommand

var toggled_on: bool = true;

func _init(p_toggled_on: bool) -> void:
	toggled_on = p_toggled_on;

func _execute() ->void:
	UserConfig.music_enabled = toggled_on;

func _save() ->void:
	UserConfig.config.set_value("audio","sound_fx_enabled",toggled_on)

func _undo() ->void:
	UserConfig.music_enabled = !toggled_on;
