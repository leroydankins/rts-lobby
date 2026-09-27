extends Resource
var username: String
var race: int
var color: int
var team: int
var peer_id: int
var supply: Array[int]
var mineral: int
var gas: int
var playing: bool
var is_cpu: bool
var upgrades: Array[int]
var unit_arr: Array[int]
var building_arr: Array[int]

func get_upgrades() -> Dictionary:
	return {};
