extends TextureButton


		
	
func _ready() -> void:
	visible = SkillTree.mashroom
	SkillTree.m.connect(func():self.visible=true)
	
