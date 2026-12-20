# Step 2 全系統接線補完驗收報告（Combined Wiring）

> **執行範圍**：僅完成 A～E 五項接線補完（素材換皮通道、config 單一來源、手動開新局／刪檔、聖殿清剿搬入 `core/`、狀態可見／Toast 回饋／清 Step 1 遺留）。
> **零設計改動確認**：`docs/00` 至 `docs/08`、`data/*.json`、`.gitignore` 全數零改動；所有玩法與數值維持 v1.3 單一真相。

---

## 一、修改檔案清單與 A～E 實作摘要

| 項目 | 修改檔案 | 實作重點 |
| :--- | :--- | :--- |
| **A. 素材換皮通道** | `world_25d/territory_diorama.gd`<br>`ui/event_and_brief_modal.gd`<br>`art/sprites/*.png`（10 張純幾何 placeholder） | 建立 10 個 key 的 `sprite_registry` 映射與安全載入函式 `_try_load_texture()`（`FileAccess.file_exists` ＋ `ResourceLoader.exists` 雙重防呆，缺圖自動退回原本幾何白盒、零當機零刷錯）。主舞台採底邊中點錨點 `draw_texture_rect`，`ground_island` 依季節套用 `modulate`；`EventAndBriefModal` 頂部新增 `84×84` 幕僚頭像 `TextureRect` 槽位。 |
| **B. config 數值單一來源** | `core/turn_engine.gd`<br>`core/combat_resolver.gd` | `turn_engine.gd` 改由 `data.config["economy"]` 讀取 `innerFoodPerPop` / `outerFoodPerPop` / `foodConsPerPop` / `innerTaxPerPop` / `outerTaxPerPop`，以及 `guardLevels.<lv>.securityBonus`；`combat_resolver.gd` 改由 `data.config["tavernLevels"][lv]["advPower"]` 讀取冒險者基礎戰力。數值 100% 不變。 |
| **C. 手動開新局／刪檔入口** | `ui/main_controller.gd`<br>`ui/event_and_brief_modal.gd` | 主畫面右上角工具列新增精簡 `☰ 選單` 按鈕（不遮擋 HUD 與底部列表），開啟系統選單後點擊「開新局（刪除現有存檔並重置）」→ 彈出二段確認對話框警告永久刪檔 → 確認後呼叫 `SaveManager.delete_save()`、`state = GameState.new()` 並重播序章。啟動與選單均正式接入 `SaveManager.has_save()`。 |
| **D. 聖殿清剿邏輯搬入 `core/`** | `core/turn_engine.gd`<br>`ui/main_controller.gd` | 新增 `TurnEngine.execute_expedition(state, target_id, bounty_face, supply_id, is_free_crusade, deterministic)`，將 `DEC_CHURCH_CRUSADE` 之 `piety +12`、`demon -10`、`demon_threat +12`、`ap_remaining -1` 及執行檢核全數搬入 `core/`；`ui/main_controller.gd` 移除硬寫狀態修改，僅呼叫 `engine.execute_expedition(...)` 並處理 UI 回饋。 |
| **E. 狀態可見＋Toast＋清遺留** | `ui/main_controller.gd`<br>`ui/event_and_brief_modal.gd`<br>`ui/expedition_viewer.gd` | **E1**：左上狀態徽章列補齊 5 項狀態（`has_golem_workshop`、`king_tax_active`、`church_tithe_active`、`futures_cooldown > 0`、`church_blessing_blocked`）；`show_border_map()` 補齊勇者／巨龍／三勢力敵對休戰冷卻查閱。<br>**E2**：主畫面底部抽屜上方新增浮動回饋 Toast（綠色成功含金／糧／人／安／魔增減差分；紅色失敗顯示原因），政令、出征與事件選擇失敗皆不再靜默吞掉。<br>**E3**：修復 `EventAndBriefModal` 按鈕清空殘留拉伸（`remove_child` ＋ `SIZE_SHRINK_END`）、拉寬 `ExpeditionViewer` 隊伍標籤間距（`-120 / -60 / 0`）、提高左上徽章文字與底板對比度。 |

