# 《無名界碑》（The Border Milestone）

> **類型**：幻想世界領主「實驗型內政」× 有機生態反作用力 × 通勤友好純單機模擬
> **引擎與平台**：Godot 4（優先導出 Android / iOS 手機直向單手 Apps）
> **視覺風格**：高清 RO 2.5D 等角微景觀

---

## 設計規格書庫（Single Source of Truth）

| 編號 | 文件名稱 | 核心內容 |
| :---: | :--- | :--- |
| `00` | [專案開案憲章](docs/00_project_charter.md) | 三大支柱、核心循環、減法不做清單、風險對策 |
| `01` | [世界觀、勢力與基調聖經](docs/01_world_and_tone_bible.md) | 4 大勢力冷血利益天平、勇者團隊（命運庇護）、龍族彩蛋、職業與城鎮共生、《無名界碑》圖騰 |
| `02` | [核心玩法與細數值規格書](docs/02_core_mechanics_and_math.md) | 14 項核心變數、資源上限溢出、防爆邊安全度、期貨 EV 模型、Python 驗算 4 季試算表 |
| `02b` | [戰鬥、守城、出征與終局決戰](docs/02b_combat_siege_and_endgame.md) | 出征補給與敵巢難度、守城戰力與破城懲罰、Game Over 紅線、金融吞併與攻打要塞 |
| `02c` | [單季結算管線與完整狀態契約](docs/02c_turn_pipeline_and_state_schema.md) | 「進入下季」Step 1–10 嚴格順序、完整存檔 JSON Schema 與數值 Clamp 紅線 |
| `03` | [成長曲線、政令庫與經濟循環](docs/03_progression_and_economy.md) | 水龍頭 vs 回收黑洞、MVP 18 條核心政令庫、零農級冒險者演化、4 大終局與離線日報 |
| `04` | [世界動態、節點 AI 與反應事件](docs/04_ai_and_reactivity.md) | 邊境 6 節點冷戰平衡、勇者巡遊與誤導決策樹、龍族委託＋勇者屠龍連動、P0–P3 事件規則 |
| `05` | [文風規範、核心幕僚與序章體驗](docs/05_narrative_style_and_prologue.md) | 繁體書面語校準、3 位草根幕僚語氣表、日報與事件樣本、開局 15 分鐘體驗、6 條伏筆種子 |
| `06` | [美術與音訊資產總清單](docs/06_master_asset_checklist.md) | MVP vs 正式版資產量化、80% 複用槓桿、預算與視覺去背衛生規範 |
| `07` | [手機單手 UI/UX 與 2.5D 視覺映射](docs/07_ui_ux_and_25d_visual_mapping.md) | 直向 9:16 單手三層排版、3 秒心算差分預覽、領地狀態對應 2.5D 視覺表、橫向出征條 |
| `08` | [平衡壓力測試與無盡邊境模式](docs/08_balance_stress_test_and_endless.md) | 4 路線 20 季自動化壓測報告與修正紀錄、破關後無盡模式擴張規則 |

---

## 視覺基準圖（Benchmark）
* 角色精靈基準圖（高清 RO 2.5 頭身風格）：[ro_priest_sprite_benchmark.jpg](art/benchmarks/ro_priest_sprite_benchmark.jpg)
