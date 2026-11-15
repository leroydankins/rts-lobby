extends Node

## Used by [PlayerDataManager] to check maximum supply allowed prior to updating supply
var max_supply: int = 200;
## Used by [PlayerDataManager]
var max_mineral: int = 99999
## Used by [PlayerDataManager]
var max_gas: int = 99999
## Used by [PlayerDataManager]
var max_build_queue: int = 5
## Used by [GameScene] to indicate how many workers spawn
var starting_worker_count: int = 3;
