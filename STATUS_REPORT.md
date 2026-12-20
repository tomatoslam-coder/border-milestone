# 《無名界碑（The Border Milestone）》Vertical Slice 01 交接報告（STATUS_REPORT）

> **驗證引擎**：Godot `4.3.stable.official.77dcf97d8`（`GL Compatibility` 模式，直向 `720 × 1280`，純 GDScript 零外部插件）
> **設計依據**：`docs/00` 至 `docs/08`（v1.3 Single Source of Truth）

---

## 一、已完成檔案結構（Vertical Slice 01）

```text
border-milestone/
├── rules.md                                # 開發憲法、白盒原則與模組分層紅線
├── project.godot                           # 720×1280 直向單手視口 + GL Compatibility
├── .gitignore                              # 排除 .godot/ 快取與暫存檔
├── data/
│   ├── config.json                         # v1.3 平衡常數、建築/衛隊/酒館/鍊金階梯、季節與離線封頂
│   ├── decrees.json                        # 18 條核心政令 + DEC_ANNEX_NEIGHBOR（含 sprite_path: null）
│   ├── expeditions.json                    # 6 個出征目標（含古遺跡/聖戰遠征/攻破要塞）+ 3 檔補給
│   ├── sieges.json                         # 7 種被動攻城敵軍（含商會高價僱傭兵襲城與勇者討伐）
│   └── events.json                         # P0–P3 互動事件庫（破門令、勇者過境/記仇/誤導、巨龍3則＋屠龍連動、魚人、萬惡金錢池、職業副作用）
├── core/                                   # 100% 純邏輯層（僅繼承 RefCounted，零畫面節點依賴）
│   ├── data_loader.gd                      # JSON 資料表加載器
│   ├── game_state.gd                       # 02c Master State Schema v1.3 + Clamp + 主導基因平手裁決
│   ├── combat_resolver.gd                  # 02b 主動出征 & 被動守城三色燈號 + 職業被動 + 三重倍率連乘取整
│   ├── event_director.gd                   # 04 P0–P3 優先級、Tie-Break、勇者巡遊與巨龍事件抽取 + 2 則頭條
│   ├── turn_engine.gd                      # 02c Step 1→10 嚴格結算管線 + 3 秒心算預覽（6 大警告徽章）
│   └── save_manager.gd                     # 本地 JSON 原子存檔 + 防時鐘倒流離線補貼（硬封頂 12h / 240金）
├── world_25d/
│   └── territory_diorama.gd                # 2:1 等角幾何白盒領地渲染器（預留 sprite_registry 貼圖接口 + 可點擊《無名界碑》+ 3秒攻城特效）
├── ui/
│   ├── main_scene.tscn                     # 主場景入口
│   ├── main_controller.gd                  # 720×1280 直向單手三層佈局、頂部5欄HUD、左上徽章列、底部3分頁
│   ├── bottom_sheet_modal.gd               # 底部半高確認卡（二選一、選鄰居、賞金補給、3秒心算差分＋6大警告）
│   ├── expedition_viewer.gd                # 720×320 橫向自動出征捲軸觀察窗（RO 白盒小人推進＋跳過鈕）
│   ├── siege_modal.gd                      # Step 9【守城緊急動員卡】（王國援軍切換、0/50/100/150 急賞金即時重算）
│   └── event_and_brief_modal.gd            # 序章、互動事件、季節日報、離線日報、界碑基因卡、6 節點邊境圖、終局/Game Over
└── tests/
    └── verify_core.gd                      # Godot --headless 無頭自動化驗證套件
```

---

## 二、`tests/verify_core.gd` 自動化驗收結果

執行指令（新 clone 須先執行 `--import`）：
```bash
godot --headless --path . --import
godot --headless --path . --script tests/verify_core.gd
```
結果：**Exit Code `0`（ALL TESTS PASSED，0 failures）**

| 測試項目 | 驗收結果 | 實測關鍵數據 |
| :--- | :---: | :--- |
| **`02` v1.3 4 季基準試算表（33 項斷言）** | ✅ PASS | S1–S4 人口 (`62→79→82→86`)、糧食 (`68→89→100→59`)、金幣 (`79→135→52→86`)、安全 (`65→60→68→76`)、哥布林／鄰居／魔王 100% 零誤差。 |
| **王國秩序（《邊境公爵》）20 季通關** | ✅ PASS | **第 17 季達成終局**；冷戰橡皮筋鎖死 `demonThreat == 55`，鄰居零無故破產。 |
| **聖輝教團（《永恆聖城》）20 季通關** | ✅ PASS | **第 18 季達成終局**（完成 3 次聖戰遠征 `EXP_HOLY_PURGE`）。 |
| **商會暗網（《黃金無冕王》）20 季通關** | ✅ PASS | **第 17 季達成終局**（成功逼破產並於淪陷前吞併東林 A 與鐵谷 B）。 |
| **魔族掠奪（《新任人間魔王》）20 季通關** | ✅ PASS | **第 10 季達成終局**（擊退勇者並聯手攻破王國邊境要塞）。 |
| **原子存讀檔與離線補貼防呆** | ✅ PASS | 時鐘倒流補貼 `0` 金；Lv.4 `450` 人離線 24h 硬封頂 `12h / 240 金` 且 `3` 碎片自動進位 `+1` 魔晶。 |
| **凍結金邊界與雙路線基因平手裁決** | ✅ PASS | `get_available_gold()` 嚴格排除 `frozenGoldAmount`；平手優先採 `lastDominantGene`，次採 `order > piety > commerce > demon`。 |

