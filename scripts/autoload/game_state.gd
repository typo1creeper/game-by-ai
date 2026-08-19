extends Node
## Global game state: score, stats, settings, persistence (user://save.cfg).

signal score_changed(new_score: int)

const SAVE_PATH := "user://save.cfg"

var score := 0
var high_score := 0
var kills := 0
var wave := 0
var level := 0
var time_survived := 0.0
var muted := false


func _ready() -> void:
	load_save()


func load_save() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err == OK:
		high_score = int(cfg.get_value("stats", "high_score", 0))
		muted = bool(cfg.get_value("settings", "muted", false))
	SFX.set_muted(muted)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "high_score", high_score)
	cfg.set_value("settings", "muted", muted)
	cfg.save(SAVE_PATH)


func reset_run() -> void:
	score = 0
	kills = 0
	wave = 0
	level = 0
	time_survived = 0.0


func add_score(amount: int) -> void:
	score += amount
	if score > high_score:
		high_score = score
	score_changed.emit(score)


func toggle_mute() -> void:
	muted = not muted
	SFX.set_muted(muted)
	save()


func is_new_high_score() -> bool:
	return score > 0 and score >= high_score
