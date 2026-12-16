# 02c｜單季結算管線與完整狀態契約（Turn Pipeline & State Schema）

> **文件定位**：鎖定按下「進入下季」後 100% 確定性的 **Step 1～10 執行順序**，並提供 `core/` 引擎存檔與運算的**完整 JSON 狀態契約**與數值 Clamp 規則，杜絕任何順序歧義與幽靈變數。

---

## 一、「進入下季」嚴格結算順序（Step 1 → Step 10）

每當玩家完成當季決策（最多 3 點政令／出征）並點擊「進入下季」，`core/` 必須嚴格依下列順序結算：

1. **Step 1｜季初快照（Snapshot）**：
   * 讀取季初 `security` 與 `hasMoat`，鎖定本季 `商旅係數`（確保當季政令與事件不會反過來改變本季基礎稅收係數）。
2. **Step 2｜玩家政令與主動出征結算**：
   * 扣減金幣／糧食／魔晶，執行設施升級、基因增減（單路線每季增量上限 `+12`）、主動出征三色結算與戰利品發放。
3. **Step 3｜上季到期期貨與商會借款結算**：
   * 依本季實際糧價結算上季簽訂的糧食期貨（盈虧與鄰居抽水）；若商會借款倒數歸零則扣款 `125 金`（付不出則觸發商會封鎖 `commerce -25`）。
4. **Step 4｜糧食產耗與爆倉／飢荒判定**：
   * 依當前 `innerPop / outerPop` 計算糧食產出與消耗。
   * 若 `food > granaryCap`：設 `foodOverflow = true` 並截斷至 `granaryCap`。
   * 若 `food < 0`：設 `isFamine = true`，立即扣減 `pop = floor(pop * 0.85)`、`security -= 20` 並歸零 `food = 0`。
5. **Step 5｜稅收、冒險者消費與固定維護費結算**：
   * 計算基礎稅收、酒館消費、魔像工坊（若有且有 `1` 魔晶維持）、王國稅／教團什一奉獻、城防與衛隊維護費、銀庫巨龍震屋維修費（若有）。
6. **Step 6｜安全度目標上限計算與趨近**：
   * 依 `02` 公式計算 `targetSecurityCap`（含冬季護城河折半與清淨紅利），當前 `security` 向目標上限回升（最多 `+8`）或回落（最多 `-5`）。
7. **Step 7｜生態壓力、魚人滲透與外部 6 節點演算**：
   * 更新 `goblinPressure`（若 `≥ 50` 且 `outerPop > 0` 扣安全 `-15`、人口 `-3`、糧 `-10`）、`slimeAnomaly`、`neighborAWealth`、`neighborBWealth`、`demonThreat` 與巨龍／勇者冷卻倒數。
8. **Step 8｜自然人口增長與破產難民湧入**：
   * 若無飢荒、`security ≥ 50` 且 `demon < 20`，`pop += floor(innerPop * 0.05)`；若鄰居破產且玩家 `security ≥ 40`，額外湧入 `+10` 難民。
9. **Step 9｜事件佇列抽取與守城戰觸發（最多 1 則大事件）**：
   * 依 `P0 > P1 > P2 > P3` 優先級與 P0 Tie-Break（`飢荒 > 魔王精銳 > 哥布林軍團 > 史萊姆腐化`）抽取 1 則互動事件或觸發守城戰；生成 1～2 則邊境頭條。
10. **Step 10｜終局與 Game Over 檢查 → 推進季節與存檔**：
    * 檢查 `pop ≤ 0` 或「`security == 0` 連 2 季 `gold < 0`」；檢查 4 大終局達成條件；推進 `seasonIndex + 1` 並執行原子自動存檔（Atomic Save）。

---

## 二、完整狀態資料契約（Master State JSON Schema）

```json
{
  "schemaVersion": 1,
  "time": {
    "year": 1,
    "season": "SPRING",
    "turnIndex": 1,
    "lastSavedUnix": 0,
    "apRemaining": 3
  },
  "resources": {
    "pop": 40,
    "food": 60,
    "gold": 120,
    "security": 60,
    "manaCrystal": 2,
    "manaShards": 0
  },
  "genes": {
    "order": 0,
    "piety": 0,
    "commerce": 0,
    "demon": 0
  },
  "facilities": {
    "keepLv": 1,
    "granaryLv": 1,
    "tavernLv": 0,
    "guardLv": 1,
    "arcaneLabLv": 0,
    "hasMoat": false,
    "hasGolemWorkshop": false,
    "hasKingRoad": false
  },
  "world": {
    "neighborAWealth": 100,
    "neighborBWealth": 120,
    "neighborAAnnexed": false,
    "neighborBAnnexed": false,
    "goblinPressure": 15,
    "slimeAnomaly": 10,
    "demonThreat": 20
  },
  "timersAndFlags": {
    "kingTaxActive": false,
    "kingAidReady": false,
    "advInjuredNextSeason": false,
    "mercenaryIdleSeasons": 0,
    "bankruptNegativeSeasons": 0,
    "merchantLoanDueIn": 0,
    "futuresCooldown": 0,
    "activeFutures": null,
    "heroState": "AWAY",
    "heroCooldown": 4,
    "dragonCooldown": 0,
    "dragonState": "NONE",
    "dragonEffectTurns": 0
  },
  "endgameCounters": {
    "holyPurgeCount": 0,
    "annexedNeighbors": 0,
    "heroRepelledCount": 0,
    "kingFortConquered": false,
    "endlessMode": false
  }
}
```

### 數值 Clamp 保護紅線
* `pop`: `[0, 999]` | `food`: `[0, granaryCap]` | `security`: `[0, 100]` | `manaShards`: `[0, 2]`（滿 `3` 進位 `+1 manaCrystal`）
* `genes.*`: `[-50, +100]`（單季正向增量上限 `+12`）
* `neighborA/BWealth`: `[0, 200]` | `goblinPressure / slimeAnomaly / demonThreat`: `[0, 100]`
