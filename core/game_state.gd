class_name GameState
extends RefCounted

# Implements 02c Master State JSON Schema v1.3 (schemaVersion = 2)
var schema_version: int = 2

# time
var year: int = 1
var season: String = "SPRING"
var turn_index: int = 1
var last_saved_unix: int = 0
var ap_remaining: int = 3

# resources
var pop: int = 40
var food: int = 60
var gold: int = 120
var security: int = 60
var mana_crystal: int = 2
var mana_shards: int = 0

# genes [-50, +100]
var genes: Dictionary = {
	"order": 0,
	"piety": 0,
	"commerce": 0,
	"demon": 0
}

# facilities
var keep_lv: int = 1
var granary_lv: int = 1
var tavern_lv: int = 0
var guard_lv: int = 1
var arcane_lab_lv: int = 0
var has_moat: bool = false
var has_golem_workshop: bool = false
var has_king_road: bool = false

# world
var neighbor_a_wealth: int = 100
var neighbor_b_wealth: int = 120
var neighbor_a_annexed: bool = false
var neighbor_b_annexed: bool = false
var neighbor_a_bankrupt_seasons: int = 0
var neighbor_b_bankrupt_seasons: int = 0
var neighbor_a_fallen: bool = false
var neighbor_b_fallen: bool = false
var neighbor_meatshield_turns: int = 0
var goblin_pressure: int = 15
var slime_anomaly: int = 10
var demon_threat: int = 20

# timersAndFlags
var king_tax_active: bool = false
var church_tithe_active: bool = false
var king_aid_ready: bool = false
var frozen_gold_amount: int = 0
var adv_injured_next_season: bool = false
var mercenary_idle_seasons: int = 0
var bankrupt_negative_seasons: int = 0
var merchant_loan_due_in: int = 0
var futures_cooldown: int = 0
var active_futures: Variant = null # null or { "principal": int, "target": "A"/"B" }
var hero_state: String = "AWAY"
var hero_cooldown: int = 4
var hero_grudge: bool = false
var dragon_cooldown: int = 0
var dragon_state: String = "NONE" # NONE / VAULT / HILL
var dragon_effect_turns: int = 0
var dragon_warmed_winters: int = 0
var dragon_banished_forever: bool = false
var ruin_discovered: bool = false
var ruin_cleared: bool = false
var hostile_siege_cooldown: Dictionary = { "order": 0, "piety": 0, "commerce": 0 }
var church_excomm_next: bool = true
var church_blessing_blocked: bool = false
var season_used_decrees: Array = []
var season_gene_gained: Dictionary = { "order": 0, "piety": 0, "commerce": 0, "demon": 0 }
var last_dominant_gene: Variant = null
var next_grain_price_hint: String = "" # "" or LOW/MID/HIGH
var season_slime_clears: int = 0
var season_had_combat: bool = false
var season_start_security: int = 60

# endgameCounters
var holy_purge_count: int = 0
var annexed_neighbors: int = 0
var hero_repelled_count: int = 0
var king_fort_conquered: bool = false
var endless_mode: bool = false
var achieved_ending: String = ""
var game_over_reason: String = ""

func get_available_gold() -> int:
	return max(0, gold - frozen_gold_amount)

func get_inner_cap(config: Dictionary) -> int:
	var k_info: Dictionary = config["keepLevels"][str(keep_lv)]
	var cap: int = int(k_info["popCap"])
	var bonus: int = int(config["economy"]["annexPopCapBonus"])
	if neighbor_a_annexed:
		cap += bonus
	if neighbor_b_annexed:
		cap += bonus
	return cap

func get_granary_cap(config: Dictionary) -> int:
	return int(config["granaryLevels"][str(granary_lv)]["cap"])

func get_inner_pop(config: Dictionary) -> int:
	return min(pop, get_inner_cap(config))

func get_outer_pop(config: Dictionary) -> int:
	return max(0, pop - get_inner_cap(config))

