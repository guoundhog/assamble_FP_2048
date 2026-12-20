; ============================================================
; 2048 - 組合語言期末專題
; 目前進度：遊戲本體完成（移動合併、隨機方塊、分數、勝負判斷、重新開始）
;           遊戲畫面：左邊棋盤、右邊大標題與 SCORE/BEST/MOVES 面板、立體方塊
;           動畫：滑動、合併彈跳、新方塊出現、勝利與失敗結束動畫
; --------代表區塊
; ********代表之後刪除
; ========代表小功能

; ============================================================
INCLUDE Irvine32.inc

; ---------- 常數 ----------
BOARD_SIZE = 4                          ; 棋盤邊長
CELL_COUNT = BOARD_SIZE * BOARD_SIZE    ; 總格數 16
MAX_MOVES  = CELL_COUNT                 ; 一回合最多記錄 16 筆移動

DIR_LEFT   = 0                          ; 方向代碼，對應 dirTable 的順序
DIR_RIGHT  = 1
DIR_UP     = 2
DIR_DOWN   = 3
KEY_RESTART = 4                         ; R 鍵：重新開始
KEY_QUIT    = 5                         ; Q 鍵：離開遊戲
KEY_CHEAT_WIN  = 6                      ; K 鍵（隱藏）：載入「差一步就贏」的盤面
KEY_CHEAT_LOSE = 7                      ; L 鍵（隱藏）：載入「差一步就輸」的盤面

WIN_VALUE     = 2048                    ; 合出這個數字就勝利
STATE_PLAYING = 0                       ; 遊戲狀態：進行中
STATE_WON     = 1                       ; 遊戲狀態：勝利
STATE_LOST    = 2                       ; 遊戲狀態：失敗（不能再動）

; ---------- 畫面配置（單位：字元） ----------
TILE_W    = 10                          ; 方塊寬度
TILE_H    = 4                           ; 方塊高度（上面 3 列正面 + 最下面 1 列陰影）
SHADOW_W  = 1                           ; 右側陰影寬度
FACE_W    = TILE_W - SHADOW_W           ; 方塊正面寬度 9
GAP_X     = 2                           ; 方塊左右間隔（字元比較窄，所以比上下大）
GAP_Y     = 1                           ; 方塊上下間隔
BOARD_W   = BOARD_SIZE * (TILE_W + GAP_X) + GAP_X   ; 棋盤總寬 50
BOARD_H   = BOARD_SIZE * (TILE_H + GAP_Y) + GAP_Y   ; 棋盤總高 21

; 版面：左邊是棋盤，右邊是大標題、三個面板、操作說明
; 總共 88 x 25，一般主控台（120 x 30）放得下；視窗比較大時整個版面會置中
MARGIN    = 2                           ; 版面四周留白

BOARD_X   = MARGIN                      ; 棋盤左上角
BOARD_Y   = 1                           ; 棋盤佔第 1 ~ 21 列

SIDE_X    = BOARD_X + BOARD_W + 4       ; 右側欄的左邊位置 56
SIDE_W    = 30                          ; 右側欄寬度

TITLE_PIX_W = 2                         ; 大標題每個像素佔 2 個字元寬
TITLE_DIGIT_W = 3 * TITLE_PIX_W         ; 每個數字 3 像素寬 = 6 字元
TITLE_SPACE = 2                         ; 數字之間的間隔
TITLE_W   = 4 * TITLE_DIGIT_W + 3 * TITLE_SPACE    ; 大標題總寬 30
TITLE_H   = 5                           ; 大標題高度（5 像素）
TITLE_X   = SIDE_X + (SIDE_W - TITLE_W) / 2
TITLE_Y   = BOARD_Y                     ; 跟棋盤頂端對齊

PANEL_W   = SIDE_W                      ; SCORE / BEST / MOVES 面板，上下排列
PANEL_H   = 3
PANEL_GAP = 1
PANEL_Y   = TITLE_Y + TITLE_H + 2       ; 第一個面板在第 8 列

HELP_Y    = BOARD_Y + BOARD_H - 2       ; 操作說明 2 列，跟棋盤底部對齊

SCREEN_W  = SIDE_X + SIDE_W + MARGIN    ; 版面總寬 88
MSG_Y     = BOARD_Y + BOARD_H + 1       ; 結束訊息在棋盤下方（下一列放提示）
SCREEN_H  = MSG_Y + 2                   ; 版面總高 25

; ---------- 動畫 ----------
ANIM_FRAMES  = 3                        ; 滑動分幾格畫完
ANIM_DELAY   = 10                       ; 滑動每格停幾毫秒
POP_DELAY    = 70                       ; 合併彈跳放大停幾毫秒
SPAWN_DELAY  = 25                       ; 新方塊每個階段停幾毫秒
MAX_SPACES   = 100                      ; WriteSpaces 一次最多印幾個空白

; ---------- 勝負結束橫幅（置中疊在棋盤上） ----------
BANNER_W     = 46                       ; 橫幅寬度（正面 45 + 陰影 1）
BANNER_H     = 11                       ; 橫幅高度（正面 10 + 陰影 1）
BANNER_FACE  = BANNER_W - SHADOW_W      ; 橫幅正面寬度 45
BANNER_X     = BOARD_X + (BOARD_W - BANNER_W) / 2
BANNER_Y     = BOARD_Y + (BOARD_H - BANNER_H) / 2
BANNER_ART_H = 5                        ; 像素文字高度（5 列）

WIN_FACE_COLOR  = yellow * 16 + black   ; 勝利橫幅正面（金色）
WIN_EDGE_COLOR  = brown * 16            ; 勝利橫幅陰影
WIN_ART_COLOR1  = red * 16              ; YOU WIN! 主色
WIN_ART_COLOR2  = lightRed * 16         ; YOU WIN! 閃爍亮色

LOSE_FACE_COLOR = red * 16 + white      ; 失敗橫幅正面（深紅）
LOSE_EDGE_COLOR = black * 16            ; 失敗橫幅陰影
LOSE_SUB_COLOR  = red * 16 + yellow     ; 失敗橫幅副標文字
LOSE_ART_COLOR1 = white * 16            ; GAME OVER 主色
LOSE_ART_COLOR2 = yellow * 16           ; GAME OVER 閃爍色
LOSE_DIM_FACE   = gray * 16 + lightGray ; 失敗時暗化方塊正面
LOSE_DIM_EDGE   = black * 16            ; 失敗時暗化方塊陰影

; ---------- 顏色（背景 * 16 + 文字），不用黑底 ----------
PAGE_COLOR   = lightGray * 16 + black   ; 整個視窗的底色
FRAME_COLOR  = gray * 16 + gray         ; 棋盤外框
PANEL_COLOR  = gray * 16 + white        ; 面板數字
LABEL_COLOR  = gray * 16 + lightGray    ; 面板標籤

; ---------- 程序宣告（給 INVOKE 用） ----------
ClearBoard      PROTO
GetCell         PROTO, idx:DWORD
SetCell         PROTO, idx:DWORD, val:DWORD
RandomSetCell   PROTO
RCToIndex       PROTO, row:DWORD, col:DWORD
CountEmpty      PROTO
GetLineIndex    PROTO, dir:DWORD, lineNo:DWORD, pos:DWORD
GetInput        PROTO
MoveTiles       PROTO, dir:DWORD
SlideLine       PROTO, dir:DWORD, lineNo:DWORD
AddMove         PROTO, fromIdx:DWORD, toIdx:DWORD, val:DWORD, isMerge:DWORD
CheckWin        PROTO
GetCanMove      PROTO
CheckState      PROTO
InitGame        PROTO
LoadScenario    PROTO, boardPtr:DWORD, newScore:DWORD, newSteps:DWORD
SetupConsole    PROTO
InitScreen      PROTO
DrawTitle       PROTO
DrawBoard       PROTO
DrawPanel       PROTO, slot:DWORD, lblPtr:DWORD, val:DWORD
DrawTile        PROTO, idx:DWORD
DrawSlot        PROTO, idx:DWORD, val:DWORD
DrawBox         PROTO, x:DWORD, y:DWORD, w:DWORD, h:DWORD, val:DWORD
TileXY          PROTO, idx:DWORD
EraseRect       PROTO, x:DWORD, y:DWORD, w:DWORD, h:DWORD
Lerp            PROTO, a:DWORD, b:DWORD, t:DWORD
AnimateSlide    PROTO
AnimatePop      PROTO
AnimateSpawn    PROTO
AnimateWin      PROTO
AnimateLose     PROTO
WaitEndAnim     PROTO
DrawColorBox    PROTO, x:DWORD, y:DWORD, w:DWORD, h:DWORD, faceColor:DWORD, edgeColor:DWORD
DrawTileColor   PROTO, idx:DWORD, faceColor:DWORD, edgeColor:DWORD
DrawBoardBorder PROTO, borderColor:DWORD
DrawArtRow      PROTO, x:DWORD, y:DWORD, rowPtr:DWORD, fgColor:DWORD, bgColor:DWORD
DrawBannerArt   PROTO, isWin:DWORD, fgColor:DWORD, bgColor:DWORD, rowDelay:DWORD
DrawWinSparkles PROTO, phase:DWORD
ShowColorText   PROTO, msgPtr:DWORD, x:DWORD, row:DWORD, areaW:DWORD, textColor:DWORD
TileColorIndex  PROTO, val:DWORD
DigitCount      PROTO, val:DWORD
WriteSpaces     PROTO, count:DWORD
ShowMessage     PROTO, msgPtr:DWORD, row:DWORD
ShowText        PROTO, msgPtr:DWORD, x:DWORD, row:DWORD, areaW:DWORD
GotoxyO         PROTO


.data
; ---------- 棋盤 ----------
; 一維陣列存 4x4 棋盤，索引 = 列 * 4 + 行，0 代表空格
;
;   索引配置：
;    0  1  2  3
;    4  5  6  7
;    8  9 10 11
;   12 13 14 15
board    DWORD CELL_COUNT DUP(0)
oldBoard DWORD CELL_COUNT DUP(0)        ; 移動前的棋盤（之後動畫要用）

score     DWORD 0                       ; 目前分數（在 SlideLine 合併時累加）
moved     BYTE  0                       ; 這回合是否有方塊移動（1 = 有）
gameState BYTE  STATE_PLAYING           ; 遊戲狀態，由 CheckState 設定
stepCount DWORD 0                       ; 移動次數（只算有方塊真的移動的回合）
bestScore DWORD 0                       ; 最高分（重新開始不會清掉，關掉程式才會）
lastSpawn DWORD 0                       ; 最後一次產生新方塊的位置（動畫用）

