extends Resource

# Authored data only. Clocks, mirrors, placement and consumed events belong to a run.
@export var code: String
@export var revision: int = 1
@export var title: String
@export var task: String
@export var difficulty: int
@export var deck: String = "full"
@export var source_kind: int = -1
@export var source_ahead: float = 0.
@export var bike: bool = false
@export var dog: bool = false
@export var dog_entry_offset: float = .7
@export var checks: PackedStringArray
