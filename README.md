# 2048 — 組合語言期末專題

用 x86 組合語言（MASM + Irvine32）實作的 console 版 2048。
在 4×4 棋盤上用方向鍵移動數字方塊，相同的數字相撞就會合併，目標是合出 **2048**。

> 狀態：開發中

---

## 操作方式

| 按鍵 | 功能 |
|---|---|
| ↑ ↓ ← → | 往該方向移動所有方塊 |
| R | 重新開始 |
| Q | 離開遊戲 |

## 遊戲規則

- 開局時棋盤上隨機出現兩個方塊（2 或 4）
- 每次移動，所有方塊會往該方向滑到底；兩個相同數字相撞時合併成兩倍，分數增加合併後的數值
- 同一次移動中，一個方塊只能合併一次
- 每次**有方塊移動**後，隨機在空格產生一個新方塊（90% 是 2，10% 是 4）；沒有任何方塊移動時不產生
- 出現 2048 → **勝利**
- 棋盤滿了而且沒有相鄰的相同數字 → **遊戲結束**

---

## 環境要求

| 項目 | 需求 |
|---|---|
| 作業系統 | Windows 10 / 11 |
| IDE | Visual Studio 2026 Community（需安裝「**使用 C++ 的桌面開發**」工作負載，MASM 包含在內） |
| 函式庫 | Irvine32，放在 `C:\Irvine` |
| 平台 | **x86（Win32）**，Irvine32 只支援 32 位元 |

### Irvine32 需要的檔案

