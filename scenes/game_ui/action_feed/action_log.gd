class_name ActionLog
extends Resource

signal action_added(p_text: String);

var action_arr: PackedStringArray = [];

func add_message(p_message: String) ->void:
	action_arr.append(p_message);
	action_added.emit(p_message);
