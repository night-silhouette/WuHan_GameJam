extends Control
@export var baby: Texture
@export var gaokao: Texture
@export var graduate: Texture
var cost := [1000000, 1000000000, 1000000000000]

@onready var button := $TextureButton/Sprite2D
@export var label := Label
var _settling := false

func _ready() -> void:
	_refresh()
	SignalBus.DataChange.connect(_check)
	call_deferred("_check")

func _refresh() -> void:
	if GameData.GameState > 3:
		return
	button.texture = [baby, gaokao, graduate][GameData.GameState - 1]
	label.text = Util.FormatNumber(cost[GameData.GameState - 1])

func _check() -> void:
	if _settling or GameData.GameState > 3:
		return
	var a: int = GameData.Invent.items.get(Const.CropId.Apple, 0)
	var f: int = GameData.Invent.items.get(Const.CropId.Flower, 0)
	var m: int = GameData.Invent.items.get(Const.CropId.Mushroom, 0)
	var total := a + f + m
	var required: int = cost[GameData.GameState - 1]
	if total < required:
		return
	_settling = true
	GameData.submitted[Const.CropId.Apple] += a
	GameData.submitted[Const.CropId.Flower] += f
	GameData.submitted[Const.CropId.Mushroom] += m
	SignalBus.StageRain.emit(a, f, m)
	# 先完成全部状态变更，再通知 UI，避免扣款信号递归触发阶段结算。
	GameData.Invent.items[Const.CropId.Apple] = total - required
	GameData.Invent.items[Const.CropId.Flower] = 0
	GameData.Invent.items[Const.CropId.Mushroom] = 0
	GameData.Invent.rot_timer = 0.0
	GameData.GameState += 1
	_refresh()
	SignalBus.DataChange.emit()
	GameData.SaveGame()
	if GameData.GameState >= 4:
		SignalBus.ChangeSence.emit(GameData.GetResumeScene())
	else:
		Util.setTime(10, func():
			SignalBus.Ready.emit()
			_settling = false
			_check()
		)

func _next_status_down() -> void:
	_check()
