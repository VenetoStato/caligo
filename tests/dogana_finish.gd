extends SceneTree

# godot --headless --path . --script res://tests/dogana_finish.gd
var failed := false
var save_path := "user://dogana_finish_test_%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _level() -> Node2D:
	var level = load("res://Levels/Scenes/Dogana/dogana_level.gd").new()
	level._grace_save_path = save_path
	var gameplay := Node2D.new()
	gameplay.name = "Gameplay"
	level.add_child(gameplay)
	var finish := Area2D.new()
	finish.name = "FortunaSummit"
	finish.monitoring = false
	gameplay.add_child(finish)
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.shape = RectangleShape2D.new()
	shape.disabled = true
	finish.add_child(shape)
	root.add_child(level)
	level.set_process(false)
	var player := CharacterBody2D.new()
	level.add_child(player)
	level._player = player
	return level


func _check(level: Node, active: bool, completed: bool, stage: String) -> void:
	await process_frame
	var finish := level.get_node("Gameplay/FortunaSummit") as Area2D
	var aura := finish.get_node_or_null("SoftAura") as CPUParticles2D
	if finish.monitoring != active or finish.get_node("CollisionShape2D").disabled == active \
			or (aura != null and aura.emitting) != active or level.get("_completed") != completed:
		failed = true
		push_error("Unexpected finish state: " + stage)


func _run() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("progress", "boss_defeated", true)
	if legacy.save(save_path) != OK:
		quit(1)
		return
	var level = _level()
	await _check(level, true, false, "legacy victory")
	level._on_finish_entered(level)
	await _check(level, true, false, "non-player")
	level._on_finish_entered(level._player)
	await _check(level, false, true, "completion")
	level.free()
	level = _level()
	await _check(level, false, true, "reload")
	level.reset_persistent_progress()
	await _check(level, false, false, "reset")
	level._on_finish_entered(level._player)
	await _check(level, false, false, "early entry")
	level._on_boss_defeated()
	await _check(level, true, false, "victory")
	level.free()
	level = _level()
	await _check(level, true, false, "reload before finish")
	level.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if not failed:
		print("DOGANA_FINISH_OK")
	quit(1 if failed else 0)