; ---------- 展示用的固定盤面（隱藏快捷鍵 K / L） ----------
; K：第一列兩個 1024 相鄰，往左或往右推就合成 2048 -> 勝利
cheatWinBoard  DWORD 1024,1024,   8,   4
               DWORD  256,  64,  32,   2
               DWORD  128,  16,   4,   8
               DWORD    2,   8,   2,   0
CHEAT_WIN_SCORE  = 20000
CHEAT_WIN_STEPS  = 900

; L：只剩右上角一個空格，也沒有相鄰的相同數字，
;    只有往右、往上兩個方向能動；不管推哪個方向、新方塊是 2 還是 4，
;    推完棋盤都會滿而且不能合併 -> 失敗
cheatLoseBoard DWORD    8, 512,   4,   0
               DWORD   64,  16,  32, 256
               DWORD  256, 512,   8,  16
               DWORD  512, 256,1024,  64
CHEAT_LOSE_SCORE = 9000
CHEAT_LOSE_STEPS = 600

; ---------- 滑動動畫用的暫存 ----------
srcFlag   BYTE  CELL_COUNT DUP(0)       ; 1 = 這格是某個移動的起點（動畫中畫成空格）
animFromX BYTE  MAX_MOVES DUP(0)        ; 每筆移動的起點、終點、上一格位置（畫面座標）
animFromY BYTE  MAX_MOVES DUP(0)
animToX   BYTE  MAX_MOVES DUP(0)
animToY   BYTE  MAX_MOVES DUP(0)
animPrevX BYTE  MAX_MOVES DUP(0)
animPrevY BYTE  MAX_MOVES DUP(0)

spacesBuf BYTE  MAX_SPACES DUP(' '), 0  ; WriteSpaces 用：從尾巴往前取 n 個空白

; ---------- 方向索引表 ----------
; 每個方向 4 條線，每條線 4 格，共 16 個索引
; 每條線的第一格 = 方塊要擠過去的那一側
; 這樣四個方向都能用同一個 SlideLine 處理
lineLeft  BYTE  0, 1, 2, 3,    4, 5, 6, 7,    8, 9,10,11,   12,13,14,15
lineRight BYTE  3, 2, 1, 0,    7, 6, 5, 4,   11,10, 9, 8,   15,14,13,12
lineUp    BYTE  0, 4, 8,12,    1, 5, 9,13,    2, 6,10,14,    3, 7,11,15
lineDown  BYTE 12, 8, 4, 0,   13, 9, 5, 1,   14,10, 6, 2,   15,11, 7, 3

; 用方向代碼查出對應的索引表位址
dirTable  DWORD OFFSET lineLeft, OFFSET lineRight, OFFSET lineUp, OFFSET lineDown

; ---------- SlideLine 用的暫存 ----------
outBuf    DWORD BOARD_SIZE DUP(0)       ; 處理後的一條線（pos 0 = 靠牆那格）
outMerged BYTE  BOARD_SIZE DUP(0)       ; 這一格這回合是否已經合併過

; ---------- 移動紀錄（之後動畫照這份播放） ----------
; 只記錄「有移動」的方塊，沒動的方塊不記錄
moveFrom  BYTE  MAX_MOVES DUP(0)        ; 起點棋盤索引
moveTo    BYTE  MAX_MOVES DUP(0)        ; 終點棋盤索引
moveVal   DWORD MAX_MOVES DUP(0)        ; 移動的方塊原本的數值
moveMerge BYTE  MAX_MOVES DUP(0)        ; 1 = 移到終點後與那格合併
moveCount DWORD 0                       ; 這回合記錄了幾筆

; ---------- 方塊顏色表 ----------
; 索引 = 2 的次方數：0 = 空格，1 = 2，2 = 4，...，11 = 2048，12 = 更大
;
; 配色原則：陰影 = 同一個色相、比較暗的顏色（像真實物體背光那一面）
; 主控台 16 色剛好是 8 組「亮 / 暗」配對：
;   white/lightGray  yellow/brown  lightRed/red  lightMagenta/magenta
;   lightBlue/blue   lightCyan/cyan  lightGreen/green  lightGray/gray
; 所以正面一律用亮色、陰影用同組的暗色；
; 顏色不夠 12 種，大數字重複用色組，改用不同的數字顏色區分
;
; tileFace = 正面（背景 * 16 + 數字顏色），tileEdge = 陰影
tileFace BYTE black        * 16 + black      ; 空格
         BYTE white        * 16 + black      ; 2
         BYTE yellow       * 16 + black      ; 4
         BYTE lightRed     * 16 + white      ; 8
         BYTE lightMagenta * 16 + white      ; 16
         BYTE lightBlue    * 16 + white      ; 32
         BYTE lightCyan    * 16 + black      ; 64
         BYTE lightGreen   * 16 + black      ; 128
         BYTE yellow       * 16 + red        ; 256
         BYTE lightRed     * 16 + yellow     ; 512
         BYTE lightMagenta * 16 + yellow     ; 1024
         BYTE lightBlue    * 16 + yellow     ; 2048
         BYTE lightGreen   * 16 + blue       ; 4096 以上
tileEdge BYTE black        * 16              ; 空格（平的，不做陰影）
         BYTE lightGray    * 16              ; 2
         BYTE brown        * 16              ; 4
         BYTE red          * 16              ; 8
         BYTE magenta      * 16              ; 16
         BYTE blue         * 16              ; 32
         BYTE cyan         * 16              ; 64
         BYTE green        * 16              ; 128
         BYTE brown        * 16              ; 256
         BYTE red          * 16              ; 512
         BYTE magenta      * 16              ; 1024
         BYTE blue         * 16              ; 2048
         BYTE green        * 16              ; 4096 以上
TILE_COLOR_MAX = 12

; ---------- 大標題像素字型 ----------
; 每個數字 5 列，每列 3 個像素（bit 2 = 最左邊）
titleFont   BYTE 111b, 001b, 111b, 100b, 111b    ; 2
            BYTE 111b, 101b, 101b, 101b, 111b    ; 0
            BYTE 101b, 101b, 111b, 001b, 001b    ; 4
            BYTE 111b, 101b, 111b, 101b, 111b    ; 8
titleColors BYTE lightRed * 16, yellow * 16, lightGreen * 16, lightCyan * 16
titleColorShift BYTE 0                  ; 勝利動畫時輪播大標題顏色用

; ---------- 勝利 / 失敗像素文字（只用標準 ASCII 避免中文主控台亂碼） ----------
; YOU WIN!（5 列 x 40 字元）
artWin0 BYTE "##  ##  ###  ## ##  ##   ## ## ##  ## ##", 0
artWin1 BYTE "##  ## ## ## ## ##  ##   ## ## ### ## ##", 0
artWin2 BYTE " ####  ## ## ## ##  ## # ## ## ###### ##", 0
artWin3 BYTE "  ##   ## ## ## ##  ####### ## ## ###   ", 0
artWin4 BYTE "  ##    ###   ###    ## ##  ## ##  ## ##", 0
artWinTable DWORD OFFSET artWin0, OFFSET artWin1, OFFSET artWin2, OFFSET artWin3, OFFSET artWin4

; GAME OVER（5 列 x 42 字元）
artLose0 BYTE " ###  ##  #   # ####   ##  #   # #### ### ", 0
artLose1 BYTE "#    #  # ## ## #     #  # #   # #    #  #", 0
artLose2 BYTE "# ## #### # # # ###   #  # #   # ###  ### ", 0
artLose3 BYTE "#  # #  # #   # #     #  #  # #  #    # # ", 0
artLose4 BYTE " ### #  # #   # ####   ##    #   #### #  #", 0
artLoseTable DWORD OFFSET artLose0, OFFSET artLose1, OFFSET artLose2, OFFSET artLose3, OFFSET artLose4

; 勝利橫幅展開階段（5 格由小到大）與失敗橫幅降下高度（5 格）
winExpW    DWORD 10, 20, 30, 38, BANNER_W
winExpH    DWORD  3,  5,  7,  9, BANNER_H
loseDropH  DWORD  3,  5,  7,  9, BANNER_H

; 勝利閃爍星光配色（外框用灰底亮色，金色橫幅內用黃底深色）
winFrameSparkles  BYTE gray * 16 + yellow, gray * 16 + lightCyan, gray * 16 + lightGreen, gray * 16 + lightRed
winBannerSparkles BYTE yellow * 16 + red, yellow * 16 + blue, yellow * 16 + magenta, yellow * 16 + green

; ---------- 視窗設定 ----------
winTitle    BYTE "2048", 0
hideCursor  CONSOLE_CURSOR_INFO <100, 0>          ; bVisible = 0 隱藏游標
tinyRect    SMALL_RECT <0, 0, 1, 1>
screenRect  SMALL_RECT <0, 0, SCREEN_W - 1, SCREEN_H - 1>
screenSize  COORD <SCREEN_W, SCREEN_H>
bufInfo     CONSOLE_SCREEN_BUFFER_INFO <>
offX        BYTE 0                      ; 版面置中用的位移（SetupConsole 算出來）
offY        BYTE 0

; ---------- 畫面文字（英文避免主控台中文亂碼） ----------
lblScore       BYTE "SCORE", 0
lblBest        BYTE "BEST", 0
lblMoves       BYTE "MOVES", 0
msgHelp1       BYTE "Arrow keys : move", 0
msgHelp2       BYTE "R : restart     Q : quit", 0
msgGameOver    BYTE "GAME OVER! There are no more moves!", 0
msgWin         BYTE "CONGRATULATIONS! You reached 2048!", 0
msgEndPrompt   BYTE "Press R to restart, or Q to quit", 0
msgBannerWin   BYTE "2048 REACHED!  PRESS R OR Q", 0
msgBannerLose  BYTE "NO MORE MOVES!  PRESS R OR Q", 0

.code
; ------------------------------------------------------------
; main：遊戲迴圈（對應 docs/flowchart.jpg）
; ------------------------------------------------------------
main PROC
    call Randomize                      ; 亂數種子，整個程式只需要呼叫一次
    INVOKE SetupConsole                 ; 視窗大小、標題、隱藏游標
    INVOKE InitGame
    INVOKE InitScreen

