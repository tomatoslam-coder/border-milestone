class_name TurnEngine
extends RefCounted

var data: DataLoader
var combat: CombatResolver
var events: EventDirector
var rng: RandomNumberGenerator

func _init(p_data: DataLoader, p_rng: RandomNumberGenerator = null) -> void:
	data = p_data
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()
	combat = CombatResolver.new(data, rng)
	events = EventDirector.new(data, rng)

func get_next_season_name(season: String) -> String:
	var arr: Array = data.config["seasons"]
	var idx: int = arr.find(season)
	return arr[(idx + 1) % arr.size()]

func get_effective_decree_gold(state: GameState, base_gold: int) -> int:
	if base_gold <= 0:
		return 0
	if int(state.genes["commerce"]) <= -20:
		return int(floor(float(base_gold) * 1.2))
	return base_gold

func can_execute_decree(state: GameState, decree_id: String, sub_choice: String = "", target_neighbor: String = "A") -> Dictionary:
	if state.ap_remaining <= 0:
		return { "ok": false, "reason": "本季政令點數已耗盡。" }
	var dec: Dictionary = data.decrees_by_id.get(decree_id, {})
	if dec.is_empty():
		return { "ok": false, "reason": "未知政令。" }
	if not bool(dec.get("repeatable", false)) and state.season_used_decrees.has(decree_id):
		return { "ok": false, "reason": "本政令單季僅限執行 1 次。" }

	var avail_gold: int = state.get_available_gold()
	match decree_id:
		"DEC_UPGRADE_KEEP":
			if state.keep_lv >= 4:
				return { "ok": false, "reason": "城堡已達最高階 Lv.4 區域都城。" }
			var nxt: Dictionary = data.config["keepLevels"][str(state.keep_lv + 1)]
			var cg: int = get_effective_decree_gold(state, int(nxt["upgradeGold"]))
			var cm: int = int(nxt["upgradeMana"])
			if avail_gold < cg or state.mana_crystal < cm:
				return { "ok": false, "reason": "需 %d 可用金幣與 %d 魔晶。" % [cg, cm] }
		"DEC_UPGRADE_GUARD":
			if state.guard_lv >= 3:
				return { "ok": false, "reason": "城主衛隊已達上限 Lv.3。" }
			var cg: int = get_effective_decree_gold(state, int(data.config["guardLevels"][str(state.guard_lv + 1)]["upgradeGold"]))
			if avail_gold < cg:
				return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
		"DEC_INFRA_MOAT_GRANARY":
			var cg: int = get_effective_decree_gold(state, 90)
			if avail_gold < cg:
				return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
			if sub_choice == "MOAT" and state.has_moat:
				return { "ok": false, "reason": "護城河已完工。" }
			if sub_choice == "GRANARY" and state.granary_lv >= 3:
				return { "ok": false, "reason": "糧倉已達最高容量 500。" }
		"DEC_TAVERN_FORGE":
			if state.tavern_lv >= 3:
				return { "ok": false, "reason": "酒館與鐵匠鋪已達上限 Lv.3。" }
			var cg: int = get_effective_decree_gold(state, int(data.config["tavernLevels"][str(state.tavern_lv + 1)]["upgradeGold"]))
			if avail_gold < cg:
				return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
		"DEC_ARCANE_LAB":
			if sub_choice == "CRAFT_SHARD":
				if state.arcane_lab_lv <= 0:
					return { "ok": false, "reason": "尚未興建書齋與鍊金室。" }
				var cc: int = get_effective_decree_gold(state, int(data.config["arcaneLabLevels"][str(state.arcane_lab_lv)]["craftCost"]))
				if avail_gold < cc:
					return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cc }
			else:
				if state.arcane_lab_lv >= 2:
					return { "ok": false, "reason": "鍊金室已達上限 Lv.2。" }
				var cg: int = get_effective_decree_gold(state, 100)
				if avail_gold < cg or state.mana_crystal < 2:
					return { "ok": false, "reason": "需 %d 金幣與 2 魔晶。" % cg }
		"DEC_BREW_OR_EXPAND":
			var cg: int = get_effective_decree_gold(state, 20)
			if avail_gold < cg:
				return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
			if sub_choice == "BREW" and state.food < 30:
				return { "ok": false, "reason": "糧食不足 30 無法釀酒。" }
		"DEC_KING_IMMIGRANT":
			if int(state.genes["order"]) <= -20:
				return { "ok": false, "reason": "與人類王國徹底敵對，正規移民已斷。" }
			var cg: int = get_effective_decree_gold(state, 30)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_KING_TRIBUTE":
			if state.food < 40: return { "ok": false, "reason": "糧食不足 40。" }
		"DEC_KING_ROAD":
			if state.has_king_road: return { "ok": false, "reason": "王室官道已鋪設完畢。" }
			var cg: int = get_effective_decree_gold(state, 100)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_CHURCH_BLESS":
			if state.church_blessing_blocked: return { "ok": false, "reason": "本季受破門令影響，禁用祈福。" }
			var cg: int = get_effective_decree_gold(state, 25)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_CHURCH_INQUISIT":
			var cg: int = get_effective_decree_gold(state, 15)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_MERCH_INTEL":
			if int(state.genes["piety"]) >= 40: return { "ok": false, "reason": "教團勢力過大 (虔誠≥40)，商會黑市拒絕往來。" }
			var cg: int = get_effective_decree_gold(state, 50)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_MERCH_FUTURES":
			if int(state.genes["commerce"]) <= -20: return { "ok": false, "reason": "遭商會金融封鎖，禁用期貨。" }
			if int(state.genes["piety"]) >= 40: return { "ok": false, "reason": "教團勢力過大，黑市期貨拒絕往來。" }
			if state.futures_cooldown > 0: return { "ok": false, "reason": "期貨冷卻中（尚餘 %d 季）。" % state.futures_cooldown }
			var cg: int = get_effective_decree_gold(state, 100)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足（需 100 金本金）。" }
			if (target_neighbor == "A" and (state.neighbor_a_annexed or state.neighbor_a_fallen)) or (target_neighbor == "B" and (state.neighbor_b_annexed or state.neighbor_b_fallen)):
				return { "ok": false, "reason": "指定鄰居已吞併或淪陷。" }
		"DEC_MERCH_BRIBE":
			if sub_choice == "LOAN":
				if int(state.genes["commerce"]) <= -20: return { "ok": false, "reason": "遭商會金融封鎖，禁止拆借。" }
				if state.merchant_loan_due_in > 0: return { "ok": false, "reason": "尚有未清償商會借款，禁止滾債。" }
			else:
				var cg: int = get_effective_decree_gold(state, 80)
				if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
		"DEC_ANNEX_NEIGHBOR":
			if int(state.genes["commerce"]) < 40: return { "ok": false, "reason": "需商會基因 ≥ 40 方可收購鄰地。" }
			var cg: int = get_effective_decree_gold(state, 150)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足（需 %d）。" % cg }
			if target_neighbor == "A" and (state.neighbor_a_wealth >= 20 or state.neighbor_a_annexed or state.neighbor_a_fallen):
				return { "ok": false, "reason": "東林男爵領尚未破產或已淪陷／吞併。" }
			if target_neighbor == "B" and (state.neighbor_b_wealth >= 20 or state.neighbor_b_annexed or state.neighbor_b_fallen):
				return { "ok": false, "reason": "鐵谷子爵領尚未破產或已淪陷／吞併。" }
		"DEC_DEMON_SMUGGLE":
			if state.food < 45: return { "ok": false, "reason": "糧食不足 45。" }
		"DEC_DEMON_RAID":
			var cg: int = get_effective_decree_gold(state, 20)
			if avail_gold < cg: return { "ok": false, "reason": "可用金幣不足。" }
		"DEC_DEMON_GOLEM":
			if state.has_golem_workshop: return { "ok": false, "reason": "魔像工坊上限為 1 座。" }
			if state.mana_crystal < 4: return { "ok": false, "reason": "魔晶不足 4。" }
	return { "ok": true, "reason": "" }

