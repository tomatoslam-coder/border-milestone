class_name ExpeditionViewer
extends Control

signal finished

var _canvas: Control
var _title_lbl: Label
var _result_lbl: Label
var _skip_btn: Button

var _timer: float = 0.0
var _duration: float = 5.0
var _res: Dictionary = {}

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.78)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.28
	panel.anchor_bottom = 0.62
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.12, 0.16, 0.98)
	sb.border_color = Color(0.82, 0.70, 0.42)
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	top.add_child(_title_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = " 跳過戰報 ▶ "
	_skip_btn.pressed.connect(_finish_now)
	top.add_child(_skip_btn)

	# 720x320 Horizontal Scrolling Greybox Viewport
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(720, 240)
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.draw.connect(_draw_battle)
	vbox.add_child(_canvas)

	_result_lbl = Label.new()
	_result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_lbl.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_result_lbl)

func play_expedition(p_res: Dictionary) -> void:
	_res = p_res
	_timer = 0.0
	_title_lbl.text = "  ⚔ 橫向自動出征｜%s" % _res.get("targetName", "")
	var light: String = _res.get("light", "GREEN")
	var ltxt := "🟢 大勝！" if light == "GREEN" else ("🟡 慘勝（負傷）" if light == "YELLOW" else "🔴 擊退撤離")
	_result_lbl.text = "%s ｜ 戰力 %d vs %d ｜ 戰利品 +%d 金 / +%d 魔晶 %s" % [ltxt, _res.get("power", 0), _res.get("difficulty", 0), _res.get("lootGold", 0), _res.get("lootMana", 0), _res.get("surprise", "")]
	visible = true
	set_process(true)

func _process(delta: float) -> void:
	if not visible:
		return
	_timer += delta
	_canvas.queue_redraw()
	if _timer >= _duration:
		_finish_now()

func _draw_battle() -> void:
	var sz := _canvas.size
	# Parallax scrolling cave background (1440x320 virtual scroll)
	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.14, 0.12, 0.16))
	var scroll_x: float = fmod(_timer * 90.0, 180.0)
	for i in range(6):
		var px: float = i * 180.0 - scroll_x
		_canvas.draw_rect(Rect2(px, 20, 32, sz.y - 60), Color(0.20, 0.18, 0.24))
	_canvas.draw_rect(Rect2(0, sz.y - 44, sz.x, 44), Color(0.26, 0.22, 0.20))

	var font := ThemeDB.fallback_font
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var light: String = _res.get("light", "GREEN")
	var party_x: float = lerpf(145.0, 330.0 if light != "RED" else 185.0, min(1.0, prog * 1.4))
	var bob: float = abs(sin(_timer * 10.0)) * 8.0

	# Front / Mid / Back RO Chibi Greybox Party (widened spacing for clean Chinese labels)
	var roles := [["後衛法師", Color(0.85, 0.30, 0.28), -120], ["中衛盜賊", Color(0.88, 0.72, 0.22), -60], ["前衛騎士", Color(0.32, 0.62, 0.92), 0]]
	for r in roles:
		var rx: float = party_x + float(r[2])
		var ry: float = sz.y - 84.0 - bob
		_canvas.draw_rect(Rect2(rx - 16, ry, 32, 40), r[1])
		_canvas.draw_string(font, Vector2(rx - 22, ry - 6), r[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(1, 1, 1))

	# Monsters on right
	var mon_alpha: float = 1.0 if (light == "RED" or prog < 0.65) else max(0.0, 1.0 - (prog - 0.65) * 3.0)
	if mon_alpha > 0.05:
		for m in range(3):
			var mx: float = 470.0 + m * 55.0
			var my: float = sz.y - 80.0 - abs(cos(_timer * 8.0 + m)) * 6.0
			_canvas.draw_rect(Rect2(mx - 15, my, 30, 36), Color(0.32, 0.76, 0.34, mon_alpha))
		_canvas.draw_string(font, Vector2(490, sz.y - 94), "巢穴魔獸群", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.7, 1.0, 0.6, mon_alpha))

	# Spell / Loot flash
	if prog > 0.35 and prog < 0.75:
		var fx_col := Color(1.0, 0.65, 0.2, 0.85) if light != "RED" else Color(1.0, 0.2, 0.2, 0.85)
		_canvas.draw_circle(Vector2(450, sz.y - 75), 22.0 + sin(_timer * 20.0) * 6.0, fx_col)

func _finish_now() -> void:
	visible = false
	set_process(false)
	emit_signal("finished")