GameLoop:
    ; ===== 畫面 =====
    INVOKE DrawBoard

    ; ===== 讀取按鍵 =====
    INVOKE GetInput
    cmp  eax, KEY_QUIT
    je   GameEnd
    cmp  eax, KEY_CHEAT_WIN
    je   CheatWin
    cmp  eax, KEY_CHEAT_LOSE
    je   CheatLose
    cmp  eax, KEY_RESTART
    jne  DoMove
    INVOKE InitGame                     ; R：重新開始
    INVOKE InitScreen
    jmp  GameLoop

    ; ===== 移動 =====
DoMove:
    INVOKE MoveTiles, eax
    cmp  moved, 0
    je   GameLoop                       ; 沒有方塊移動就不產生新方塊、不算步數
    inc  stepCount                      ; 移動次數 +1
    mov  eax, score                     ; 更新最高分
    cmp  eax, bestScore
    jbe  SkipBest
    mov  bestScore, eax
SkipBest:

    ; ===== 動畫：滑動 -> 新盤面 -> 合併彈跳 -> 新方塊出現 =====
    INVOKE AnimateSlide
    INVOKE DrawBoard
    INVOKE AnimatePop
    INVOKE RandomSetCell
    INVOKE AnimateSpawn

    ; ===== 檢查勝負 =====
    INVOKE CheckState
    cmp  eax, STATE_PLAYING
    je   GameLoop

    ; ===== 結束畫面：播放勝利／失敗動畫，只接受 R / Q =====
    INVOKE DrawBoard                    ; 先畫出最後的盤面
    cmp  gameState, STATE_WON
    jne  DoLoseAnim
    INVOKE AnimateWin
    mov  edx, OFFSET msgWin
    jmp  ShowResult
DoLoseAnim:
    INVOKE AnimateLose
    mov  edx, OFFSET msgGameOver
ShowResult:
    INVOKE ShowMessage, edx, MSG_Y
    INVOKE ShowMessage, OFFSET msgEndPrompt, MSG_Y + 1
    INVOKE WaitEndAnim                  ; 待機動畫 + 等待 R / Q（還有隱藏的 K / L）
    cmp  eax, KEY_QUIT
    je   GameEnd
    cmp  eax, KEY_CHEAT_WIN
    je   CheatWin
    cmp  eax, KEY_CHEAT_LOSE
    je   CheatLose
    INVOKE InitGame
    INVOKE InitScreen
    jmp  GameLoop

    ; ===== 隱藏快捷鍵：載入展示用的固定盤面 =====
CheatWin:
    INVOKE LoadScenario, OFFSET cheatWinBoard, CHEAT_WIN_SCORE, CHEAT_WIN_STEPS
    INVOKE InitScreen
    jmp  GameLoop
CheatLose:
    INVOKE LoadScenario, OFFSET cheatLoseBoard, CHEAT_LOSE_SCORE, CHEAT_LOSE_STEPS
    INVOKE InitScreen
    jmp  GameLoop

GameEnd:
    ; ===== 游標移到最下面再結束 =====
    mov  dh, SCREEN_H - 1
    mov  dl, 0
    call GotoxyO
    exit
main ENDP

; ------------------------------------------------------------
; InitGame
; 開新的一局：清空棋盤，隨機放兩個方塊
; ------------------------------------------------------------
InitGame PROC
    INVOKE ClearBoard
    INVOKE RandomSetCell
    INVOKE RandomSetCell
    ret
InitGame ENDP

; ------------------------------------------------------------
; LoadScenario
; 載入展示用的固定盤面（隱藏快捷鍵 K / L 用）
; 輸入：boardPtr = 16 格盤面的位址，newScore = 分數，newSteps = 移動次數
; ------------------------------------------------------------
LoadScenario PROC USES eax ecx esi, boardPtr:DWORD, newScore:DWORD, newSteps:DWORD
    mov  esi, boardPtr
    mov  ecx, 0
LS_Copy:
    mov  eax, [esi+ecx*4]
    mov  board[ecx*4], eax
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   LS_Copy

    mov  eax, newScore
    mov  score, eax
    cmp  eax, bestScore                 ; 最高分跟著更新
    jbe  LS_SkipBest
    mov  bestScore, eax
LS_SkipBest:
    mov  eax, newSteps
    mov  stepCount, eax
    mov  moved, 0
    mov  moveCount, 0
    mov  gameState, STATE_PLAYING
    mov  titleColorShift, 0
    ret
LoadScenario ENDP


; ------------------------------------------------------------
; ClearBoard
; 清空棋盤，分數、移動次數、moved、移動紀錄歸零
; ------------------------------------------------------------
ClearBoard PROC USES ecx edi
    mov  edi, 0
    mov  ecx, CELL_COUNT
CB_Loop:
    mov  board[edi*4], 0
    inc  edi
    loop CB_Loop

    mov  score, 0
    mov  stepCount, 0
    mov  moved, 0
    mov  moveCount, 0
    mov  gameState, STATE_PLAYING
    mov  titleColorShift, 0
    ret
ClearBoard ENDP

; ------------------------------------------------------------
; GetCell
; 輸入：idx = 棋盤索引 (0..15)
; 回傳：EAX = 該格數值
; ------------------------------------------------------------
GetCell PROC USES esi, idx:DWORD
    mov  esi, idx
    mov  eax, board[esi*4]
    ret
GetCell ENDP

; ------------------------------------------------------------
; SetCell
; 輸入：idx = 棋盤索引 (0..15)，val = 要放的數值
; ------------------------------------------------------------
SetCell PROC USES eax esi, idx:DWORD, val:DWORD
    mov  esi, idx
    mov  eax, val
    mov  board[esi*4], eax
    ret
SetCell ENDP

; ------------------------------------------------------------
; RCToIndex
; 輸入：row = 列 (0..3)，col = 行 (0..3)
; 回傳：EAX = row * 4 + col
; ------------------------------------------------------------
RCToIndex PROC, row:DWORD, col:DWORD
    mov  eax, row
    shl  eax, 2                         ; row * 4
    add  eax, col
    ret
RCToIndex ENDP

; ------------------------------------------------------------
; CountEmpty
; 回傳：EAX = 空格數量（RandomSetCell、CheckState 會用到）
; ------------------------------------------------------------
CountEmpty PROC USES ecx esi
    mov  eax, 0
    mov  esi, 0
    mov  ecx, CELL_COUNT
CE_Loop:
    cmp  board[esi*4], 0
    jne  CE_Next
    inc  eax
CE_Next:
    inc  esi
    loop CE_Loop
    ret
CountEmpty ENDP

; ------------------------------------------------------------
; GetLineIndex
; 輸入：dir    = 方向代碼 (DIR_LEFT..DIR_DOWN)
;       lineNo = 第幾條線 (0..3)
;       pos    = 線上第幾格 (0..3)，0 = 方塊要擠過去的那一側
; 回傳：EAX = 對應的棋盤索引
; ------------------------------------------------------------
GetLineIndex PROC USES ebx esi, dir:DWORD, lineNo:DWORD, pos:DWORD
    mov  esi, dir
    mov  ebx, dirTable[esi*4]           ; EBX = 該方向索引表的位址
    mov  eax, lineNo
    shl  eax, 2                         ; lineNo * 4
    add  eax, pos
    movzx eax, BYTE PTR [ebx+eax]       ; 讀出索引（BYTE 擴充成 DWORD）
    ret
GetLineIndex ENDP

; ------------------------------------------------------------
; RandomSetCell
; 隨便選一個空格，放 2 或 4（2 的機率 90%，4 的機率 10%，同原版 2048）
; ------------------------------------------------------------
RandomSetCell PROC USES ebx ecx edx esi edi
    INVOKE CountEmpty
    cmp eax, 0
    je  RS_Exit                         ; 沒空格就離開

    mov ebx, eax                        ; 保存空格數量
    shl eax, 2                          ; 每個索引佔 DWORD，計算所需位元組
    sub esp, eax                        ; 執行時配置空格索引陣列
    mov edi, esp                        ; EDI 指向陣列起點

    mov esi, 0                          ; 棋盤索引
    mov edx, 0                          ; 陣列元素數量
    mov ecx, CELL_COUNT
GetEmptyCells:
    cmp board[esi*4], 0
    jne RS_NextCell
    mov DWORD PTR [edi+edx*4], esi      ; 記錄空格的棋盤索引
    inc edx
RS_NextCell:
    inc esi
    loop GetEmptyCells

    ; 隨機選一個空格
    mov eax, ebx
    call RandomRange
    mov esi, DWORD PTR [edi+eax*4]      ; 取出棋盤索引
    mov lastSpawn, esi                  ; 記下位置，給新方塊動畫用

    ; 決定放 2 還是 4：RandomRange(10) 得到 0..9，只有 0 放 4
    mov eax, 10
    call RandomRange
    cmp eax, 0
    je  RS_Four
    mov eax, 2
    jmp RS_Set
RS_Four:
    mov eax, 4
RS_Set:
    INVOKE SetCell, esi, eax

    shl ebx, 2                          ; 還原執行時配置的 stack 空間
    add esp, ebx
RS_Exit:
    ret
RandomSetCell ENDP

; ------------------------------------------------------------
; GetInput
; 等待玩家按下有效按鍵（方向鍵、R、Q），其他鍵忽略並繼續等待
; 回傳：EAX = DIR_LEFT (0) / DIR_RIGHT (1) / DIR_UP (2) / DIR_DOWN (3)
;           / KEY_RESTART (4) / KEY_QUIT (5)
;           / KEY_CHEAT_WIN (6) / KEY_CHEAT_LOSE (7)（隱藏快捷鍵）
; 說明：使用 Irvine32 的 ReadKey（非阻塞），透過 DX 判斷 VirtualKeys.inc
;       的方向鍵虛擬鍵碼（VK_LEFT/VK_RIGHT/VK_UP/VK_DOWN），
;       透過 AL 判斷 R/r 與 Q/q
; ------------------------------------------------------------
GetInput PROC USES ebx edx
GI_WaitKey:
    mov  eax, 10                        ; 短暫休眠避免空轉吃滿 CPU
    call Delay
    call ReadKey                        ; 有按鍵時 ZF=0, DX=虛擬鍵碼, AL=ASCII
    jz   GI_WaitKey                     ; 沒有按鍵就繼續等

    ; 判斷方向鍵（VirtualKeys.inc 已由 Irvine32.inc 引入）
    cmp  dx, VK_LEFT
    je   GI_Left
    cmp  dx, VK_RIGHT
    je   GI_Right
    cmp  dx, VK_UP
    je   GI_Up
    cmp  dx, VK_DOWN
    je   GI_Down

    ; 判斷 R / Q（不分大小寫）
    cmp  al, 'r'
    je   GI_Restart
    cmp  al, 'R'
    je   GI_Restart
    cmp  al, 'q'
    je   GI_Quit
    cmp  al, 'Q'
    je   GI_Quit

    ; 隱藏快捷鍵 K / L（不分大小寫，不顯示在操作說明）
    cmp  al, 'k'
    je   GI_CheatWin
    cmp  al, 'K'
    je   GI_CheatWin
    cmp  al, 'l'
    je   GI_CheatLose
    cmp  al, 'L'
    je   GI_CheatLose

    jmp  GI_WaitKey                     ; 其他鍵忽略，繼續等待