func execute_decree(state: GameState, decree_id: String, sub_choice: String = "", target_neighbor: String = "A") -> Dictionary:
	var chk: Dictionary = can_execute_decree(state, decree_id, sub_choice, target_neighbor)
	if not bool(chk["ok"]):
		return chk

	state.ap_remaining -= 1
	if not bool(data.decrees_by_id[decree_id].get("repeatable", false)):
		state.season_used_decrees.append(decree_id)

	var msg: String = ""
	match decree_id:
		"DEC_UPGRADE_KEEP":
			var nxt: Dictionary = data.config["keepLevels"][str(state.keep_lv + 1)]
			state.gold -= get_effective_decree_gold(state, int(nxt["upgradeGold"]))
			state.mana_crystal -= int(nxt["upgradeMana"])
			state.keep_lv += 1
			msg = "城堡擴建為 Lv.%d %s。" % [state.keep_lv, nxt["name"]]
		"DEC_UPGRADE_GUARD":
			var nxt_g: Dictionary = data.config["guardLevels"][str(state.guard_lv + 1)]
			state.gold -= get_effective_decree_gold(state, int(nxt_g["upgradeGold"]))
			state.guard_lv += 1
			msg = "城主衛隊擴編為 Lv.%d %s。" % [state.guard_lv, nxt_g["name"]]
		"DEC_INFRA_MOAT_GRANARY":
			state.gold -= get_effective_decree_gold(state, 90)
			if sub_choice == "MOAT":
				state.has_moat = true
				msg = "護城河開挖完工（平時防 +10 / 冬 +5，商旅 -0.1）。"
			else:
				state.granary_lv += 1
				msg = "大糧倉擴建完工（上限升至 %d）。" % state.get_granary_cap(data.config)
		"DEC_TAVERN_FORGE":
			var nxt_t: Dictionary = data.config["tavernLevels"][str(state.tavern_lv + 1)]
			state.gold -= get_effective_decree_gold(state, int(nxt_t["upgradeGold"]))
			state.tavern_lv += 1
			msg = "酒館與鐵匠鋪升至 Lv.%d。" % state.tavern_lv
		"DEC_ARCANE_LAB":
			if sub_choice == "CRAFT_SHARD":
				var lab: Dictionary = data.config["arcaneLabLevels"][str(state.arcane_lab_lv)]
				state.gold -= get_effective_decree_gold(state, int(lab["craftCost"]))
				var sh: int = int(lab["craftShards"])
				state.add_mana_shards(sh, data.config)
				msg = "鍊金室煉出 +%d 魔晶碎片。" % sh
			else:
				state.gold -= get_effective_decree_gold(state, 100)
				state.mana_crystal -= 2
				state.arcane_lab_lv += 1
				msg = "書齋與鍊金室升至 Lv.%d。" % state.arcane_lab_lv
		"DEC_BREW_OR_EXPAND":
			state.gold -= get_effective_decree_gold(state, 20)
			if sub_choice == "BREW":
				state.food -= 30
				state.gold += 45
				msg = "過剩糧食釀成烈酒，入帳 +45 金。"
			else:
				state.pop += 15
				msg = "招攬 15 名流民開墾畜牧。"
		"DEC_KING_IMMIGRANT":
			state.gold -= get_effective_decree_gold(state, 30)
			state.pop += 20
			state.security = clampi(state.security + 10, 0, 100)
			state.king_tax_active = true
			state.add_gene("order", 10, data.config)
			msg = "王室移民 20 人進駐，開啟 10% 王國稅。"
		"DEC_KING_TRIBUTE":
			state.food -= 40
			state.king_aid_ready = true
			state.add_gene("order", 12, data.config)
			msg = "上繳 40 糧，王國正規軍援 (+40) 已待命。"
		"DEC_KING_ROAD":
			state.gold -= get_effective_decree_gold(state, 100)
			state.has_king_road = true
			state.add_gene("order", 12, data.config)
			msg = "王室官道通車，商旅係數永久 +0.15。"
		"DEC_CHURCH_BLESS":
			state.gold -= get_effective_decree_gold(state, 25)
			state.church_tithe_active = true
			state.slime_anomaly = clampi(state.slime_anomaly - 15, 0, 100)
			state.add_gene("piety", 10, data.config)
			msg = "聖輝農田祈福生效（當季扣 10% 什一稅）。"
		"DEC_CHURCH_INQUISIT":
			state.gold -= get_effective_decree_gold(state, 15)
			state.security = clampi(state.security + 15, 0, 100)
			state.add_gene("piety", 12, data.config)
			state.add_gene("commerce", -15, data.config)
			msg = "異端與黑市已淨化，安全 +15。"
		"DEC_MERCH_INTEL":
			state.gold -= get_effective_decree_gold(state, 50)
			state.add_gene("commerce", 12, data.config)
			msg = "暗巷情報網運轉，已掌握邊境糧價風聲。"
		"DEC_MERCH_FUTURES":
			state.gold -= get_effective_decree_gold(state, 100)
			state.active_futures = { "principal": 100, "target": target_neighbor }
			state.futures_cooldown = 2
			state.add_gene("commerce", 10, data.config)
			msg = "簽訂 100 金糧食期貨（鎖定鄰居 %s）。" % target_neighbor
		"DEC_MERCH_BRIBE":
			if sub_choice == "LOAN":
				state.gold += 100
				state.merchant_loan_due_in = 2
				state.add_gene("commerce", 8, data.config)
				msg = "緊急拆借 +100 金，2 季內須還 125 金。"
			else:
				state.gold -= get_effective_decree_gold(state, 80)
				state.hostile_siege_cooldown["order"] = max(int(state.hostile_siege_cooldown["order"]), 3)
				state.hostile_siege_cooldown["piety"] = max(int(state.hostile_siege_cooldown["piety"]), 3)
				state.church_blessing_blocked = false
				state.add_gene("commerce", 8, data.config)
				msg = "重金封口生效，暫緩王國與教團敵對懲罰。"
		"DEC_ANNEX_NEIGHBOR":
			state.gold -= get_effective_decree_gold(state, 150)
			if target_neighbor == "A":
				state.neighbor_a_annexed = true
			else:
				state.neighbor_b_annexed = true
			state.annexed_neighbors += 1
			msg = "成功收購並吞併破產鄰居 %s（城容 +50、每季稅 +35）！" % target_neighbor
		"DEC_DEMON_SMUGGLE":
			state.food -= 45
			state.mana_crystal += 3
			state.demon_threat = clampi(state.demon_threat - 10, 0, 100)
			state.add_gene("demon", 12, data.config)
			msg = "暗道走私 45 糧，換回 +3 魔晶。"
		"DEC_DEMON_RAID":
			state.gold -= get_effective_decree_gold(state, 20)
			state.pop += 20
			state.food += 35
			if target_neighbor == "A":
				state.neighbor_a_wealth = max(0, state.neighbor_a_wealth - 25)
			else:
				state.neighbor_b_wealth = max(0, state.neighbor_b_wealth - 25)
			state.add_gene("demon", 12, data.config)
			state.add_gene("order", -20, data.config)
			msg = "劫掠鄰居 %s 得 20 奴隸與 35 糧，秩序大幅下滑！" % target_neighbor
		"DEC_DEMON_GOLEM":
			state.mana_crystal -= 4
			state.has_golem_workshop = true
			state.add_gene("demon", 12, data.config)
			msg = "魔像工坊啟動（每季耗 1 魔晶產 +25 金 / +15 糧）。"

	if int(state.genes["order"]) <= -20 or state.king_fort_conquered:
		state.king_tax_active = false

	return { "ok": true, "msg": msg }

