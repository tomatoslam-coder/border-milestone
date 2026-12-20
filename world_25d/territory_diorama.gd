class_name TerritoryDiorama
extends Control

signal milestone_clicked

# 10-key sprite swap registry (res://art/sprites/<key>.png)
var sprite_registry: Dictionary = {
	"keep_lv1": "res://art/sprites/keep_lv1.png",
	"keep_lv2": "res://art/sprites/keep_lv2.png",
	"milestone_wood": "res://art/sprites/milestone_wood.png",
	"granary": "res://art/sprites/granary.png",
	"tavern": "res://art/sprites/tavern.png",
	"arcane_lab": "res://art/sprites/arcane_lab.png",
	"ground_island": "res://art/sprites/ground_island.png",
	"portrait_mark": "res://art/sprites/portrait_mark.png",
	"portrait_lina": "res://art/sprites/portrait_lina.png",
	"portrait_barton": "res://art/sprites/portrait_barton.png"
}

var _textures: Dictionary = {}
var _state: GameState = null
var _config: Dictionary = {}
var _anim_t: float = 0.0
var _siege_vfx_timer: float = 0.0
var _siege_light: String = "GREEN"
var _milestone_rect: Rect2 = Rect2(310, 420, 100, 90)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	reload_sprites()
	set_process(true)

func reload_sprites() -> void:
	_textures.clear()
	for key in sprite_registry.keys():
		var path: String = String(sprite_registry[key])
		_textures[key] = _try_load_texture(path)
	queue_redraw()

static func _try_load_texture(path: String) -> Texture2D:
	if path == "" or not FileAccess.file_exists(path):
		return null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			return res
	return null

func _get_tex(key: String) -> Texture2D:
	return _textures.get(key, null)

func _draw_tex_bottom_center(tex: Texture2D, anchor_bottom: Vector2, disp_size: Vector2, mod: Color = Color.WHITE) -> void:
	var rect := Rect2(anchor_bottom.x - disp_size.x * 0.5, anchor_bottom.y - disp_size.y, disp_size.x, disp_size.y)
	draw_texture_rect(tex, rect, false, mod)

func update_state(p_state: GameState, p_config: Dictionary) -> void:
	_state = p_state
	_config = p_config
	queue_redraw()

func play_siege_vfx(light: String) -> void:
	_siege_light = light
	_siege_vfx_timer = 3.0

func _process(delta: float) -> void:
	_anim_t += delta
	if _siege_vfx_timer > 0.0:
		_siege_vfx_timer = max(0.0, _siege_vfx_timer - delta)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _milestone_rect.has_point(event.position):
			emit_signal("milestone_clicked")

func _iso(cx: float, cy: float, gx: float, gy: float, elev: float = 0.0) -> Vector2:
	# 2:1 Isometric projection (Tile 48x24, Thickness 18)
	var sx: float = cx + (gx - gy) * 24.0
	var sy: float = cy + (gx + gy) * 12.0 - elev * 18.0
	return Vector2(sx, sy)

func _draw_iso_box(cx: float, cy: float, gx: float, gy: float, w: float, d: float, h: float, top_col: Color, left_col: Color, right_col: Color, label: String = "") -> void:
	var p_top_n := _iso(cx, cy, gx, gy, h)
	var p_top_e := _iso(cx, cy, gx + w, gy, h)
	var p_top_s := _iso(cx, cy, gx + w, gy + d, h)
	var p_top_w := _iso(cx, cy, gx, gy + d, h)
	var p_bot_e := _iso(cx, cy, gx + w, gy, 0.0)
	var p_bot_s := _iso(cx, cy, gx + w, gy + d, 0.0)
	var p_bot_w := _iso(cx, cy, gx, gy + d, 0.0)

	draw_colored_polygon(PackedVector2Array([p_top_w, p_top_s, p_bot_s, p_bot_w]), left_col)
	draw_colored_polygon(PackedVector2Array([p_top_s, p_top_e, p_bot_e, p_bot_s]), right_col)
	draw_colored_polygon(PackedVector2Array([p_top_n, p_top_e, p_top_s, p_top_w]), top_col)
	draw_polyline(PackedVector2Array([p_top_n, p_top_e, p_top_s, p_top_w, p_top_n]), Color(0.18, 0.12, 0.08, 0.8), 1.5)

	if label != "":
		var font := ThemeDB.fallback_font
		var center := (p_top_n + p_top_s) * 0.5
		draw_string(font, center + Vector2(-label.length() * 6, 4), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.95))