---

## 二、10 個素材 Key 對照表（換皮規格與覆蓋指南）

> ⚠️ **重要說明**：
> 1. 目前 `art/sprites/*.png` 的 10 張檔案僅為 **純色幾何佔位圖（Placeholder PNG）**，用於驗證載入、錨點、尺寸與降級通道，**並非正式 RO 風格美術素材**。
> 2. 專案 `.gitignore` 依既有規範忽略 `*.import` 與 `.godot/`，因此**任何新 clone 或替換 PNG 後**，於命令列執行前須先跑一次 `godot --headless --path . --import`（或以 Godot 編輯器開啟專案一次）以產生貼圖匯入快取。
> 3. 日後正式美術產出後，只需將透明底 PNG 依下表檔名**直接覆蓋 `art/sprites/<key>.png`**，無須修改任何程式碼。

| Key | 檔案路徑 | 來源圖建議尺寸 | 螢幕顯示尺寸（720×1280 基準） | 繪製錨點與特殊處理 |
| :--- | :--- | :---: | :---: | :--- |
| `ground_island` | `art/sprites/ground_island.png` | `1152 × 576` | `576 × 288 px`（2:1） | 中心點對齊 `(cx, cy)`；冬季套用偏冷白 `Color(0.84, 0.92, 1.0)`、秋季偏暖金 `Color(1.0, 0.90, 0.70)`、春夏原色。 |
| `keep_lv1` | `art/sprites/keep_lv1.png` | `512 × 384` | `192 × 144 px`（4:3） | 底邊中點對齊等角座標 `(1.5, 1.5, 0)`。 |
| `keep_lv2` | `art/sprites/keep_lv2.png` | `512 × 384` | `192 × 144 px`（4:3） | 底邊中點對齊等角座標 `(1.5, 1.5, 0)`（Lv.3 / Lv.4 目前共用此槽位）。 |
| `milestone_wood` | `art/sprites/milestone_wood.png` | `128 × 192` | `48 × 72 px`（2:3） | 底邊中點對齊城門口等角座標 `(2.2, 2.2, 0) + (0, 6)`。 |
| `granary` | `art/sprites/granary.png` | `256 × 192` | `104 × 78 px`（4:3） | 底邊中點對齊等角座標 `(-1.8, 0.3, 0)`（`granary_lv >= 2` 顯示）。 |
| `tavern` | `art/sprites/tavern.png` | `256 × 192` | `104 × 78 px`（4:3） | 底邊中點對齊等角座標 `(3.1, 0.0, 0)`（`tavern_lv >= 1` 顯示）。 |
| `arcane_lab` | `art/sprites/arcane_lab.png` | `256 × 192` | `96 × 72 px`（4:3） | 底邊中點對齊等角座標 `(-0.1, -2.0, 0)`（`arcane_lab_lv >= 1` 顯示）。 |
| `portrait_mark` | `art/sprites/portrait_mark.png` | `512 × 512` | `84 × 84 px`（1:1） | `EventAndBriefModal` 標題左側 `TextureRect`（`KEEP_ASPECT_CENTERED`），老帳房・馬克發言／日報／開新局確認時顯示。 |
| `portrait_lina` | `art/sprites/portrait_lina.png` | `512 × 512` | `84 × 84 px`（1:1） | `EventAndBriefModal` 標題左側 `TextureRect`，情報販子・莉娜發言／邊境圖時顯示。 |
| `portrait_barton` | `art/sprites/portrait_barton.png` | `512 × 512` | `84 × 84 px`（1:1） | `EventAndBriefModal` 標題左側 `TextureRect`，老衛隊長・巴頓發言時顯示。 |

---

## 三、`tests/verify_core.gd` 改前／改後完整比對

執行指令：
```bash
godot --headless --path . --import
godot --headless --path . --script tests/verify_core.gd
```