# Unified expedition execution in core (handles DEC_CHURCH_CRUSADE without UI hardcoding)
func execute_expedition(state: GameState, target_id: String, bounty_face: int, supply_id: String, is_free_crusade: bool = false, deterministic_loot: bool = false) -> Dictionary:
	if state.ap_remaining <= 0:
		return { "ok": false, "reason": "本季政令點數已耗盡。" }
	if not data.expeditions_by_id.has(target_id):
		return { "ok": false, "reason": "未知出征目標。" }
	if is_free_crusade:
		if state.season_used_decrees.has("DEC_CHURCH_CRUSADE"):
			return { "ok": false, "reason": "聖殿免費清剿單季僅限執行 1 次。" }
		var tgt: Dictionary = data.expeditions_by_id[target_id]
		if not bool(tgt.get("churchCrusadeEligible", false)):
			return { "ok": false, "reason": "此目標不適用聖殿免費清剿。" }

	var prev: Dictionary = combat.preview_expedition(state, target_id, bounty_face, supply_id, is_free_crusade)
	var gold_cost: int = int(prev["goldCost"])
	var mana_cost: int = int(prev["manaCost"])
	if state.get_available_gold() < gold_cost:
		return { "ok": false, "reason": "可用金幣不足（需 %d）。" % gold_cost }
	if state.mana_crystal < mana_cost:
		return { "ok": false, "reason": "魔晶不足（需 %d）。" % mana_cost }

	state.ap_remaining -= 1
	state.gold -= gold_cost
	state.mana_crystal -= mana_cost

	if is_free_crusade:
		state.season_used_decrees.append("DEC_CHURCH_CRUSADE")
		var crusade_dec: Dictionary = data.decrees_by_id.get("DEC_CHURCH_CRUSADE", {})
		var gene_map: Dictionary = crusade_dec.get("gene", { "piety": 12, "demon": -10 })
		for gk in gene_map.keys():
			state.add_gene(String(gk), int(gene_map[gk]), data.config)
		state.demon_threat = clampi(state.demon_threat + 12, 0, 100)

	var res: Dictionary = combat.resolve_expedition(state, target_id, bounty_face, supply_id, is_free_crusade, deterministic_loot)
	res["ok"] = true
	return res

