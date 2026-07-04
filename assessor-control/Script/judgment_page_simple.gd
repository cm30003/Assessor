extends Control

signal minimized
signal closed
signal judgment_submitted(results: Dictionary, summary: Dictionary) 

# ============================================
# 审查/判断页面 - Godot 4.x 完整实现
# ============================================

@export var total_items: int = 6
@export var auto_jump: bool = true

# ---- 节点引用 ----
@onready var progress_container: HBoxContainer = $Panel/ProgressBarContainer
@onready var current_label: Label = $Panel/CurrentLabel
@onready var left_arrow: Button = $Panel/ButtonContainer/LeftArrow
@onready var right_arrow: Button = $Panel/ButtonContainer/RightArrow
@onready var content_image: TextureRect = $Panel/ContentContainer/MarginContainer/VBoxContainer/ContentImage
@onready var content_text: Label = $Panel/ContentContainer/MarginContainer/VBoxContainer/ContentText
@onready var Local_index: Label = $Panel/ContentContainer/MarginContainer/VBoxContainer/Local_index
@onready var submit_btn: Button = $Panel/ButtonContainer/SubmitButton
@onready var safe_btn: Button = $Panel/ButtonContainer/SafeButton
@onready var unsafe_btn: Button = $Panel/ButtonContainer/UnsafeButton

@onready var Quit_btn: Button = $Panel/Top_Line/Quit_Button
@onready var minimization_Button: Button = $Panel/Top_Line/minimization_Button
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
	"text": "民科2556：所谓登月就是阴谋，地球是平的！不要在信那些别有用心之人编造的谎言了。人类需要新的科学，走向新的未来！我们必须和外星人联合，打到那些虚伪的机构和学阀！", 
	"img": "",
	"local_index":"区域编码：03070442"
	},
	{
	"text": "蹲个弟弟。
	有没有人来一起喝酒啊，我就在这个酒吧等你。打车到【已编辑】，我请你喝酒，先到先得。", 
	"img": "res://2D/backgrounds/a2.png",
	"local_index":"区域编码：04030984"
	},
	{
	"text": "家人们，我家基米丢了，能帮我找找么？", 
	"img": "res://2D/backgrounds/jimi.png",
	"local_index":""
	},
	{
	"text": "一个半罐是半罐，两个半罐是一罐；三个半罐是一罐半，四个半罐是两罐；五个半罐是两罐半，六个半罐是三满罐；七个、八个、九个半罐，请你算算是多少罐。", 
	"img":"res://2D/backgrounds/fl.png",
	"local_index":""
	},
	{
	"text": "匿名用户257
	这个班不想上了，加了好几个小时班，下楼地铁还晚点了，现在连打个车都打不到。
	愿天堂没有加班", 
	"img": "",
	"local_index":"区域编码：99020415"
	},
	{
	"text": "匿名用户6a8：
	V我50
	匿名用户16u：
	不V你50
	匿名用户775：
	就V他50", 
	"img": "",
	"local_index":""
	},
]

func _ready():
	_setup_progress_bars()
	_connect_signals()
	_update_all()

# ========== 初始化进度条格子 ==========
func _setup_progress_bars():
	for child in progress_container.get_children():
		child.queue_free()
	progress_bars.clear()

	for i in range(total_items):
		var bar = Panel.new()
		bar.name = "Bar" + str(i + 1)
		bar.custom_minimum_size = Vector2(70, 32)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var style = StyleBoxFlat.new()
		style.bg_color = C_GRAY
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
		bar.add_theme_stylebox_override("panel", style)

		progress_container.add_child(bar)
		progress_bars.append(bar)

func _connect_signals():
	left_arrow.pressed.connect(_on_left)
	right_arrow.pressed.connect(_on_right)
	safe_btn.pressed.connect(_on_safe)
	unsafe_btn.pressed.connect(_on_unsafe)
	submit_btn.pressed.connect(_on_submit)
	Quit_btn.pressed.connect(_Quit)
	minimization_Button.pressed.connect(_on_minimized)

# ========== 更新显示 ==========
func _update_all():
	_update_bars()
	_update_label()
	_update_content()
	_update_buttons()

func _update_bars():
	for i in range(total_items):
		var bar = progress_bars[i]
		var style = bar.get_theme_stylebox("panel").duplicate()

		if i + 1 == current_index:
			# 当前对象：深绿色 + 放大
			style.bg_color = C_CURRENT
			_tween_scale(bar, Vector2(1, 1.3))
			bar.z_index = 0
		elif judgments.has(i + 1):
			# 已判断
			style.bg_color = C_GREEN if judgments[i + 1] == "safe" else C_RED
			_tween_scale(bar, Vector2(1.0, 1.0))
			bar.z_index = 0
		else:
			# 未判断
			style.bg_color = C_GRAY
			_tween_scale(bar, Vector2(1.0, 1.0))
			bar.z_index = 0

		bar.add_theme_stylebox_override("panel", style)

func _tween_scale(node: Node, target: Vector2, duration: float = 0.25):
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", target, duration)

func _update_label():
	current_label.text = "当前为第" + _to_chinese(current_index) + "条信息"

func _update_content():
	if current_index <= item_data.size():
		var data = item_data[current_index - 1]
		content_text.text = data.get("text", "")
		
		# 设置字体大小（如果你需要的话）
		# content_text.add_theme_font_size_override("font_size", 56)
		
		# 关键：开启智能换行，让文本在容器宽度内自动换行
		content_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		
		# 确保文本横向填满容器，不超出边界
		content_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		#图像
		var path = data.get("img", "")
		content_image.texture = load(path) if ResourceLoader.exists(path) else null
		#地区编码
		Local_index.text=data.get("local_index", "")

func _update_buttons():
	left_arrow.disabled = current_index <= 1
	right_arrow.disabled = current_index >= total_items

	var has_judged = judgments.has(current_index)
	safe_btn.text = "重新判断为安全" if has_judged else "安全"
	unsafe_btn.text = "重新判断为异常" if has_judged else "异常"

# ========== 按钮回调 ==========
func _on_left():
	if current_index > 1:
		current_index -= 1
		_update_all()

func _on_right():
	if current_index < total_items:
		current_index += 1
		_update_all()

func _on_safe():
	_judge("safe")

func _on_unsafe():
	_judge("unsafe")

func _judge(result: String):
	# 记录/覆盖判断结果
	judgments[current_index] = result

	# 闪烁动画
	var bar = progress_bars[current_index - 1]
	var target_color = C_GREEN if result == "safe" else C_RED
	var tween = create_tween()
	tween.tween_property(bar, "modulate", Color(2, 2, 2), 0.1)
	tween.tween_property(bar, "modulate", target_color, 0.2)

	# 自动跳转
	if auto_jump:
		await get_tree().create_timer(0.3).timeout
		var next = _find_next_unjudged()
		if next == -1:
			next = current_index + 1
		if next <= total_items:
			current_index = next
			_update_all()
		else:
			_update_all()
			print("全部判断完毕！")
	else:
		_update_all()

func _find_next_unjudged() -> int:
	for i in range(current_index + 1, total_items + 1):
		if not judgments.has(i):
			return i
	return -1

func _on_submit():
	if judgments.size() < total_items:
		var missing = []
		for i in range(1, total_items + 1):
			if not judgments.has(i):
				missing.append(i)
		print("未判断: ", missing)
	else:
		print("提交: ", judgments)
		
func _on_minimized():
	minimized.emit()

func _Quit():
	closed.emit()
	queue_free()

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
