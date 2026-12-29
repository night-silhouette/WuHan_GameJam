extends Node

## 显示三个结局的跳转面板。
@export var show_ending_panel: bool = false:
	set(value):
		show_ending_panel = value
		if is_instance_valid(_panel):
			_panel.visible = value
## 技能树忽略物资需求且不扣费；仍保留等级上限。
@export var ignore_skill_requirements: bool = false	
const ENDINGS: Dictionary = {
	"苹果结局": "res://Code/Scene/end_apple.tscn",
	"花朵结局": "res://Code/Scene/end_flower.tscn",
	"蘑菇结局": "res://Code/Scene/end_mushroom.tscn",
}
const DEFAULT_UI: String = "res://Code/Ui/defaultUi/default_ui.tscn"

var _panel: PanelContainer
var _hint: Label
var _jumping: bool = false
var _visited: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.name = "DebugOverlay"
	layer.layer = 100
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.name = "EndingPanel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 12
	_panel.offset_top = -12
	_panel.offset_right = 12
	_panel.offset_bottom = -12
	_panel.visible = show_ending_panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.97, 1.0, 0.96)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "调试 · 结局跳转"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(0.1, 0.15, 0.25))
	header.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "×"
	close_button.tooltip_text = "关闭调试面板（本次运行）"
	close_button.custom_minimum_size = Vector2(28, 28)
	close_button.pressed.connect(func() -> void: show_ending_panel = false)
	header.add_child(close_button)
	for ending_name: String in ENDINGS:
		var button := Button.new()
		button.text = ending_name
		button.custom_minimum_size = Vector2(180, 36)
		button.pressed.connect(_jump_to_ending.bind(ENDINGS[ending_name]))
		column.add_child(button)
	_hint = Label.new()
	_hint.text = "仅用于调试，不经过结算"
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.25, 0.3, 0.4))
	column.add_child(_hint)

func _jump_to_ending(path: String) -> void:
	if _jumping or not show_ending_panel or not ENDINGS.values().has(path):
		return
	var root: Node = get_tree().current_scene
	if root == null or not root.has_method("change_scene") or not root.has_method("change_ui"):
		_hint.text = "请运行完整项目（F5）"
		return
	_jumping = true
	_hint.text = "正在加载结局…"
	# 默认 UI 必须先就绪，否则结局 _ready 发出的文本没有接收者。
	await root.call("change_ui", DEFAULT_UI)
	var previous: Node = root.get("current_scene")
	await root.call("change_scene", path)
	var current: Node = root.get("current_scene")
	if current == null or current.scene_file_path != path:
		_hint.text = "结局加载失败，请查看错误日志"
	else:
		# root 会缓存场景；复用的结局不会重新执行 _ready，主动重播文案。
		if _visited.get(path) == current.get_instance_id() or previous == current:
			if current.has_method("_ready"):
				current.call("_ready")
		_visited[path] = current.get_instance_id()
		_hint.text = "已跳转，可继续选择其他结局"
	_jumping = false