從課本作者的 GitHub（[surferkip/asmbook](https://github.com/surferkip/asmbook)）的 `Irvine.zip` 取出以下檔案，放到 `C:\Irvine`：

```
C:\Irvine\
├── Irvine32.inc
├── Irvine32.lib
├── SmallWin.inc
├── VirtualKeys.inc
├── Macros.inc
├── Kernel32.Lib
└── User32.Lib
```

> `Irvine.zip` 可能會被 Windows Defender 擋下（裡面附的範例 `.exe` 容易被誤判）。只需要上面這幾個檔案，`Examples` 資料夾不用解壓縮。也可以直接跟組員拿。

---

## 建置與執行

專案的屬性設定（MASM、Include 路徑、連結函式庫）已經存在 `.vcxproj` 裡，clone 下來就能用：

1. 用 Visual Studio「**複製存放庫**」clone 這個 repo
2. 開啟 `assamble_FP_2048.slnx`
3. 上方工具列平台選 **x86**
4. 按 **Ctrl + F5**（啟動但不偵錯）

### 專案已套用的設定（自己重建專案時參考）

| 位置 | 設定值 |
|---|---|
| 組建自訂 | 勾選 `masm` |
| Microsoft Macro Assembler → General → Include Paths | `C:\Irvine` |
| 連結器 → 一般 → 其他程式庫目錄 | `C:\Irvine` |
| 連結器 → 輸入 → 其他相依性 | `Irvine32.lib; kernel32.lib; user32.lib`（不繼承專案預設值） |
| 連結器 → 系統 → 子系統 | 主控台 (`/SUBSYSTEM:CONSOLE`) |
| 連結器 → 資訊清單檔案 → 產生資訊清單 | 否 (`/MANIFEST:NO`) |

> 後兩項是因為開發電腦沒有安裝 Windows SDK。如果你有裝 SDK，維持預設也可以。

### 常見錯誤

| 錯誤訊息 | 原因 / 解法 |
|---|---|
| `cannot open file : Irvine32.inc` | Irvine 檔案不在 `C:\Irvine`，或 Include Paths 沒設 |
| `無法開啟檔案 'gdi32.lib'` | 沒裝 Windows SDK → 其他相依性只留上表的三個，並取消「從父系或專案預設值繼承」 |
| `無法執行 'mt.exe'` | 沒裝 Windows SDK → 產生資訊清單設為「否」 |
| `INVOKE` / `PROTO` 報錯 | 平台選成 x64，改回 **x86** |
| 編譯出的 `.exe` 被防毒刪掉 | 把專案的 `Debug` 資料夾加入 Windows Defender 排除清單 |

---

## 遊戲流程

![2048 控制流程圖](docs/flowchart.jpg)

1. `InitGame`：清空棋盤、分數歸零、產生兩個方塊
2. `DrawBoard`：畫出棋盤、數字、顏色與分數
3. `GetInput`：等待按鍵
   - 方向鍵 → 進入移動
   - R → 回到 `InitGame`
   - Q → 結束程式
   - 其他鍵 → 忽略，繼續等待
4. `MoveTiles`：依方向滑動並合併，有方塊移動時設定 `moved = 1`
5. 沒有方塊移動 → 回到 `GetInput`（棋盤沒變，不重畫）
6. `SpawnTile`：在隨機空格產生新方塊
7. 檢查狀態：
   - 出現 2048 → 勝利畫面
   - 還能移動 → 回到 `DrawBoard`，下一回合
   - 不能移動 → 失敗畫面
8. 結束畫面：R 重新開始、Q 離開

---

## 程式架構

### 資料區（`.data`）

| 變數 | 型別 | 說明 |
|---|---|---|
| `board` | `DWORD 16 DUP(0)` | 4×4 棋盤，索引 = 列 × 4 + 行，0 代表空格 |
| `score` | `DWORD` | 目前分數 |
| `moved` | `BYTE` | 這回合是否有方塊移動 |
| `colorTable` | `DWORD` 陣列 | 各數值對應的顯示顏色 |
| 方向索引表 | `BYTE` 陣列 | 四個方向各自的 4 條線分別對應 `board` 的哪幾格 |

### 程序（PROC）

| 程序 | 類別 | 功能 |
|---|---|---|
| `main` | — | 程式進入點，執行遊戲迴圈 |
| `InitGame` | 邏輯 | 初始化棋盤與分數，產生兩個方塊 |
| `DrawBoard` | 畫面 | 用 `Gotoxy`、`SetTextColor` 畫出棋盤與分數 |
| `GetInput` | 輸入 | 讀取方向鍵、R、Q |
| `MoveTiles` | 邏輯 | 依方向查索引表，把 4 條線分別交給 `SlideLine` |
| `SlideLine` | 邏輯 | 處理一條 4 格的線：壓縮 → 合併 → 再壓縮 |
| `SpawnTile` | 邏輯 | 用 `RandomRange` 在空格放 2 或 4 |
| `CheckWin` | 邏輯 | 檢查棋盤上是否有 2048 |
| `CanMove` | 邏輯 | 檢查是否還有空格或相鄰的相同數字 |
| `ShowResult` | 畫面 | 顯示勝利 / 失敗畫面 |

**設計重點**：四個方向的移動本質相同，都是「4 條線，每條 4 格往同一側擠」。
因此只寫一個 `SlideLine`，再用方向索引表決定每條線的格子順序，例如：

```
往左第 1 條線：0, 1, 2, 3
往右第 1 條線：3, 2, 1, 0
往上第 1 條線：0, 4, 8, 12
往下第 1 條線：12, 8, 4, 0
```

### 使用的 Irvine32 函式

`Gotoxy`、`SetTextColor`、`WriteDec`、`WriteString`、`ReadKey`、`Randomize`、`RandomRange`、`Clrscr`、`Delay`、`Crlf`

---

## 專案結構

```
assamble_FP_2048/
├── assamble_FP_2048.slnx          ← 方案檔，用這個開專案
├── assamble_FP_2048/
│   ├── main.asm                   ← 主程式
│   ├── assamble_FP_2048.vcxproj   ← 專案設定（含 MASM / Irvine 設定）
│   └── assamble_FP_2048.vcxproj.filters
├── docs/
│   └── flowchart.jpg              ← 遊戲流程圖
├── .gitignore
└── README.md
```

---

## 開發進度

- [x] 開發環境與 repo 建立
- [ ] 棋盤資料結構與繪製
- [ ] 隨機產生方塊
- [ ] 讀取方向鍵
- [ ] 單一方向移動與合併
- [ ] 四個方向移動
- [ ] 分數、勝利與失敗判斷
- [ ] 結束畫面、重新開始
- [ ] 加分項：方塊顏色、最高分紀錄

## 協作方式

1. 開始寫之前先 **Pull**，拿到最新版本
2. 每完成一個小功能就 commit，訊息寫清楚改了什麼
3. 盡量不要兩個人同時改 `main.asm` 的同一段程式

## 組員

| 姓名 | 負責部分 |
|---|---|
| 黃塏育 | 待填 |
| 陳暐傑 | 待填 |
