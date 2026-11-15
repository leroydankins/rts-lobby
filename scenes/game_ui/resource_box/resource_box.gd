class_name ResourceBox
extends Control
@onready var minerals_label: Label = $PanelContainer/MarginContainer/ResourceBox/MineralsLabel
@onready var gas_label: Label = $PanelContainer/MarginContainer/ResourceBox/GasLabel
@onready var supply_label: Label = $PanelContainer/MarginContainer/ResourceBox/SupplyLabel

var player_data_manager: PlayerDataManager
var local_player: PlayerData;


func _ready() -> void:
	var _n: int;
	player_data_manager = get_tree().get_first_node_in_group("player_data_manager")
	_n = player_data_manager.data_updated.connect(on_player_data_updated);
	_n = player_data_manager.gas_updated.connect(on_gas_updated);
	_n = player_data_manager.mineral_updated.connect(on_mineral_updated);
	_n = player_data_manager.local_player_added.connect(on_local_player_added);

func on_local_player_added(player: PlayerData) ->void:
	var _n: int;
	minerals_label.text = "Minerals: %s" % player.mineral
	gas_label.text = "Gas: %s" % player.gas;
	supply_label.text = "Supply: %s / %s" % [player.used_supply, player.max_supply];
	local_player = player;
	_n = local_player.supply_updated.connect(on_supply_updated);
	_n = local_player.mineral_updated.connect(on_mineral_updated);
	_n = local_player.gas_updated.connect(on_gas_updated);
	player_data_manager.local_player_added.disconnect(on_local_player_added);

func on_mineral_updated(player_id: int, mineral: int)->void:
	if player_id != player_data_manager.local_id:
		return;
	minerals_label.text = "Minerals: %s" % mineral

func on_gas_updated(player_id: int, gas: int) ->void:
	if player_id != player_data_manager.local_id:
		return;
	gas_label.text = "Gas: %s" % gas;

## This is subscribed to directly to the resource
func on_supply_updated(used_supply: int, max_supply: int)->void:
	if (used_supply > max_supply):
		# make this text red
		pass;
	supply_label.text = "Supply: %s / %s" % [used_supply, max_supply];

## Currently an empty function and not used
func on_player_data_updated(player_id: int, player_dict: Dictionary)->void:
	if player_id != player_data_manager.local_id:
		return;
	# currently an empty function
