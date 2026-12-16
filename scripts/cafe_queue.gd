extends Node
## Shared FIFO café service queue (3 counter spots) used by both Player and NPC customers.

signal queue_changed
signal front_ready(entry: Dictionary)

const TILE_SIZE: float = 1.6
const MAX_SLOTS: int = 3

## Standing spots in front of the Sip & Stroll service counter (ordered front -> back).
const SLOT_POSITIONS_XZ: Array[Vector2] = [
	Vector2(10.75 * TILE_SIZE, 11.45 * TILE_SIZE),
	Vector2(10.75 * TILE_SIZE, 12.60 * TILE_SIZE),
	Vector2(10.75 * TILE_SIZE, 13.75 * TILE_SIZE),
]

var _entries: Array[Dictionary] = []


func enqueue(actor: Node3D, drink_type: String = "coffee", is_player: bool = false, on_served: Callable = Callable()) -> int:
	if actor == null:
		return -1
	var existing: int = get_slot_for_actor(actor)
	if existing >= 0:
		return existing
	if _entries.size() >= MAX_SLOTS:
		return -1
	var entry: Dictionary = {
		"actor": actor,
		"drink_type": drink_type,
		"is_player": is_player,
		"on_served": on_served,
	}
	_entries.append(entry)
	var slot_idx: int = _entries.size() - 1
	queue_changed.emit()
	if slot_idx == 0:
		front_ready.emit(entry)
	return slot_idx


func dequeue_front() -> Dictionary:
	if _entries.is_empty():
		return {}
	var removed: Dictionary = _entries.pop_front()
	queue_changed.emit()
	if not _entries.is_empty():
		front_ready.emit(_entries[0])
	return removed


func remove_actor(actor: Node3D) -> bool:
	var idx: int = get_slot_for_actor(actor)
	if idx < 0:
		return false
	_entries.remove_at(idx)
	queue_changed.emit()
	if idx == 0 and not _entries.is_empty():
		front_ready.emit(_entries[0])
	return true


func peek_front() -> Dictionary:
	if _entries.is_empty():
		return {}
	return _entries[0]


func get_slot_for_actor(actor: Node3D) -> int:
	for i: int in range(_entries.size()):
		if _entries[i].get("actor") == actor:
			return i
	return -1


func get_slot_pos_xz(slot_idx: int) -> Vector2:
	return SLOT_POSITIONS_XZ[clampi(slot_idx, 0, SLOT_POSITIONS_XZ.size() - 1)]


func size() -> int:
	return _entries.size()


func is_empty() -> bool:
	return _entries.is_empty()


func is_full() -> bool:
	return _entries.size() >= MAX_SLOTS


func clear() -> void:
	if _entries.is_empty():
		return
	_entries.clear()
	queue_changed.emit()
