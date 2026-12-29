extends Node

const SAVE_PATH := "user://game_save.dat"
const BACKUP_PATH := "user://game_save.bak"
const SKILL_FIELDS := ["tree_level", "value_level", "field_level", "rot_level", "quantity_level", "watering_level", "havesting_level", "planting_level", "auto_water", "auto_havest", "auto_plant", "apple", "flower", "mashroom"]

var F: Field
var Invent: Inventory
var GameState: int = 1
var submitted: Dictionary = {1: 0, 2: 0, 3: 0}
var tutorial_completed := false
var _save_blocked := false

func _ready() -> void:
	F = Field.new()
	Invent = Inventory.new()
	# 等所有 Autoload 就绪后再恢复技能状态。
	call_deferred("LoadGame")
	SkillTree.filed_expand.connect(func(): F.ExpandFarm())
	get_tree().auto_accept_quit = false
	var timer := Timer.new()
	timer.wait_time = 30.0
	timer.timeout.connect(SaveGame)
	add_child(timer)
	timer.start()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if SaveGame() == OK:
			get_tree().quit()
		else:
			_show_error("存档失败，游戏尚未退出。请检查磁盘空间或目录权限后重试。")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and Invent != null:
		SaveGame()

func _show_error(message: String) -> void:
	push_error(message)
	SignalBus.MessagePopu.emit(message)

func SaveGame() -> Error:
	if _save_blocked:
		_show_error("存档损坏，已停止写入以保留原文件，请备份并检查存档。")
		return ERR_FILE_CORRUPT
	var skills: Dictionary = {}
	for key in SKILL_FIELDS:
		skills[key] = SkillTree.get(key)
	var plots: Array = []
	for x in range(F.MAX_GRID_SIZE):
		for y in range(F.MAX_GRID_SIZE):
			var crop := F.GetPlot(x, y)
			plots.append({"id": int(crop.CropId), "growth": crop.growthProgress})
	var data := {
		"version": 1, "items": Invent.items, "rot_timer": Invent.rot_timer,
		"stage": GameState, "submitted": submitted, "skills": skills,
		"field_size": F.currentSize, "plots": plots,
		"tutorial_completed": tutorial_completed,
	}
	var temporary := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _save_error(FileAccess.get_open_error())
	file.store_var(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return _save_error(error)
	# 先写临时文件，再保留上一份有效存档，避免中断写入损坏唯一副本。
	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(BACKUP_PATH):
			error = DirAccess.remove_absolute(BACKUP_PATH)
			if error != OK:
				return _save_error(error)
		error = DirAccess.rename_absolute(SAVE_PATH, BACKUP_PATH)
		if error != OK:
			return _save_error(error)
	error = DirAccess.rename_absolute(temporary, SAVE_PATH)
	if error != OK:
		return _save_error(error)
	return OK

func _save_error(error: Error) -> Error:
	_show_error("游戏保存失败：" + error_string(error))
	return error

func LoadGame() -> void:
	var data := _read_save(SAVE_PATH)
	if data.is_empty():
		data = _read_save(BACKUP_PATH)
		if not data.is_empty():
			# 不让损坏的主档在下一次保存时覆盖有效备份。
			if FileAccess.file_exists(SAVE_PATH):
				var error := DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".corrupt-" + str(Time.get_unix_time_from_system()))
				if error != OK:
					_save_blocked = true
			_show_error("主存档不可用，已从备份恢复游戏。")
	if data.is_empty():
		if FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH):
			_save_blocked = true
			_show_error("无法读取存档，原文件已保留，未覆盖。")
			return
		# 兼容旧版本仅保存背包的资源存档。
		if ResourceLoader.exists("user://inventory.tres"):
			var legacy := ResourceLoader.load("user://inventory.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as Inventory
			if legacy != null:
				for id in Invent.items:
					var amount: Variant = legacy.items.get(id, 0)
					if (amount is int or amount is float) and is_finite(float(amount)):
						Invent.items[id] = maxi(0, int(amount))
				SaveGame()
		return
	Invent.items = data.items.duplicate()
	Invent.rot_timer = float(data.rot_timer)
	GameState = int(data.stage)
	submitted = data.submitted.duplicate()
	tutorial_completed = data.tutorial_completed
	for key in SKILL_FIELDS:
		SkillTree.set(key, data.skills[key])
	F.currentSize = int(data.field_size)
	for x in range(F.MAX_GRID_SIZE):
		for y in range(F.MAX_GRID_SIZE):
			var plot: Dictionary = data.plots[x * F.MAX_GRID_SIZE + y]
			var crop := F.GetPlot(x, y)
			crop.CropId = int(plot.id)
			crop.growthProgress = float(plot.growth)
	SignalBus.DataChange.emit()

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var(false)
	file.close()
	if not data is Dictionary or data.get("version") != 1:
		return {}
	if not data.get("items") is Dictionary or not data.get("submitted") is Dictionary or not data.get("skills") is Dictionary:
		return {}
	for key in ["rot_timer", "stage", "field_size"]:
		if not _nonnegative_number(data.get(key)):
			return {}
	if not data.stage is int or data.stage < 1 or data.stage > 4 or not data.field_size is int or data.field_size < 2 or data.field_size > 7:
		return {}
	if not data.get("tutorial_completed") is bool or not data.get("plots") is Array or data.plots.size() != 49:
		return {}
	for id in [1, 2, 3]:
		if not _nonnegative_number(data.items.get(id)) or not _nonnegative_number(data.submitted.get(id)):
			return {}
	for key in SKILL_FIELDS:
		var value: Variant = data.skills.get(key)
		var default_value: Variant = SkillTree.get(key)
		if default_value is bool:
			if not value is bool:
				return {}
		elif default_value is Array:
			if not value is Array or value.size() != 3:
				return {}
			for level in value:
				if not level is int or level < 0:
					return {}
		elif not value is int or value < 0:
			return {}
	for plot in data.plots:
		if not plot is Dictionary or not plot.get("id") is int or plot.id < 0 or plot.id > 3 or not _nonnegative_number(plot.get("growth")):
			return {}
	return data

func _nonnegative_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0

func GetResumeScene() -> String:
	if GameState >= 4:
		var best := 1
		for id in [2, 3]:
			if submitted[id] > submitted[best]:
				best = id
		return {Const.CropId.Apple: "res://Code/Scene/end_apple.tscn", Const.CropId.Flower: "res://Code/Scene/end_flower.tscn", Const.CropId.Mushroom: "res://Code/Scene/end_mushroom.tscn"}[best]
	return ["res://Code/Scene/status/chlid_sence.tscn", "res://Code/Scene/status/student_sence.tscn", "res://Code/Scene/status/adult_sence.tscn"][GameState - 1]
