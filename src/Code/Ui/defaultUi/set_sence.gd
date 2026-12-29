extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _on_long_button_button_down() -> void:
	if GameData.SaveGame() == OK:
		get_tree().quit()
	

	
	


func _on_long_button_3_button_down() -> void:
	if GameData.SaveGame() == OK:
		SignalBus.MessagePopu.emit("游戏进度已保存")
