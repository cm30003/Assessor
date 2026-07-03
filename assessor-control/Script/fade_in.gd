extends Control

# ============================================
# 抽帧黑幕渐入动画
# 以离散跳跃的方式从全黑渐变为透明
# ============================================

# 每一跳的透明度序列（故意保留重复值模拟卡顿/丢帧感）
var _alpha_steps: Array[float] = [
	1.0, 0.92, 0.92,
	0.78, 0.65,
	0.55, 0.55,
	0.40, 0.30,
	0.20, 0.20,
	0.12, 0.06, 0.0
]

var _step_index: int = 0

@onready var _black_rect: ColorRect = $BlackRect


func _ready():
	# 每 0.2 秒跳一帧
	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.autostart = true
	timer.timeout.connect(_on_step)
	add_child(timer)


func _on_step():
	if _step_index >= _alpha_steps.size():
		queue_free()
		return

	_black_rect.modulate.a = _alpha_steps[_step_index]
	_step_index += 1