GI_Left:
    mov  eax, DIR_LEFT
    ret
GI_Right:
    mov  eax, DIR_RIGHT
    ret
GI_Up:
    mov  eax, DIR_UP
    ret
GI_Down:
    mov  eax, DIR_DOWN
    ret
GI_Restart:
    mov  eax, KEY_RESTART
    ret
GI_Quit:
    mov  eax, KEY_QUIT
    ret
GI_CheatWin:
    mov  eax, KEY_CHEAT_WIN
    ret
GI_CheatLose:
    mov  eax, KEY_CHEAT_LOSE
    ret
GetInput ENDP

; ------------------------------------------------------------
; MoveTiles
; 輸入：dir = 方向代碼
; 結果：board 更新、score 增加、moved 設定、移動紀錄寫入
; ------------------------------------------------------------
MoveTiles PROC USES eax ecx esi, dir:DWORD
    ; ===== 備份移動前的棋盤（動畫要從舊盤面開始畫） =====
    mov  esi, 0
    mov  ecx, CELL_COUNT
MT_Copy:
    mov  eax, board[esi*4]
    mov  oldBoard[esi*4], eax
    inc  esi
    loop MT_Copy

    mov  moved, 0
    mov  moveCount, 0

    ; ===== 4 條線各處理一次 =====
    mov  ecx, 0
MT_Line:
    INVOKE SlideLine, dir, ecx
    inc  ecx
    cmp  ecx, BOARD_SIZE
    jb   MT_Line
    ret
MoveTiles ENDP

; ------------------------------------------------------------
; SlideLine
; 處理一條 4 格的線：方塊往 pos 0 那側擠，相同數字合併
; 輸入：dir = 方向代碼，lineNo = 第幾條線 (0..3)
;
; 做法：一次掃描
;   target = 下一個方塊要放的位置
;   依序看 src = 0..3 的每一格：
;     空格 -> 跳過
;     跟 target-1 那格相同，且那格這回合還沒合併過 -> 合併
;     否則 -> 放到 target，target + 1
;
; 暫存器用途：
;   ESI = src（目前看的格子，線上位置）
;   EDI = target（下一個要放的位置）
;   EBX = src 對應的棋盤索引
;   EDX = 目前方塊的數值
; ------------------------------------------------------------
SlideLine PROC USES eax ebx ecx edx esi edi, dir:DWORD, lineNo:DWORD
    ; ===== 清空暫存 =====
    mov  ecx, 0
SL_Clear:
    mov  outBuf[ecx*4], 0
    mov  outMerged[ecx], 0
    inc  ecx
    cmp  ecx, BOARD_SIZE
    jb   SL_Clear

    mov  edi, 0                         ; target = 0
    mov  esi, 0                         ; src = 0
SL_Loop:
    INVOKE GetLineIndex, dir, lineNo, esi
    mov  ebx, eax                       ; EBX = src 的棋盤索引
    mov  edx, board[ebx*4]              ; EDX = 數值
    cmp  edx, 0
    je   SL_Next                        ; 空格，跳過

    ; ===== 能不能跟前一個放好的方塊合併？ =====
    cmp  edi, 0
    je   SL_Place                       ; 前面還沒有方塊
    cmp  outBuf[edi*4-4], edx
    jne  SL_Place                       ; 數字不同
    cmp  outMerged[edi-1], 0
    jne  SL_Place                       ; 那格這回合已經合併過

    ; ===== 合併 =====
    shl  outBuf[edi*4-4], 1             ; 數值 x2
    mov  outMerged[edi-1], 1
    mov  eax, edx
    shl  eax, 1
    add  score, eax                     ; 分數加上合併後的數值

    lea  ecx, [edi-1]                   ; 終點 = target - 1
    INVOKE GetLineIndex, dir, lineNo, ecx
    INVOKE AddMove, ebx, eax, edx, 1
    mov  moved, 1
    jmp  SL_Next

    ; ===== 放到 target =====
SL_Place:
    mov  outBuf[edi*4], edx
    cmp  esi, edi
    je   SL_Stay                        ; 原地沒動，不記錄
    INVOKE GetLineIndex, dir, lineNo, edi
    INVOKE AddMove, ebx, eax, edx, 0
    mov  moved, 1
SL_Stay:
    inc  edi

SL_Next:
    inc  esi
    cmp  esi, BOARD_SIZE
    jb   SL_Loop

    ; ===== 把結果寫回棋盤 =====
    mov  esi, 0
SL_Write:
    INVOKE GetLineIndex, dir, lineNo, esi
    mov  edx, outBuf[esi*4]
    mov  board[eax*4], edx
    inc  esi
    cmp  esi, BOARD_SIZE
    jb   SL_Write
    ret
SlideLine ENDP

; ------------------------------------------------------------
; AddMove
; 新增一筆移動紀錄
; 輸入：fromIdx、toIdx = 棋盤索引，val = 方塊數值，isMerge = 1 表示合併
; ------------------------------------------------------------
AddMove PROC USES eax ebx, fromIdx:DWORD, toIdx:DWORD, val:DWORD, isMerge:DWORD
    mov  ebx, moveCount
    cmp  ebx, MAX_MOVES
    jae  AM_Done                        ; 保險：超過上限就不記

    mov  eax, fromIdx
    mov  moveFrom[ebx], al
    mov  eax, toIdx
    mov  moveTo[ebx], al
    mov  eax, val
    mov  moveVal[ebx*4], eax
    mov  eax, isMerge
    mov  moveMerge[ebx], al
    inc  moveCount
AM_Done:
    ret
AddMove ENDP

; ------------------------------------------------------------
; CheckWin
; 回傳：EAX = 1 棋盤上有 >= 2048 的方塊，否則 0
; ------------------------------------------------------------
CheckWin PROC USES ecx esi
    mov  esi, 0
    mov  ecx, CELL_COUNT
CW_Loop:
    cmp  board[esi*4], WIN_VALUE
    jae  CW_Yes
    inc  esi
    loop CW_Loop
    mov  eax, 0
    ret
CW_Yes:
    mov  eax, 1
    ret
CheckWin ENDP

; ------------------------------------------------------------
; GetCanMove
; 回傳：EAX = 1 表示能動，0表示不能動
; 有水平／垂直相鄰的相同數字即可移動
; （只檢查相鄰格，空格由 CheckState 先用 CountEmpty 判斷）
; ------------------------------------------------------------
GetCanMove PROC USES ebx esi
    mov  esi, 0
GCM_Loop:
    mov  eax, board[esi*4]
    ; 檢查右側相鄰格（不可跨列）
    mov  ebx, esi
    and  ebx, BOARD_SIZE-1
    cmp  ebx, BOARD_SIZE-1
    je   GCM_CheckDown
    mov  ebx, esi
    inc  ebx
    cmp  eax, board[ebx*4]
    je   GCM_Yes

GCM_CheckDown:
    ; 檢查下方相鄰格（不可超出棋盤）
    cmp  esi, CELL_COUNT-BOARD_SIZE
    jae  GCM_Next
    mov  ebx, esi
    add  ebx, BOARD_SIZE
    cmp  eax, board[ebx*4]
    je   GCM_Yes

GCM_Next:
    inc  esi
    cmp  esi, CELL_COUNT
    jb   GCM_Loop

    mov  eax, 0
    ret
GCM_Yes:
    mov  eax, 1
    ret
GetCanMove ENDP

; ------------------------------------------------------------
; CheckState
; 檢查勝負並設定 gameState
; 回傳：EAX = STATE_PLAYING / STATE_WON / STATE_LOST
; 順序：先看勝利，再看還能不能動
; ------------------------------------------------------------
CheckState PROC
    INVOKE CheckWin
    cmp  eax, 1
    je   CS_Won
    INVOKE CountEmpty
    cmp  eax, 0
    jne  CS_Playing                     ; 還有空格，遊戲沒結束
    INVOKE GetCanMove
    cmp  eax, 0
    je   CS_Lost
CS_Playing:
    mov  eax, STATE_PLAYING
    jmp  CS_Done
CS_Won:
    mov  eax, STATE_WON
    jmp  CS_Done
CS_Lost:
    mov  eax, STATE_LOST
CS_Done:
    mov  gameState, al
    ret
CheckState ENDP

; ------------------------------------------------------------
; SetupConsole
; 設定視窗：標題、大小剛好容納遊戲畫面（沒有捲軸）、隱藏游標
; 注意：如果程式是在 Windows Terminal 裡開啟，視窗大小的設定會被忽略
; ------------------------------------------------------------
SetupConsole PROC USES eax ebx ecx
    INVOKE SetConsoleTitle, ADDR winTitle

    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov  ebx, eax                       ; EBX = 主控台輸出 handle

    ; 先把視窗縮到最小，才能把緩衝區縮小到跟視窗一樣大
    INVOKE SetConsoleWindowInfo, ebx, 1, ADDR tinyRect
    INVOKE SetConsoleScreenBufferSize, ebx, screenSize
    INVOKE SetConsoleWindowInfo, ebx, 1, ADDR screenRect

    INVOKE SetConsoleCursorInfo, ebx, ADDR hideCursor

    ; ===== 算出置中的位移 =====
    ; 視窗大小沒改成功（例如 Windows Terminal）時，視窗會比版面大，
    ; 就把整個版面移到視窗中間；視窗比版面小時位移為 0
    INVOKE GetConsoleScreenBufferInfo, ebx, ADDR bufInfo

    movzx eax, bufInfo.srWindow.Right
    movzx ecx, bufInfo.srWindow.Left
    sub  eax, ecx
    inc  eax                            ; EAX = 視窗寬
    sub  eax, SCREEN_W
    jle  SC_NoX
    shr  eax, 1
    add  eax, ecx                       ; 加上視窗左邊的位置
    mov  offX, al
SC_NoX:
    movzx eax, bufInfo.srWindow.Bottom
    movzx ecx, bufInfo.srWindow.Top
    sub  eax, ecx
    inc  eax                            ; EAX = 視窗高
    sub  eax, SCREEN_H
    jle  SC_NoY
    shr  eax, 1
    add  eax, ecx
    mov  offY, al
