extends Control

signal minimized
# ============================================
# 邮箱页面 - Godot 4.x 完整实现
# ============================================

# ---- 节点引用：左边邮箱列表容器 ----
@onready var item_list_container: VBoxContainer = $ItemList

# 用数组管理动态生成的按钮
var email_buttons: Array[Button] = []

#---- 节点引用：上边框 ----
@onready var Quit_btn: Button = $BackGroundImage/Top_Line/Quit_Button
@onready var minimization_Button: Button = $BackGroundImage/Top_Line/minimization_Button
# ---- 节点引用：右边内容区 ----
@onready var current_label: Label = $Title
@onready var content_image: TextureRect = $ContentContainer/MarginContainer/VBoxContainer/ContentImage
@onready var content_text: Label = $ContentContainer/MarginContainer/VBoxContainer/ContentText
# ---- 状态 ----
var current_index: int = 1
var judgments: Dictionary = {}  # {1: "safe", 2: "unsafe", ...}
var progress_bars: Array[Panel] = []

# ---- 颜色 ----
const C_GRAY    = Color("#c8c8c8")   # 未判断
const C_GREEN   = Color("#8bc34a")   # 安全
const C_RED     = Color("#f44336")   # 异常
const C_CURRENT = Color("#689f38")   # 当前（深绿）

# ---- 示例数据 ----
@export var item_data: Array = []

func _ready():
	# 清除场景中预置的按钮，动态生成
	_rebuild_email_buttons()
	#退出按钮载入退出事件
	Quit_btn.pressed.connect(_Quit)
	#最小化按钮载入最小化事件
	minimization_Button.pressed.connect(_on_minimized)
	_connect_signals()
	_update_all()


## 根据 item_data 数量动态重建邮箱按钮
func _rebuild_email_buttons():
	# 清除现有按钮
	for child in item_list_container.get_children():
		child.queue_free()
	email_buttons.clear()

	# 根据数据数量创建按钮
	var count = item_data.size()
	if count <= 0:
		count = 6  # 无数据时默认6个占位

	for i in range(count):
		var btn := Button.new()
		btn.name = "Email" + str(i + 1)
		btn.layout_mode = 2
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1, 1))
		btn.add_theme_font_size_override("font_size", 24)
		# 应用与场景预设相同的 StyleBoxFlat 样式
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.9, 0.9, 0.9, 1)
		style.border_width_left = 1
		style.border_width_right = 1
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.border_color = Color(0.7, 0.7, 0.7, 1)
		btn.add_theme_stylebox_override("normal", style)

		item_list_container.add_child(btn)
		email_buttons.append(btn)


func _connect_signals():
	# 连接动态生成的邮箱按钮
	for i in range(email_buttons.size()):
		email_buttons[i].pressed.connect(_on_email_pressed.bind(i + 1))
	

# ========== 更新显示 ==========
func _update_all():
	_update_email_buttons()  # 先刷新按钮文本
	_Update_Title()           # 再设置标题
	_update_content()

func _Update_Title():
	if current_index > 0 and current_index <= email_buttons.size():
		current_label.text = email_buttons[current_index - 1].text

func _update_content():
	if current_index <= item_data.size():
		var data = item_data[current_index - 1]
		content_text.text = data.get("text", "")
		
		# 设置字体大小（如果你需要的话）
		content_text.add_theme_font_size_override("font_size", 28)
		
		# 关键：开启智能换行，让文本在容器宽度内自动换行
		content_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		
		# 确保文本横向填满容器，不超出边界
		content_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var path = data.get("img", "")
		content_image.texture = load(path) if ResourceLoader.exists(path) else null

# 刷新邮箱按钮的显示状态
func _update_email_buttons():
	for i in range(email_buttons.size()):
		var btn = email_buttons[i]
		var index = i + 1
		
		# 从 item_data 中提取标题（取 text 的第一行作为邮件名）
		var title = ""
		if index <= item_data.size():
			var full_text = item_data[index - 1].get("text", "")
			var lines = full_text.split("\n")
			title = lines[0] if lines.size() > 0 else "第" + _to_chinese(index) + "条"
		else:
			title = "第" + _to_chinese(index) + "条"
		
		# 基础文本（邮件名）
		var btn_text = title
		
		# 已判断的标记
		if judgments.has(index):
			var status = "安全" if judgments[index] == "safe" else "异常"
			btn_text += " [" + status + "]"
			btn.modulate = C_GREEN if judgments[index] == "safe" else C_RED
		else:
			btn.modulate = C_GRAY  # 未判断灰色
		
		# 当前选中高亮
		if index == current_index:
			btn.modulate = C_CURRENT
			btn_text += " ←"  # 标记当前项
		
		btn.text = btn_text


# ========== 邮箱按钮回调 ==========
func _on_email_pressed(index: int):
	current_index = index
	_update_all()

func _Quit():
	queue_free()

func _on_minimized():
	minimized.emit()
# ========== 工具函数 ==========
func _to_chinese(n: int) -> String:
	var c = ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
	if n <= 10: return c[n]
	if n < 20: return "十" + (c[n - 10] if n != 10 else "")
	var t = n / 10
	var o = n % 10
	var r = c[t] + "十"
	if o > 0: r += c[o]
	return r
