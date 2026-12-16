extends SceneTree

# Headless verification suite for The Border Milestone core/
# Run via: godot --headless --path . --script tests/verify_core.gd

var _failures: int = 0

func _init() -> void:
	print("=== THE BORDER MILESTONE: HEADLESS CORE VERIFICATION ===")
	var data := DataLoader.new()
	_assert(data.load_all("res://data/"), "DataLoader loaded all JSON tables")

	_test_four_season_reference_table(data)
	_test_four_routes_endgame(data)
	_test_save_and_offline_caps(data)
	_test_frozen_gold_and_tie_break(data)

	if _failures == 0:
		print("=== ALL TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		printerr("=== TESTS FAILED: %d failure(s) ===" % _failures)
		quit(1)

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] " + msg)
	else:
		_failures += 1
		printerr("  [FAIL] " + msg)

func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		print("  [PASS] %s == %s" % [label, str(expected)])
	else:
		_failures += 1
		printerr("  [FAIL] %s: expected %s, got %s" % [label, str(expected), str(actual)])

func _test_four_season_reference_table(data: DataLoader) -> void:
	print("\n[1] Testing 02 v1.3 4-Season Reference Table...")
	var rng := RandomNumberGenerator.new()
	rng.seed = 100
	var eng := TurnEngine.new(data, rng)
	var st := GameState.new()

	# Season 1 (SPRING): DEC_KING_IMMIGRANT + DEC_TAVERN_FORGE Lv1
	_assert(eng.execute_decree(st, "DEC_KING_IMMIGRANT")["ok"], "S1 King Immigrant")
	_assert(eng.execute_decree(st, "DEC_TAVERN_FORGE")["ok"], "S1 Tavern Lv1")
	eng.end_season(st, "MID")
	_assert_eq(st.pop, 62, "S1 pop")
	_assert_eq(st.food, 68, "S1 food")
	_assert_eq(st.gold, 79, "S1 gold")
	_assert_eq(st.security, 65, "S1 security")
	_assert_eq(st.goblin_pressure, 28, "S1 goblinPressure")
	_assert_eq(st.neighbor_a_wealth, 103, "S1 neighborAWealth")
	_assert_eq(st.demon_threat, 25, "S1 demonThreat")

	# Season 2 (SUMMER): DEC_BREW_OR_EXPAND(EXPAND) + Expedition CAVE_GOB_S (40g bounty, deterministic loot)
	_assert(eng.execute_decree(st, "DEC_BREW_OR_EXPAND", "EXPAND")["ok"], "S2 Expand Farm")
	st.ap_remaining -= 1
	st.gold -= eng.combat.get_actual_bounty_cost(st, 40)
	var exp2 := eng.combat.resolve_expedition(st, "CAVE_GOB_S", 40, "NONE", false, true)
	_assert_eq(exp2["light"], "GREEN", "S2 Goblin Small Cave GREEN")
	eng.end_season(st, "MID")
	_assert_eq(st.pop, 79, "S2 pop")
	_assert_eq(st.food, 89, "S2 food")
	_assert_eq(st.gold, 135, "S2 gold")
	_assert_eq(st.security, 60, "S2 security")
	_assert_eq(st.goblin_pressure, 26, "S2 goblinPressure")

	# Season 3 (AUTUMN): Loan +100g + Keep Lv2 (-220g) + CAVE_GOB_S (-40g, +45g)
	_assert(eng.execute_decree(st, "DEC_MERCH_BRIBE", "LOAN")["ok"], "S3 Merchant Loan")
	_assert(not eng.can_execute_decree(st, "DEC_MERCH_BRIBE", "LOAN")["ok"], "S3 Loan double-dip blocked")
	_assert(eng.execute_decree(st, "DEC_UPGRADE_KEEP")["ok"], "S3 Keep Lv2")
	st.ap_remaining -= 1
	st.gold -= eng.combat.get_actual_bounty_cost(st, 40)
	var exp3 := eng.combat.resolve_expedition(st, "CAVE_GOB_S", 40, "NONE", false, true)
	_assert_eq(exp3["light"], "GREEN", "S3 Goblin Small Cave GREEN")
	eng.end_season(st, "MID")
	_assert_eq(st.pop, 82, "S3 pop")
	_assert_eq(st.food, 100, "S3 food (overflow capped at 100)")
	_assert_eq(st.gold, 52, "S3 gold")
	_assert_eq(st.security, 68, "S3 security")
	_assert_eq(st.goblin_pressure, 20, "S3 goblinPressure (+15 overflow)")
	_assert_eq(st.demon_threat, 45, "S3 demonThreat (+10 overflow)")

	# Season 4 (WINTER): Hold food for winter
	eng.end_season(st, "MID")
	_assert_eq(st.pop, 86, "S4 pop")
	_assert_eq(st.food, 59, "S4 food (winter survived)")
	_assert_eq(st.gold, 86, "S4 gold")
	_assert_eq(st.security, 76, "S4 security")
	_assert_eq(st.goblin_pressure, 25, "S4 goblinPressure")
	_assert_eq(st.neighbor_a_wealth, 102, "S4 neighborAWealth")
	_assert_eq(st.demon_threat, 50, "S4 demonThreat")