SC_NoY:
    ret
SetupConsole ENDP

; ------------------------------------------------------------
; GotoxyO
; 跟 Irvine 的 Gotoxy 一樣（DH = 列，DL = 行），但會加上置中位移
; 畫面上所有定位都用這個，版面才能整個搬到視窗中間
; ------------------------------------------------------------
GotoxyO PROC USES edx
    add  dl, offX
    add  dh, offY
    call Gotoxy
    ret
GotoxyO ENDP

; ------------------------------------------------------------
; InitScreen
; 用底色清空整個視窗，畫出不會變的部分：大標題、棋盤外框、操作說明
; 開局和重新開始時呼叫一次（每回合不重畫，畫面才不會閃）
; ------------------------------------------------------------
InitScreen PROC USES eax ecx edx
    mov  eax, PAGE_COLOR
    call SetTextColor
    call Clrscr                         ; Clrscr 會用目前的顏色塗滿整個視窗

    INVOKE DrawTitle

    ; ===== 棋盤外框：用外框色把整塊棋盤區域塗滿 =====
    mov  eax, FRAME_COLOR
    call SetTextColor
    mov  ecx, 0
IS_Row:
    mov  eax, BOARD_Y
    add  eax, ecx
    mov  dh, al
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, BOARD_W
    inc  ecx
    cmp  ecx, BOARD_H
    jb   IS_Row

    INVOKE ShowText, OFFSET msgHelp1, SIDE_X, HELP_Y, SIDE_W
    INVOKE ShowText, OFFSET msgHelp2, SIDE_X, HELP_Y + 1, SIDE_W
    ret
InitScreen ENDP

; ------------------------------------------------------------
; DrawTitle
; 用色塊拼出大大的「2048」，每個數字是 3x5 像素
; ------------------------------------------------------------
DrawTitle PROC USES eax ebx ecx edx esi edi
    mov  esi, 0                         ; ESI = 第幾個數字 (0..3)
DTL_Digit:
    mov  edi, 0                         ; EDI = 第幾列 (0..4)
DTL_Row:
    ; 游標移到這個數字這一列的開頭
    mov  eax, edi
    add  eax, TITLE_Y
    mov  dh, al
    mov  eax, esi
    imul eax, eax, TITLE_DIGIT_W + TITLE_SPACE
    add  eax, TITLE_X
    mov  dl, al
    call GotoxyO

    ; 取出這一列的像素：titleFont[數字 * 5 + 列]
    mov  eax, esi
    imul eax, eax, TITLE_H
    add  eax, edi
    movzx ebx, titleFont[eax]

    mov  ecx, 3                         ; 每列 3 個像素，從最左邊（bit 2）開始
DTL_Pixel:
    mov  eax, PAGE_COLOR                ; 預設是底色
    bt   ebx, 2                         ; 看目前最左邊的像素
    jnc  DTL_Draw
    movzx eax, titleColorShift
    add  eax, esi
    and  eax, 3
    movzx eax, titleColors[eax]         ; 有像素就用這個數字的顏色
DTL_Draw:
    call SetTextColor
    INVOKE WriteSpaces, TITLE_PIX_W
    shl  ebx, 1                         ; 下一個像素移到 bit 2
    loop DTL_Pixel

    inc  edi
    cmp  edi, TITLE_H
    jb   DTL_Row
    inc  esi
    cmp  esi, 4
    jb   DTL_Digit

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawTitle ENDP

; ------------------------------------------------------------
; DrawBoard
; 每回合呼叫：更新三個面板和 16 個方塊
; ------------------------------------------------------------
DrawBoard PROC USES ecx
    INVOKE DrawPanel, 0, OFFSET lblScore, score
    INVOKE DrawPanel, 1, OFFSET lblBest, bestScore
    INVOKE DrawPanel, 2, OFFSET lblMoves, stepCount

    mov  ecx, 0
DB_Loop:
    INVOKE DrawTile, ecx
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   DB_Loop
    ret
DrawBoard ENDP

; ------------------------------------------------------------
; DrawPanel
; 在右側欄畫一個分數面板：第一列標籤、第二列數字，都置中
; 輸入：slot = 第幾個面板（0 在最上面），lblPtr = 標籤字串，val = 數字
; ------------------------------------------------------------
DrawPanel PROC USES eax ebx ecx edx esi, slot:DWORD, lblPtr:DWORD, val:DWORD
    ; ESI = 面板頂端的列 = PANEL_Y + slot * (PANEL_H + PANEL_GAP)
    mov  esi, slot
    imul esi, esi, PANEL_H + PANEL_GAP
    add  esi, PANEL_Y

    ; ===== 先把整塊面板塗滿 =====
    mov  eax, PANEL_COLOR
    call SetTextColor
    mov  ecx, 0
DPN_Fill:
    mov  eax, esi
    add  eax, ecx
    mov  dh, al
    mov  dl, SIDE_X
    call GotoxyO
    INVOKE WriteSpaces, PANEL_W
    inc  ecx
    cmp  ecx, PANEL_H
    jb   DPN_Fill

    ; ===== 標籤置中 =====
    INVOKE Str_length, lblPtr
    mov  ebx, PANEL_W
    sub  ebx, eax
    shr  ebx, 1                         ; EBX = 左邊空白
    mov  eax, esi
    mov  dh, al
    mov  eax, SIDE_X
    add  eax, ebx
    mov  dl, al
    call GotoxyO
    mov  eax, LABEL_COLOR
    call SetTextColor
    mov  edx, lblPtr
    call WriteString

    ; ===== 數字置中 =====
    INVOKE DigitCount, val
    mov  ebx, PANEL_W
    sub  ebx, eax
    shr  ebx, 1
    mov  eax, esi
    inc  eax
    mov  dh, al
    mov  eax, SIDE_X
    add  eax, ebx
    mov  dl, al
    call GotoxyO
    mov  eax, PANEL_COLOR
    call SetTextColor
    mov  eax, val
    call WriteDec

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawPanel ENDP

; ------------------------------------------------------------
; TileXY
; 輸入：idx = 棋盤索引 (0..15)
; 回傳：EAX = 方塊左上角 x，EDX = 方塊左上角 y
; ------------------------------------------------------------
TileXY PROC, idx:DWORD
    mov  eax, idx
    mov  edx, eax
    shr  edx, 2                         ; EDX = 列 = idx / 4
    and  eax, BOARD_SIZE - 1            ; EAX = 行 = idx % 4
    imul eax, eax, TILE_W + GAP_X       ; x = BOARD_X + GAP_X + 行 * (TILE_W + GAP_X)
    add  eax, BOARD_X + GAP_X
    imul edx, edx, TILE_H + GAP_Y       ; y = BOARD_Y + GAP_Y + 列 * (TILE_H + GAP_Y)
    add  edx, BOARD_Y + GAP_Y
    ret
TileXY ENDP

; ------------------------------------------------------------
; DrawTile
; 畫出棋盤上第 idx 格目前的方塊
; ------------------------------------------------------------
DrawTile PROC USES ecx, idx:DWORD
    mov  ecx, idx
    INVOKE DrawSlot, idx, board[ecx*4]
    ret
DrawTile ENDP

; ------------------------------------------------------------
; DrawSlot
; 在第 idx 格的位置畫一個數值為 val 的方塊（val = 0 畫空格）
; 動畫時用來畫「舊盤面」或「先空著」的格子
; ------------------------------------------------------------
DrawSlot PROC USES eax edx, idx:DWORD, val:DWORD
    INVOKE TileXY, idx
    INVOKE DrawBox, eax, edx, TILE_W, TILE_H, val
    ret
DrawSlot ENDP

; ------------------------------------------------------------
; DrawBox
; 在畫面 (x, y) 畫一個 w x h 的方塊，光源在左上，所以陰影在右邊和下面：
;
;   FFFFFFFFFS     F = 正面（數字在正面的中間那列）
;   FFFF2FFFFS     S = 陰影（比正面深的顏色）
;   FFFFFFFFFS
;   SSSSSSSSSS
;
; 一般方塊用 TILE_W x TILE_H；動畫時用不同大小畫放大、縮小的方塊
; 輸入：x、y = 左上角座標，w、h = 寬高，val = 數值（0 = 空格）
; ------------------------------------------------------------
DrawBox PROC USES eax ebx ecx edx esi edi, x:DWORD, y:DWORD, w:DWORD, h:DWORD, val:DWORD
    LOCAL faceW:DWORD, lastRow:DWORD

    INVOKE TileColorIndex, val
    mov  esi, eax                       ; ESI = 顏色表索引

    mov  eax, w
    sub  eax, SHADOW_W
    mov  faceW, eax                     ; 正面寬度
    mov  eax, h
    dec  eax
    mov  lastRow, eax                   ; 最後一列 = 陰影
    shr  eax, 1
    mov  edi, eax                       ; EDI = 印數字的那一列 = (h - 1) / 2

    mov  ecx, 0                         ; ECX = 方塊內第幾列
DBX_Row:
    mov  eax, y
    add  eax, ecx
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO

    ; ===== 最後一列：整列都是陰影 =====
    cmp  ecx, lastRow
    jne  DBX_Face
    movzx eax, tileEdge[esi]
    call SetTextColor
    INVOKE WriteSpaces, w
    jmp  DBX_Next

    ; ===== 其他列：正面 + 右側陰影 =====
DBX_Face:
    movzx eax, tileFace[esi]
    call SetTextColor

    cmp  ecx, edi                       ; 正面的中間那列才印數字
    jne  DBX_FaceBlank
    cmp  val, 0
    je   DBX_FaceBlank

    ; 數字在正面置中：左邊空白 = (正面寬 - 位數) / 2，右邊補滿
    INVOKE DigitCount, val
    cmp  eax, faceW
    ja   DBX_FaceBlank                  ; 方塊太小放不下數字就不印
    mov  ebx, faceW
    sub  ebx, eax                       ; EBX = 總空白
    mov  edx, ebx
    shr  edx, 1                         ; EDX = 左邊空白
    sub  ebx, edx                       ; EBX = 右邊空白
    INVOKE WriteSpaces, edx
    mov  eax, val
    call WriteDec
    INVOKE WriteSpaces, ebx
    jmp  DBX_Shadow

DBX_FaceBlank:
    INVOKE WriteSpaces, faceW

DBX_Shadow:
    movzx eax, tileEdge[esi]
    call SetTextColor
    INVOKE WriteSpaces, SHADOW_W

