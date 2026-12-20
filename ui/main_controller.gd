class_name MainController
extends Control

var data: DataLoader
var engine: TurnEngine
var save_mgr: SaveManager
var state: GameState

# UI References
var _hud_lbl: Label
var _badge_box: VBoxContainer
var _diorama: TerritoryDiorama
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _ap_lbl: Label
var _list_box: VBoxContainer
var _sub_faction_row: HBoxContainer
var _next_btn: Button

var _bottom_sheet: BottomSheetModal
var _exp_viewer: ExpeditionViewer
var _siege_modal: SiegeModal
var _brief_modal: EventAndBriefModal

var _active_tab: String = "DOMESTIC" # DOMESTIC / EXPEDITION / DIPLOMACY
var _active_faction: String = "ORDER" # ORDER / PIETY / COMMERCE / DEMON
var _pending_settle: Dictionary = {}
var _pending_extra_note: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	data = DataLoader.new()
	data.load_all("res://data/")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	engine = TurnEngine.new(data, rng)
	save_mgr = SaveManager.new()

	_build_layout()

	if save_mgr.has_save():
		var loaded := save_mgr.load_state()
		if loaded != null and loaded.game_over_reason == "":
			state = loaded
			var off := save_mgr.compute_and_apply_offline_bonus(state, data.config)
			_refresh_all()
			if int(off["hours"]) > 0:
				_brief_modal.show_offline_brief(off)
			return
	state = GameState.new()
	_refresh_all()
	_brief_modal.show_prologue()

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

func _build_layout() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# 1. Top Main HUD (5 survival bars)
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 74)
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.10, 0.11, 0.15, 0.98)
	hsb.border_color = Color(0.75, 0.65, 0.42)
	hsb.border_width_bottom = 2
	hsb.content_margin_left = 12
	hsb.content_margin_right = 12
	hsb.content_margin_top = 8
	hud_panel.add_theme_stylebox_override("panel", hsb)
	root_vbox.add_child(hud_panel)

	_hud_lbl = Label.new()
	_hud_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_lbl.add_theme_font_size_override("font_size", 15)
	_hud_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	hud_panel.add_child(_hud_lbl)

	# 2. Middle 2.5D Diorama Stage (~52% height)
	var stage_holder := Control.new()
	stage_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_holder.size_flags_stretch_ratio = 1.25
	root_vbox.add_child(stage_holder)

	_diorama = TerritoryDiorama.new()
	_diorama.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diorama.milestone_clicked.connect(func(): _brief_modal.show_milestone_panel(state, data.config))
	stage_holder.add_child(_diorama)

	# Top-left lightweight status badge strip
	_badge_box = VBoxContainer.new()
	_badge_box.position = Vector2(12, 12)
	_badge_box.add_theme_constant_override("separation", 4)
	stage_holder.add_child(_badge_box)

	# Top-right Border Map, Milestone & System Menu buttons
	var tr_box := VBoxContainer.new()
	tr_box.anchor_left = 1.0
	tr_box.anchor_right = 1.0
	tr_box.offset_left = -132
	tr_box.offset_right = -10
	tr_box.offset_top = 10
	tr_box.add_theme_constant_override("separation", 6)
	stage_holder.add_child(tr_box)

	var map_btn := Button.new()
	map_btn.text = "🗺 邊境圖"
	map_btn.custom_minimum_size = Vector2(120, 38)
	map_btn.pressed.connect(func(): _brief_modal.show_border_map(state))
	tr_box.add_child(map_btn)

	var ms_btn := Button.new()
	ms_btn.text = "🗿 無名界碑"
	ms_btn.custom_minimum_size = Vector2(120, 38)
	ms_btn.pressed.connect(func(): _brief_modal.show_milestone_panel(state, data.config))
	tr_box.add_child(ms_btn)

	var menu_btn := Button.new()
	menu_btn.text = "☰ 選單"
	menu_btn.custom_minimum_size = Vector2(120, 34)
	menu_btn.pressed.connect(func(): _brief_modal.show_system_menu(save_mgr.has_save()))
	tr_box.add_child(menu_btn)

	# Bottom-of-stage execution feedback toast (non-blocking)
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.anchor_left = 0.03
	_toast_panel.anchor_right = 0.97
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_top = -54
	_toast_panel.offset_bottom = -8
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl = Label.new()
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_toast_panel.add_child(_toast_lbl)
	stage_holder.add_child(_toast_panel)

	# 3. Bottom Thumb Drawer
	var drawer := PanelContainer.new()
	drawer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	drawer.size_flags_stretch_ratio = 1.0
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.11, 0.12, 0.16, 0.98)
	dsb.border_color = Color(0.68, 0.58, 0.38)
	dsb.border_width_top = 2
	dsb.content_margin_left = 12
	dsb.content_margin_right = 12
	dsb.content_margin_top = 8
	dsb.content_margin_bottom = 12
	drawer.add_theme_stylebox_override("panel", dsb)
	root_vbox.add_child(drawer)

	var dvbox := VBoxContainer.new()
	dvbox.add_theme_constant_override("separation", 8)
	drawer.add_child(dvbox)

	# Tab Row + AP counter
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	dvbox.add_child(tab_row)
	for td in [["DOMESTIC", "內政政令"], ["EXPEDITION", "冒險出征"], ["DIPLOMACY", "邊境外交"]]:
		var tb := Button.new()
		tb.text = td[1]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 40)
		tb.pressed.connect(func():
			_active_tab = td[0]
			_rebuild_list()
		)
		tab_row.add_child(tb)

	_ap_lbl = Label.new()
	_ap_lbl.custom_minimum_size = Vector2(96, 0)
	_ap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ap_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	tab_row.add_child(_ap_lbl)

	# Sub-faction bar for Diplomacy tab
	_sub_faction_row = HBoxContainer.new()
	_sub_faction_row.add_theme_constant_override("separation", 6)
	for fd in [["ORDER", "王國"], ["PIETY", "教團"], ["COMMERCE", "商會"], ["DEMON", "魔族"]]:
		var fb := Button.new()
		fb.text = fd[1]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 32)
		fb.pressed.connect(func():
			_active_faction = fd[0]
			_rebuild_list()
		)
		_sub_faction_row.add_child(fb)
	dvbox.add_child(_sub_faction_row)

	# Scrollable Action List
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvbox.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_box)

	# Primary Next Season Button
	_next_btn = Button.new()
	_next_btn.custom_minimum_size = Vector2(0, 54)
	_next_btn.add_theme_font_size_override("font_size", 19)
	_next_btn.pressed.connect(_on_next_season)
	dvbox.add_child(_next_btn)

	# Modals
	_bottom_sheet = BottomSheetModal.new()
	_bottom_sheet.decree_confirmed.connect(_on_decree_confirmed)
	_bottom_sheet.expedition_confirmed.connect(_on_expedition_confirmed)
	add_child(_bottom_sheet)

	_exp_viewer = ExpeditionViewer.new()
	_exp_viewer.finished.connect(func(): _refresh_all())
	add_child(_exp_viewer)

	_siege_modal = SiegeModal.new()
	_siege_modal.siege_launched.connect(_on_siege_launched)
	add_child(_siege_modal)

	_brief_modal = EventAndBriefModal.new()
	_brief_modal.event_choice_picked.connect(_on_event_choice)
	_brief_modal.brief_closed.connect(_on_brief_closed)
	_brief_modal.endless_selected.connect(func():
		state.endless_mode = true
		save_mgr.save_state(state)
		_refresh_all()
	)
	_brief_modal.restart_selected.connect(_reset_new_game)
	_brief_modal.new_game_confirmed.connect(_reset_new_game)
	add_child(_brief_modal)

