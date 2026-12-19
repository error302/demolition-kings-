extends RefCounted

# Only the offline provider ships. A provider must deliver callbacks on the main thread.
const Save := preload("res://scripts/gameplay/contract_save.gd")
enum State { UNINITIALIZED, CONSENT_CHECK, IDLE, LOADING, READY, SHOWING, CLOSED, ERROR }

signal availability_changed(available: bool)
signal rewarded(amount: int)
signal closed
signal failed

class NullAdProvider:
	extends RefCounted
	signal loaded(ok: bool)
	signal earned(token: String, amount: int)
	signal dismissed(token: String)
	signal error(token: String)

	func load_result() -> void:
		loaded.emit(false)

	func show_result(token: String) -> void:
		error.emit(token)

var state := State.UNINITIALIZED
var _save: Save
var _provider: NullAdProvider
var _active := ""


func _init(save: Save, provider := NullAdProvider.new()) -> void:
	_save = save
	_provider = provider
	_provider.loaded.connect(_loaded)
	_provider.earned.connect(_earned)
	_provider.dismissed.connect(_closed)
	_provider.error.connect(_error)
	state = State.CONSENT_CHECK


func set_consent(permitted: bool) -> void:
	state = State.IDLE if permitted else State.CONSENT_CHECK
	availability_changed.emit(false)


func preload_offer(placement: String) -> void:
	if placement != "result" or state != State.IDLE or not _active.is_empty():
		return
	state = State.LOADING
	_provider.load_result()


func _loaded(ok: bool) -> void:
	if state != State.LOADING:
		return
	state = State.READY if ok else State.ERROR
	availability_changed.emit(ok)


func is_available(placement: String) -> bool:
	return placement == "result" and state == State.READY and _active.is_empty()


func request_rewarded(placement: String, attempt: int) -> bool:
	if not is_available(placement):
		return false
	_active = _save.reserve_bonus(attempt)
	if _active.is_empty():
		return false
	state = State.SHOWING
	availability_changed.emit(false)
	_provider.show_result(_active)
	return true


func _earned(token: String, amount: int) -> void:
	# Dismissal can arrive first. Validate the persisted grant even after reload.
	if _save.credit_bonus(token, amount):
		rewarded.emit(amount)


func _closed(token: String) -> void:
	if token == _active and not token.is_empty():
		_active = ""
		if state == State.SHOWING:
			state = State.CLOSED
		closed.emit()


func _error(token: String) -> void:
	if token == _active and not token.is_empty():
		_active = ""
		state = State.ERROR
		failed.emit()
