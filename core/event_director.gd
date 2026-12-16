class_name EventDirector
extends RefCounted

var data: DataLoader
var rng: RandomNumberGenerator

func _init(p_data: DataLoader, p_rng: RandomNumberGenerator = null) -> void:
	data = p_data
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()

# Returns { "type": "NONE"|"SIEGE"|"EVENT", "id": String, "headlines": Array[String] }
func pick_season_outcome(state: GameState, combat: CombatResolver, had_famine: bool) -> Dictionary:
	var headlines: Array = _build_headlines(state, had_famine)

	# Step 9 P0 Tie-Break:
	# 1. Famine (already deducted numerically; does not block siege if another P0 exists, or surfaces brief)
	# 2. Demon elite siege (demonThreat >= 80)
	if state.demon_threat >= 80:
		return { "type": "SIEGE", "id": "SIEGE_DEMON", "headlines": headlines }

	# 3. Hostile faction sieges or Church Excommunication (gene <= -20 & cooldown == 0)
	if int(state.genes["order"]) <= -20 and int(state.hostile_siege_cooldown["order"]) <= 0:
		return { "type": "SIEGE", "id": "SIEGE_KING", "headlines": headlines }
	if int(state.genes["piety"]) <= -20 and int(state.hostile_siege_cooldown["piety"]) <= 0:
		if state.church_excomm_next:
			state.church_excomm_next = false
			state.church_blessing_blocked = true
			return { "type": "EVENT", "id": "EVT_EXCOMMUNICATION", "headlines": headlines }
		else:
			state.church_excomm_next = true
			return { "type": "SIEGE", "id": "SIEGE_CHURCH", "headlines": headlines }
	if int(state.genes["commerce"]) <= -20 and int(state.hostile_siege_cooldown["commerce"]) <= 0:
		return { "type": "SIEGE", "id": "SIEGE_MERCHANT", "headlines": headlines }

	# 4. Goblin Legion siege
	if state.goblin_pressure >= 80:
		return { "type": "SIEGE", "id": "SIEGE_GOBLIN", "headlines": headlines }
	# 5. Slime underground tide
	if state.slime_anomaly >= 80:
		return { "type": "SIEGE", "id": "SIEGE_SLIME", "headlines": headlines }

	# P1: Hero Party annual patrol & Hero-Dragon Clash
	if state.hero_state == "ACTION":
		state.hero_state = "AWAY"
		state.hero_cooldown = rng.randi_range(3, 4)
		if state.dragon_state == "VAULT" or state.dragon_state == "HILL":
			return { "type": "EVENT", "id": "HERO_DRAGON_CLASH", "headlines": headlines }
		var is_evil_boss: bool = int(state.genes["demon"]) >= 50 or (state.neighbor_a_fallen and state.neighbor_b_fallen)
		if is_evil_boss and int(state.genes["demon"]) >= state.demon_threat:
			return { "type": "SIEGE", "id": "SIEGE_HERO", "headlines": headlines }
		if state.hero_grudge:
			return { "type": "EVENT", "id": "HERO_GRUDGE_PASS", "headlines": headlines }
		return { "type": "EVENT", "id": "HERO_PASS_THROUGH", "headlines": headlines }

	# P1: Dragon visitor (piety < 40, not banished, cooldown == 0, no active dragon)
	if int(state.genes["piety"]) < 40 and not state.dragon_banished_forever and state.dragon_cooldown <= 0 and state.dragon_state == "NONE":
		var drg_gold_th: int = int(data.config["ecology"]["dragonGoldThreshold"])
		var drg_gold_ch: float = float(data.config["ecology"]["dragonGoldChance"])
		if state.gold > drg_gold_th and rng.randf() < drg_gold_ch:
			state.dragon_cooldown = 6
			return { "type": "EVENT", "id": "DRG_GOLD_NEST", "headlines": headlines }
		if state.turn_index >= 5 and rng.randf() < 0.12:
			state.dragon_cooldown = 6
			if state.tavern_lv >= 2 and rng.randf() < 0.5:
				return { "type": "EVENT", "id": "DRG_FINE_WINE", "headlines": headlines }
			if state.goblin_pressure >= 50 or state.slime_anomaly >= 50:
				return { "type": "EVENT", "id": "DRG_NOISY_CAVE", "headlines": headlines }

	# P2: Fishmen infiltration (moat + non-winter + no hill dragon)
	if state.has_moat and state.season != "WINTER" and state.dragon_state != "HILL" and rng.randf() < 0.20:
		return { "type": "EVENT", "id": "EVT_FISHMEN_INFILTRATE", "headlines": headlines }

	# P2: Greed pool (gold > security * 5, suppressed if Dragon sleeps on vault!)
	if state.dragon_state != "VAULT" and state.gold > state.security * 5:
		var greed_pool: Array = ["GREED_BEGGARS", "GREED_CHURCH_DONATE", "GREED_KING_TAX"]
		var chosen: String = greed_pool[state.turn_index % greed_pool.size()]
		return { "type": "EVENT", "id": chosen, "headlines": headlines }

	# P3: Class side effects
	if state.tavern_lv >= 1 and state.mercenary_idle_seasons >= 2:
		state.mercenary_idle_seasons = 0
		return { "type": "EVENT", "id": "EVT_MERC_RIOT", "headlines": headlines }
	if state.arcane_lab_lv >= 1 and rng.randf() < 0.15:
		return { "type": "EVENT", "id": "EVT_ARCANE_ACCIDENT", "headlines": headlines }

	return { "type": "NONE", "id": "", "headlines": headlines }

