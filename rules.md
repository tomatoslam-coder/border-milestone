# 《無名界碑（The Border Milestone）》Godot 4 開發憲法（rules.md）

> **唯一真相來源（Single Source of Truth）**：專案根目錄下 `docs/00` 至 `docs/08`（v1.3）。任何數值、公式、狀態欄位或文本規則均須與規格書 100% 一致。

## 一、技術棧與視窗基準
* **引擎**：Godot 4.3+（純 GDScript，零第三方插件依賴）。
* **渲染器**：`gl_compatibility`（Compatibility 模式，確保手機裝置與無頭 CI 環境皆穩定流暢）。
* **視窗與方向**：直向 `9:16` 單手操作，基準視口 **`720 × 1280`**（Stretch Mode: `canvas_items`，Aspect: `expand`）。
* **遊戲內文本語言**：嚴格使用**繁體中文書面語**（精煉、冷峻、先算帳後講情面，禁止簡體字或口語助詞）。

## 二、白盒幾何優先（Greybox First）
* 在核心循環與數值手感完成實機驗收前，嚴禁引入複雜插畫或外部精靈圖集。
* 2.5D 等角領地（`2:1` Isometric）統一以 Godot 原生 `Polygon2D` / `ColorRect` / `Line2D` 繪製帶清晰中文標籤之幾何色塊白盒，並於節點與資料中預留 `sprite_path: null` 貼圖掛載接口供日後無縫換皮。

## 三、嚴格模組分層（防衝突邊界）
* `data/`：純 JSON 資料配置（`config.json`、`decrees.json`、`expeditions.json`、`sieges.json`、`events.json`），嚴禁在 GDScript 內硬寫死平衡數值。
* `core/`：100% 純邏輯與數學層（僅繼承 `RefCounted`，絕不依賴 `Node2D` 或 `Control`，可完全由 `godot --headless` 執行單元測試）。
* `world_25d/`：2.5D 等角白盒微景觀渲染器，純由 `GameState` 單向驅動刷新。
* `ui/`：直向單手三層介面（頂部主 HUD、左上狀態徽章、右上邊境圖鈕、底部 3 分頁＋Bottom Sheet 預覽卡、守城動員卡、橫向出征觀察窗、日報與事件彈窗）。
* `tests/`：自動化無頭測試腳本（`tests/verify_core.gd`），每次修改 `core/` 或 `data/` 後必須跑通零報錯。
