class_name BottomSheetModal
extends Control

signal decree_confirmed(decree_id: String, sub_choice: String, target_neighbor: String)
signal expedition_confirmed(target_id: String, bounty_face: int, supply_id: String, is_free_crusade: bool)
signal closed

var _panel: PanelContainer
var _title_lbl: Label
var _desc_lbl: Label
var _options_box: VBoxContainer
var _preview_lbl: RichTextLabel
var _confirm_btn: Button

var _mode: String = "" # "DECREE" or "EXPEDITION"
var _state: GameState
var _engine: TurnEngine
var _decree_id: String = ""
var _sub_choice: String = ""
var _target_neighbor: String = "A"
var _exp_target_id: String = ""
var _exp_bounty: int = 40
var _exp_supply: String = "NONE"
var _exp_free_crusade: bool = false

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.07, 0.65)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_sheet()
	)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.42
	_panel.anchor_bottom = 1.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.18, 0.98)
	sb.border_color = Color(0.75, 0.65, 0.42)
	sb.border_width_top = 3
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	top_row.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = " ✕ "
	close_btn.custom_minimum_size = Vector2(44, 38)
	close_btn.pressed.connect(close_sheet)
	top_row.add_child(close_btn)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 15)
	_desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.90))
	vbox.add_child(_desc_lbl)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_options_box)

	_preview_lbl = RichTextLabel.new()
	_preview_lbl.bbcode_enabled = true
	_preview_lbl.custom_minimum_size = Vector2(0, 150)
	_preview_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_preview_lbl)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(0, 56)
	_confirm_btn.add_theme_font_size_override("font_size", 19)
	_confirm_btn.pressed.connect(_on_confirm)
	vbox.add_child(_confirm_btn)

func open_decree(p_state: GameState, p_engine: TurnEngine, decree_id: String) -> void:
	_mode = "DECREE"
	_state = p_state
	_engine = p_engine
	_decree_id = decree_id
	_target_neighbor = "A"
	var dec: Dictionary = _engine.data.decrees_by_id[decree_id]
	_title_lbl.text = dec["name"]
	_desc_lbl.text = dec["shortDesc"]
	_clear_options()

	var subs: Array = dec.get("subChoices", [])
	_sub_choice = subs[0]["id"] if not subs.is_empty() else ""
	if not subs.is_empty():
		var grp := ButtonGroup.new()
		for sc in subs:
			var b := Button.new()
			b.toggle_mode = true
			b.button_group = grp
			b.text = sc["label"]
			b.custom_minimum_size = Vector2(0, 42)
			b.button_pressed = (sc["id"] == _sub_choice)
			b.pressed.connect(func():
				_sub_choice = sc["id"]
				_refresh_preview()
			)
			_options_box.add_child(b)

	if bool(dec.get("targetNeighbor", false)):
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		_options_box.add_child(hbox)
		var grp_n := ButtonGroup.new()
		for nb in [["A", "東林男爵(A) 財:%d" % _state.neighbor_a_wealth], ["B", "鐵谷子爵(B) 財:%d" % _state.neighbor_b_wealth]]:
			var b := Button.new()
			b.toggle_mode = true
			b.button_group = grp_n
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 42)
			b.text = nb[1]
			b.button_pressed = (nb[0] == _target_neighbor)
			b.pressed.connect(func():
				_target_neighbor = nb[0]
				_refresh_preview()
			)
			hbox.add_child(b)

	_refresh_preview()
	visible = true