func _reset_new_game() -> void:
	save_mgr.delete_save()
	state = GameState.new()
	_toast_panel.visible = false
	_toast_timer = 0.0
	_refresh_all()
	_brief_modal.show_prologue()

func _show_toast(msg: String, is_error: bool = false) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.68, 0.16, 0.16, 0.95) if is_error else Color(0.14, 0.42, 0.24, 0.95)
	sb.border_color = Color(1.0, 0.55, 0.50) if is_error else Color(0.55, 0.92, 0.65)
	sb.border_width_left = 2; sb.border_width_right = 2
	sb.border_width_top = 2; sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 12; sb.content_margin_right = 12
	sb.content_margin_top = 6; sb.content_margin_bottom = 6
	_toast_panel.add_theme_stylebox_override("panel", sb)
	_toast_lbl.text = ("✕ " if is_error else "✓ ") + msg
	_toast_panel.visible = true
	_toast_timer = 3.5

func _refresh_all() -> void:
	var s_name: String = data.config["seasonNames"][state.season]
	var gold_str: String = "%d(🔒%d)" % [state.get_available_gold(), state.frozen_gold_amount] if state.frozen_gold_amount > 0 else "%d" % state.gold
	var outer: int = state.get_outer_pop(data.config)
	var pop_str: String = "%d/%d(+%d外)" % [state.pop, state.get_inner_cap(data.config), outer] if outer > 0 else "%d/%d" % [state.pop, state.get_inner_cap(data.config)]
	_hud_lbl.text = "第%d年・%s ｜ 金:%s ｜ 糧:%d/%d\n人:%s ｜ 安全:%d ｜ 魔晶:%d(%d/3)" % [
		state.year, s_name, gold_str, state.food, state.get_granary_cap(data.config),
		pop_str, state.security, state.mana_crystal, state.mana_shards
	]
	_ap_lbl.text = "政令 %d/3" % state.ap_remaining

	var nxt_s: String = engine.get_next_season_name(state.season)
	var nxt_label: String = data.config["seasonNames"][nxt_s]
	var nxt_icon: String = "❄️ 寒冬(產糧減半)" if nxt_s == "WINTER" else ("🌾 秋收(1.2x)" if nxt_s == "AUTUMN" else nxt_label)
	_next_btn.text = "進入下一季節 → 下季：%s" % nxt_icon

	_rebuild_badges()
	_rebuild_list()
	_diorama.update_state(state, data.config)