DBX_Next:
    inc  ecx
    cmp  ecx, h
    jb   DBX_Row

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawBox ENDP

; ------------------------------------------------------------
; EraseRect
; 用棋盤外框色把一塊矩形塗掉（動畫時清掉方塊上一格的位置）
; ------------------------------------------------------------
EraseRect PROC USES eax ecx edx, x:DWORD, y:DWORD, w:DWORD, h:DWORD
    mov  eax, FRAME_COLOR
    call SetTextColor
    mov  ecx, 0
ER_Row:
    mov  eax, y
    add  eax, ecx
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO
    INVOKE WriteSpaces, w
    inc  ecx
    cmp  ecx, h
    jb   ER_Row
    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
EraseRect ENDP

; ------------------------------------------------------------
; Lerp
; 線性內插：回傳 EAX = a + (b - a) * t / ANIM_FRAMES
; 用來算滑動動畫第 t 格時方塊的位置（可以是往左或往上，所以用有號除法）
; ------------------------------------------------------------
Lerp PROC USES ecx edx, a:DWORD, b:DWORD, t:DWORD
    mov  eax, b
    sub  eax, a
    imul eax, t
    cdq
    mov  ecx, ANIM_FRAMES
    idiv ecx
    add  eax, a
    ret
Lerp ENDP

; ------------------------------------------------------------
; AnimateSlide
; 滑動動畫：照移動紀錄，把每個方塊分 ANIM_FRAMES 格從起點畫到終點
; 每一格的步驟：
;   1. 把移動中的方塊上一格的位置塗掉
;   2. 重畫底下的格子（沒動的方塊畫舊數值，起點畫成空格）
;   3. 在新位置畫移動中的方塊
; 呼叫時機：MoveTiles 之後、DrawBoard 之前
; ------------------------------------------------------------
AnimateSlide PROC USES eax ebx ecx edx esi
    LOCAL frame:DWORD

    cmp  moveCount, 0
    je   AS_Done

    ; ===== 準備：標記起點，算出每筆移動的起點、終點座標 =====
    mov  ecx, 0
AS_ClearFlag:
    mov  srcFlag[ecx], 0
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   AS_ClearFlag

    mov  ebx, 0                         ; EBX = 第幾筆移動
AS_Prep:
    movzx ecx, moveFrom[ebx]
    mov  srcFlag[ecx], 1
    INVOKE TileXY, ecx
    mov  animFromX[ebx], al
    mov  animFromY[ebx], dl
    mov  animPrevX[ebx], al
    mov  animPrevY[ebx], dl
    movzx ecx, moveTo[ebx]
    INVOKE TileXY, ecx
    mov  animToX[ebx], al
    mov  animToY[ebx], dl
    inc  ebx
    cmp  ebx, moveCount
    jb   AS_Prep

    ; ===== 逐格播放 =====
    mov  frame, 1
AS_Frame:
    ; 1. 塗掉上一格的位置
    mov  ebx, 0
AS_Erase:
    movzx eax, animPrevX[ebx]
    movzx edx, animPrevY[ebx]
    INVOKE EraseRect, eax, edx, TILE_W, TILE_H
    inc  ebx
    cmp  ebx, moveCount
    jb   AS_Erase

    ; 2. 重畫底下的格子
    mov  ecx, 0
AS_Back:
    mov  eax, 0                         ; 起點畫成空格
    cmp  srcFlag[ecx], 0
    jne  AS_BackDraw
    mov  eax, oldBoard[ecx*4]           ; 沒動的方塊畫舊數值
AS_BackDraw:
    INVOKE DrawSlot, ecx, eax
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   AS_Back

    ; 3. 在新位置畫移動中的方塊
    mov  ebx, 0
AS_Move:
    movzx eax, animFromX[ebx]
    movzx edx, animToX[ebx]
    INVOKE Lerp, eax, edx, frame
    mov  esi, eax                       ; ESI = 這一格的 x
    movzx eax, animFromY[ebx]
    movzx edx, animToY[ebx]
    INVOKE Lerp, eax, edx, frame        ; EAX = 這一格的 y
    INVOKE DrawBox, esi, eax, TILE_W, TILE_H, moveVal[ebx*4]
    mov  edx, esi
    mov  animPrevX[ebx], dl
    mov  animPrevY[ebx], al
    inc  ebx
    cmp  ebx, moveCount
    jb   AS_Move

    mov  eax, ANIM_DELAY
    call Delay
    inc  frame
    cmp  frame, ANIM_FRAMES
    jbe  AS_Frame
AS_Done:
    ret
AnimateSlide ENDP

; ------------------------------------------------------------
; AnimatePop
; 合併彈跳：合併完成的格子先畫成上下左右各大 1 格的方塊，
; 停一下再縮回正常大小
; 呼叫時機：滑動動畫和 DrawBoard 之後（棋盤已經是新數值）
; ------------------------------------------------------------
AnimatePop PROC USES eax ebx ecx edx esi
    mov  esi, 0                         ; ESI = 有沒有合併（沒有就不用停頓）

    ; ===== 放大 =====
    mov  ebx, 0
AP_Big:
    cmp  ebx, moveCount
    jae  AP_Wait
    cmp  moveMerge[ebx], 0
    je   AP_BigNext
    mov  esi, 1
    movzx ecx, moveTo[ebx]
    INVOKE TileXY, ecx
    dec  eax
    dec  edx
    INVOKE DrawBox, eax, edx, TILE_W + 2, TILE_H + 2, board[ecx*4]
AP_BigNext:
    inc  ebx
    jmp  AP_Big

AP_Wait:
    cmp  esi, 0
    je   AP_Done
    mov  eax, POP_DELAY
    call Delay

    ; ===== 縮回：塗掉放大的範圍，再畫正常大小 =====
    mov  ebx, 0
AP_Small:
    cmp  ebx, moveCount
    jae  AP_Done
    cmp  moveMerge[ebx], 0
    je   AP_SmallNext
    movzx ecx, moveTo[ebx]
    INVOKE TileXY, ecx
    dec  eax
    dec  edx
    INVOKE EraseRect, eax, edx, TILE_W + 2, TILE_H + 2
    INVOKE DrawTile, ecx
AP_SmallNext:
    inc  ebx
    jmp  AP_Small
AP_Done:
    ret
AnimatePop ENDP

; ------------------------------------------------------------
; AnimateSpawn
; 新方塊出現：從小方塊 -> 中方塊 -> 正常大小
; 呼叫時機：RandomSetCell 之後（lastSpawn 是新方塊的位置）
; ------------------------------------------------------------
AnimateSpawn PROC USES eax ebx ecx edx
    mov  ecx, lastSpawn
    mov  ebx, board[ecx*4]              ; EBX = 新方塊的數值
    INVOKE TileXY, ecx

    ; ===== 小：4 x 2，放在格子中間 =====
    push eax
    push edx
    add  eax, (TILE_W - 4) / 2
    add  edx, 1
    INVOKE DrawBox, eax, edx, 4, 2, ebx
    mov  eax, SPAWN_DELAY
    call Delay
    pop  edx
    pop  eax

    ; ===== 中：8 x 3 =====
    add  eax, (TILE_W - 8) / 2
    INVOKE DrawBox, eax, edx, 8, 3, ebx
    mov  eax, SPAWN_DELAY
    call Delay

    ; ===== 正常大小 =====
    INVOKE DrawTile, ecx
    ret
AnimateSpawn ENDP

; ------------------------------------------------------------
; DrawColorBox
; 在畫面 (x, y) 畫一個 w x h 的純色立體方框（正面 + 右側與底部陰影）
; ------------------------------------------------------------
DrawColorBox PROC USES eax ecx edx, x:DWORD, y:DWORD, w:DWORD, h:DWORD, faceColor:DWORD, edgeColor:DWORD
    LOCAL faceW:DWORD, lastRow:DWORD

    mov  eax, w
    sub  eax, SHADOW_W
    mov  faceW, eax
    mov  eax, h
    dec  eax
    mov  lastRow, eax

    mov  ecx, 0
DCB_Row:
    mov  eax, y
    add  eax, ecx
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO

    cmp  ecx, lastRow
    jne  DCB_Face
    mov  eax, edgeColor
    call SetTextColor
    INVOKE WriteSpaces, w
    jmp  DCB_Next

DCB_Face:
    mov  eax, faceColor
    call SetTextColor
    INVOKE WriteSpaces, faceW
    mov  eax, edgeColor
    call SetTextColor
    INVOKE WriteSpaces, SHADOW_W

DCB_Next:
    inc  ecx
    cmp  ecx, h
    jb   DCB_Row

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawColorBox ENDP

; ------------------------------------------------------------
; DrawTileColor
; 用指定的正面／陰影顏色重畫棋盤第 idx 格（保留方塊數字）
; 供勝利金色波浪、失敗逐列暗化動畫使用
; ------------------------------------------------------------
DrawTileColor PROC USES eax ebx ecx edx esi edi, idx:DWORD, faceColor:DWORD, edgeColor:DWORD
    LOCAL tileX:DWORD, tileY:DWORD, val:DWORD

    mov  esi, idx
    mov  eax, board[esi*4]
    mov  val, eax
    INVOKE TileXY, idx
    mov  tileX, eax
    mov  tileY, edx

    mov  edi, (TILE_H - 1) / 2          ; 印數字的那一列

    mov  ecx, 0
DTC_Row:
    mov  eax, tileY
    add  eax, ecx
    mov  dh, al
    mov  eax, tileX
    mov  dl, al
    call GotoxyO

    cmp  ecx, TILE_H - 1
    jne  DTC_Face
    mov  eax, edgeColor
    call SetTextColor
    INVOKE WriteSpaces, TILE_W
    jmp  DTC_Next

DTC_Face:
    mov  eax, faceColor
    call SetTextColor
    cmp  ecx, edi
    jne  DTC_Blank
    cmp  val, 0
    je   DTC_Blank

    INVOKE DigitCount, val
    cmp  eax, FACE_W
    ja   DTC_Blank
    mov  ebx, FACE_W
    sub  ebx, eax
    mov  edx, ebx
    shr  edx, 1
    sub  ebx, edx
    INVOKE WriteSpaces, edx
    mov  eax, val
    call WriteDec
    INVOKE WriteSpaces, ebx
    jmp  DTC_Shadow

DTC_Blank:
    INVOKE WriteSpaces, FACE_W

DTC_Shadow:
    mov  eax, edgeColor
    call SetTextColor
    INVOKE WriteSpaces, SHADOW_W