func apply_event_choice(state: GameState, combat: CombatResolver, event_id: String, choice_id: String) -> Dictionary:
	var evt: Dictionary = data.events[event_id]
	var choice: Dictionary = {}
	for c in evt["choices"]:
		if c["id"] == choice_id:
			choice = c
			break
	if choice.is_empty():
		return { "ok": false, "msg": "無效選項" }

	var cost_g: int = int(choice.get("costGold", 0))
	if choice.has("costGoldPercent"):
		cost_g = int(floor(float(max(0, state.gold)) * float(choice["costGoldPercent"])))
	var cost_f: int = int(choice.get("costFood", 0))
	var cost_m: int = int(choice.get("costMana", 0))

	if cost_g > 0 and state.get_available_gold() < cost_g and not choice.has("costGoldPercent"):
		return { "ok": false, "msg": "可用金幣不足。" }
	if cost_f > 0 and state.food < cost_f:
		return { "ok": false, "msg": "糧食不足。" }
	if cost_m > 0 and state.mana_crystal < cost_m:
		return { "ok": false, "msg": "魔晶不足。" }

	state.gold -= cost_g
	state.food = max(0, state.food - cost_f)
	state.mana_crystal = max(0, state.mana_crystal - cost_m)

	var eff: Dictionary = choice.get("effects", {})
	var trigger_siege: String = String(eff.get("triggerSiege", ""))
	var result_msg: String = "已執行決策：%s。" % choice["label"]

	if eff.has("gold"): state.gold += int(eff["gold"])
	if eff.has("food"): state.food = max(0, state.food + int(eff["food"]))
	if eff.has("pop"): state.pop = max(0, state.pop + int(eff["pop"]))
	if eff.has("security"): state.security = clampi(state.security + int(eff["security"]), 0, 100)
	if eff.has("manaCrystal"): state.mana_crystal += int(eff["manaCrystal"])
	if eff.has("goblinPressure"): state.goblin_pressure = clampi(state.goblin_pressure + int(eff["goblinPressure"]), 0, 100)
	if eff.has("demonThreat"): state.demon_threat = clampi(state.demon_threat + int(eff["demonThreat"]), 0, 100)
	if eff.has("neighborAWealth"): state.neighbor_a_wealth = clampi(state.neighbor_a_wealth + int(eff["neighborAWealth"]), 0, 200)
	for gk in ["order", "piety", "commerce", "demon"]:
		if eff.has(gk):
			state.add_gene(gk, int(eff[gk]), data.config)
	if eff.has("hostileCooldownPiety"):
		state.hostile_siege_cooldown["piety"] = int(eff["hostileCooldownPiety"])
	if eff.has("heroGrudge"):
		state.hero_grudge = bool(eff["heroGrudge"])
	if eff.has("dragonWarmedWinters"):
		state.dragon_warmed_winters += int(eff["dragonWarmedWinters"])
	if bool(eff.get("ruinDiscovered", false)):
		state.ruin_discovered = true
	if bool(eff.get("clearDragon", false)):
		state.dragon_state = "NONE"
		state.dragon_effect_turns = 0
		state.frozen_gold_amount = 0
	if bool(eff.get("repelHero", false)):
		state.hero_repelled_count += 1
		state.hero_state = "RECOVERING"
		state.hero_cooldown = 6
	if eff.has("dragonState"):
		state.dragon_state = String(eff["dragonState"])
		state.dragon_effect_turns = int(eff.get("dragonTurns", 3))
		if state.dragon_state == "VAULT":
			state.frozen_gold_amount = int(floor(float(max(0, state.gold)) * 0.5))
	if eff.has("dragonFight"):
		var req: int = int(eff["dragonFight"])
		var pwr: int = combat.get_adventurer_power(state) + state.guard_lv * 12 + state.keep_lv * 10
		if pwr >= req:
			state.mana_crystal += 6
			state.security = clampi(state.security + 15, 0, 100)
			result_msg = "冒險者成功逼退巨龍，滿地龍鱗折得 +6 魔晶、安全 +15！"
		else:
			state.security = clampi(state.security - 30, 0, 100)
			state.gold -= int(floor(float(max(0, state.gold)) * 0.3))
			state.adv_injured_next_season = true
			state.dragon_banished_forever = true
			result_msg = "驅龍失敗！龍息焚毀半座城區（安全 -30、損失 30% 現金，龍族永不再訪）。"

	state.clamp_all(data.config)
	return { "ok": true, "msg": result_msg, "triggerSiege": trigger_siege }