---

## 三、實機啟動與介面完整性檢查

* **無頭實機啟動驗證**：執行 `godot --headless --path . --quit-after 15` 完整載入 `res://ui/main_scene.tscn`、初始化全套 UI 元件與 `TerritoryDiorama` 並運行 15 幀 → **Exit Code `0`，零腳本錯誤、零節點空指標報錯**。
* **白盒視覺與互動覆蓋**：
  * 頂部主 HUD 支援 `可用金(🔒凍結)`、`人/容(+外)` 與 `魔晶(碎片/3)` 即時刷新。
  * 左上角輕量狀態徽章列僅於借款／期貨情報／負傷／巨龍生效時動態顯示。
  * 2.5D 等角主舞台支援點擊城門口《無名界碑》開基因面板、冬季護城河結冰變白、城外牛群移動、哥布林營火、史萊姆黏液、魚人水花、北方魔氣烽火、勇者金旗、巨龍銀庫／山頂棲息與 3 秒城門攻城演出。

---

## 四、下輪迭代待優化細節（Vertical Slice 02 建議）

1. **中文字型嵌入**：目前白盒階段使用 Godot 內建 `ThemeDB.fallback_font`，於實機 Android / iOS 打包前建議放入開源繁體字型（如 `NotoSansTC-Medium.ttf`）於 `res://assets/fonts/` 並設為全域預設 Theme 字型，避免部分手機缺少中文字形顯示方框。
2. **觸控縮放與拖曳手勢**：`TerritoryDiorama` 已預留 `2:1` 等角繪製管線，下輪可補上雙指縮放（Pinch-to-Zoom）與單指平移邊界限制。
3. **高清 RO 2.5D 貼圖換皮**：Step 2 已將 10 個核心槽位（`ground_island`, `keep_lv1`, `keep_lv2`, `milestone_wood`, `granary`, `tavern`, `arcane_lab` 與 3 位幕僚頭像）接線至 `art/sprites/*.png` 並以純幾何 placeholder PNG 驗證載入與白盒降級通道；待正式美術依 `docs/06_master_asset_checklist.md` 與 `art/benchmarks/ro_priest_sprite_benchmark.jpg` 產圖覆蓋並經實機驗收後，再宣告正式換皮完成（Lv.3/Lv.4 城堡與路線地標槽位待後續批次擴充）。

---

## 五、Step 1 Modal 修復（全畫面 Offset 歸零＋截圖驗收）

* **根源**：4 個 Modal 與背景 `ColorRect` 誤用 `set_anchors_preset(Control.PRESET_FULL_RECT)`（預設 `keep_offsets = true` 保留 `(0, 0)` 初始尺寸），導致彈窗縮於左上角且壓縮正文。
* **修改檔案**：`ui/event_and_brief_modal.gd`、`ui/bottom_sheet_modal.gd`、`ui/expedition_viewer.gd`、`ui/siege_modal.gd`，以及 `ui/main_controller.gd`（同類全畫面寫法統一改為 `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`）。`core/`、`data/`、`docs/00–08` 零改動。
* **驗證證據**：9 張 `720×1280` 實機截圖與完整驗收報告已存入 `docs/verification/step1-modal-fix/`（詳見 `docs/verification/step1-modal-fix/REPORT.md`）；`tests/verify_core.gd` 重跑 Exit Code `0`（ALL TESTS PASSED）。

---

## 六、Step 2 全系統接線補完（素材通道／Config 單一來源／開新局／Core 清剿／狀態與 Toast）

* **完成範圍（A～E）**：
  * **A. 素材換皮通道**：於 `world_25d/territory_diorama.gd` 與 `ui/event_and_brief_modal.gd` 接通 10 個 key（`art/sprites/*.png` 純幾何 placeholder），缺圖安全降級回幾何白盒且零報錯；`ground_island` 依季節套用 `modulate`。因 `.gitignore` 忽略 `*.import`，**新 clone 或替換 PNG 後須先執行 `godot --headless --path . --import`**（或用編輯器開啟一次）方可匯入貼圖。
  * **B. config 數值單一來源**：`core/turn_engine.gd` 與 `core/combat_resolver.gd` 改由 `data/config.json` 讀取 `economy.*`、`guardLevels`、`tavernLevels`；數值零變動，`tests/verify_core.gd` 改前改後結果 100% 逐項一致（Exit Code `0`）。
  * **C. 手動開新局／刪檔入口**：右上角新增 `☰ 選單` → 系統選單 → 二段確認刪檔重置流程，正式接線 `SaveManager.has_save()` 與 `delete_save()`。
  * **D. 聖殿免費清剿邏輯搬入 `core/`**：新增 `TurnEngine.execute_expedition()` 統一承接 `DEC_CHURCH_CRUSADE` 狀態修改與檢核，`ui/main_controller.gd` 不再硬寫核心數值。
  * **E. 狀態可見＋Toast 回饋＋清 Step 1 遺留**：補齊 5 項左上高對比徽章、邊境圖冷卻查閱、政令／出征／事件執行回饋 Toast，並修正 Modal 按鈕拉伸與 `ExpeditionViewer` 標籤擠壓。
* **驗證證據**：10 張 `720×1280` 實機截圖（含 placeholder 載入、白盒安全降級、Lv.2、日報頭像、系統選單／開新局確認、執行 Toast、5 徽章、邊境冷卻、出征觀察窗）與完整報告已存入 `docs/verification/step2-combined-wiring/REPORT.md`。`docs/00–08`、`data/*.json`、`.gitignore` 零改動。