| 測試項目 | Step 2 改前基線（`75fcc53`） | Step 2 改後實測 | 一致性 |
| :--- | :--- | :--- | :---: |
| Exit Code / 失敗數 | `0`（0 failures） | `0`（0 failures） | ✅ 完全一致 |
| 02 4 季試算表（S1） | `pop=62, food=68, gold=79, sec=65, gob=28, nA=103, dt=25` | `pop=62, food=68, gold=79, sec=65, gob=28, nA=103, dt=25` | ✅ 完全一致 |
| 02 4 季試算表（S2） | `pop=79, food=89, gold=135, sec=60, gob=26` | `pop=79, food=89, gold=135, sec=60, gob=26` | ✅ 完全一致 |
| 02 4 季試算表（S3） | `pop=82, food=100, gold=52, sec=68, gob=20, dt=45` | `pop=82, food=100, gold=52, sec=68, gob=20, dt=45` | ✅ 完全一致 |
| 02 4 季試算表（S4） | `pop=86, food=59, gold=86, sec=76, gob=25, nA=102, dt=50` | `pop=86, food=59, gold=86, sec=76, gob=25, nA=102, dt=50` | ✅ 完全一致 |
| 4 大路線通關季數 | ORDER 第 17 季（`dt=55`）／PIETY 第 18 季／COMMERCE 第 17 季／DEMON 第 10 季 | ORDER 第 17 季（`dt=55`）／PIETY 第 18 季／COMMERCE 第 17 季／DEMON 第 10 季 | ✅ 完全一致 |
| 存讀檔／離線／凍結金／平手裁決 | 全數 PASS | 全數 PASS | ✅ 完全一致 |

另於實機驗證腳本中額外驗證：
* **開新局刪檔**：寫入存檔後 `has_save() == true` → 執行 `_reset_new_game()` → `has_save() == false`，`year == 1`，`keep_lv == 1`。
* **`core/` 聖殿免費清剿**：以 `piety = 25, demon = 0, demon_threat = 20` 呼叫 `engine.execute_expedition(state, "CAVE_GOB_S", 0, "NONE", true)` → 回傳 `ok=true, light=GREEN`，狀態正確變為 `piety = 37 (+12), demon = -10 (-10), demon_threat = 32 (+12)`。

---

## 四、實機驗證截圖清單（`720 × 1280`，GL Compatibility）

| 編號 | 截圖檔案（相對路徑） | 驗證重點與肉眼檢查結論 |
| :---: | :--- | :--- |
| ① | [`01-main-with-placeholders.png`](01-main-with-placeholders.png) | 主畫面載入 6 張主舞台 placeholder（`ground_island`, `keep_lv1`, `granary`, `tavern`, `arcane_lab`, `milestone_wood`），底邊中點對齊與前後景深正確；右上角新增 `☰ 選單` 不遮擋 HUD。 |
| ② | [`02-main-fallback-whitebox.png`](02-main-fallback-whitebox.png) | 將 `art/sprites/` 暫時移走後啟動主畫面：無任何當機或資源載入報錯，安全退回原本幾何白盒繪製。 |
| ③ | [`03-keep-lv2.png`](03-keep-lv2.png) | `keep_lv = 2` ＋護城河狀態主畫面：城堡正確切換為 `keep_lv2.png` placeholder 並疊合藍色護城河環。 |
| ④ | [`04-daily-brief-portrait.png`](04-daily-brief-portrait.png) | 季節領地日報彈窗：左上角顯示 `84×84` `portrait_mark.png` placeholder，正文完整可讀，底部按鈕高度固定不拉伸。 |
| ⑤a | [`05a-system-menu.png`](05a-system-menu.png) | 點擊 `☰ 選單` 開啟之系統選單：顯示目前存檔狀態（`已有本機存檔`）與「開新局／繼續執政」兩枚未拉伸按鈕。 |
| ⑤b | [`05b-new-game-confirm.png`](05b-new-game-confirm.png) | 點擊「開新局」後彈出之二段確認對話框：紅字明確警告「永久刪除現有存檔並重置至第 1 年・春，無法復原」。 |
| ⑥ | [`06-decree-toast.png`](06-decree-toast.png) | 執行「王室移民令」後立即顯示之綠色執行回饋 Toast：`✓ 王室移民 20 人進駐，開啟 10% 王國稅。（金-30 人+20 安+10）`，清晰無遮擋。 |
| ⑦ | [`07-status-badges.png`](07-status-badges.png) | 左上狀態徽章列同時顯示 5 項 E1 新增狀態（期貨冷卻、王國軍稅、教團什一、破門令、魔像工坊），高對比白字深底，零重疊。 |
| ⑧ | [`08-border-map-cooldowns.png`](08-border-map-cooldowns.png) | 邊境 6 節點戰略捲軸：顯示 `portrait_lina.png` placeholder 與新增之「巡遊與敵對冷卻查閱」（勇者／巨龍／王國・教團・商會冷卻）。 |
| ⑨ | [`09-expedition-viewer.png`](09-expedition-viewer.png) | 橫向自動出征觀察窗：隊伍標籤「後衛法師／中衛盜賊／前衛騎士」間距拉寬後完全分離不擠壓。 |

