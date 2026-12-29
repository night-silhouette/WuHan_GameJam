extends Node

#region napori
##切换场景
signal ChangeSence(next_path:String)
##切换UI
signal ChangeUi(next_path:String)
##message弹出
signal MessagePopu(message:String)

signal HoverOnly()

signal DataChange()

signal Setback()

signal InventoryRot()

signal TextBox(Message:String)

signal Over()

signal StageRain(apple_count: int, flower_count: int, mushroom_count: int)

signal Ready()









#endregion


var IsWatering:int=false

var PickFlag=false

signal IsAutoPick

func _ready() -> void:
	SkillTree.pick.connect(AutoPick)
var _auto_pick_running := false

func AutoPick():
		if _auto_pick_running:
			return
		_auto_pick_running = true
		while true:
			await get_tree().create_timer(2.0, false).timeout
			PickFlag=true
			IsAutoPick.emit()
