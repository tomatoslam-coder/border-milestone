# Step 1 驗證報告：修復 4 個 Modal 版面 Bug ＋ 720×1280 截圖驗收

- **專案**：`tomatoslam-coder/border-milestone`
- **引擎**：Godot `4.3.stable.official.77dcf97d8`（`720×1280` 直向，`GL Compatibility`）
- **性質**：僅修復 `set_anchors_preset(Control.PRESET_FULL_RECT)` 遺留 0 尺寸 offset 之版面 Bug，零功能新增、零數值改動、`core/` 與 `data/` 與 `docs/00–08` 零更動。

---

## 一、根源與修改清單（改前 vs 改後）

**根源**：`Control.set_anchors_preset(Control.PRESET_FULL_RECT)` 預設 `keep_offsets = true`，保留節點建立時 `(0, 0)` 尺寸，導致 4 個 modal 本體與其背景 `ColorRect` 實測 `size = (0, 0)`，內部依比例錨定的 `PanelContainer` 全數縮於左上角並壓縮正文。

**修復**：統一將全畫面節點與背景 `ColorRect` 改用 `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`（Panel 原有 anchor 比例完全維持不動）；同步將 `ui/main_controller.gd` 內同類寫法一併改為 `set_anchors_and_offsets_preset` 以確保一致穩健。

| 檔案 | 修改行號 | 改前 | 改後 |
| :--- | :---: | :--- | :--- |
| `ui/event_and_brief_modal.gd` | L16, L19 | `set_anchors_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_preset(...)` | `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_and_offsets_preset(...)` |
| `ui/bottom_sheet_modal.gd` | L28, L31 | `set_anchors_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_preset(...)` | `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_and_offsets_preset(...)` |
| `ui/expedition_viewer.gd` | L17, L20 | `set_anchors_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_preset(...)` | `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_and_offsets_preset(...)` |
| `ui/siege_modal.gd` | L20, L23 | `set_anchors_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_preset(...)` | `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` / `bg.set_anchors_and_offsets_preset(...)` |
| `ui/main_controller.gd` | L29, L53, L83 | `set_anchors_preset(Control.PRESET_FULL_RECT)`（`self`、`root_vbox`、`_diorama`） | `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`（`self`、`root_vbox`、`_diorama`） |

修復後於 `720×1280` 實機視窗量測 4 個 Modal 尺寸：
```text
brief_modal size:  (720, 1280)
bottom_sheet size: (720, 1280)
exp_viewer size:   (720, 1280)
siege_modal size:  (720, 1280)
```

---

## 二、720×1280 實機截圖驗收清單（9/9 通過）

截圖環境：`xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 --windowed --resolution 720x1280`

| # | 驗收項目 | 截圖檔（相對路徑） | 觸發方式 | 視覺驗收結果 |
| :---: | :--- | :--- | :--- | :--- |
| 1 | 序章（開新局） | `01-prologue.png` | 刪除舊存檔開新局自動彈出 | ✅ 置中完整顯示標題、幕僚班底、兩段完整正文、提示與按鈕，無遮擋溢出。 |
| 2 | 政令確認卡 | `02-decree-card.png` | 內政分頁開啟 `DEC_BREW_OR_EXPAND` | ✅ 半高 Bottom Sheet 置底，二選一按鈕、3 秒心算差分與橘色「溢出城外養牛」警告清晰可見。 |
| 3 | 出征確認卡 | `03-expedition-card.png` | 冒險出征分頁開啟 `CAVE_GOB_S` | ✅ 4 檔懸賞金、3 檔補給、戰力評估（41 vs 40 黃燈慘勝）與確認按鈕完整呈現。 |
| 4 | 橫向出征觀察窗 | `04-expedition-viewer.png` | 確認出征後於動畫 `_timer = 2.2s` 截取 | ✅ 中段橫向視窗滿寬呈現前中後衛方塊、魔獸群、橘色法術特效、跳過鈕與戰利品欄。 |
| 5 | 季節日報 | `05-daily-brief.png` | 執行「進入下一季節」結算後自動彈出 | ✅ 完整顯示第 1 年・夏帳本結算、邊境頭條與確認按鈕。 |
| 6 | 邊境圖 | `06-border-map.png` | 點擊右上角「邊境圖」按鈕 | ✅ 完整顯示 6 節點 3 色燈號、財力／關係／威脅與三大魔獸生態壓力。 |
| 7 | 界碑基因卡 | `07-milestone-card.png` | 點擊「無名界碑」按鈕 | ✅ 完整顯示主導路線、4 條基因進度與說明註解。 |
| 8 | 守城動員卡 | `08-siege-modal.png` | **測試狀態觸發**：設 `state.king_aid_ready = true` 並呼叫 `_siege_modal.open_siege(state, engine, "SIEGE_GOBLIN")` | ✅ 完整顯示敵軍難度、我方戰力、紅燈預估、王國援軍開關、4 檔急賞金（150 金正確反灰禁用）與迎戰鈕。 |
| 9 | 終局畫面 | `09-ending-screen.png` | **測試狀態觸發**：設 `state.achieved_ending = "《邊境公爵》：..."` 並呼叫 `_brief_modal.show_ending_or_gameover(state)` | ✅ 完整顯示終局標題、描述、「進入無盡邊境模式」與「開新局」雙按鈕。 |