func _draw() -> void:
	var sz := size
	var shake := Vector2.ZERO
	if _siege_vfx_timer > 0.0:
		shake = Vector2(sin(_anim_t * 45.0) * 5.0, cos(_anim_t * 38.0) * 4.0) * min(1.0, _siege_vfx_timer)
	var cx: float = sz.x * 0.5 + shake.x
	var cy: float = sz.y * 0.36 + shake.y

	# Sky backdrop & seasonal tint
	var sky_col := Color(0.16, 0.22, 0.30)
	var ground_col := Color(0.32, 0.50, 0.28)
	var island_mod := Color(1.0, 1.0, 1.0, 1.0)
	if _state != null:
		match _state.season:
			"AUTUMN":
				sky_col = Color(0.24, 0.20, 0.22)
				ground_col = Color(0.48, 0.44, 0.24)
				island_mod = Color(1.0, 0.90, 0.70, 1.0)
			"WINTER":
				sky_col = Color(0.18, 0.24, 0.34)
				ground_col = Color(0.74, 0.80, 0.86)
				island_mod = Color(0.84, 0.92, 1.0, 1.0)
			"SUMMER":
				sky_col = Color(0.14, 0.28, 0.42)
				ground_col = Color(0.28, 0.54, 0.26)
				island_mod = Color(1.0, 1.0, 1.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, sz), sky_col)

	if _state == null or _config.is_empty():
		return

	var font := ThemeDB.fallback_font

	# Northern horizon Demon Beacons (demonThreat >= 60)
	if _state.demon_threat >= 60:
		for i in range(3):
			var bx: float = sz.x * (0.28 + i * 0.22)
			var by: float = 52.0
			var pulse: float = 10.0 + sin(_anim_t * 5.0 + i) * 3.0
			draw_circle(Vector2(bx, by), pulse, Color(0.85, 0.15, 0.20, 0.65))
		draw_string(font, Vector2(sz.x * 0.5 - 52, 34), "▲ 北方魔氣烽火", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1.0, 0.45, 0.45))

	# Base 2.5D Isometric Island Diamond (-6..+6): width=576px, height=288px
	var island_tex := _get_tex("ground_island")
	if island_tex != null:
		var irec := Rect2(cx - 288.0, cy - 144.0, 576.0, 288.0)
		draw_texture_rect(island_tex, irec, false, island_mod)
	else:
		var g_n := _iso(cx, cy, -6, -6)
		var g_e := _iso(cx, cy, 6, -6)
		var g_s := _iso(cx, cy, 6, 6)
		var g_w := _iso(cx, cy, -6, 6)
		draw_colored_polygon(PackedVector2Array([g_n, g_e, g_s, g_w]), ground_col)
		draw_polyline(PackedVector2Array([g_n, g_e, g_s, g_w, g_n]), Color(0.2, 0.25, 0.18), 2.0)

	# Road leading to gate
	var r1 := _iso(cx, cy, 2.5, 2.5)
	var r2 := _iso(cx, cy, 5.8, 5.8)
	draw_line(r1, r2, Color(0.62, 0.54, 0.40), 14.0)
	if _state.has_king_road:
		draw_line(r1, r2, Color(0.82, 0.78, 0.68), 8.0)

	# Moat ring (has_moat)
	if _state.has_moat:
		var is_frozen: bool = (_state.season == "WINTER" and _state.dragon_warmed_winters <= 0)
		var moat_col := Color(0.85, 0.93, 1.0) if is_frozen else Color(0.20, 0.52, 0.78)
		var m_n := _iso(cx, cy, -3.6, -3.6)
		var m_e := _iso(cx, cy, 3.6, -3.6)
		var m_s := _iso(cx, cy, 3.6, 3.6)
		var m_w := _iso(cx, cy, -3.6, 3.6)
		draw_polyline(PackedVector2Array([m_n, m_e, m_s, m_w, m_n]), moat_col, 14.0)
		if not is_frozen:
			var rip_p := _iso(cx, cy, -3.6, 1.2)
			var rip_r: float = fmod(_anim_t * 16.0, 14.0) + 3.0
			draw_arc(rip_p, rip_r, 0, TAU, 16, Color(0.65, 0.95, 1.0, 0.7), 1.5)

	# Outer Farms & Moving Cows (outerPop > 0)
	var outer_pop: int = _state.get_outer_pop(_config)
	if outer_pop > 0:
		var patches: int = clampi(int(ceil(float(outer_pop) / 15.0)), 1, 4)
		var coords: Array = [Vector2(-5.2, 2.2), Vector2(-4.2, 3.6), Vector2(2.6, 4.2), Vector2(4.0, 2.8)]
		for i in range(patches):
			var p: Vector2 = coords[i]
			_draw_iso_box(cx, cy, p.x, p.y, 1.4, 1.4, 0.12, Color(0.82, 0.70, 0.28), Color(0.62, 0.50, 0.20), Color(0.55, 0.44, 0.18), "農牧")
			var cow_pos := _iso(cx, cy, p.x + 0.7 + sin(_anim_t * 1.5 + i) * 0.25, p.y + 0.7, 0.2)
			draw_circle(cow_pos, 4.5, Color(0.98, 0.96, 0.92))
			draw_circle(cow_pos + Vector2(2, -1), 1.8, Color(0.15, 0.12, 0.10))

	# Arcane Lab Tower (arcane_lab_lv >= 1) — drawn behind keep
	if _state.arcane_lab_lv >= 1:
		var a_lbl := "書齋Lv.%d" % _state.arcane_lab_lv
		var a_tex := _get_tex("arcane_lab")
		if a_tex != null:
			var a_anchor := _iso(cx, cy, -0.1, -2.0, 0.0)
			_draw_tex_bottom_center(a_tex, a_anchor, Vector2(96.0, 72.0))
			draw_string(font, a_anchor + Vector2(-a_lbl.length() * 6, -76), a_lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.95))
		else:
			_draw_iso_box(cx, cy, -1.2, -3.1, 1.1, 1.1, 1.8 + _state.arcane_lab_lv * 0.5, Color(0.32, 0.52, 0.95), Color(0.24, 0.36, 0.68), Color(0.18, 0.28, 0.56), a_lbl)
		var rune_p := _iso(cx, cy, -0.6, -2.5, 2.5 + _state.arcane_lab_lv * 0.5)
		draw_circle(rune_p + Vector2(cos(_anim_t * 3.0) * 8.0, sin(_anim_t * 3.0) * 4.0), 3.5, Color(0.55, 0.90, 1.0))

	# Granary (granary_lv >= 2)
	if _state.granary_lv >= 2:
		var g_lbl := "大糧倉Lv.%d" % _state.granary_lv
		var g_tex := _get_tex("granary")
		if g_tex != null:
			var g_anchor := _iso(cx, cy, -1.8, 0.3, 0.0)
			_draw_tex_bottom_center(g_tex, g_anchor, Vector2(104.0, 78.0))
			draw_string(font, g_anchor + Vector2(-g_lbl.length() * 6, -82), g_lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.95))
		else:
			_draw_iso_box(cx, cy, -3.1, -1.0, 1.3, 1.3, 1.0 + _state.granary_lv * 0.25, Color(0.76, 0.64, 0.42), Color(0.58, 0.48, 0.32), Color(0.48, 0.38, 0.26), g_lbl)
		if _state.food >= _state.get_granary_cap(_config):
			var sack_p := _iso(cx, cy, -3.2, 0.6, 0.2)
			draw_circle(sack_p, 6.0, Color(0.92, 0.80, 0.35))

	# Central Keep (Lv.1..4; lv3/lv4 reuse keep_lv2 texture when available)
	var kh: float = 1.2 + float(_state.keep_lv) * 0.65
	var k_name: String = "Lv.%d %s" % [_state.keep_lv, _config["keepLevels"][str(_state.keep_lv)]["name"]]
	var keep_key: String = "keep_lv1" if _state.keep_lv == 1 else "keep_lv2"
	var keep_tex := _get_tex(keep_key)
	if keep_tex != null:
		var k_anchor := _iso(cx, cy, 1.5, 1.5, 0.0)
		_draw_tex_bottom_center(keep_tex, k_anchor, Vector2(192.0, 144.0))
		draw_string(font, k_anchor + Vector2(-k_name.length() * 6, -148), k_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.98))
	else:
		var k_top := Color(0.68, 0.42, 0.30) if _state.keep_lv == 1 else (Color(0.75, 0.30, 0.25) if _state.keep_lv >= 4 else Color(0.64, 0.66, 0.70))
		var k_left := Color(0.52, 0.46, 0.40) if _state.keep_lv == 1 else Color(0.50, 0.54, 0.58)
		var k_right := Color(0.42, 0.36, 0.32) if _state.keep_lv == 1 else Color(0.40, 0.44, 0.48)
		_draw_iso_box(cx, cy, -1.5, -1.5, 3.0, 3.0, kh, k_top, k_left, k_right, k_name)

	# Guard flags (guard_lv >= 2)
	if _state.guard_lv >= 2:
		for gx_off in [-1.4, 1.4]:
			var fp := _iso(cx, cy, gx_off, 1.4, kh)
			draw_line(fp, fp + Vector2(0, -18), Color(0.9, 0.9, 0.9), 2.0)
			draw_colored_polygon(PackedVector2Array([fp + Vector2(0, -18), fp + Vector2(12, -14), fp + Vector2(0, -10)]), Color(0.22, 0.48, 0.88))

	# Tavern & Forge (tavern_lv >= 1)
	if _state.tavern_lv >= 1:
		var t_lbl := "酒館Lv.%d" % _state.tavern_lv
		var t_tex := _get_tex("tavern")
		if t_tex != null:
			var t_anchor := _iso(cx, cy, 3.1, 0.0, 0.0)
			_draw_tex_bottom_center(t_tex, t_anchor, Vector2(104.0, 78.0))
			draw_string(font, t_anchor + Vector2(-t_lbl.length() * 6, -82), t_lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.95))
		else:
			_draw_iso_box(cx, cy, 1.7, -1.4, 1.4, 1.4, 0.9 + _state.tavern_lv * 0.25, Color(0.84, 0.48, 0.22), Color(0.66, 0.38, 0.20), Color(0.54, 0.30, 0.16), t_lbl)
		var sm_p := _iso(cx, cy, 2.3, -0.8, 1.6 + _state.tavern_lv * 0.25)
		var sm_y: float = fmod(_anim_t * 18.0, 22.0)
		draw_circle(sm_p + Vector2(sin(_anim_t * 2.0) * 3.0, -sm_y), 5.0, Color(0.95, 0.95, 0.95, 0.55))

	# Route Landmark BLD_ROUTE (dominant gene >= 40)
	var dom40: String = _state.get_dominant_gene(40, _config)
	if dom40 != "":
		var r_col := Color(0.30, 0.52, 0.85)
		var r_lbl := "王室牌樓"
		if dom40 == "piety":
			r_col = Color(0.95, 0.88, 0.55); r_lbl = "聖輝教堂"
		elif dom40 == "commerce":
			r_col = Color(0.92, 0.72, 0.20); r_lbl = "商會交易所"
		elif dom40 == "demon":
			r_col = Color(0.58, 0.22, 0.72); r_lbl = "魔像工坊"
		_draw_iso_box(cx, cy, 1.8, 0.8, 1.3, 1.3, 1.5, r_col, r_col.darkened(0.2), r_col.darkened(0.35), r_lbl)

	# THE BORDER MILESTONE (《無名界碑》) at front gate — clickable!
	var dom20: String = _state.get_dominant_gene(20, _config)
	var ms_col := Color(0.62, 0.50, 0.36)
	var ms_lbl := "無名界碑(木)"
	if dom40 == "order":
		ms_col = Color(0.35, 0.60, 0.95); ms_lbl = "王室界碑"
	elif dom40 == "piety":
		ms_col = Color(0.98, 0.92, 0.62); ms_lbl = "聖輝界碑"
	elif dom40 == "commerce":
		ms_col = Color(0.96, 0.78, 0.22); ms_lbl = "金幣界碑"
	elif dom40 == "demon":
		ms_col = Color(0.68, 0.25, 0.88); ms_lbl = "魔晶黑碑"
	elif dom20 != "":
		ms_lbl = "無名界碑"

	var ms_pos := _iso(cx, cy, 2.2, 2.2, 0.0)
	_milestone_rect = Rect2(ms_pos + Vector2(-46, -68), Vector2(92, 82))
	if _state.get_dominant_gene(80, _config) != "":
		draw_circle(ms_pos + Vector2(0, -24), 26.0 + sin(_anim_t * 4.0) * 3.0, Color(ms_col.r, ms_col.g, ms_col.b, 0.35))
	var ms_tex := _get_tex("milestone_wood")
	if ms_tex != null:
		var ms_mod := Color.WHITE if dom40 == "" else ms_col.lightened(0.2)
		_draw_tex_bottom_center(ms_tex, ms_pos + Vector2(0, 6), Vector2(48.0, 72.0), ms_mod)
	else:
		_draw_iso_box(cx, cy, 1.9, 1.9, 0.6, 0.6, 1.4, ms_col, ms_col.darkened(0.2), ms_col.darkened(0.35), "")
	draw_string(font, ms_pos + Vector2(-34, 18), "【%s】" % ms_lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(1.0, 0.96, 0.75))

	# NE Goblin Campfire (goblin_pressure >= 35)
	if _state.goblin_pressure >= 35:
		var gp := _iso(cx, cy, 4.4, -4.2, 0.2)
		draw_circle(gp, 7.0 + sin(_anim_t * 8.0) * 2.0, Color(0.98, 0.45, 0.12))
		var g_txt := "哥布林戰旗!" if _state.goblin_pressure >= 60 else "哥布林營火"
		draw_string(font, gp + Vector2(-32, -14), g_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.65, 1.0, 0.55))

	# Slime Anomaly Puddles (slime_anomaly >= 40)
	if _state.slime_anomaly >= 40:
		var sp := _iso(cx, cy, -4.5, -3.5, 0.1)
		draw_circle(sp, 11.0, Color(0.45, 0.35, 0.92, 0.75))
		draw_circle(sp + Vector2(10, 6), 7.0, Color(0.55, 0.45, 0.98, 0.8))
		draw_string(font, sp + Vector2(-28, -14), "史萊姆黏液", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.75, 0.75, 1.0))

	# Approaching Hero Golden Banner (hero_state == APPROACHING)
	if _state.hero_state == "APPROACHING":
		var hp := _iso(cx, cy, 5.0, 5.0, 0.3)
		draw_line(hp, hp + Vector2(0, -28), Color(1.0, 0.9, 0.3), 2.5)
		draw_colored_polygon(PackedVector2Array([hp + Vector2(0, -28), hp + Vector2(18, -22), hp + Vector2(0, -16)]), Color(1.0, 0.85, 0.15))
		draw_string(font, hp + Vector2(-32, -32), "⚔ 勇者金旗逼近", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(1.0, 0.92, 0.4))

	# Dragon Perched (VAULT / HILL)
	if _state.dragon_state == "VAULT":
		var dp := _iso(cx, cy, 0.0, 0.0, kh + 0.6)
		draw_circle(dp, 18.0, Color(0.88, 0.22, 0.18))
		draw_string(font, dp + Vector2(-34, -22 - fmod(_anim_t * 10.0, 10.0)), "🐉 赤龍睡銀庫 Zzz", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1.0, 0.72, 0.45))
	elif _state.dragon_state == "HILL":
		var dp := _iso(cx, cy, -4.8, -4.8, 1.2)
		draw_circle(dp, 18.0, Color(0.88, 0.22, 0.18))
		draw_string(font, dp + Vector2(-32, -22), "🐉 山頂龍威庇護", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1.0, 0.72, 0.45))

	# 3-Second Siege VFX Overlay
	if _siege_vfx_timer > 0.0:
		var gate_p := _iso(cx, cy, 2.0, 2.0, 0.5)
		var vcol := Color(0.3, 1.0, 0.4) if _siege_light == "GREEN" else (Color(1.0, 0.8, 0.2) if _siege_light == "YELLOW" else Color(1.0, 0.25, 0.2))
		for k in range(6):
			var ang: float = _anim_t * 6.0 + k * 1.05
			draw_circle(gate_p + Vector2(cos(ang) * 28.0, sin(ang) * 16.0), 6.0, vcol)
		draw_string(font, gate_p + Vector2(-40, -34), "⚔ 城門激戰中！", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color(1, 0.95, 0.5))
