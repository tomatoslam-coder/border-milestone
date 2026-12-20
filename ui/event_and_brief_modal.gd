class_name EventAndBriefModal
extends Control

signal event_choice_picked(event_id: String, choice_id: String)
signal brief_closed
signal endless_selected
signal restart_selected
signal new_game_confirmed

const PORTRAIT_PATHS: Dictionary = {
	"馬克": "res://art/sprites/portrait_mark.png",
	"莉娜": "res://art/sprites/portrait_lina.png",
	"巴頓": "res://art/sprites/portrait_barton.png"
}

var _portrait_rect: TextureRect
var _title_lbl: Label
var _advisor_tag: Label
var _body_lbl: RichTextLabel
var _btn_box: VBoxContainer

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.74)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.05
	panel.anchor_right = 0.95
	panel.anchor_top = 0.14
	panel.anchor_bottom = 0.86
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.14, 0.17, 0.98)
	sb.border_color = Color(0.80, 0.70, 0.48)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Header row with optional advisor portrait
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	vbox.add_child(header_row)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(84, 84)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.visible = false
	header_row.add_child(_portrait_rect)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 4)
	header_row.add_child(title_col)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	title_col.add_child(_title_lbl)

	_advisor_tag = Label.new()
	_advisor_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_advisor_tag.add_theme_font_size_override("font_size", 14)
	_advisor_tag.add_theme_color_override("font_color", Color(0.68, 0.82, 0.95))
	title_col.add_child(_advisor_tag)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_body_lbl)

	_btn_box = VBoxContainer.new()
	_btn_box.size_flags_vertical = Control.SIZE_SHRINK_END
	_btn_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_btn_box)

func _set_advisor_portrait(advisor_hint: String) -> void:
	var tex: Texture2D = null
	for k in PORTRAIT_PATHS.keys():
		if advisor_hint.find(k) != -1:
			var p: String = PORTRAIT_PATHS[k]
			if FileAccess.file_exists(p) and ResourceLoader.exists(p):
				var res := ResourceLoader.load(p)
				if res is Texture2D:
					tex = res
			break
	if tex != null:
		_portrait_rect.texture = tex
		_portrait_rect.visible = true
	else:
		_portrait_rect.texture = null
		_portrait_rect.visible = false

func show_prologue() -> void:
	_clear_btns()
	_set_advisor_portrait("巴頓")
	_title_lbl.text = "【第 1 年・春｜荒地立碑】"
	_advisor_tag.text = "幕僚班底：老帳房・馬克 ｜ 情報販子・莉娜 ｜ 老衛隊長・巴頓"
	_body_lbl.text = "巴頓將領主印章放上木桌：\n「王國把這塊夾在魔領與荒林之間的爛地丟給您，沒給援軍，只給了一百二十枚金幣與四十張要吃飯的嘴。」\n\n馬克撥響算盤：\n「城內最多住五十人，多出來的領民會自己跑去城外開墾養牛——賺得多，但也招哥布林。怎麼選，您自己定。」\n\n[color=#ffd27d]提示：點擊城門口《無名界碑》可檢視 4 條路線基因；每季擁有 3 點政令點數。[/color]"
	_add_btn("接過印章，開始執政", func(): visible = false; emit_signal("brief_closed"))
	visible = true

func show_event(state: GameState, evt: Dictionary) -> void:
	_clear_btns()
	var adv_name: String = String(evt.get("advisor", "馬克"))
	_set_advisor_portrait(adv_name)
	_title_lbl.text = "📜 " + evt["title"]
	_advisor_tag.text = "匯報幕僚：%s" % adv_name
	_body_lbl.text = evt["body"]
	for ch in evt["choices"]:
		var req_c: int = int(ch.get("requireCommerce", 0))
		var cost_g: int = int(ch.get("costGold", 0))
		var cost_f: int = int(ch.get("costFood", 0))
		var cost_m: int = int(ch.get("costMana", 0))
		var locked: bool = (int(state.genes["commerce"]) < req_c) or (cost_g > 0 and state.get_available_gold() < cost_g) or (state.food < cost_f) or (state.mana_crystal < cost_m)
		var b := _add_btn(ch["label"], func():
			visible = false
			emit_signal("event_choice_picked", evt["id"], ch["id"])
		)
		b.disabled = locked
	visible = true

