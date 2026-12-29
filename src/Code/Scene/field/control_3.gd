extends TextureButton


func _ready() -> void:
	visible = SkillTree.flower
	SkillTree.f.connect(func():self.visible=true)