# 3-second mental math preview with 6 warning badges (07 section 三)
func preview_decree_warnings(state: GameState, decree_id: String, sub_choice: String = "", target_neighbor: String = "A") -> Dictionary:
	var sim: GameState = state.clone_state()
	var res: Dictionary = execute_decree(sim, decree_id, sub_choice, target_neighbor)
	if not bool(res["ok"]):
		return { "ok": false, "reason": res["reason"], "warnings": [], "deltas": {} }

	var warnings: Array = []
	var outer_after: int = sim.get_outer_pop(data.config)
	if outer_after > state.get_outer_pop(data.config):
		warnings.append("⚠️ 將有 %d 人溢出城外養牛（哥布林壓力加速）" % outer_after)

	var econ: Dictionary = data.config["economy"]
	var inner_food_rate: float = float(econ["innerFoodPerPop"])
	var outer_food_rate: float = float(econ["outerFoodPerPop"])
	var food_cons_rate: float = float(econ["foodConsPerPop"])

	var smult: float = 0.8 if (sim.season == "WINTER" and sim.church_tithe_active) else float(data.config["seasonFoodMultiplier"][sim.season])
	if sim.season == "WINTER" and sim.dragon_warmed_winters > 0:
		smult = 1.0
	var est_fp: int = int(floor((float(sim.get_inner_pop(data.config)) * inner_food_rate + float(outer_after) * outer_food_rate) * smult))
	var est_food_end: int = sim.food + est_fp - int(floor(float(sim.pop) * food_cons_rate))
	if est_food_end > sim.get_granary_cap(data.config):
		warnings.append("🌾 本季預計糧食爆倉（哥布林+15 / 魔王+10）")
	if get_next_season_name(sim.season) == "WINTER":
		var win_fp: int = int(floor((float(sim.get_inner_pop(data.config)) * inner_food_rate + float(outer_after) * outer_food_rate) * 0.5))
		var next_win_food: int = min(sim.get_granary_cap(data.config), max(0, est_food_end)) + win_fp - int(floor(float(sim.pop) * food_cons_rate))
		if next_win_food < 0:
			warnings.append("❄️ 下季寒冬預計缺糧 %d，恐爆發飢荒" % abs(next_win_food))
	if sim.gold > sim.security * 5:
		warnings.append("💰 現金將突破垂涎線（%d），恐招乞丐／稅官／巨龍" % (sim.security * 5))
	var dec: Dictionary = data.decrees_by_id[decree_id]
	var gene_dict: Dictionary = dec.get("gene", {})
	for gk in gene_dict.keys():
		var gv: int = int(gene_dict[gk])
		if gv > 0 and int(state.season_gene_gained.get(gk, 0)) + gv > int(data.config["maxGeneGainPerSeason"]):
			warnings.append("🧬 本季 %s 基因已達 +12 上限，多出部分作廢" % gk)

	return {
		"ok": true,
		"warnings": warnings,
		"deltas": {
			"gold": sim.gold - state.gold,
			"food": sim.food - state.food,
			"pop": sim.pop - state.pop,
			"security": sim.security - state.security,
			"mana": sim.mana_crystal - state.mana_crystal
		}
	}

