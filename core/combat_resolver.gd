class_name CombatResolver
extends RefCounted

var data: DataLoader
var rng: RandomNumberGenerator

func _init(p_data: DataLoader, p_rng: RandomNumberGenerator = null) -> void:
	data = p_data
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()

func get_adventurer_power(state: GameState) -> int:
	var tavern_pwr: int = int(data.config["tavernLevels"][str(state.tavern_lv)]["advPower"])
	var base_pwr: int = 15 + (state.keep_lv * 10) + tavern_pwr
	if state.security >= 70:
		base_pwr += 10
	elif state.security < 30:
		base_pwr += 5
	if state.adv_injured_next_season:
		base_pwr = int(floor(float(base_pwr) * 0.5))
	return base_pwr

# Triple multiplier product floored once: floor(face * blockade * low_sec * demon_half)
func get_actual_bounty_cost(state: GameState, face_bounty: int, is_free_crusade: bool = false) -> int:
	if is_free_crusade:
		return 0
	var mult: float = 1.0
	if int(state.genes["commerce"]) <= -20:
		mult *= 1.2
	if state.security < 30:
		mult *= 1.3
	if state.get_dominant_gene(20, data.config) == "demon":
		mult *= 0.5
	return int(floor(float(face_bounty) * mult))

func get_actual_supply_gold(state: GameState, supply_id: String) -> int:
	var sup: Dictionary = data.supplies_by_id.get(supply_id, { "costGold": 0 })
	var base_gold: int = int(sup.get("costGold", 0))
	if int(state.genes["commerce"]) <= -20:
		return int(floor(float(base_gold) * 1.2))
	return base_gold

func preview_expedition(state: GameState, target_id: String, bounty_face: int, supply_id: String, is_free_crusade: bool = false) -> Dictionary:
	var target: Dictionary = data.expeditions_by_id[target_id]
	var sup: Dictionary = data.supplies_by_id.get(supply_id, { "costGold": 0, "costMana": 0, "powerBonus": 0 })
	var eff_bounty: int = 50 if is_free_crusade else bounty_face
	var adv_pwr: int = get_adventurer_power(state)
	var lab_bonus: int = int(data.config["arcaneLabLevels"][str(state.arcane_lab_lv)]["freePower"])
	var ally_bonus: int = int(target.get("demonAllyBonus", 0))
	var raw_pwr: int = adv_pwr + int(floor(float(eff_bounty) * 0.4)) + int(sup["powerBonus"]) + lab_bonus + ally_bonus

	var dom: String = state.get_dominant_gene(20, data.config)
	var final_pwr: int = raw_pwr
	if bool(target.get("isMonster", false)) and (dom == "piety" or is_free_crusade):
		final_pwr = int(floor(float(raw_pwr) * 1.25))

	var diff: int = _scaled_difficulty(state, int(target["difficulty"]))
	var light: String = _calc_light(final_pwr, diff)
	var gold_cost: int = get_actual_bounty_cost(state, bounty_face, is_free_crusade) + get_actual_supply_gold(state, supply_id)
	var mana_cost: int = int(sup.get("costMana", 0))
	return {
		"power": final_pwr,
		"difficulty": diff,
		"light": light,
		"goldCost": gold_cost,
		"manaCost": mana_cost
	}

func resolve_expedition(state: GameState, target_id: String, bounty_face: int, supply_id: String, is_free_crusade: bool = false, deterministic_loot: bool = false) -> Dictionary:
	var target: Dictionary = data.expeditions_by_id[target_id]
	var prev: Dictionary = preview_expedition(state, target_id, bounty_face, supply_id, is_free_crusade)
	var light: String = prev["light"]
	state.season_had_combat = true

	var loot_gold: int = 0
	var loot_mana: int = 0
	var surprise_text: String = ""

	if light == "GREEN" or light == "YELLOW":
		var base_g: int = int(target.get("baseGold", 0))
		var mult: float = 1.0 if deterministic_loot else rng.randf_range(0.8, 1.2)
		loot_gold = int(floor(float(base_g) * mult))
		if state.get_dominant_gene(20, data.config) == "commerce":
			loot_gold = int(floor(float(loot_gold) * 1.2))
		loot_mana = int(target.get("baseMana", 0))
		state.gold += loot_gold
		state.mana_crystal += loot_mana

		var eff: Dictionary = target.get("effects", {})
		if eff.has("goblinPressure"):
			state.goblin_pressure = clampi(state.goblin_pressure + int(eff["goblinPressure"]), 0, 100)
		if eff.has("slimeAnomaly"):
			state.slime_anomaly = clampi(state.slime_anomaly + int(eff["slimeAnomaly"]), 0, 100)
			if target_id == "CAVE_SLIME" and not is_free_crusade:
				state.season_slime_clears += 1
		if eff.has("holyPurgeCount"):
			state.holy_purge_count += int(eff["holyPurgeCount"])
		if eff.has("demon"):
			state.add_gene("demon", int(eff["demon"]), data.config)
		if eff.has("demonThreat"):
			state.demon_threat = clampi(state.demon_threat + int(eff["demonThreat"]), 0, 100)
		if bool(eff.get("kingFortConquered", false)):
			state.king_fort_conquered = true
			state.king_tax_active = false
		if bool(target.get("oneTime", false)):
			state.ruin_cleared = true

		if light == "GREEN" and not deterministic_loot and rng.randf() < 0.15:
			state.mana_crystal += 1
			loot_mana += 1
			surprise_text = "【意外收穫】冒險者於洞穴深處額外帶回 +1 魔晶！"
		elif light == "YELLOW":
			state.adv_injured_next_season = true
	else:
		state.security = clampi(state.security - 8, 0, 100)

	return {
		"targetId": target_id,
		"targetName": target["name"],
		"light": light,
		"power": prev["power"],
		"difficulty": prev["difficulty"],
		"lootGold": loot_gold,
		"lootMana": loot_mana,
		"surprise": surprise_text
	}