---

## 五、給 Frankie 的手動驗收步驟

新拉下 repo 後，請先於 Godot 4.3 編輯器開啟專案（或命令列執行 `godot --headless --path . --import`）完成圖片匯入，再按 F5 啟動進行以下 5 項肉眼驗收：

1. **驗證素材通道與 Lv.2 切換**：
   * 關閉序章後，主畫面應直接看到帶 `(PLACEHOLDER)` 字樣的島嶼、Lv.1 木寨與界碑。
   * 點擊底部「內政政令」→「擴建城堡城防」確認升至 Lv.2 後，中央城堡應切換為灰色 `keep_lv2 (PLACEHOLDER)`。
2. **驗證缺圖安全降級**：
   * 關閉遊戲，將 `art/sprites/` 暫時改名為 `art/sprites_off/`，重新執行 F5：主畫面應無報錯並退回純幾何白盒。測畢請改回 `art/sprites/`。
3. **驗證執行回饋 Toast 與狀態徽章**：
   * 切換底部「邊境外交」→「王國」→ 執行「王室移民令」：底部抽屜上方應彈出綠色 Toast（顯示金/人/安增減），同時左上角出現藍色 `👑 王國軍稅生效中（10%稅）` 徽章；點擊右上 `🗺 邊境圖` 應可見莉娜頭像與底部「巡遊與敵對冷卻查閱」。
4. **驗證日報頭像與按鈕排版**：
   * 點擊最下方「進入下一季節」：彈出的領地日報左上角應出現 `portrait_mark (PLACEHOLDER)` 頭像，所有正文完整可讀，且底部「批閱完畢，進入本季執政」按鈕高度正常不拉伸。
5. **驗證手動開新局與真實刪檔**：
   * 點擊右上角 `☰ 選單` → 確認顯示「已有本機存檔」→ 點擊「開新局（刪除現有存檔並重置）」→ 在確認彈窗點擊「確認刪除存檔並開新局」→ 畫面應重置回第 1 年・春並重新跳出序章；此時關閉遊戲再重開，不應再讀取到舊進度。

---

## 六、誠實紀錄（未涵蓋與限制）

* 本輪依指令**未修改任何平衡數值、未新增音效、未內嵌中文字型、未改動 `.gitignore` 或匯出設定**。
* `art/sprites/` 內之 10 張圖為程式生成之純色幾何 placeholder，待正式美術圖覆蓋並經 Frankie 實機肉眼驗收後，方可宣告換皮完成。
* 城堡 Lv.3／Lv.4 與 4 大路線地標（`BLD_ROUTE`）目前尚未拆分獨立圖片槽位（Lv.3／Lv.4 暫共用 `keep_lv2`，路線地標維持幾何白盒），待後續美術批次產圖時再按需擴充 `sprite_registry`。
