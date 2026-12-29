extends Control
@onready var Apple_ui := $Control
@onready var Flower_ui := $Control2
@onready var Mushroom_ui := $Control3
@onready var Set_ui:=$Set_sence

const TUTORIAL_STEPS := [
	["免费解锁第一株苹果", "按 Tab 打开技能树，免费解锁苹果。\n这是农场的起点，解锁后就能开始种植。"],
	["Q · 铲子与种植", "按 Q 切换铲子，点击土地选择要种植的作物。\n先从刚刚解锁的苹果开始吧！"],
	["E · 水壶与浇水", "按 E 切换水壶，对着作物按住鼠标左键浇水。\n照料作物，等待它成长成熟。"],
	["W / Esc · 收割与拾取", "作物成熟后，按 W 切换镰刀，收割成熟作物。\n再按 Esc 切回普通鼠标，将鼠标移入掉落物即可拾取。"],
	["升级、目标与保存", "收集物资后，按 Tab 回到技能树升级技能，逐步提升农场能力。\n留意阶段目标，按目标推进成长；需要保存时打开设置进行保存。\n点击“开始游戏”会先保存教学完成记录，保存成功后才会进入农场。"],
]

var _tutorial_layer: CanvasLayer
var _tutorial_step: int = 0
var _tutorial_was_paused: bool = false
var _tutorial_progress: Label
var _tutorial_bar: ProgressBar
var _tutorial_title: Label
var _tutorial_body: Label
var _tutorial_error: Label
var _tutorial_previous: Button
var _tutorial_next: Button
var _tutorial_scroll: ScrollContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_refresh()
	SignalBus.DataChange.connect(_refresh)
	$tree.visible= false
	InputManager.Tab.connect(_on_texture_button_button_down)
	InputManager.Esc.connect(_on_x_button_button_down)
	SignalBus.Setback.connect(setback)
	_show_tutorial.call_deferred()
	
func _show_tutorial() -> void:
	if GameData.tutorial_completed or is_instance_valid(_tutorial_layer):
		return
	_tutorial_was_paused = get_tree().paused
	_tutorial_layer = CanvasLayer.new()
	_tutorial_layer.name = "FarmTutorial"
	_tutorial_layer.layer = 120
	_tutorial_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tutorial_layer)
	get_tree().paused = true

	var overlay := ColorRect.new()
	overlay.color = Color(0.04, 0.08, 0.06, 0.8)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tutorial_theme := Theme.new()
	tutorial_theme.default_font = preload("res://Asset/ZLabsRoundPix_16px_MD_CN.ttf")
	tutorial_theme.default_font_size = 20
	overlay.theme = tutorial_theme
	_tutorial_layer.add_child(overlay)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.19, 0.15)
	style.border_color = Color(0.65, 0.8, 0.49)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	overlay.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	_tutorial_progress = Label.new()
	_tutorial_progress.add_theme_color_override("font_color", Color(0.75, 0.87, 0.6))
	column.add_child(_tutorial_progress)
	_tutorial_bar = ProgressBar.new()
	_tutorial_bar.max_value = TUTORIAL_STEPS.size()
	_tutorial_bar.show_percentage = false
	_tutorial_bar.custom_minimum_size.y = 8
	column.add_child(_tutorial_bar)
	_tutorial_title = Label.new()
	_tutorial_title.add_theme_font_size_override("font_size", 26)
	column.add_child(_tutorial_title)

	_tutorial_scroll = ScrollContainer.new()
	_tutorial_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tutorial_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_tutorial_scroll)
	_tutorial_body = Label.new()
	_tutorial_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_body.add_theme_constant_override("line_spacing", 10)
	_tutorial_scroll.add_child(_tutorial_body)
	_tutorial_error = Label.new()
	_tutorial_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_error.add_theme_color_override("font_color", Color(1.0, 0.65, 0.55))
	column.add_child(_tutorial_error)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	_tutorial_previous = Button.new()
	_tutorial_previous.text = "上一步"
	_tutorial_previous.custom_minimum_size.y = 46
	_tutorial_previous.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_previous.pressed.connect(_tutorial_go_back)
	buttons.add_child(_tutorial_previous)
	_tutorial_next = Button.new()
	_tutorial_next.custom_minimum_size.y = 46
	_tutorial_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_next.pressed.connect(_tutorial_go_next)
	buttons.add_child(_tutorial_next)

	var fit_panel := func() -> void:
		var viewport_size := overlay.size
		var factor: float = minf(1.0, minf(viewport_size.x / 672.0, viewport_size.y / 532.0))
		panel.size = Vector2(640, 500)
		panel.scale = Vector2.ONE * factor
		panel.position = (viewport_size - panel.size * factor) * 0.5
	overlay.resized.connect(fit_panel)
	fit_panel.call()
	_tutorial_update()

