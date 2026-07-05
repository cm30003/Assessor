extends Control

signal minimized
signal closed
signal keyword_searched(keyword: String)

# 搜索关键词 → 文本内容映射表（可自由增删）
@export var text_db := {
	
}

@onready var _line_edit: LineEdit = $Panel/SearchHBox/LineEdit
@onready var _search_hbox: Panel = $Panel/SearchHBox
@onready var _content_scroll: ScrollContainer = $Panel/ContentScroll
@onready var _content_label: RichTextLabel = $Panel/ContentScroll/ContentVBox/Content
@onready var _content_image: TextureRect = $Panel/ContentScroll/ContentVBox/ContentImage
@onready var _back_btn: Button = $Panel/Top_Line/BackButton


func _ready():
	$Panel/Top_Line/Quit_Button.pressed.connect(_on_close)
	$Panel/Top_Line/minimization_Button.pressed.connect(_on_minimized)
	_line_edit.text_submitted.connect(_on_search_submitted)
	_back_btn.pressed.connect(_on_back_pressed)

	# 初始状态：显示搜索框，隐藏内容和返回按钮
	_content_scroll.hide()
	_back_btn.hide()


## 按下回车时触发搜索
func _on_search_submitted(text: String):
	var trimmed := text.strip_edges()
	if trimmed == "":
		return

	keyword_searched.emit(trimmed)

	if text_db.has(trimmed):
		var entry = text_db[trimmed]
		# 支持两种格式：纯文本字符串 或 {text: ..., image: ...} 字典
		if entry is Dictionary:
			_content_label.text = entry.get("text", "")
			var img_path = entry.get("image", "")
			if img_path != "":
				var tex = load(img_path)
				if tex:
					_content_image.texture = tex
					_content_image.show()
				else:
					_content_image.hide()
			else:
				_content_image.hide()
		else:
			_content_label.text = entry
			_content_image.hide()
	else:
		_content_label.text = "[center]未找到与「%s」相关的内容。[/center]" % trimmed
		_content_image.hide()

	_search_hbox.hide()
	_content_scroll.show()
	_back_btn.show()


## 点击返回按钮，回到搜索界面
func _on_back_pressed():
	_search_hbox.show()
	_content_scroll.hide()
	_back_btn.hide()
	_content_image.hide()
	_line_edit.clear()
	_line_edit.grab_focus()


func _on_minimized():
	minimized.emit()


func _on_close():
	closed.emit()
	queue_free()