func _test_four_routes_endgame(data: DataLoader) -> void:
	print("\n[2] Testing 08 v1.3 4-Route 20-Season Reachability...")
	for route in ["ORDER", "PIETY", "COMMERCE", "DEMON"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var eng := TurnEngine.new(data, rng)
		var st := GameState.new()
		var win_turn: int = -1
		for t in range(1, 21):
			if st.tavern_lv < 2 and eng.can_execute_decree(st, "DEC_TAVERN_FORGE")["ok"]:
				eng.execute_decree(st, "DEC_TAVERN_FORGE")
			if st.granary_lv == 1 and st.pop >= 70 and eng.can_execute_decree(st, "DEC_INFRA_MOAT_GRANARY", "GRANARY")["ok"]:
				eng.execute_decree(st, "DEC_INFRA_MOAT_GRANARY", "GRANARY")
			if route == "ORDER":
				if eng.can_execute_decree(st, "DEC_UPGRADE_KEEP")["ok"]:
					eng.execute_decree(st, "DEC_UPGRADE_KEEP")
				if not st.has_king_road and eng.can_execute_decree(st, "DEC_KING_ROAD")["ok"]:
					eng.execute_decree(st, "DEC_KING_ROAD")
				if st.pop < st.get_inner_cap(data.config) + 30 and eng.can_execute_decree(st, "DEC_KING_IMMIGRANT")["ok"]:
					eng.execute_decree(st, "DEC_KING_IMMIGRANT")
				if st.ap_remaining > 0 and st.mana_crystal < 8 and st.get_available_gold() >= 60 and t >= 4:
					st.ap_remaining -= 1
					st.gold -= 60
					eng.combat.resolve_expedition(st, "CAVE_GOB_L", 60, "NONE", false, true)
			elif route == "PIETY":
				if st.keep_lv < 3 and eng.can_execute_decree(st, "DEC_UPGRADE_KEEP")["ok"]:
					eng.execute_decree(st, "DEC_UPGRADE_KEEP")
				if eng.can_execute_decree(st, "DEC_CHURCH_BLESS")["ok"]:
					eng.execute_decree(st, "DEC_CHURCH_BLESS")
				var prev_hp := eng.combat.preview_expedition(st, "EXP_HOLY_PURGE", 0, "NONE", true)
				if st.ap_remaining > 0 and int(st.genes["piety"]) >= 40 and st.holy_purge_count < 3 and prev_hp["light"] != "RED":
					st.ap_remaining -= 1
					st.add_gene("piety", 12, data.config)
					st.add_gene("demon", -10, data.config)
					eng.combat.resolve_expedition(st, "EXP_HOLY_PURGE", 0, "NONE", true, true)
				elif st.ap_remaining > 0 and st.goblin_pressure >= 35:
					st.ap_remaining -= 1
					st.add_gene("piety", 12, data.config)
					st.add_gene("demon", -10, data.config)
					eng.combat.resolve_expedition(st, "CAVE_GOB_S", 0, "NONE", true, true)
			elif route == "COMMERCE":
				if int(st.genes["commerce"]) < 20 and eng.can_execute_decree(st, "DEC_MERCH_INTEL")["ok"]:
					eng.execute_decree(st, "DEC_MERCH_INTEL")
				if eng.can_execute_decree(st, "DEC_ANNEX_NEIGHBOR", "", "A")["ok"]:
					eng.execute_decree(st, "DEC_ANNEX_NEIGHBOR", "", "A")
				if eng.can_execute_decree(st, "DEC_ANNEX_NEIGHBOR", "", "B")["ok"]:
					eng.execute_decree(st, "DEC_ANNEX_NEIGHBOR", "", "B")
				var tgt: String = "A" if (not st.neighbor_a_annexed and not st.neighbor_a_fallen and st.neighbor_a_wealth >= 20) else "B"
				if eng.can_execute_decree(st, "DEC_MERCH_FUTURES", "", tgt)["ok"]:
					eng.execute_decree(st, "DEC_MERCH_FUTURES", "", tgt)
				if st.keep_lv < 3 and eng.can_execute_decree(st, "DEC_UPGRADE_KEEP")["ok"]:
					eng.execute_decree(st, "DEC_UPGRADE_KEEP")
			elif route == "DEMON":
				if st.food >= 70 and eng.can_execute_decree(st, "DEC_DEMON_SMUGGLE")["ok"]:
					eng.execute_decree(st, "DEC_DEMON_SMUGGLE")
				if eng.can_execute_decree(st, "DEC_DEMON_GOLEM")["ok"]:
					eng.execute_decree(st, "DEC_DEMON_GOLEM")
				if eng.can_execute_decree(st, "DEC_DEMON_RAID", "", "A")["ok"]:
					eng.execute_decree(st, "DEC_DEMON_RAID", "", "A")
				if st.keep_lv < 3 and eng.can_execute_decree(st, "DEC_UPGRADE_KEEP")["ok"]:
					eng.execute_decree(st, "DEC_UPGRADE_KEEP")
				if st.guard_lv < 3 and eng.can_execute_decree(st, "DEC_UPGRADE_GUARD")["ok"]:
					eng.execute_decree(st, "DEC_UPGRADE_GUARD")
				if t == 10 and int(st.genes["demon"]) >= 50:
					var sres := eng.combat.resolve_siege(st, "SIEGE_HERO", false, 100)
					if sres["light"] != "RED":
						st.hero_repelled_count = max(st.hero_repelled_count, 1)
				if st.ap_remaining > 0 and int(st.genes["demon"]) >= 60 and st.hero_repelled_count >= 1 and not st.king_fort_conquered:
					st.ap_remaining -= 1
					var bc := eng.combat.get_actual_bounty_cost(st, 80)
					st.gold -= bc
					eng.combat.resolve_expedition(st, "EXP_SIEGE_KING_FORT", 80, "NONE", false, true)

			var forced_p: String = "HIGH" if (route == "COMMERCE" and st.active_futures != null) else ""
			eng.end_season(st, forced_p)
			if st.achieved_ending != "" and win_turn == -1:
				win_turn = t
		_assert(win_turn > 0, "Route %s reached ending at Turn %d (%s)" % [route, win_turn, st.achieved_ending])
		if route == "ORDER":
			_assert(st.demon_threat <= 55, "Cold-war rubber band kept ORDER demonThreat <= 55 (actual %d)" % st.demon_threat)

func _test_save_and_offline_caps(data: DataLoader) -> void:
	print("\n[3] Testing Atomic Save/Load & Offline Bonus Caps...")
	var sm := SaveManager.new()
	var st := GameState.new()
	st.keep_lv = 4
	st.pop = 450
	st.gold = 300
	var test_path := "user://test_verify_save.json"
	_assert(sm.save_state(st, test_path), "Atomic save succeeded")
	var loaded := sm.load_state(test_path)
	_assert(loaded != null and loaded.pop == 450 and loaded.keep_lv == 4, "Loaded state matches saved state")

	# Clock rollback protection
	var rollback := sm.compute_and_apply_offline_bonus(loaded, data.config, loaded.last_saved_unix - 7200)
	_assert_eq(rollback["gold"], 0, "Clock rollback gives 0 gold")

	# 24h away at Lv.4 450 pop must hard-cap at 12h * 20 = 240 gold and 3 shards (= 1 crystal)
	var start_mana: int = loaded.mana_crystal
	var cap_res := sm.compute_and_apply_offline_bonus(loaded, data.config, loaded.last_saved_unix + 86400)
	_assert_eq(cap_res["hours"], 12, "Offline hours capped at 12")
	_assert_eq(cap_res["gold"], 240, "Offline gold hard-capped at 240")
	_assert_eq(loaded.mana_crystal, start_mana + 1, "3 offline shards converted to +1 crystal")
	sm.delete_save(test_path)

func _test_frozen_gold_and_tie_break(data: DataLoader) -> void:
	print("\n[4] Testing Frozen Gold Boundary & Dominant Gene Tie-Break...")
	var st := GameState.new()
	st.gold = 900
	st.frozen_gold_amount = 450
	_assert_eq(st.get_available_gold(), 450, "Available gold excludes frozenGoldAmount")

	# Dominant gene tie-break: lastDominantGene wins, else order > piety > commerce > demon
	st.genes["order"] = 40
	st.genes["commerce"] = 40
	st.last_dominant_gene = "commerce"
	_assert_eq(st.get_dominant_gene(20, data.config), "commerce", "Tie-break respects lastDominantGene")
	st.last_dominant_gene = null
	_assert_eq(st.get_dominant_gene(20, data.config), "order", "Tie-break falls back to order > piety > commerce > demon")