func add_mana_shards(amount: int, config: Dictionary) -> void:
	var per_crystal: int = int(config["economy"]["shardsPerCrystal"])
	mana_shards += amount
	while mana_shards >= per_crystal:
		mana_shards -= per_crystal
		mana_crystal += 1

func add_gene(key: String, delta: int, config: Dictionary) -> int:
	var max_gain: int = int(config["maxGeneGainPerSeason"])
	var actual: int = delta
	if delta > 0:
		var gained: int = int(season_gene_gained.get(key, 0))
		var allowed: int = max(0, max_gain - gained)
		actual = min(delta, allowed)
		season_gene_gained[key] = gained + actual
		if actual > 0:
			last_dominant_gene = key
	var low: int = int(config["geneClamp"][0])
	var high: int = int(config["geneClamp"][1])
	genes[key] = clampi(int(genes.get(key, 0)) + actual, low, high)
	return actual

func get_dominant_gene(min_threshold: int = 20, config: Dictionary = {}) -> String:
	var mx: int = -999
	for k in ["order", "piety", "commerce", "demon"]:
		var v: int = int(genes[k])
		if v > mx:
			mx = v
	if mx < min_threshold:
		return ""
	var ties: Array = []
	for k in ["order", "piety", "commerce", "demon"]:
		if int(genes[k]) == mx:
			ties.append(k)
	if ties.size() == 1:
		return ties[0]
	if last_dominant_gene != null and ties.has(String(last_dominant_gene)):
		return String(last_dominant_gene)
	var prio: Array = config.get("dominantGenePriority", ["order", "piety", "commerce", "demon"])
	for k in prio:
		if ties.has(k):
			return k
	return ties[0]

func clamp_all(config: Dictionary) -> void:
	pop = clampi(pop, 0, 999)
	food = clampi(food, 0, get_granary_cap(config))
	security = clampi(security, 0, 100)
	mana_crystal = max(0, mana_crystal)
	mana_shards = clampi(mana_shards, 0, int(config["economy"]["shardsPerCrystal"]) - 1)
	frozen_gold_amount = clampi(frozen_gold_amount, 0, max(0, gold))
	for k in ["order", "piety", "commerce", "demon"]:
		genes[k] = clampi(int(genes[k]), -50, 100)
	neighbor_a_wealth = clampi(neighbor_a_wealth, 0, 200)
	neighbor_b_wealth = clampi(neighbor_b_wealth, 0, 200)
	goblin_pressure = clampi(goblin_pressure, 0, 100)
	slime_anomaly = clampi(slime_anomaly, 0, 100)
	demon_threat = clampi(demon_threat, 0, 100)

func clone_state() -> GameState:
	var copy := GameState.new()
	copy.from_dict(to_dict())
	return copy