func _build_headlines(state: GameState, had_famine: bool) -> Array:
	var out: Array = []
	if had_famine:
		out.append("【飢荒警報】糧倉見底，領民大量流亡，城內秩序動搖。")
	if state.hero_state == "APPROACHING":
		out.append("【遠道金旗】斥候回報：勇者團隊正沿官道逼近本邊境，下季將抵達。")
	if state.neighbor_a_fallen:
		out.append("【東林淪陷】東林男爵領徹底崩盤，難民潮已斷。")
	elif state.neighbor_a_wealth < 20 and not state.neighbor_a_annexed:
		out.append("【東林告急】東林男爵變賣最後一批耕牛抵債，商會已可出價收購。")
	if state.neighbor_b_wealth < 20 and not state.neighbor_b_annexed and not state.neighbor_b_fallen:
		out.append("【鐵谷告急】鐵谷子爵財政見底，領民正湧向周邊安全城鎮。")
	if state.goblin_pressure >= 50 and state.goblin_pressure < 80:
		out.append("【林緣劫掠】哥布林夜襲城外牧場，若不壓制將結成軍團。")
	if state.slime_anomaly >= 40 and state.slime_anomaly < 80:
		out.append("【地下異動】城外石縫滲出異常藍紫黏液，地下生態正在失衡。")
	if state.demon_threat >= 60 and state.demon_threat < 80:
		out.append("【北方烽火】魔王軍北境前哨集結加速，邊境局勢升溫。")
	if out.is_empty():
		out.append("邊境各節點維持冷戰拉鋸，商旅照常通行。")
	return out.slice(0, 2)