DTC_Next:
    inc  ecx
    cmp  ecx, TILE_H
    jb   DTC_Row

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawTileColor ENDP

; ------------------------------------------------------------
; DrawBoardBorder
; 用指定顏色重畫棋盤四周外框（不影響裡面的方塊與橫幅）
; ------------------------------------------------------------
DrawBoardBorder PROC USES eax ecx edx, borderColor:DWORD
    mov  eax, borderColor
    call SetTextColor

    ; 上框
    mov  dh, BOARD_Y
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, BOARD_W

    ; 下框
    mov  dh, BOARD_Y + BOARD_H - 1
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, BOARD_W

    ; 左右兩側邊框
    mov  ecx, 1
DBB_Side:
    mov  eax, BOARD_Y
    add  eax, ecx
    mov  dh, al
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, GAP_X

    mov  eax, BOARD_Y
    add  eax, ecx
    mov  dh, al
    mov  dl, BOARD_X + BOARD_W - GAP_X
    call GotoxyO
    INVOKE WriteSpaces, GAP_X

    inc  ecx
    cmp  ecx, BOARD_H - 1
    jb   DBB_Side

    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawBoardBorder ENDP

; ------------------------------------------------------------
; DrawArtRow
; 畫出像素文字的一列：'#' 塗成 fgColor，其餘塗成 bgColor
; ------------------------------------------------------------
DrawArtRow PROC USES eax edx esi, x:DWORD, y:DWORD, rowPtr:DWORD, fgColor:DWORD, bgColor:DWORD
    mov  eax, y
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO

    mov  esi, rowPtr
DAR_Loop:
    mov  al, BYTE PTR [esi]
    cmp  al, 0
    je   DAR_Done
    cmp  al, '#'
    jne  DAR_Bg
    mov  eax, fgColor
    jmp  DAR_Put
DAR_Bg:
    mov  eax, bgColor
DAR_Put:
    call SetTextColor
    mov  al, ' '
    call WriteChar
    inc  esi
    jmp  DAR_Loop
DAR_Done:
    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawArtRow ENDP

; ------------------------------------------------------------
; DrawBannerArt
; 畫出橫幅內的 5 列像素字（isWin = 1 畫 YOU WIN!，0 畫 GAME OVER）
; rowDelay > 0 時逐列停頓形成掃入效果；= 0 時即時重繪（供閃爍用）
; ------------------------------------------------------------
DrawBannerArt PROC USES eax ebx ecx edx esi, isWin:DWORD, fgColor:DWORD, bgColor:DWORD, rowDelay:DWORD
    cmp  isWin, 0
    je   DBA_Lose
    mov  esi, OFFSET artWinTable
    mov  ebx, BANNER_X + 2              ; YOU WIN! 寬 40，置中於 45
    jmp  DBA_Start
DBA_Lose:
    mov  esi, OFFSET artLoseTable
    mov  ebx, BANNER_X + 1              ; GAME OVER 寬 42，置中於 45

DBA_Start:
    mov  ecx, 0
DBA_Loop:
    mov  eax, BANNER_Y + 2
    add  eax, ecx
    mov  edx, DWORD PTR [esi+ecx*4]
    INVOKE DrawArtRow, ebx, eax, edx, fgColor, bgColor
    cmp  rowDelay, 0
    je   DBA_Next
    mov  eax, rowDelay
    call Delay
DBA_Next:
    inc  ecx
    cmp  ecx, BANNER_ART_H
    jb   DBA_Loop
    ret
DrawBannerArt ENDP

; ------------------------------------------------------------
; DrawWinSparkles
; 在棋盤上下外框與勝利橫幅上下緣畫出交替閃爍的星光（phase 遞增時移動）
; ------------------------------------------------------------
DrawWinSparkles PROC USES eax ebx ecx edx esi, phase:DWORD
    ; ===== 清空棋盤上下框再畫彩色星光 =====
    mov  eax, FRAME_COLOR
    call SetTextColor
    mov  dh, BOARD_Y
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, BOARD_W
    mov  dh, BOARD_Y + BOARD_H - 1
    mov  dl, BOARD_X
    call GotoxyO
    INVOKE WriteSpaces, BOARD_W

    mov  eax, phase
    and  eax, 1
    shl  eax, 1                         ; 相位位移 0 或 2
    add  eax, BOARD_X + 2
    mov  ecx, eax                       ; ECX = 目前 x 座標
    mov  esi, 0                         ; ESI = 第幾顆星
DWS_FrameLoop:
    cmp  ecx, BOARD_X + BOARD_W - 2
    jae  DWS_Banner

    mov  eax, esi
    add  eax, phase
    and  eax, 3
    movzx eax, winFrameSparkles[eax]
    call SetTextColor

    mov  bl, '*'
    mov  eax, esi
    add  eax, phase
    test eax, 1
    jz   DWS_FramePut
    mov  bl, '+'
DWS_FramePut:
    mov  dh, BOARD_Y
    mov  dl, cl
    call GotoxyO
    mov  al, bl
    call WriteChar

    mov  dh, BOARD_Y + BOARD_H - 1
    mov  dl, cl
    call GotoxyO
    mov  al, bl
    call WriteChar

    add  ecx, 4
    inc  esi
    jmp  DWS_FrameLoop

    ; ===== 清空金色橫幅上下緣再畫星光 =====
DWS_Banner:
    mov  eax, WIN_FACE_COLOR
    call SetTextColor
    mov  dh, BANNER_Y
    mov  dl, BANNER_X
    call GotoxyO
    INVOKE WriteSpaces, BANNER_FACE
    mov  dh, BANNER_Y + BANNER_H - 2
    mov  dl, BANNER_X
    call GotoxyO
    INVOKE WriteSpaces, BANNER_FACE

    mov  eax, phase
    inc  eax                            ; 與外框反相閃爍
    and  eax, 1
    shl  eax, 1
    add  eax, BANNER_X + 2
    mov  ecx, eax
    mov  esi, 0
DWS_BannerLoop:
    cmp  ecx, BANNER_X + BANNER_FACE - 1
    jae  DWS_Done

    mov  eax, esi
    add  eax, phase
    and  eax, 3
    movzx eax, winBannerSparkles[eax]
    call SetTextColor

    mov  bl, '+'
    mov  eax, esi
    add  eax, phase
    test eax, 1
    jz   DWS_BannerPut
    mov  bl, '*'
DWS_BannerPut:
    mov  dh, BANNER_Y
    mov  dl, cl
    call GotoxyO
    mov  al, bl
    call WriteChar

    mov  dh, BANNER_Y + BANNER_H - 2
    mov  dl, cl
    call GotoxyO
    mov  al, bl
    call WriteChar

    add  ecx, 4
    inc  esi
    jmp  DWS_BannerLoop

DWS_Done:
    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
DrawWinSparkles ENDP

; ------------------------------------------------------------
; AnimateWin
; 勝利動畫：
;   1. 2048 勝利方塊彈跳閃耀兩次
;   2. 棋盤由左上到右下掃過金色慶祝波浪
;   3. 金色立體橫幅從中央展開
;   4. YOU WIN! 像素字逐列掃入並點亮星光
; ------------------------------------------------------------
AnimateWin PROC USES eax ebx ecx edx esi edi
    LOCAL diag:DWORD, rowIdx:DWORD, colIdx:DWORD

    ; ===== 1. 2048 勝利方塊彈跳兩次 =====
    mov  esi, 0
AW_Pulse:
    mov  ecx, 0
AW_PulseBig:
    cmp  board[ecx*4], WIN_VALUE
    jb   AW_PulseBigNext
    INVOKE TileXY, ecx
    dec  eax
    dec  edx
    INVOKE DrawBox, eax, edx, TILE_W + 2, TILE_H + 2, board[ecx*4]
AW_PulseBigNext:
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   AW_PulseBig

    mov  eax, 95
    call Delay

    mov  ecx, 0
AW_PulseSmall:
    cmp  board[ecx*4], WIN_VALUE
    jb   AW_PulseSmallNext
    INVOKE TileXY, ecx
    dec  eax
    dec  edx
    INVOKE EraseRect, eax, edx, TILE_W + 2, TILE_H + 2
    INVOKE DrawTile, ecx
AW_PulseSmallNext:
    inc  ecx
    cmp  ecx, CELL_COUNT
    jb   AW_PulseSmall

    mov  eax, 65
    call Delay
    inc  esi
    cmp  esi, 2
    jb   AW_Pulse

    ; ===== 2. 對角線金色波浪（diag = 0..7，最後一拍還原最後一格） =====
    mov  diag, 0
AW_Wave:
    mov  rowIdx, 0
AW_WaveRow:
    mov  colIdx, 0
AW_WaveCol:
    mov  eax, rowIdx
    add  eax, colIdx
    mov  edx, diag
    cmp  eax, edx
    je   AW_FlashGold
    dec  edx
    cmp  eax, edx
    je   AW_RestoreTile
    jmp  AW_WaveNext
AW_FlashGold:
    cmp  diag, 6
    ja   AW_WaveNext
    INVOKE RCToIndex, rowIdx, colIdx
    INVOKE DrawTileColor, eax, WIN_FACE_COLOR, WIN_EDGE_COLOR
    jmp  AW_WaveNext
AW_RestoreTile:
    INVOKE RCToIndex, rowIdx, colIdx
    INVOKE DrawTile, eax
AW_WaveNext:
    inc  colIdx
    cmp  colIdx, BOARD_SIZE
    jb   AW_WaveCol
    inc  rowIdx
    cmp  rowIdx, BOARD_SIZE
    jb   AW_WaveRow

    mov  eax, 55
    call Delay
    inc  diag
    cmp  diag, 7
    jbe  AW_Wave

    ; ===== 3. 金色立體橫幅由中央展開 =====
    mov  esi, 0
AW_Expand:
    mov  ebx, winExpW[esi*4]            ; EBX = w
    mov  ecx, winExpH[esi*4]            ; ECX = h
    mov  eax, BOARD_W
    sub  eax, ebx
    shr  eax, 1
    add  eax, BOARD_X                   ; EAX = x
    mov  edx, BOARD_H
    sub  edx, ecx
    shr  edx, 1
    add  edx, BOARD_Y                   ; EDX = y
    INVOKE DrawColorBox, eax, edx, ebx, ecx, WIN_FACE_COLOR, WIN_EDGE_COLOR
    mov  eax, 45
    call Delay
    inc  esi
    cmp  esi, 5
    jb   AW_Expand

    ; ===== 4. 逐列掃入 YOU WIN! 像素字、副標與星光 =====
    INVOKE DrawBannerArt, 1, WIN_ART_COLOR1, WIN_FACE_COLOR, 45
    INVOKE ShowColorText, OFFSET msgBannerWin, BANNER_X, BANNER_Y + 8, BANNER_FACE, WIN_FACE_COLOR
    INVOKE DrawWinSparkles, 0
    ret