func to_dict() -> Dictionary:
	return {
		"schemaVersion": schema_version,
		"time": {
			"year": year,
			"season": season,
			"turnIndex": turn_index,
			"lastSavedUnix": last_saved_unix,
			"apRemaining": ap_remaining
		},
		"resources": {
			"pop": pop,
			"food": food,
			"gold": gold,
			"security": security,
			"manaCrystal": mana_crystal,
			"manaShards": mana_shards
		},
		"genes": genes.duplicate(true),
		"facilities": {
			"keepLv": keep_lv,
			"granaryLv": granary_lv,
			"tavernLv": tavern_lv,
			"guardLv": guard_lv,
			"arcaneLabLv": arcane_lab_lv,
			"hasMoat": has_moat,
			"hasGolemWorkshop": has_golem_workshop,
			"hasKingRoad": has_king_road
		},
		"world": {
			"neighborAWealth": neighbor_a_wealth,
			"neighborBWealth": neighbor_b_wealth,
			"neighborAAnnexed": neighbor_a_annexed,
			"neighborBAnnexed": neighbor_b_annexed,
			"neighborABankruptSeasons": neighbor_a_bankrupt_seasons,
			"neighborBBankruptSeasons": neighbor_b_bankrupt_seasons,
			"neighborAFallen": neighbor_a_fallen,
			"neighborBFallen": neighbor_b_fallen,
			"neighborMeatshieldTurns": neighbor_meatshield_turns,
			"goblinPressure": goblin_pressure,
			"slimeAnomaly": slime_anomaly,
			"demonThreat": demon_threat
		},
		"timersAndFlags": {
			"kingTaxActive": king_tax_active,
			"churchTitheActive": church_tithe_active,
			"kingAidReady": king_aid_ready,
			"frozenGoldAmount": frozen_gold_amount,
			"advInjuredNextSeason": adv_injured_next_season,
			"mercenaryIdleSeasons": mercenary_idle_seasons,
			"bankruptNegativeSeasons": bankrupt_negative_seasons,
			"merchantLoanDueIn": merchant_loan_due_in,
			"futuresCooldown": futures_cooldown,
			"activeFutures": active_futures.duplicate(true) if active_futures != null else null,
			"heroState": hero_state,
			"heroCooldown": hero_cooldown,
			"heroGrudge": hero_grudge,
			"dragonCooldown": dragon_cooldown,
			"dragonState": dragon_state,
			"dragonEffectTurns": dragon_effect_turns,
			"dragonWarmedWinters": dragon_warmed_winters,
			"dragonBanishedForever": dragon_banished_forever,
			"ruinDiscovered": ruin_discovered,
			"ruinCleared": ruin_cleared,
			"hostileSiegeCooldown": hostile_siege_cooldown.duplicate(true),
			"churchExcommNext": church_excomm_next,
			"churchBlessingBlocked": church_blessing_blocked,
			"seasonUsedDecrees": season_used_decrees.duplicate(true),
			"seasonGeneGained": season_gene_gained.duplicate(true),
			"lastDominantGene": last_dominant_gene,
			"nextGrainPriceHint": next_grain_price_hint,
			"seasonSlimeClears": season_slime_clears,
			"seasonHadCombat": season_had_combat,
			"seasonStartSecurity": season_start_security
		},
		"endgameCounters": {
			"holyPurgeCount": holy_purge_count,
			"annexedNeighbors": annexed_neighbors,
			"heroRepelledCount": hero_repelled_count,
			"kingFortConquered": king_fort_conquered,
			"endlessMode": endless_mode,
			"achievedEnding": achieved_ending,
			"gameOverReason": game_over_reason
		}
	}