func _rebuild_badges() -> void:
	for c in _badge_box.get_children():
		_badge_box.remove_child(c)
		c.queue_free()
	if state.merchant_loan_due_in > 0:
		_add_badge("🏦 商會借款：剩 %d 季還 125 金" % state.merchant_loan_due_in, Color(0.75, 0.24, 0.18))
	if state.active_futures != null or state.next_grain_price_hint != "":
		var ft := ""
		if state.active_futures != null:
			ft += "📈 期貨鎖定鄰居%s " % state.active_futures["target"]
		if state.next_grain_price_hint != "":
			var hm := { "LOW": "平", "MID": "常", "HIGH": "貴" }
			ft += "情報(75%%):下季糧%s" % hm.get(state.next_grain_price_hint, "")
		_add_badge(ft, Color(0.62, 0.44, 0.10))
	if state.futures_cooldown > 0:
		_add_badge("⏳ 期貨冷卻中（餘 %d 季）" % state.futures_cooldown, Color(0.45, 0.36, 0.18))
	if state.king_tax_active:
		_add_badge("👑 王國軍稅生效中（10%稅）", Color(0.20, 0.38, 0.68))
	if state.church_tithe_active:
		_add_badge("✝ 教團什一生效中（本季10%）", Color(0.58, 0.48, 0.16))
	if state.church_blessing_blocked:
		_add_badge("🚫 破門令：本季禁用教團祈福", Color(0.68, 0.16, 0.24))
	if state.has_golem_workshop:
		_add_badge("⚙ 魔像工坊運作中（每季耗1魔晶）", Color(0.46, 0.20, 0.62))
	if state.adv_injured_next_season:
		_add_badge("🩹 冒險者負傷（本季戰力減半）", Color(0.74, 0.20, 0.22))
	if state.dragon_state == "VAULT":
		_add_badge("🐉 巨龍睡銀庫（餘 %d 季）" % state.dragon_effect_turns, Color(0.70, 0.22, 0.18))
	elif state.dragon_state == "HILL":
		_add_badge("🐉 山頂龍威庇護（餘 %d 季）" % state.dragon_effect_turns, Color(0.70, 0.38, 0.14))
	elif state.dragon_warmed_winters > 0:
		_add_badge("🔥 龍息暖冬（餘 %d 冬）" % state.dragon_warmed_winters, Color(0.76, 0.38, 0.12))

func _add_badge(txt: String, col: Color) -> void:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.94)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.28)
	sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_width_top = 1; sb.border_width_bottom = 1
	sb.corner_radius_top_left = 6; sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6; sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 3; sb.content_margin_bottom = 3
	pc.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	pc.add_child(l)
	_badge_box.add_child(pc)

func _rebuild_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	_sub_faction_row.visible = (_active_tab == "DIPLOMACY")

	if _active_tab == "DOMESTIC":
		for dec in data.decrees:
			if dec["tab"] == "DOMESTIC":
				_add_decree_btn(dec)
	elif _active_tab == "DIPLOMACY":
		for dec in data.decrees:
			if dec["tab"] == "DIPLOMACY" and dec["faction"] == _active_faction:
				_add_decree_btn(dec)
	elif _active_tab == "EXPEDITION":
		for tgt in data.expeditions["targets"]:
			if tgt.has("requireFlag") and not state.ruin_discovered:
				continue
			if bool(tgt.get("oneTime", false)) and state.ruin_cleared:
				continue
			if tgt.has("requireGene"):
				var ok_g := true
				for gk in tgt["requireGene"].keys():
					if int(state.genes[gk]) < int(tgt["requireGene"][gk]):
						ok_g = false
				if not ok_g: continue
			if tgt.has("requireHeroRepelled") and state.hero_repelled_count < int(tgt["requireHeroRepelled"]):
				continue
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 48)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = "  ⚔ %s（難度 %d）" % [tgt["name"], int(tgt["difficulty"])]
			b.pressed.connect(func(): _bottom_sheet.open_expedition(state, engine, tgt["id"], false))
			_list_box.add_child(b)
			if bool(tgt.get("churchCrusadeEligible", false)) and not state.season_used_decrees.has("DEC_CHURCH_CRUSADE"):
				var cb := Button.new()
				cb.custom_minimum_size = Vector2(0, 40)
				cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				cb.text = "    ✝ 【聖殿免費清剿】%s（0金・虔誠+12）" % tgt["name"]
				cb.pressed.connect(func(): _bottom_sheet.open_expedition(state, engine, tgt["id"], true))
				_list_box.add_child(cb)

