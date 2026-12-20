class_name EventAndBriefModal
extends Control

signal event_choice_picked(event_id: String, choice_id: String)
signal brief_closed
signal endless_selected
signal restart_selected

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

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	vbox.add_child(_title_lbl)

	_advisor_tag = Label.new()
	_advisor_tag.add_theme_font_size_override("font_size", 14)
	_advisor_tag.add_theme_color_override("font_color", Color(0.68, 0.82, 0.95))
	vbox.add_child(_advisor_tag)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_body_lbl)

	_btn_box = VBoxContainer.new()
	_btn_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_btn_box)

func show_prologue() -> void:
	_clear_btns()
	_title_lbl.text = "【第 1 年・春｜荒地立碑】"
	_advisor_tag.text = "幕僚班底：老帳房・馬克 ｜ 情報販子・莉娜 ｜ 老衛隊長・巴頓"
	_body_lbl.text = "巴頓將領主印章放上木桌：\n「王國把這塊夾在魔領與荒林之間的爛地丟給您，沒給援軍，只給了一百二十枚金幣與四十張要吃飯的嘴。」\n\n馬克撥響算盤：\n「城內最多住五十人，多出來的領民會自己跑去城外開墾養牛——賺得多，但也招哥布林。怎麼選，您自己定。」\n\n[color=#ffd27d]提示：點擊城門口《無名界碑》可檢視 4 條路線基因；每季擁有 3 點政令點數。[/color]"
	_add_btn("接過印章，開始執政", func(): visible = false; emit_signal("brief_closed"))
	visible = true

func show_event(state: GameState, evt: Dictionary) -> void:
	_clear_btns()
	_title_lbl.text = "📜 " + evt["title"]
	_advisor_tag.text = "匯報幕僚：%s" % evt.get("advisor", "馬克")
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
	_title_lbl.text = "🌙 領地離線日報（離開 %d 小時）" % bonus["hours"]
	_advisor_tag.text = "老帳房・馬克"
	_body_lbl.text = "您不在的這段時間，城裡一切太平，絕無偷襲與餓死。\n\n[color=#99ee99]安全離線補貼：+%d 金幣 ｜ +%d 魔晶碎片[/color]" % [bonus["gold"], bonus["shards"]]
	_add_btn("領取補貼", func(): visible = false; emit_signal("brief_closed"))
	visible = true

func show_milestone_panel(state: GameState, config: Dictionary) -> void:
	_clear_btns()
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
	txt += "哥布林壓力：%d/100 ｜ 史萊姆異變：%d/100 ｜ 勇者狀態：%s" % [state.goblin_pressure, state.slime_anomaly, state.hero_state]
	_body_lbl.text = txt
	_add_btn("收起邊境圖", func(): visible = false)
	visible = true

func show_ending_or_gameover(state: GameState) -> void:
	_clear_btns()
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
		c.queue_free()

func _add_btn(label_text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(0, 48)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(cb)
	_btn_box.add_child(b)
	return b
