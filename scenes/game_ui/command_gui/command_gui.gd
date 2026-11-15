class_name CommandGUI
extends Control

signal command_pressed(cmd: Dictionary);

var game: GameScene
var player_data_manager: PlayerDataManager;
@onready var texture_rect: TextureRect = $TextureRect
@onready var button: Button = $Button
@onready var command_info_container: PanelContainer = $CommandInfoContainer
@onready var command_name: Label = $CommandInfoContainer/VBoxContainer/CommandName
@onready var cost_label: Label = $CommandInfoContainer/VBoxContainer/CostLabel
@onready var command_description: Label = $CommandInfoContainer/VBoxContainer/CommandDescription

@onready var hover_timer: Timer = $HoverTimer

@onready var hotkey_label: Label = $HotkeyContainer/HotkeyLabel
@onready var hotkey_container: PanelContainer = $HotkeyContainer

var cmd_dict: Dictionary = {};
## Mineral, gas
var cost: Array = [];
var has_data: bool = false;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var _null_var : int
	#may want to rework this to not have every single freaking node reference the game scene fuckin hell dude
	game = get_tree().get_first_node_in_group("game")
	if(game):
		player_data_manager = game.player_data_manager;
		_null_var = player_data_manager.mineral_updated.connect(on_mineral_updated);
		_null_var = player_data_manager.gas_updated.connect(on_gas_updated);
	_null_var = hover_timer.timeout.connect(on_hover_timeout);
	_null_var = mouse_entered.connect(on_mouse_enter);
	_null_var = mouse_exited.connect(on_mouse_exit);
	_null_var = button.pressed.connect(on_button);

	texture_rect.hide();
	button.disabled = true;
	hotkey_container.hide();
	command_info_container.hide();



#func _process(_delta: float) ->void:
	#if(!visible):
		#return;
	## Live updating to see if the player can afford cost of building
	## Perhaps move this to be a signal that it connects to? Player updateed signal?
	#if(!cost.is_empty()):
		#var local_dict: Dictionary = game.player_data_manager.player_dict[game.player_data_manager.local_id];
		#var resources: Array = [local_dict[PlayerDataManager.MINERAL_KEY], local_dict[PlayerDataManager.GAS_KEY]];
		#if (cost[0] > resources[0] || cost[1] > resources[1]):
			#button.disabled = true;
		#else:
			#button.disabled = false;

func update_data(p_cmd_dict: Dictionary) -> void:
	var local_id: int = player_data_manager.local_id
	var cmd_desc: String
	var cmd_name: String
	var player_data: PlayerData = player_data_manager.player_data_dict[local_id]
	var player_minerals: int = player_data.mineral
	var player_gas: int = player_data.gas
	cmd_dict = p_cmd_dict
	cmd_desc = cmd_dict["description"];
	cmd_name = cmd_dict["name"];
	has_data = true;
	if cmd_dict.has("sprite_path"):
		var texture: Texture2D = load(cmd_dict["sprite_path"]);
		texture_rect.texture = texture;
		texture_rect.show();
	if(cmd_dict.has("hotkey")):
		hotkey_label.text = "[%s]" % cmd_dict["hotkey"];
		hotkey_container.show();
	if(cmd_dict.has("cost")):
		cost = cmd_dict["cost"];
		cost_label.text = "Cost: %s Minerals, %s Gas" % [cost[0],cost[1]]
		cost_label.show();
		if (cost[0] > player_minerals || cost[1] > player_gas):
			button.disabled = true;
		else:
			button.disabled = false;
	else:
		cost = [];
		cost_label.hide();
		button.disabled = false;
	command_name.text = cmd_name;
	command_description.text = cmd_desc;


func clear_data() -> void:
	has_data = false;
	cmd_dict = {};
	cost = [];
	hotkey_container.hide();
	hotkey_label.text = "";
	command_info_container.hide();
	cost_label.text = "";
	cost_label.hide();
	command_description.text = "";
	command_name.text = "";
	button.disabled = true;
	texture_rect.hide();

func _input(event: InputEvent) -> void:
	if(button.disabled == true):
		return;
	if (cmd_dict.is_empty() || !cmd_dict.has("hotkey")):
		return;
	if(event.is_action_pressed(cmd_dict["hotkey"])):
		command_pressed.emit(cmd_dict);
		get_viewport().set_input_as_handled();
		return;

func on_hover_timeout() ->void:
	if(!has_data):
		return;
	command_info_container.show();


func on_mouse_enter() ->void:
	hover_timer.start();

func on_mouse_exit() ->void:
	hover_timer.stop();
	command_info_container.hide();

func on_button() -> void:
	if (cmd_dict.is_empty()):
		return;
	command_pressed.emit(cmd_dict);

func on_data_updated(player_id: int, player_dict: Dictionary) ->void:
	# only update CommandGUI if it is local player's data
	if (player_id != player_data_manager.local_id):
		return;
	if(!cost.is_empty()):
		var player_minerals: int = player_dict[PlayerDataManager.MINERAL_KEY]
		var player_gas: int = player_dict[PlayerDataManager.GAS_KEY]
		if (cost[0] > player_minerals || cost[1] > player_gas):
			button.disabled = true;
		else:
			button.disabled = false;
## We dont actually need to grab the gas from the signal;
func on_mineral_updated(player_id: int, _mineral: int) ->void:
	var player: PlayerData = player_data_manager.player_data_dict[player_id];
	# only update CommandGUI if it is local player's data
	if (player_id != player_data_manager.local_id):
		return;
	if(!cost.is_empty()):
		if (cost[0] > player.mineral || cost[1] > player.gas):
			button.disabled = true;
		else:
			button.disabled = false;
## We dont actually need to grab the gas from the signal
func on_gas_updated(player_id: int, _gas: int) ->void:
	var player: PlayerData = player_data_manager.player_data_dict[player_id];
	# only update CommandGUI if it is local player's data
	if (player_id != player_data_manager.local_id):
		return;
	if(!cost.is_empty()):
		if (cost[0] > player.mineral || cost[1] > player.gas):
			button.disabled = true;
		else:
			button.disabled = false;