func show_daily_brief(state: GameState, config: Dictionary, settle: Dictionary, extra_note: String = "") -> void:
	_clear_btns()
	_set_advisor_portrait("馬克")
	var s_name: String = config["seasonNames"][state.season]
	_title_lbl.text = "📰 領地日報｜第 %d 年・%s" % [state.year, s_name]
	_advisor_tag.text = "老帳房・馬克 與 情報販子・莉娜 聯合呈報"
	var txt := "[b]【本季帳本結算】[/b]\n"
	txt += "糧食產出 +%d / 消耗 -%d（結餘 %d / %d）\n" % [settle["foodProd"], settle["foodCons"], state.food, state.get_granary_cap(config)]
	txt += "基礎稅 +%d ｜ 酒館 +%d ｜ 維護 -%d ｜ 王國稅 -%d ｜ 什一 -%d\n" % [settle["baseTax"], settle["advIncome"], settle["upkeep"], settle["kingTax"], settle["churchTithe"]]
	if settle["natPop"] > 0:
		txt += "自然移民增長：+%d 人\n" % settle["natPop"]
	if settle["futuresLog"] != "":
		txt += "[color=#ffd27d]・%s[/color]\n" % settle["futuresLog"]
	if settle["loanLog"] != "":
		txt += "[color=#ff8877]・%s[/color]\n" % settle["loanLog"]
	if extra_note != "":
		txt += "[color=#99ddff]・%s[/color]\n" % extra_note
	txt += "\n[b]【邊境頭條】[/b]\n"
	for hl in settle["outcome"]["headlines"]:
		txt += "• " + String(hl) + "\n"
	_body_lbl.text = txt
	_add_btn("批閱完畢，進入本季執政", func(): visible = false; emit_signal("brief_closed"))
	visible = true

func show_offline_brief(bonus: Dictionary) -> void:
	_clear_btns()
	_set_advisor_portrait("馬克")
	_title_lbl.text = "🌙 領地離線日報（離開 %d 小時）" % bonus["hours"]
	_advisor_tag.text = "老帳房・馬克"
	_body_lbl.text = "您不在的這段時間，城裡一切太平，絕無偷襲與餓死。\n\n[color=#99ee99]安全離線補貼：+%d 金幣 ｜ +%d 魔晶碎片[/color]" % [bonus["gold"], bonus["shards"]]
	_add_btn("領取補貼", func(): visible = false; emit_signal("brief_closed"))
	visible = true

func show_milestone_panel(state: GameState, config: Dictionary) -> void:
	_clear_btns()
	_set_advisor_portrait("")
	var dom: String = state.get_dominant_gene(20, config)
	var dom_name := "尚無主導路線（草根荒地）"
	if dom == "order": dom_name = "王國秩序（正規傭兵團）"
	elif dom == "piety": dom_name = "聖輝虔誠（聖輝騎士團・對魔×1.25）"
	elif dom == "commerce": dom_name = "商會暗網（盜賊賞金獵人・戰利品×1.2）"
	elif dom == "demon": dom_name = "魔族掠奪（魔族角鬥士・懸賞減半 / 安全上限-15）"

	_title_lbl.text = "🗿 《無名界碑》路線基因與職業生態"
	_advisor_tag.text = "當前主導：%s" % dom_name
	var txt := ""
	txt += "王國秩序 (order)：[b]%d[/b] / 100（本季已增 %d/12）\n" % [state.genes["order"], state.season_gene_gained["order"]]
	txt += "聖輝虔誠 (piety)：[b]%d[/b] / 100（本季已增 %d/12｜聖戰遠征 %d/3）\n" % [state.genes["piety"], state.season_gene_gained["piety"], state.holy_purge_count]
	txt += "商會暗網 (commerce)：[b]%d[/b] / 100（本季已增 %d/12｜吞併鄰居 %d/2）\n" % [state.genes["commerce"], state.season_gene_gained["commerce"], state.annexed_neighbors]
	txt += "魔族掠奪 (demon)：[b]%d[/b] / 100（本季已增 %d/12｜擊退勇者 %d 次）\n\n" % [state.genes["demon"], state.season_gene_gained["demon"], state.hero_repelled_count]
	txt += "[color=#cccccc]註：基因 ≤ -20 將觸發該勢力徹底敵對反制；≥ 40 界碑與路線地標蛻變；≥ 80 達標終局門檻。[/color]"
	_body_lbl.text = txt
	_add_btn("關閉", func(): visible = false)
	visible = true