func _add_decree_btn(dec: Dictionary) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 48)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "  📜 %s" % dec["name"]
	b.pressed.connect(func(): _bottom_sheet.open_decree(state, engine, dec["id"]))
	_list_box.add_child(b)

func _on_decree_confirmed(decree_id: String, sub_choice: String, target_neighbor: String) -> void:
	var prev_gold: int = state.gold
	var prev_food: int = state.food
	var prev_pop: int = state.pop
	var prev_sec: int = state.security
	var prev_mana: int = state.mana_crystal
	var res := engine.execute_decree(state, decree_id, sub_choice, target_neighbor)
	if bool(res["ok"]):
		save_mgr.save_state(state)
		_refresh_all()
		var deltas: Array = []
		if state.gold != prev_gold: deltas.append("金%+d" % (state.gold - prev_gold))
		if state.food != prev_food: deltas.append("糧%+d" % (state.food - prev_food))
		if state.pop != prev_pop: deltas.append("人%+d" % (state.pop - prev_pop))
		if state.security != prev_sec: deltas.append("安%+d" % (state.security - prev_sec))
		if state.mana_crystal != prev_mana: deltas.append("魔%+d" % (state.mana_crystal - prev_mana))
		var d_str: String = ("（%s）" % " ".join(deltas)) if not deltas.is_empty() else ""
		_show_toast("%s %s" % [String(res.get("msg", "政令已執行")), d_str], false)
	else:
		_show_toast("政令執行失敗：%s" % String(res.get("reason", "條件不足")), true)

func _on_expedition_confirmed(target_id: String, bounty_face: int, supply_id: String, is_free_crusade: bool) -> void:
	var res := engine.execute_expedition(state, target_id, bounty_face, supply_id, is_free_crusade, false)
	if not bool(res.get("ok", false)):
		_show_toast("出征失敗：%s" % String(res.get("reason", "條件不足")), true)
		return
	save_mgr.save_state(state)
	_refresh_all()
	_exp_viewer.play_expedition(res)

func _on_next_season() -> void:
	_pending_extra_note = ""
	_pending_settle = engine.end_season(state)
	save_mgr.save_state(state)
	_refresh_all()

	var outcome: Dictionary = _pending_settle["outcome"]
	if outcome["type"] == "SIEGE":
		_siege_modal.open_siege(state, engine, outcome["id"])
	elif outcome["type"] == "EVENT":
		_brief_modal.show_event(state, data.events[outcome["id"]])
	else:
		_brief_modal.show_daily_brief(state, data.config, _pending_settle)

func _on_siege_launched(siege_id: String, use_king_aid: bool, emergency_bounty: int) -> void:
	var sres := engine.combat.resolve_siege(state, siege_id, use_king_aid, emergency_bounty)
	_pending_extra_note = "【守城戰報・%s】%s" % [sres["siegeName"], sres["summary"]]
	save_mgr.save_state(state)
	_refresh_all()
	_diorama.play_siege_vfx(sres["light"])
	get_tree().create_timer(3.0).timeout.connect(func():
		_brief_modal.show_daily_brief(state, data.config, _pending_settle, _pending_extra_note)
	)

func _on_event_choice(event_id: String, choice_id: String) -> void:
	var eres := engine.events.apply_event_choice(state, engine.combat, event_id, choice_id)
	if not bool(eres.get("ok", false)):
		_show_toast("事件選項失敗：%s" % String(eres.get("msg", "條件不足")), true)
		_brief_modal.show_event(state, data.events[event_id])
		return
	_pending_extra_note = String(eres.get("msg", ""))
	save_mgr.save_state(state)
	_refresh_all()
	var trig_siege: String = String(eres.get("triggerSiege", ""))
	if trig_siege != "":
		_siege_modal.open_siege(state, engine, trig_siege)
	else:
		_brief_modal.show_daily_brief(state, data.config, _pending_settle, _pending_extra_note)

func _on_brief_closed() -> void:
	if state.game_over_reason != "" or (state.achieved_ending != "" and not state.endless_mode):
		_brief_modal.show_ending_or_gameover(state)