---

## 三、核心自動化測試驗證（`verify_core.gd`）

執行指令（新 clone 須先 `--import`）：
```bash
godot --headless --path . --import
godot --headless --path . --script tests/verify_core.gd
```

- **Exit Code**：`0`
- **完整輸出**：
```text
=== THE BORDER MILESTONE: HEADLESS CORE VERIFICATION ===
  [PASS] DataLoader loaded all JSON tables

[1] Testing 02 v1.3 4-Season Reference Table...
  [PASS] S1 King Immigrant
  [PASS] S1 Tavern Lv1
  [PASS] S1 pop == 62
  [PASS] S1 food == 68
  [PASS] S1 gold == 79
  [PASS] S1 security == 65
  [PASS] S1 goblinPressure == 28
  [PASS] S1 neighborAWealth == 103
  [PASS] S1 demonThreat == 25
  [PASS] S2 Expand Farm
  [PASS] S2 Goblin Small Cave GREEN == GREEN
  [PASS] S2 pop == 79
  [PASS] S2 food == 89
  [PASS] S2 gold == 135
  [PASS] S2 security == 60
  [PASS] S2 goblinPressure == 26
  [PASS] S3 Merchant Loan
  [PASS] S3 Loan double-dip blocked
  [PASS] S3 Keep Lv2
  [PASS] S3 Goblin Small Cave GREEN == GREEN
  [PASS] S3 pop == 82
  [PASS] S3 food (overflow capped at 100) == 100
  [PASS] S3 gold == 52
  [PASS] S3 security == 68
  [PASS] S3 goblinPressure (+15 overflow) == 20
  [PASS] S3 demonThreat (+10 overflow) == 45
  [PASS] S4 pop == 86
  [PASS] S4 food (winter survived) == 59
  [PASS] S4 gold == 86
  [PASS] S4 security == 76
  [PASS] S4 goblinPressure == 25
  [PASS] S4 neighborAWealth == 102
  [PASS] S4 demonThreat == 50

[2] Testing 08 v1.3 4-Route 20-Season Reachability...
  [PASS] Route ORDER reached ending at Turn 17 (《邊境公爵》：歷經寒冬與魔族威脅，王都正式敕封您為屹立不倒的邊境公爵。)
  [PASS] Cold-war rubber band kept ORDER demonThreat <= 55 (actual 55)
  [PASS] Route PIETY reached ending at Turn 18 (《永恆聖城》：三度主動淨化邊境魔窟，這座荒城已化為大陸朝聖之都。)
  [PASS] Route COMMERCE reached ending at Turn 17 (《黃金無冕王》：東林與鐵谷全數收入帳本，連王國與魔王都得看您的臉色。)
  [PASS] Route DEMON reached ending at Turn 10 (《新任人間魔王》：擊退勇者並攻破王國要塞，您成為史上最務實的黑暗霸主。)

[3] Testing Atomic Save/Load & Offline Bonus Caps...
  [PASS] Atomic save succeeded
  [PASS] Loaded state matches saved state
  [PASS] Clock rollback gives 0 gold == 0
  [PASS] Offline hours capped at 12 == 12
  [PASS] Offline gold hard-capped at 240 == 240
  [PASS] 3 offline shards converted to +1 crystal == 3

[4] Testing Frozen Gold Boundary & Dominant Gene Tie-Break...
  [PASS] Available gold excludes frozenGoldAmount == 450
  [PASS] Tie-break respects lastDominantGene == commerce
  [PASS] Tie-break falls back to order > piety > commerce > demon == order
=== ALL TESTS PASSED (0 failures) ===
```

---

## 四、檢視截圖時發現但本步刻意不修的其他問題（留待後續步驟處理）

1. **`EventAndBriefModal` 按鈕容器高度偶發被撐高**（見 `05-daily-brief.png`、`06-border-map.png`、`09-ending-screen.png`）：
   - `_clear_btns()` 使用 `queue_free()`，當同一 modal 反覆開啟且內容較短時，底部單顆按鈕有時被撐高至約 150–200px（不影響可讀與點擊，後續可改用 `remove_child`＋明確設定 `_btn_box.size_flags_vertical = Control.SIZE_SHRINK_END`）。
2. **橫向出征觀察窗小人標籤略擠**（見 `04-expedition-viewer.png`）：
   - 「後衛法師」「中衛盜賊」「前衛騎士」三個 11px 標籤間距偏窄，字元邊緣輕微相貼；後續可拉大角色間距或改短標籤。
3. **左上狀態徽章在半透明遮罩下對比度偏低**（見 `04-expedition-viewer.png` 左上紅底「冒險者負傷」）：
   - 關閉 modal 後為主畫面常駐顯示，後續調 UI 配色時可提高文字亮度或背景不透明度。
4. **字型與 Emoji**：本次 Linux 測試環境系統字型有正常渲染中文與彩色 Emoji（無豆腐格），但不同手機機型仍待下一步嵌入開源繁體字型確保跨裝置一致。