func preview_siege(state: GameState, siege_id: String, use_king_aid: bool, emergency_bounty_face: int) -> Dictionary:
	var siege: Dictionary = data.sieges[siege_id]
	var keep_pwr: int = int(data.config["keepLevels"][str(state.keep_lv)]["siegePower"])
	var is_frozen: bool = (state.season == "WINTER" and state.dragon_warmed_winters <= 0)
	var moat_pwr: int = 0
	if state.has_moat:
		moat_pwr = int(data.config["economy"]["moatSiegeWinter"]) if is_frozen else int(data.config["economy"]["moatSiegeSummer"])
	var guard_pwr: int = int(data.config["guardLevels"][str(state.guard_lv)]["siegePower"])
	var adv_pwr: int = get_adventurer_power(state)
	var aid_pwr: int = 40 if (use_king_aid and state.king_aid_ready) else 0
	var bounty_pwr: int = int(floor(float(emergency_bounty_face) * 0.4))
	var total_pwr: int = keep_pwr + moat_pwr + guard_pwr + adv_pwr + aid_pwr + bounty_pwr
	var diff: int = _scaled_difficulty(state, int(siege["difficulty"]))
	var actual_cost: int = get_actual_bounty_cost(state, emergency_bounty_face, false)
	return {
		"power": total_pwr,
		"difficulty": diff,
		"light": _calc_light(total_pwr, diff),
		"actualCost": actual_cost
	}

func resolve_siege(state: GameState, siege_id: String, use_king_aid: bool, emergency_bounty_face: int) -> Dictionary:
	var siege: Dictionary = data.sieges[siege_id]
	var prev: Dictionary = preview_siege(state, siege_id, use_king_aid, emergency_bounty_face)
	state.gold -= int(prev["actualCost"])
	if use_king_aid and state.king_aid_ready:
		state.king_aid_ready = false
	state.season_had_combat = true

	var light: String = prev["light"]
	var summary: String = ""
	if light == "GREEN" or light == "YELLOW":
		var rg: int = int(siege.get("rewardGold", 0))
		var rm: int = int(siege.get("rewardMana", 0))
		state.gold += rg
		state.mana_crystal += rm
		var reduce: int = int(siege.get("winReduce", 40)) if light == "GREEN" else int(siege.get("pyrrhicReduce", 30))
		if siege.has("pressureKey"):
			var pk: String = siege["pressureKey"]
			if pk == "goblinPressure":
				state.goblin_pressure = clampi(state.goblin_pressure - reduce, 0, 100)
			elif pk == "slimeAnomaly":
				state.slime_anomaly = clampi(state.slime_anomaly - reduce, 0, 100)
			elif pk == "demonThreat":
				state.demon_threat = clampi(state.demon_threat - reduce, 0, 100)
		if siege.has("hostileFaction"):
			state.hostile_siege_cooldown[siege["hostileFaction"]] = 3
		if bool(siege.get("isHero", false)):
			state.hero_repelled_count += 1
			state.hero_state = "RECOVERING"
			state.hero_cooldown = 6
		if light == "YELLOW":
			state.security = clampi(state.security - 12, 0, 100)
			state.adv_injured_next_season = true
			summary = "慘勝守住城池，城區受創（安全 -12，下季冒險者戰力減半）。"
		else:
			summary = "完勝擊退來犯之敵，城池毫髮無損！"
	else:
		# Defeat penalty (02b 2.3)
		state.security = clampi(state.security - 25, 0, 100)
		var lost_gold: int = int(floor(float(max(0, state.gold)) * 0.3))
		var lost_food: int = int(floor(float(max(0, state.food)) * 0.3))
		var lost_pop: int = int(floor(float(state.pop) * 0.15))
		state.gold -= lost_gold
		state.food = max(0, state.food - lost_food)
		state.pop = max(0, state.pop - lost_pop)
		if siege.has("pressureKey"):
			var pk: String = siege["pressureKey"]
			if pk == "goblinPressure": state.goblin_pressure = min(state.goblin_pressure, 40)
			elif pk == "slimeAnomaly": state.slime_anomaly = min(state.slime_anomaly, 40)
			elif pk == "demonThreat": state.demon_threat = min(state.demon_threat, 40)
		if siege.has("hostileFaction"):
			state.hostile_siege_cooldown[siege["hostileFaction"]] = 3
		if bool(siege.get("isHero", false)):
			state.hero_state = "AWAY"
			state.hero_cooldown = 4
		summary = "城破遭洗劫！安全 -25、損失 %d 金 / %d 糧 / %d 人口。" % [lost_gold, lost_food, lost_pop]

	return {
		"siegeId": siege_id,
		"siegeName": siege["name"],
		"light": light,
		"power": prev["power"],
		"difficulty": prev["difficulty"],
		"summary": summary
	}

func _calc_light(power: int, difficulty: int) -> String:
	if float(power) >= float(difficulty) * 1.2:
		return "GREEN"
	if float(power) >= float(difficulty) * 0.9:
		return "YELLOW"
	return "RED"

func _scaled_difficulty(state: GameState, base_diff: int) -> int:
	if state.endless_mode and state.turn_index > 20:
		var tiers: int = int(floor(float(state.turn_index - 20) / 4.0))
		return int(floor(float(base_diff) * (1.0 + float(tiers) * 0.15)))
	return base_diff