func open_expedition(p_state: GameState, p_engine: TurnEngine, target_id: String, free_crusade: bool = false) -> void:
	_mode = "EXPEDITION"
	_state = p_state
	_engine = p_engine
	_exp_target_id = target_id
	_exp_bounty = 0 if free_crusade else 40
	_exp_supply = "NONE"
	_exp_free_crusade = free_crusade
	var tgt: Dictionary = _engine.data.expeditions_by_id[target_id]
	_title_lbl.text = ("【聖殿免費清剿】" if free_crusade else "【冒險出征】") + tgt["name"]
	_desc_lbl.text = tgt["desc"]
	_clear_options()

	if not free_crusade:
		var b_lbl := Label.new()
		b_lbl.text = "選擇懸賞金面額："
		_options_box.add_child(b_lbl)
		var b_row := HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 8)
		_options_box.add_child(b_row)
		var grp_b := ButtonGroup.new()
		for bp in _engine.data.expeditions["bountyPresets"]:
			var b := Button.new()
			b.toggle_mode = true
			b.button_group = grp_b
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 40)
			b.text = "%d 金" % int(bp)
			b.button_pressed = (int(bp) == _exp_bounty)
			b.pressed.connect(func():
				_exp_bounty = int(bp)
				_refresh_preview()
			)
			b_row.add_child(b)

		var s_lbl := Label.new()
		s_lbl.text = "選擇城主補給："
		_options_box.add_child(s_lbl)
		var s_row := HBoxContainer.new()
		s_row.add_theme_constant_override("separation", 8)
		_options_box.add_child(s_row)
		var grp_s := ButtonGroup.new()
		for sp in _engine.data.expeditions["supplies"]:
			var b := Button.new()
			b.toggle_mode = true
			b.button_group = grp_s
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 40)
			b.text = "%s (+%d)" % [sp["name"], int(sp["powerBonus"])]
			b.button_pressed = (sp["id"] == _exp_supply)
			b.pressed.connect(func():
				_exp_supply = sp["id"]
				_refresh_preview()
			)
			s_row.add_child(b)

	_refresh_preview()
	visible = true

func _refresh_preview() -> void:
	if _mode == "DECREE":
		var prev: Dictionary = _engine.preview_decree_warnings(_state, _decree_id, _sub_choice, _target_neighbor)
		if not bool(prev["ok"]):
			_preview_lbl.text = "[color=#ff6666]無法執行：%s[/color]" % prev["reason"]
			_confirm_btn.disabled = true
			_confirm_btn.text = "條件不足"
			return
		var d: Dictionary = prev["deltas"]
		var txt := "[b]【3 秒心算預覽】[/b]\n"
		txt += "金幣 %+d ｜ 糧食 %+d ｜ 人口 %+d ｜ 安全 %+d ｜ 魔晶 %+d\n" % [d["gold"], d["food"], d["pop"], d["security"], d["mana"]]
		var warns: Array = prev["warnings"]
		if not warns.is_empty():
			txt += "\n[color=#ffcc55]" + "\n".join(warns) + "[/color]"
		else:
			txt += "\n[color=#88dd99]✓ 無即時連鎖風險警告[/color]"
		_preview_lbl.text = txt
		_confirm_btn.disabled = false
		_confirm_btn.text = "確認頒布政令（耗 1 政令點）"
	else:
		var prev: Dictionary = _engine.combat.preview_expedition(_state, _exp_target_id, _exp_bounty, _exp_supply, _exp_free_crusade)
		var light_txt := "🟢 確定大勝（無傷）" if prev["light"] == "GREEN" else ("🟡 慘勝（下季戰力減半）" if prev["light"] == "YELLOW" else "🔴 確定擊退（安全 -8）")
		var can_pay: bool = _state.ap_remaining > 0 and _state.get_available_gold() >= int(prev["goldCost"]) and _state.mana_crystal >= int(prev["manaCost"])
		var txt := "[b]【出征戰力評估】[/b]\n"
		txt += "我方戰力 [b]%d[/b] vs 敵巢難度 [b]%d[/b] → %s\n" % [prev["power"], prev["difficulty"], light_txt]
		txt += "實付消耗：金幣 [b]%d[/b] ｜ 魔晶 [b]%d[/b]\n" % [prev["goldCost"], prev["manaCost"]]
		if not can_pay:
			txt += "\n[color=#ff6666]政令點、可用金幣或魔晶不足！[/color]"
		_preview_lbl.text = txt
		_confirm_btn.disabled = not can_pay
		_confirm_btn.text = "確認發佈委託出征（耗 1 政令點）"

func _on_confirm() -> void:
	visible = false
	if _mode == "DECREE":
		emit_signal("decree_confirmed", _decree_id, _sub_choice, _target_neighbor)
	else:
		emit_signal("expedition_confirmed", _exp_target_id, _exp_bounty, _exp_supply, _exp_free_crusade)

func close_sheet() -> void:
	visible = false
	emit_signal("closed")

func _clear_options() -> void:
	for c in _options_box.get_children():
		c.queue_free()