# Strict 02c Step 1 -> Step 10 End-of-Season Settlement
func end_season(state: GameState, forced_grain_price: String = "") -> Dictionary:
	var econ: Dictionary = data.config["economy"]
	# Step 1: Start-of-season snapshot
	var sec_snap: int = state.season_start_security
	var sc: float = 1.3 if sec_snap >= 70 else (1.0 if sec_snap >= 30 else 0.5)
	if state.has_moat:
		sc -= float(econ["moatCommercePenalty"])
	if state.has_king_road:
		sc += float(econ["kingRoadCommerceBonus"])

	# Step 3: Settle due futures & merchant loan
	var futures_log: String = ""
	var actual_price: String = forced_grain_price if forced_grain_price != "" else _roll_grain_price(state.season)
	if state.active_futures != null:
		var p: int = int(state.active_futures["principal"])
		var tgt: String = String(state.active_futures["target"])
		if actual_price == "HIGH":
			state.gold += int(floor(float(p) * 1.7))
			_drain_neighbor(state, tgt, int(data.config["ecology"]["futuresHighDrain"]))
			futures_log = "期貨大勝（糧價貴）！獲利 +%d 金並抽乾鄰居 %s 40 財力。" % [int(floor(float(p) * 0.7)), tgt]
		elif actual_price == "MID":
			state.gold += int(floor(float(p) * 0.9))
			_drain_neighbor(state, tgt, int(data.config["ecology"]["futuresMidDrain"]))
			futures_log = "期貨平手（糧價常），扣 10%% 手續費並微抽鄰居 %s。" % tgt
		else:
			state.gold += int(floor(float(p) * 0.3))
			futures_log = "期貨爆倉（豐收糧平）！虧損 -%d 金。" % int(floor(float(p) * 0.7))
		state.active_futures = null
	if state.futures_cooldown > 0:
		state.futures_cooldown -= 1

	var loan_log: String = ""
	if state.merchant_loan_due_in > 0:
		state.merchant_loan_due_in -= 1
		if state.merchant_loan_due_in == 0:
			if state.get_available_gold() >= 125:
				state.gold -= 125
				loan_log = "已如期償還商會借款 125 金。"
			else:
				state.add_gene("commerce", -25, data.config)
				loan_log = "商會借款違約！商會關係暴跌 (-25) 並發動金融封鎖！"

	# Step 4: Food production, consumption, overflow & famine
	var inn: int = state.get_inner_pop(data.config)
	var out: int = state.get_outer_pop(data.config)
	var smult: float = float(data.config["seasonFoodMultiplier"][state.season])
	if state.season == "WINTER":
		if state.dragon_warmed_winters > 0:
			smult = 1.0
			state.dragon_warmed_winters -= 1
		elif state.church_tithe_active:
			smult = 0.8
	var golem_active: bool = state.has_golem_workshop and state.mana_crystal >= 1
	var food_prod: int = int(floor((float(inn) * float(econ["innerFoodPerPop"]) + float(out) * float(econ["outerFoodPerPop"])) * smult)) + (15 if golem_active else 0)
	var food_cons: int = int(floor(float(state.pop) * float(econ["foodConsPerPop"])))
	var dragon_cow_tax: int = 15 if state.dragon_state == "HILL" else 0
	var f_raw: int = state.food + food_prod - food_cons - dragon_cow_tax
	var gran_cap: int = state.get_granary_cap(data.config)
	var food_overflow: bool = f_raw > gran_cap
	var is_famine: bool = f_raw < 0
	if is_famine:
		state.pop = int(floor(float(state.pop) * 0.85))
		state.security = clampi(state.security - 20, 0, 100)
		state.food = 0
	else:
		state.food = min(gran_cap, f_raw)

	# Step 5: Tax, tavern, golem, king tax, single-season church tithe, upkeep
	var base_tax: int = int(floor((float(inn) * float(econ["innerTaxPerPop"]) + float(out) * float(econ["outerTaxPerPop"])) * sc))
	var k_tax: int = int(floor(float(base_tax) * 0.1)) if state.king_tax_active else 0
	var p_tax: int = int(floor(float(base_tax) * 0.1)) if state.church_tithe_active else 0
	state.church_tithe_active = false # Single-season only!
	var adv_inc: int = int(data.config["tavernLevels"][str(state.tavern_lv)]["income"])
	var annex_inc: int = state.annexed_neighbors * int(econ["annexTaxBonus"])
	var golem_inc: int = 0
	if golem_active:
		state.mana_crystal -= 1
		golem_inc = 25
	var upkeep: int = int(data.config["keepLevels"][str(state.keep_lv)]["upkeep"]) + int(data.config["guardLevels"][str(state.guard_lv)]["upkeep"])
	var dragon_repair: int = 20 if state.dragon_state == "VAULT" else 0
	state.gold = state.gold + base_tax + adv_inc + annex_inc + golem_inc - upkeep - k_tax - p_tax - dragon_repair

	# Step 6: Security target cap & drift
	var dom: String = state.get_dominant_gene(20, data.config)
	var moat_sec: int = 0
	if state.has_moat:
		var frozen: bool = (state.season == "WINTER" and state.dragon_warmed_winters <= 0)
		moat_sec = int(econ["moatSecurityWinter"]) if frozen else int(econ["moatSecuritySummer"])
	var guard_sec: int = int(data.config["guardLevels"][str(state.guard_lv)]["securityBonus"])
	var sec_cap: int = min(80, 40 + state.keep_lv * 10 + moat_sec + guard_sec + (10 if int(state.genes["piety"]) >= 20 else 0) - (15 if dom == "demon" else 0))
	if out == 0 and int(state.genes["commerce"]) < 20 and not is_famine:
		sec_cap = min(100, sec_cap + 20)
	if state.security < sec_cap:
		state.security = min(sec_cap, state.security + 8)
	elif state.security > sec_cap:
		state.security = max(sec_cap, state.security - 5)

	# Step 7: Ecology, cold-war rubber band, neighbor bankruptcy/fallen, timers
	if state.dragon_state == "HILL":
		state.goblin_pressure = 0
	else:
		var gob_delta: int = 5 + int(floor(float(out) * 0.8)) + (15 if food_overflow else 0)
		state.goblin_pressure = clampi(state.goblin_pressure + gob_delta, 0, 100)
	if state.goblin_pressure >= 50 and state.goblin_pressure < 80 and out > 0:
		state.security = clampi(state.security - 15, 0, 100)
		state.pop = max(0, state.pop - 3)
		state.food = max(0, state.food - 10)

	var slime_delta: int = (15 if state.goblin_pressure <= 15 else 0) + (state.season_slime_clears * 12) - (8 if int(state.genes["piety"]) >= 20 else 0)
	state.slime_anomaly = clampi(state.slime_anomaly + slime_delta, 0, 100)

	# Neighbors A & B
	var weak_is_a: bool = state.neighbor_a_wealth <= state.neighbor_b_wealth
	_update_neighbor(state, "A", weak_is_a)
	_update_neighbor(state, "B", not weak_is_a)

	# DemonThreat with Cold-War rubber band cap 55
	var nat_cap: int = int(data.config["ecology"]["demonNaturalCap"])
	if state.demon_threat < nat_cap:
		state.demon_threat = min(nat_cap, state.demon_threat + 5)
	var extra_dt: int = (10 if food_overflow else 0) + (8 if int(state.genes["piety"]) >= 30 else 0) + (8 if int(state.genes["demon"]) <= -20 else 0) + (-15 if state.neighbor_meatshield_turns > 0 else 0)
	if int(state.genes["demon"]) >= 20 and (state.security < 35 or is_famine):
		extra_dt += 30
	state.demon_threat = clampi(state.demon_threat + extra_dt, 0, 100)
	if state.neighbor_meatshield_turns > 0:
		state.neighbor_meatshield_turns -= 1

	# Timers & cooldowns
	for fk in ["order", "piety", "commerce"]:
		if int(state.hostile_siege_cooldown[fk]) > 0:
			state.hostile_siege_cooldown[fk] = int(state.hostile_siege_cooldown[fk]) - 1
	if state.dragon_cooldown > 0:
		state.dragon_cooldown -= 1
	if state.dragon_state != "NONE":
		if state.dragon_state == "VAULT":
			state.add_mana_shards(1, data.config)
		state.dragon_effect_turns -= 1
		if state.dragon_effect_turns <= 0:
			state.dragon_state = "NONE"
			state.frozen_gold_amount = 0
	if state.hero_state == "AWAY" or state.hero_state == "RECOVERING":
		state.hero_cooldown -= 1
		if state.hero_cooldown <= 0:
			state.hero_state = "APPROACHING"
	elif state.hero_state == "APPROACHING":
		state.hero_state = "ACTION"

	if not state.season_had_combat:
		state.mercenary_idle_seasons += 1
	else:
		state.mercenary_idle_seasons = 0

	# Step 8: Natural pop growth & bankrupt neighbor refugees
	var nat_pop: int = 0
	if not is_famine and state.security >= 50 and int(state.genes["demon"]) < 20:
		nat_pop = int(floor(float(inn) * 0.05))
		state.pop += nat_pop
	if state.security >= 40:
		if not state.neighbor_a_annexed and not state.neighbor_a_fallen and state.neighbor_a_wealth < 20:
			state.pop += 10
		if not state.neighbor_b_annexed and not state.neighbor_b_fallen and state.neighbor_b_wealth < 20:
			state.pop += 10

	# Step 9: Pick event / siege & headlines
	var outcome: Dictionary = events.pick_season_outcome(state, combat, is_famine)

	# Step 10: Check Game Over, Endings, advance season & reset per-season trackers
	if state.security == 0 and state.gold < 0:
		state.bankrupt_negative_seasons += 1
	else:
		state.bankrupt_negative_seasons = 0
	if state.pop <= 0:
		state.game_over_reason = "空城滅亡：全城領民已因飢荒與戰禍散盡。"
	elif state.bankrupt_negative_seasons >= 2:
		state.game_over_reason = "破產政變：銀庫見底且全城徹底失序，衛隊與商會聯手將您流放。"

	if state.achieved_ending == "" and state.game_over_reason == "":
		if int(state.genes["order"]) >= 80 and state.keep_lv >= 4:
			state.achieved_ending = "《邊境公爵》：歷經寒冬與魔族威脅，王都正式敕封您為屹立不倒的邊境公爵。"
		elif int(state.genes["piety"]) >= 80 and state.holy_purge_count >= 3:
			state.achieved_ending = "《永恆聖城》：三度主動淨化邊境魔窟，這座荒城已化為大陸朝聖之都。"
		elif int(state.genes["commerce"]) >= 80 and state.annexed_neighbors >= 2:
			state.achieved_ending = "《黃金無冕王》：東林與鐵谷全數收入帳本，連王國與魔王都得看您的臉色。"
		elif int(state.genes["demon"]) >= 80 and state.hero_repelled_count >= 1 and state.king_fort_conquered:
			state.achieved_ending = "《新任人間魔王》：擊退勇者並攻破王國要塞，您成為史上最務實的黑暗霸主。"

	# Advance season
	var next_s: String = get_next_season_name(state.season)
	if next_s == "SPRING":
		state.year += 1
	state.season = next_s
	state.turn_index += 1
	state.ap_remaining = int(data.config["apPerSeason"])
	state.season_used_decrees.clear()
	state.season_gene_gained = { "order": 0, "piety": 0, "commerce": 0, "demon": 0 }
	state.season_slime_clears = 0
	state.season_had_combat = false
	state.church_blessing_blocked = false
	state.season_start_security = state.security

	# Prepare 75% intel grain hint for next season if commerce >= 20
	if int(state.genes["commerce"]) >= 20:
		var true_next: String = _roll_grain_price(state.season)
		if rng.randf() < float(data.config["ecology"]["intelAccuracy"]):
			state.next_grain_price_hint = true_next
		else:
			var alt: Array = ["LOW", "MID", "HIGH"]
			alt.erase(true_next)
			state.next_grain_price_hint = alt[rng.randi() % alt.size()]
	else:
		state.next_grain_price_hint = ""

	state.clamp_all(data.config)

	return {
		"foodProd": food_prod,
		"foodCons": food_cons,
		"foodOverflow": food_overflow,
		"isFamine": is_famine,
		"baseTax": base_tax,
		"kingTax": k_tax,
		"churchTithe": p_tax,
		"advIncome": adv_inc,
		"upkeep": upkeep,
		"natPop": nat_pop,
		"futuresLog": futures_log,
		"loanLog": loan_log,
		"outcome": outcome
	}

