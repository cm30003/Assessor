extends Control

signal minimized
signal closed
# ============================================
# 审查/判断页面 - Godot 4.x 完整实现
# ============================================

@export var total_items: int = 6
@export var auto_jump: bool = true

# ---- 节点引用：左边邮箱列表按钮 ----
@onready var email_1: Button = $ItemList/Email1
@onready var email_2: Button = $ItemList/Email2
@onready var email_3: Button = $ItemList/Email3
@onready var email_4: Button = $ItemList/Email4
@onready var email_5: Button = $ItemList/Email5
@onready var email_6: Button = $ItemList/Email6

# 用数组管理，方便循环处理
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
var item_data: Array[Dictionary] = [
	{
	"text": "恭喜你，新同事！
		行政部
		恭喜你！当你看到这条信息时，你正在参加或已经通过了公共稳定局的入职考核，即将成为一名稳定局雇员，为守护国家的稳定与安全贡献自己的一份力量！相关基础信息的档案权限已开放，请随时查看。
		解锁文档：公共稳定局 信息检测部 失传事务部", 
	"img": "res://assets/item1.png"
	},
	{
	"text": "数据问题修复中。
		失传部
		由于新的一轮认知作战过于成功，数据库大量基础文档丢失。丢失数据正在紧急抢救中，我们会实时更新被找回的数据文档，过多的抱怨是没有用的！
		解锁文档：阿波罗计划 RO-1454", 
	"img": "res://assets/item2.png"
	},
	{"text": "今日真理分享
		真理部
		分享图片：我的邻居老吴，请注意：RO-0222绝对与真理部无关，请注意区分RO-0222与普通猫的区别。
		一只猫应该至少包括：不多于两只眼睛、不多于两只耳朵、一张嘴、一根长在后面的尾巴。", 
	"img": "res://2D/operation/Old_Wu.png"
	},
	{"text": "全新地区数据库已上线
		信息部
		在信息部员工的不懈努力下，一键查询地区功能现已上线。当帖子含有区域编码时，只需要输入这些自带的8位数字，即可获取该地区的具体位置和相关信息。某些部门的员工请注意，连最基础的数据库维护升级都做不好，很难让人相信你们不是饭桶。
		请注意，该功能被禁止对稳定局雇员使用，不存在编码的网站我也变不出来。",
	 "img": ""
	},
	{"text": "用户E  第五条信息内容", "img": ""},
	{"text": "用户F  第六条信息内容", "img": ""},
]

func _ready():
	# 初始化按钮数组
	email_buttons = [email_1, email_2, email_3, email_4, email_5, email_6]
	#退出按钮载入退出事件
	Quit_btn.pressed.connect(_Quit)
	#最小化按钮载入最小化事件
	minimization_Button.pressed.connect(_on_minimized)
	_connect_signals()
	_update_all()


func _connect_signals():
	# 连接6个邮箱按钮
	for i in range(email_buttons.size()):
		email_buttons[i].pressed.connect(_on_email_pressed.bind(i + 1))
	

# ========== 更新显示 ==========
func _update_all():
	_update_content()#更新右侧文本
	_Update_Title()#更新邮件标题
	_update_email_buttons()  # 刷新按钮状态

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
	closed.emit()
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