func show_border_map(state: GameState) -> void:
	_clear_btns()
	_set_advisor_portrait("莉娜")
	_title_lbl.text = "🗺 邊境 6 節點戰略捲軸（3 色燈號）"
	_advisor_tag.text = "情報販子・莉娜 即時標記"
	var l_a := "🔴 已吞併" if state.neighbor_a_annexed else ("🔴 淪陷" if state.neighbor_a_fallen else ("🟡 破產告急(%d/3季)" % state.neighbor_a_bankrupt_seasons if state.neighbor_a_wealth < 20 else "🟢 穩健"))
	var l_b := "🔴 已吞併" if state.neighbor_b_annexed else ("🔴 淪陷" if state.neighbor_b_fallen else ("🟡 破產告急(%d/3季)" % state.neighbor_b_bankrupt_seasons if state.neighbor_b_wealth < 20 else "🟢 穩健"))
	var l_k := "🔴 徹底敵對" if int(state.genes["order"]) <= -20 else ("🟢 友善" if int(state.genes["order"]) >= 20 else "🟡 觀望")
	var l_c := "🔴 徹底敵對" if int(state.genes["piety"]) <= -20 else ("🟢 友善" if int(state.genes["piety"]) >= 20 else "🟡 觀望")
	var l_m := "🔴 金融封鎖" if int(state.genes["commerce"]) <= -20 else ("🟢 友善" if int(state.genes["commerce"]) >= 20 else "🟡 觀望")
	var l_d := "🔴 攻城警戒" if state.demon_threat >= 60 else "🟡 冷戰拉鋸"

	var txt := ""
	txt += "1. 東林男爵領 (A)：%s ｜ 財力 %d\n" % [l_a, state.neighbor_a_wealth]
	txt += "2. 鐵谷子爵領 (B)：%s ｜ 財力 %d\n" % [l_b, state.neighbor_b_wealth]
	txt += "3. 王國邊境要塞：%s ｜ 關係 %d\n" % [l_k, state.genes["order"]]
	txt += "4. 聖輝修道院：%s ｜ 關係 %d\n" % [l_c, state.genes["piety"]]
	txt += "5. 自由商會分會：%s ｜ 關係 %d\n" % [l_m, state.genes["commerce"]]
	txt += "6. 魔王北境前哨：%s ｜ 威脅 %d / 100\n\n" % [l_d, state.demon_threat]
	txt += "[b]【三大魔獸生態壓力】[/b]\n"
	txt += "哥布林壓力：%d/100 ｜ 史萊姆異變：%d/100\n\n" % [state.goblin_pressure, state.slime_anomaly]
	txt += "[b]【巡遊與敵對冷卻查閱】[/b]\n"
	txt += "勇者狀態：%s（冷卻餘 %d 季）\n" % [state.hero_state, state.hero_cooldown]
	txt += "巨龍狀態：%s（造訪冷卻餘 %d 季）\n" % [state.dragon_state, state.dragon_cooldown]
	txt += "敵對休戰冷卻：王國 %d 季 ｜ 教團 %d 季 ｜ 商會 %d 季" % [
		int(state.hostile_siege_cooldown.get("order", 0)),
		int(state.hostile_siege_cooldown.get("piety", 0)),
		int(state.hostile_siege_cooldown.get("commerce", 0))
	]
	_body_lbl.text = txt
	_add_btn("收起邊境圖", func(): visible = false)
	visible = true

func show_system_menu(has_save: bool) -> void:
	_clear_btns()
	_set_advisor_portrait("")
	_title_lbl.text = "☰ 領主系統選單"
	_advisor_tag.text = "存檔狀態：%s" % ("已有本機存檔（自動保存）" if has_save else "尚未建立存檔")
	_body_lbl.text = "本遊戲於每次政令執行與季節結算後自動寫入本機存檔。\n\n如需從第 1 年・春重新開始，請點選下方「開新局」。"
	_add_btn("開新局（刪除現有存檔並重置）", func(): show_new_game_confirm(has_save))
	_add_btn("繼續執政", func(): visible = false)
	visible = true

func show_new_game_confirm(has_save: bool) -> void:
	_clear_btns()
	_set_advisor_portrait("馬克")
	_title_lbl.text = "⚠️ 確認開新局？"
	_advisor_tag.text = "老帳房・馬克"
	_body_lbl.text = "領主大人，確定要開新局嗎？\n\n[color=#ff8877]此操作將永久刪除現有存檔（%s）並重置至第 1 年・春，無法復原。[/color]" % ("偵測到既有存檔" if has_save else "目前無舊存檔")
	_add_btn("確認刪除存檔並開新局", func():
		visible = false
		emit_signal("new_game_confirmed")
	)
	_add_btn("取消（保留現有進度）", func(): visible = false)
	visible = true

func show_ending_or_gameover(state: GameState) -> void:
	_clear_btns()
	_set_advisor_portrait("")
	if state.game_over_reason != "":
		_title_lbl.text = "💀 領地覆滅（Game Over）"
		_advisor_tag.text = "第 %d 年・第 %d 季" % [state.year, state.turn_index]
		_body_lbl.text = state.game_over_reason + "\n\n邊境從不同情弱者。重整旗鼓，再立一次界碑吧。"
		_add_btn("重新開局", func(): visible = false; emit_signal("restart_selected"))
	else:
		_title_lbl.text = "👑 終局達成！"
		_advisor_tag.text = "歷史銘刻於《無名界碑》｜第 %d 年・第 %d 季" % [state.year, state.turn_index]
		_body_lbl.text = state.achieved_ending + "\n\n您可以選擇進入【無盡邊境模式】（每 4 季敵難度 +15%），或重新開局挑戰其他路線。"
		_add_btn("進入無盡邊境模式繼續執政", func(): visible = false; emit_signal("endless_selected"))
		_add_btn("開新局挑戰其他路線", func(): visible = false; emit_signal("restart_selected"))
	visible = true

func _clear_btns() -> void:
	for c in _btn_box.get_children():
		_btn_box.remove_child(c)
		c.queue_free()

func _add_btn(label_text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(cb)
	_btn_box.add_child(b)
	return b