AnimateWin ENDP

; ------------------------------------------------------------
; AnimateLose
; 失敗動畫：
;   1. 棋盤外框紅光警示閃爍兩次
;   2. 棋盤由上而下逐列暗化熄燈（保留數字）
;   3. 深紅立體橫幅由上往下展開
;   4. GAME OVER 像素字逐列掃入並顯示副標
; ------------------------------------------------------------
AnimateLose PROC USES eax ebx ecx edx esi
    ; ===== 1. 棋盤外框紅光警示 =====
    mov  ecx, 0
AL_Flash:
    INVOKE DrawBoardBorder, lightRed * 16
    mov  eax, 75
    call Delay
    INVOKE DrawBoardBorder, red * 16
    mov  eax, 75
    call Delay
    inc  ecx
    cmp  ecx, 2
    jb   AL_Flash
    INVOKE DrawBoardBorder, FRAME_COLOR

    ; ===== 2. 方塊由上而下逐列暗化 =====
    mov  esi, 0                         ; ESI = 列 (0..3)
AL_DimRow:
    mov  ecx, 0                         ; ECX = 行 (0..3)
AL_DimCol:
    INVOKE RCToIndex, esi, ecx
    cmp  board[eax*4], 0
    je   AL_DimNext
    INVOKE DrawTileColor, eax, LOSE_DIM_FACE, LOSE_DIM_EDGE
AL_DimNext:
    inc  ecx
    cmp  ecx, BOARD_SIZE
    jb   AL_DimCol
    mov  eax, 90
    call Delay
    inc  esi
    cmp  esi, BOARD_SIZE
    jb   AL_DimRow

    ; ===== 3. 深紅立體橫幅由上往下展開 =====
    mov  esi, 0
AL_Drop:
    mov  ecx, loseDropH[esi*4]
    INVOKE DrawColorBox, BANNER_X, BANNER_Y, BANNER_W, ecx, LOSE_FACE_COLOR, LOSE_EDGE_COLOR
    mov  eax, 45
    call Delay
    inc  esi
    cmp  esi, 5
    jb   AL_Drop

    ; ===== 4. 逐列掃入 GAME OVER 像素字與副標 =====
    INVOKE DrawBannerArt, 0, LOSE_ART_COLOR1, LOSE_FACE_COLOR, 45
    INVOKE ShowColorText, OFFSET msgBannerLose, BANNER_X, BANNER_Y + 8, BANNER_FACE, LOSE_SUB_COLOR
    ret
AnimateLose ENDP

; ------------------------------------------------------------
; WaitEndAnim
; 結束畫面待機迴圈：持續播放勝利／失敗循環動畫，同時監聽 R / Q
; 回傳：EAX = KEY_RESTART 或 KEY_QUIT（或隱藏的 KEY_CHEAT_WIN / KEY_CHEAT_LOSE）
; ------------------------------------------------------------
WaitEndAnim PROC USES ebx ecx edx esi
    LOCAL tick:DWORD, animStep:DWORD

    mov  tick, 0
    mov  animStep, 0

WEA_Loop:
    mov  eax, 15
    call Delay
    call ReadKey
    jz   WEA_Anim

    cmp  al, 'r'
    je   WEA_Restart
    cmp  al, 'R'
    je   WEA_Restart
    cmp  al, 'q'
    je   WEA_Quit
    cmp  al, 'Q'
    je   WEA_Quit
    cmp  al, 'k'                        ; 隱藏快捷鍵 K / L
    je   WEA_CheatWin
    cmp  al, 'K'
    je   WEA_CheatWin
    cmp  al, 'l'
    je   WEA_CheatLose
    cmp  al, 'L'
    je   WEA_CheatLose

WEA_Anim:
    inc  tick
    cmp  gameState, STATE_WON
    je   WEA_WinTick

    ; ===== 失敗待機動畫（約 420ms 切換一次呼吸色與邊框） =====
    cmp  tick, 28
    jb   WEA_Loop
    mov  tick, 0
    inc  animStep

    test animStep, 1
    jz   WEA_LoseA
    INVOKE DrawBannerArt, 0, LOSE_ART_COLOR2, LOSE_FACE_COLOR, 0
    INVOKE DrawBoardBorder, red * 16
    jmp  WEA_Loop
WEA_LoseA:
    INVOKE DrawBannerArt, 0, LOSE_ART_COLOR1, LOSE_FACE_COLOR, 0
    INVOKE DrawBoardBorder, FRAME_COLOR
    jmp  WEA_Loop

    ; ===== 勝利待機動畫（180ms 更新星光、2048 彩虹標題與閃爍字） =====
WEA_WinTick:
    cmp  tick, 12
    jb   WEA_Loop
    mov  tick, 0
    inc  animStep

    mov  eax, animStep
    and  eax, 3
    mov  titleColorShift, al
    INVOKE DrawTitle
    INVOKE DrawWinSparkles, animStep

    test animStep, 1
    jz   WEA_WinA
    INVOKE DrawBannerArt, 1, WIN_ART_COLOR2, WIN_FACE_COLOR, 0
    jmp  WEA_Loop
WEA_WinA:
    INVOKE DrawBannerArt, 1, WIN_ART_COLOR1, WIN_FACE_COLOR, 0
    jmp  WEA_Loop

WEA_Restart:
    mov  titleColorShift, 0
    mov  eax, PAGE_COLOR
    call SetTextColor
    mov  eax, KEY_RESTART
    ret

WEA_Quit:
    mov  titleColorShift, 0
    mov  eax, PAGE_COLOR
    call SetTextColor
    mov  eax, KEY_QUIT
    ret

WEA_CheatWin:
    mov  titleColorShift, 0
    mov  eax, PAGE_COLOR
    call SetTextColor
    mov  eax, KEY_CHEAT_WIN
    ret

WEA_CheatLose:
    mov  titleColorShift, 0
    mov  eax, PAGE_COLOR
    call SetTextColor
    mov  eax, KEY_CHEAT_LOSE
    ret
WaitEndAnim ENDP

; ------------------------------------------------------------
; TileColorIndex
; 輸入：val = 方塊數值
; 回傳：EAX = 顏色表索引（= 2 的次方數，空格是 0）
; ------------------------------------------------------------
TileColorIndex PROC, val:DWORD
    mov  eax, val
    cmp  eax, 0
    je   TCI_Done                       ; 空格用索引 0
    bsf  eax, eax                       ; 2 的次方數：2->1, 4->2, 2048->11
    cmp  eax, TILE_COLOR_MAX
    jbe  TCI_Done
    mov  eax, TILE_COLOR_MAX            ; 4096 以上都用同一個顏色
TCI_Done:
    ret
TileColorIndex ENDP

; ------------------------------------------------------------
; DigitCount
; 輸入：val = 數字
; 回傳：EAX = 十進位位數（置中用）
; ------------------------------------------------------------
DigitCount PROC USES ebx ecx edx, val:DWORD
    mov  eax, val
    mov  ebx, 10
    mov  ecx, 0
DC_Loop:
    mov  edx, 0
    div  ebx
    inc  ecx
    cmp  eax, 0
    jne  DC_Loop
    mov  eax, ecx
    ret
DigitCount ENDP

; ------------------------------------------------------------
; WriteSpaces
; 用目前的顏色印出 count 個空白（拿來塗色塊或清除文字）
; 做法：spacesBuf 是一串空白，從結尾往前數 count 個字當字串起點，
;       一次用 WriteString 印完，比一個一個 WriteChar 快很多（動畫才順）
; ------------------------------------------------------------
WriteSpaces PROC USES eax edx, count:DWORD
    mov  eax, count
    cmp  eax, 0
    je   WS_Done
    cmp  eax, MAX_SPACES
    jbe  WS_Print
    mov  eax, MAX_SPACES
WS_Print:
    mov  edx, OFFSET spacesBuf + MAX_SPACES
    sub  edx, eax
    call WriteString
WS_Done:
    ret
WriteSpaces ENDP

; ------------------------------------------------------------
; ShowMessage
; 在指定那一列、整個版面寬度內置中印出訊息（msgPtr = 0 時只清空）
; ------------------------------------------------------------
ShowMessage PROC, msgPtr:DWORD, row:DWORD
    INVOKE ShowText, msgPtr, 0, row, SCREEN_W
    ret
ShowMessage ENDP

; ------------------------------------------------------------
; ShowText
; 先清空 [x, x + areaW) 這一段，再把文字置中印在裡面（msgPtr = 0 時只清空）
; ------------------------------------------------------------
ShowText PROC USES eax ebx edx, msgPtr:DWORD, x:DWORD, row:DWORD, areaW:DWORD
    mov  eax, PAGE_COLOR
    call SetTextColor

    mov  eax, row
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO
    INVOKE WriteSpaces, areaW

    cmp  msgPtr, 0
    je   ST_Done
    INVOKE Str_length, msgPtr
    mov  ebx, areaW
    sub  ebx, eax
    shr  ebx, 1                         ; 左邊空白，讓文字置中
    mov  eax, row
    mov  dh, al
    mov  eax, x
    add  eax, ebx
    mov  dl, al
    call GotoxyO
    mov  edx, msgPtr
    call WriteString
ST_Done:
    ret
ShowText ENDP

; ------------------------------------------------------------
; ShowColorText
; 用指定配色清空 [x, x + areaW) 並置中印出文字（橫幅副標用）
; ------------------------------------------------------------
ShowColorText PROC USES eax ebx edx, msgPtr:DWORD, x:DWORD, row:DWORD, areaW:DWORD, textColor:DWORD
    mov  eax, textColor
    call SetTextColor

    mov  eax, row
    mov  dh, al
    mov  eax, x
    mov  dl, al
    call GotoxyO
    INVOKE WriteSpaces, areaW

    cmp  msgPtr, 0
    je   SCT_Done
    INVOKE Str_length, msgPtr
    mov  ebx, areaW
    sub  ebx, eax
    shr  ebx, 1
    mov  eax, row
    mov  dh, al
    mov  eax, x
    add  eax, ebx
    mov  dl, al
    call GotoxyO
    mov  edx, msgPtr
    call WriteString
SCT_Done:
    mov  eax, PAGE_COLOR
    call SetTextColor
    ret
ShowColorText ENDP

END main
