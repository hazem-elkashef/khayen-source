class_name KB
extends PanelContainer
# Drawn keyboard (Arabic + English) for the WEB build only.
# In a browser the device keyboard never appears for Godot text fields, so the
# web build needs one of its own. On Android (and desktop) the platform keyboard
# is the right one: this widget is never created and the field keeps the real
# keyboard, so nothing of ours can surface there.
static var inst: KB
var target: LineEdit
var lang := "ar"
var caps := false
var rows_box: VBoxContainer
var enter_btn: Button
var shrunk: Control
var shrunk_bottom := 1.0
var hidden_node: Control

const AR_ROWS := [
	["ض","ص","ث","ق","ف","غ","ع","ه","خ","ح","ج","د"],
	["ش","س","ي","ب","ل","ا","ت","ن","م","ك","ط"],
	["ئ","ء","ؤ","ر","لا","ى","ة","و","ز","ظ","إ","أ","آ"],
]
const EN_ROWS := [
	["q","w","e","r","t","y","u","i","o","p"],
	["a","s","d","f","g","h","j","k","l"],
	["z","x","c","v","b","n","m"],
]
const NUMS := ["1","2","3","4","5","6","7","8","9","0"]

# True only where the platform has no keyboard of its own to give us.
static func ours() -> bool:
	return OS.has_feature("web")

static func attach(e: LineEdit) -> void:
	if not ours():
		e.virtual_keyboard_enabled = true
		return
	e.virtual_keyboard_enabled = false
	e.focus_entered.connect(func() -> void: show_for(e))

static func show_for(e: LineEdit) -> void:
	if not ours() or not is_instance_valid(e):
		return
	if inst == null or not is_instance_valid(inst):
		inst = KB.new()
		var layer := CanvasLayer.new()
		layer.layer = 30
		e.get_tree().root.add_child(layer)
		layer.add_child(inst)
	inst.open(e)

static func hide_kb() -> void:
	if not ours():
		if inst != null and is_instance_valid(inst):
			inst.queue_free()
			inst = null
		return
	if inst != null and is_instance_valid(inst):
		inst.close()

func _ready() -> void:
	theme = UI.theme()
	anchor_left = 0.03
	anchor_right = 0.97
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 0
	offset_right = 0
	offset_top = -338
	offset_bottom = -8
	z_index = 60
	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 6)
	add_child(rows_box)
	hide()

func open(e: LineEdit) -> void:
	if target != e:
		restore_layout()
	target = e
	if e.has_meta("kb_lang"):
		lang = str(e.get_meta("kb_lang"))
	apply_layout()
	rebuild()
	show()
	move_to_front()

func close() -> void:
	restore_layout()
	hide()
	if target != null and is_instance_valid(target) and target.has_focus():
		target.release_focus()
	target = null

func apply_layout() -> void:
	# Keep the field being typed in (and chat history) visible above the keys.
	if target != null and target.has_meta("kb_shrink"):
		var c: Control = target.get_meta("kb_shrink")
		if is_instance_valid(c) and shrunk != c:
			restore_layout()
			shrunk = c
			shrunk_bottom = c.anchor_bottom
			c.anchor_bottom = 0.52
	if target != null and target.has_meta("kb_hide_node"):
		var n: Control = target.get_meta("kb_hide_node")
		if is_instance_valid(n):
			hidden_node = n
			n.hide()

func restore_layout() -> void:
	if shrunk != null and is_instance_valid(shrunk):
		shrunk.anchor_bottom = shrunk_bottom
	shrunk = null
	if hidden_node != null and is_instance_valid(hidden_node):
		hidden_node.show()
	hidden_node = null

func key(t: String, f: Callable, grow := 1.0, fs := 26) -> Button:
	var b := UI.btn(t, f, 0, 54, fs)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = grow
	for k in ["normal", "hover"]:
		b.add_theme_stylebox_override(k, UI.st(Color(.22, .125, .065), UI.BR, 2, 12, 2, 2))
	b.add_theme_stylebox_override("pressed", UI.st(Color(.50, .30, .12), UI.BR, 2, 12, 2, 2))
	return b

func row(keys: Array, rtl: bool) -> HBoxContainer:
	# Rows are stored in exact iPad order (Arabic top row starts with ض on
	# the LEFT, like Hazem's iPad photo), so the container must stay LTR or
	# every row renders mirrored.
	var h := HBoxContainer.new()
	h.layout_direction = Control.LAYOUT_DIRECTION_LTR
	h.add_theme_constant_override("separation", 6)
	for k in keys:
		var s := str(k)
		var label := s.to_upper() if (lang == "en" and caps) else s
		h.add_child(key(label, func() -> void: insert(label)))
	return h

func rebuild() -> void:
	for c in rows_box.get_children():
		c.queue_free()
	var rtl := lang == "ar"
	# numbers row (western digits in both languages) + backspace
	var nr := row(NUMS, false)
	nr.add_child(key("حذف", func() -> void: backspace(), 1.6, 24))
	rows_box.add_child(nr)
	var layout: Array = AR_ROWS if rtl else EN_ROWS
	for i in layout.size():
		var r := row(layout[i], rtl)
		if not rtl and i == 2:
			var sh := key("كبير", func() -> void: caps = not caps; rebuild(), 1.6, 22)
			if caps:
				sh.add_theme_stylebox_override("normal", UI.st(Color(.50, .30, .12)))
			r.add_child(sh)
			r.move_child(sh, 0)
			r.add_child(key("حذف", func() -> void: backspace(), 1.6, 24))
		rows_box.add_child(r)
	# bottom row: language, punctuation, space, enter, hide
	var bot := HBoxContainer.new()
	bot.layout_direction = Control.LAYOUT_DIRECTION_LTR
	bot.add_theme_constant_override("separation", 6)
	bot.add_child(key("EN" if rtl else "عربي", func() -> void:
		lang = "en" if rtl else "ar"
		rebuild(), 1.5, 24))
	for p in [".", ",", "؟" if rtl else "?", "!"]:
		var s := str(p)
		bot.add_child(key(s, func() -> void: insert(s), 0.8))
	bot.add_child(key("مسافة" if rtl else "space", func() -> void: insert(" "), 4.2, 22))
	var keep: bool = target != null and target.has_meta("kb_keep")
	enter_btn = key("ابعت" if keep else "تمام", func() -> void: enter(), 1.8, 24)
	bot.add_child(enter_btn)
	bot.add_child(key("اخفي", func() -> void: close(), 1.1, 22))
	rows_box.add_child(bot)

func insert(s: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	var t := target.text
	var caret := target.caret_column
	if target.max_length > 0 and t.length() + s.length() > target.max_length:
		s = s.left(maxi(0, target.max_length - t.length()))
		if s == "":
			return
	target.text = t.left(caret) + s + t.substr(caret)
	target.caret_column = caret + s.length()
	target.text_changed.emit(target.text)

func backspace() -> void:
	if target == null or not is_instance_valid(target):
		return
	var caret := target.caret_column
	if caret <= 0:
		return
	var t := target.text
	target.text = t.left(caret - 1) + t.substr(caret)
	target.caret_column = caret - 1
	target.text_changed.emit(target.text)

func enter() -> void:
	if target == null or not is_instance_valid(target):
		close()
		return
	var e := target
	var keep: bool = e.has_meta("kb_keep")
	e.text_submitted.emit(e.text)
	if keep and is_instance_valid(e):
		e.grab_focus()
	else:
		close()