func from_dict(d: Dictionary) -> void:
	schema_version = int(d.get("schemaVersion", 2))
	var t: Dictionary = d.get("time", {})
	year = int(t.get("year", 1))
	season = String(t.get("season", "SPRING"))
	turn_index = int(t.get("turnIndex", 1))
	last_saved_unix = int(t.get("lastSavedUnix", 0))
	ap_remaining = int(t.get("apRemaining", 3))

	var r: Dictionary = d.get("resources", {})
	pop = int(r.get("pop", 40))
	food = int(r.get("food", 60))
	gold = int(r.get("gold", 120))
	security = int(r.get("security", 60))
	mana_crystal = int(r.get("manaCrystal", 2))
	mana_shards = int(r.get("manaShards", 0))

	var g: Dictionary = d.get("genes", {})
	for k in ["order", "piety", "commerce", "demon"]:
		genes[k] = int(g.get(k, 0))

	var f: Dictionary = d.get("facilities", {})
	keep_lv = int(f.get("keepLv", 1))
	granary_lv = int(f.get("granaryLv", 1))
	tavern_lv = int(f.get("tavernLv", 0))
	guard_lv = int(f.get("guardLv", 1))
	arcane_lab_lv = int(f.get("arcaneLabLv", 0))
	has_moat = bool(f.get("hasMoat", false))
	has_golem_workshop = bool(f.get("hasGolemWorkshop", false))
	has_king_road = bool(f.get("hasKingRoad", false))

	var w: Dictionary = d.get("world", {})
	neighbor_a_wealth = int(w.get("neighborAWealth", 100))
	neighbor_b_wealth = int(w.get("neighborBWealth", 120))
	neighbor_a_annexed = bool(w.get("neighborAAnnexed", false))
	neighbor_b_annexed = bool(w.get("neighborBAnnexed", false))
	neighbor_a_bankrupt_seasons = int(w.get("neighborABankruptSeasons", 0))
	neighbor_b_bankrupt_seasons = int(w.get("neighborBBankruptSeasons", 0))
	neighbor_a_fallen = bool(w.get("neighborAFallen", false))
	neighbor_b_fallen = bool(w.get("neighborBFallen", false))
	neighbor_meatshield_turns = int(w.get("neighborMeatshieldTurns", 0))
	goblin_pressure = int(w.get("goblinPressure", 15))
	slime_anomaly = int(w.get("slimeAnomaly", 10))
	demon_threat = int(w.get("demonThreat", 20))

	var tf: Dictionary = d.get("timersAndFlags", {})
	king_tax_active = bool(tf.get("kingTaxActive", false))
	church_tithe_active = bool(tf.get("churchTitheActive", false))
	king_aid_ready = bool(tf.get("kingAidReady", false))
	frozen_gold_amount = int(tf.get("frozenGoldAmount", 0))
	adv_injured_next_season = bool(tf.get("advInjuredNextSeason", false))
	mercenary_idle_seasons = int(tf.get("mercenaryIdleSeasons", 0))
	bankrupt_negative_seasons = int(tf.get("bankruptNegativeSeasons", 0))
	merchant_loan_due_in = int(tf.get("merchantLoanDueIn", 0))
	futures_cooldown = int(tf.get("futuresCooldown", 0))
	active_futures = tf.get("activeFutures", null)
	if active_futures != null:
		active_futures = active_futures.duplicate(true)
	hero_state = String(tf.get("heroState", "AWAY"))
	hero_cooldown = int(tf.get("heroCooldown", 4))
	hero_grudge = bool(tf.get("heroGrudge", false))
	dragon_cooldown = int(tf.get("dragonCooldown", 0))
	dragon_state = String(tf.get("dragonState", "NONE"))
	dragon_effect_turns = int(tf.get("dragonEffectTurns", 0))
	dragon_warmed_winters = int(tf.get("dragonWarmedWinters", 0))
	dragon_banished_forever = bool(tf.get("dragonBanishedForever", false))
	ruin_discovered = bool(tf.get("ruinDiscovered", false))
	ruin_cleared = bool(tf.get("ruinCleared", false))
	hostile_siege_cooldown = tf.get("hostileSiegeCooldown", { "order": 0, "piety": 0, "commerce": 0 }).duplicate(true)
	church_excomm_next = bool(tf.get("churchExcommNext", true))
	church_blessing_blocked = bool(tf.get("churchBlessingBlocked", false))
	season_used_decrees = tf.get("seasonUsedDecrees", []).duplicate(true)
	season_gene_gained = tf.get("seasonGeneGained", { "order": 0, "piety": 0, "commerce": 0, "demon": 0 }).duplicate(true)
	last_dominant_gene = tf.get("lastDominantGene", null)
	next_grain_price_hint = String(tf.get("nextGrainPriceHint", ""))
	season_slime_clears = int(tf.get("seasonSlimeClears", 0))
	season_had_combat = bool(tf.get("seasonHadCombat", false))
	season_start_security = int(tf.get("seasonStartSecurity", security))

	var eg: Dictionary = d.get("endgameCounters", {})
	holy_purge_count = int(eg.get("holyPurgeCount", 0))
	annexed_neighbors = int(eg.get("annexedNeighbors", 0))
	hero_repelled_count = int(eg.get("heroRepelledCount", 0))
	king_fort_conquered = bool(eg.get("kingFortConquered", false))
	endless_mode = bool(eg.get("endlessMode", false))
	achieved_ending = String(eg.get("achievedEnding", ""))
	game_over_reason = String(eg.get("gameOverReason", ""))