func _drain_neighbor(state: GameState, tgt: String, amount: int) -> void:
	if tgt == "A":
		state.neighbor_a_wealth = max(0, state.neighbor_a_wealth - amount)
	else:
		state.neighbor_b_wealth = max(0, state.neighbor_b_wealth - amount)

func _update_neighbor(state: GameState, which: String, is_weaker: bool) -> void:
	var annexed: bool = state.neighbor_a_annexed if which == "A" else state.neighbor_b_annexed
	var fallen: bool = state.neighbor_a_fallen if which == "A" else state.neighbor_b_fallen
	if annexed or fallen:
		return
	var w: int = state.neighbor_a_wealth if which == "A" else state.neighbor_b_wealth
	var delta: int = int(data.config["ecology"]["neighborBaseIncome"])
	if state.season == "WINTER":
		delta -= int(data.config["ecology"]["neighborWinterPenalty"])
	if state.demon_threat >= 60 and is_weaker:
		delta -= 20
	w = clampi(w + delta, 0, 200)
	var b_cnt: int = state.neighbor_a_bankrupt_seasons if which == "A" else state.neighbor_b_bankrupt_seasons
	if w < int(data.config["ecology"]["neighborBankruptThreshold"]):
		if b_cnt == 0:
			state.neighbor_meatshield_turns = max(state.neighbor_meatshield_turns, int(data.config["ecology"]["neighborMeatshieldDuration"]))
		b_cnt += 1
		if b_cnt >= int(data.config["ecology"]["neighborFallenSeasons"]):
			fallen = true
	else:
		b_cnt = 0
	if which == "A":
		state.neighbor_a_wealth = w
		state.neighbor_a_bankrupt_seasons = b_cnt
		state.neighbor_a_fallen = fallen
	else:
		state.neighbor_b_wealth = w
		state.neighbor_b_bankrupt_seasons = b_cnt
		state.neighbor_b_fallen = fallen

func _roll_grain_price(season_name: String) -> String:
	var probs: Dictionary = data.config["grainPriceProbabilities"][season_name]
	var r: float = rng.randf()
	if r < float(probs["LOW"]):
		return "LOW"
	if r < float(probs["LOW"]) + float(probs["MID"]):
		return "MID"
	return "HIGH"
