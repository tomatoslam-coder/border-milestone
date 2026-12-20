class_name SiegeModal
extends Control

signal siege_launched(siege_id: String, use_king_aid: bool, emergency_bounty: int)

var _title_lbl: Label
var _desc_lbl: Label
var _stats_lbl: RichTextLabel
var _aid_check: CheckButton
var _bounty_box: HBoxContainer
var _fight_btn: Button

var _state: GameState
var _engine: TurnEngine
var _siege_id: String = ""
var _bounty_face: int = 0

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.14, 0.03, 0.03, 0.72)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.22
	panel.anchor_bottom = 0.82
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.12, 0.98)
	sb.border_color = Color(0.95, 0.35, 0.28)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.65))
	vbox.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_desc_lbl)

	_stats_lbl = RichTextLabel.new()
	_stats_lbl.bbcode_enabled = true
	_stats_lbl.custom_minimum_size = Vector2(0, 120)
	vbox.add_child(_stats_lbl)

	_aid_check = CheckButton.new()
	_aid_check.text = "啟用王國正規援軍 (+40 戰力・一次性)"
	_aid_check.toggled.connect(func(_v): _refresh())
	vbox.add_child(_aid_check)

	var bl := Label.new()
	bl.text = "臨時動員「守城急賞金」（不可動用巨龍凍結金）："
	vbox.add_child(bl)

	_bounty_box = HBoxContainer.new()
	_bounty_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_bounty_box)

	_fight_btn = Button.new()
	_fight_btn.text = "⚔ 敲響警鐘・迎戰！"
	_fight_btn.custom_minimum_size = Vector2(0, 56)
	_fight_btn.add_theme_font_size_override("font_size", 20)
	_fight_btn.pressed.connect(func():
		visible = false
		emit_signal("siege_launched", _siege_id, _aid_check.button_pressed, _bounty_face)
	)
	vbox.add_child(_fight_btn)

func open_siege(p_state: GameState, p_engine: TurnEngine, siege_id: String) -> void:
	_state = p_state
	_engine = p_engine
	_siege_id = siege_id
	_bounty_face = 0
	var s: Dictionary = _engine.data.sieges[siege_id]
	_title_lbl.text = "🚨 【守城緊急動員】%s" % s["name"]
	_desc_lbl.text = "【%s】%s" % [s.get("advisor", "巴頓"), s["desc"]]

	_aid_check.visible = _state.king_aid_ready
	_aid_check.button_pressed = false

	for c in _bounty_box.get_children():
		c.queue_free()
	var grp := ButtonGroup.new()
	for amt in _engine.data.config["siegeEmergencyBounties"]:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grp
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		var actual: int = _engine.combat.get_actual_bounty_cost(_state, int(amt), false)
		b.text = "%d 金" % int(amt) if actual == int(amt) else "%d(實%d)" % [int(amt), actual]
		b.disabled = (_state.get_available_gold() < actual)
		b.button_pressed = (int(amt) == 0)
		b.pressed.connect(func():
			_bounty_face = int(amt)
			_refresh()
		)
		_bounty_box.add_child(b)

	_refresh()
	visible = true

func _refresh() -> void:
	var prev: Dictionary = _engine.combat.preview_siege(_state, _siege_id, _aid_check.button_pressed, _bounty_face)
	var ltxt := "🟢 綠燈（無傷大勝）" if prev["light"] == "GREEN" else ("🟡 黃燈（慘勝安全-12）" if prev["light"] == "YELLOW" else "🔴 紅燈（城破遭洗劫！）")
	var txt := "敵軍難度：[b]%d[/b]\n" % prev["difficulty"]
	txt += "我方守城總戰力：[b]%d[/b]\n" % prev["power"]
	txt += "預估戰況：%s\n" % ltxt
	txt += "本次急賞實付：%d 金（可用現金：%d 金）" % [prev["actualCost"], _state.get_available_gold()]
	_stats_lbl.text = txt
