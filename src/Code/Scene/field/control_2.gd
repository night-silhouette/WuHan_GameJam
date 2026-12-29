extends TextureButton


func _ready() -> void:
	visible = SkillTree.apple
	SkillTree.a.connect(func():self.visible=true)