func _tutorial_update() -> void:
	_tutorial_progress.text = "农场新手指引  ·  第 %d / %d 步" % [_tutorial_step + 1, TUTORIAL_STEPS.size()]
	_tutorial_bar.value = _tutorial_step + 1
	_tutorial_title.text = TUTORIAL_STEPS[_tutorial_step][0]
	_tutorial_body.text = TUTORIAL_STEPS[_tutorial_step][1]
	_tutorial_scroll.scroll_vertical = 0
	_tutorial_error.hide()
	_tutorial_previous.disabled = _tutorial_step == 0
	_tutorial_next.text = "开始游戏" if _tutorial_step == TUTORIAL_STEPS.size() - 1 else "下一步"
	_tutorial_next.grab_focus()

func _tutorial_go_back() -> void:
	if _tutorial_step > 0:
		_tutorial_step -= 1
		_tutorial_update()

func _tutorial_go_next() -> void:
	if _tutorial_step < TUTORIAL_STEPS.size() - 1:
		_tutorial_step += 1
		_tutorial_update()
		return
	GameData.tutorial_completed = true
	var save_error: Error = GameData.SaveGame()
	if save_error != OK:
		GameData.tutorial_completed = false
		_tutorial_error.text = "保存失败：%s（%d）。请检查存储空间或权限，点击下方重试。" % [error_string(save_error), save_error]
		_tutorial_error.show()
		_tutorial_next.text = "重试保存并开始"
		return
	_tutorial_previous.disabled = true
	_tutorial_next.disabled = true
	# 保持模态到本次输入处理结束，避免确认点击穿透到农场。
	_tutorial_finish.call_deferred()

func _tutorial_finish() -> void:
	_tutorial_layer.queue_free()
	_tutorial_layer = null
	get_tree().paused = _tutorial_was_paused

func _refresh() :
	Apple_ui.update(Util.FormatNumber(GameData.Invent.items.get(Const.CropId.Apple)))
	Flower_ui.update(Util.FormatNumber(GameData.Invent.items.get(Const.CropId.Flower)))
	Mushroom_ui.update(Util.FormatNumber(GameData.Invent.items.get(Const.CropId.Mushroom)))


func _on_texture_button_button_down() -> void:
	$tree.visible = true	
	$x_button.visible = true	
	


func _on_x_button_button_down() -> void:
	$tree.visible = false
	$x_button.visible = false


func _on_set_button_down() -> void:

	Util.TweenFastToSlow(Set_ui,"position:x",34,0.25,func(): pass )
	
func setback():
	
	Util.TweenFastToSlow(Set_ui,"position:x",516,0.25,func(): pass )
	


func _on_button_button_down() -> void:
	
	SignalBus.InventoryRot.emit(1,20)
	SignalBus.InventoryRot.emit(2,50)
	SignalBus.InventoryRot.emit(3,39)


func _on_back_button_down() -> void:
	match GameData.GameState:
		1:
			SignalBus.ChangeSence.emit("res://Code/Scene/status/chlid_sence.tscn")
		2:
			SignalBus.ChangeSence.emit("res://Code/Scene/status/student_sence.tscn")
		3:
			SignalBus.ChangeSence.emit("res://Code/Scene/status/adult_sence.tscn")
			
	SignalBus.ChangeUi.emit("res://Code/Ui/defaultUi/default_ui.tscn")
