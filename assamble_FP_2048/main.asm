; ============================================================
; 2048 - 組合語言期末專題
; 目前進度：棋盤資料結構、隨機產生方塊、讀取按鍵、四個方向的移動與合併
; 下一步：正式繪製（DrawBoard）與動畫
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
GetCanMove      PROTO
ENDGAME         PROTO
; ************************************************************
; 暫時測試用，之後刪除
DebugPrintBoard PROTO
LoadBoard       PROTO, srcPtr:DWORD
RunTest         PROTO, msgPtr:DWORD, boardPtr:DWORD, dir:DWORD
PrintStatus     PROTO
PrintMoves      PROTO
; ************************************************************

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

score   DWORD 0                         ; 目前分數
moved   BYTE  0                         ; 這回合是否有方塊移動（1 = 有）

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

; ************************************************************
; 暫時測試用，之後刪除：測試盤面與訊息（英文避免主控台中文亂碼）
;
; 測試盤面（每一列是一個測試情境，往左移動時）：
;   2 2 2 2  ->  4 4 0 0   （同一回合一格只能合併一次）
;   2 2 4 0  ->  4 4 0 0   （合併出的 4 不會再跟 4 合併）
;   4 0 0 4  ->  8 0 0 0   （中間有空格也能合併）
;   2 4 2 4  ->  2 4 2 4   （不能動）
testBoard   DWORD 2,2,2,2,  2,2,4,0,  4,0,0,4,  2,4,2,4
noMoveBoard DWORD 2,4,0,0,  0,0,0,0,  0,0,0,0,  0,0,0,0

tLeft    BYTE "=== Test 1: LEFT ===", 0
tRight   BYTE "=== Test 2: RIGHT ===", 0
tUp      BYTE "=== Test 3: UP ===", 0
tDown    BYTE "=== Test 4: DOWN ===", 0
tNoMove  BYTE "=== Test 5: LEFT, nothing can move ===", 0
msgScore BYTE "Score: ", 0
msgMoved BYTE "   Moved: ", 0
msgCount BYTE "   Moves recorded: ", 0
msgMoves BYTE "Move records (from -> to, value):", 0
msgArrow BYTE " -> ", 0
msgValue BYTE "   value ", 0
msgMerge BYTE "   (merge)", 0
msgPlay  BYTE "=== Test 6: play with arrow keys ===", 0
msgInputPrompt BYTE "Press Arrow keys, R (restart), or Q (quit):", 0
msgGameOver BYTE "GAME OVER! There are no more moves!", 0
msgWin   BYTE "CONGRATULATIONS! You reached 2048!", 0
msgEndPrompt BYTE "Press R to restart, or Q to quit:", 0
; ************************************************************

.code
main PROC
    call Randomize                      ; 亂數種子，整個程式只需要呼叫一次

; ************************************************************
; 暫時測試用，之後刪除：main 裡的測試程式（之後換成遊戲迴圈）
    ; ===== 測試 1~5：固定盤面測試四個方向 =====
    INVOKE RunTest, OFFSET tLeft, OFFSET testBoard, DIR_LEFT
    INVOKE PrintMoves
    INVOKE RunTest, OFFSET tRight, OFFSET testBoard, DIR_RIGHT
    INVOKE RunTest, OFFSET tUp, OFFSET testBoard, DIR_UP
    INVOKE RunTest, OFFSET tDown, OFFSET testBoard, DIR_DOWN
    INVOKE RunTest, OFFSET tNoMove, OFFSET noMoveBoard, DIR_LEFT
    call Crlf
    call WaitMsg                        ; 看完結果按任意鍵進入測試 6

    ; ===== 測試 6：用方向鍵實際玩（簡易版遊戲迴圈） =====
    INVOKE ClearBoard
    INVOKE RandomSetCell
    INVOKE RandomSetCell
PlayLoop:
    call Clrscr
    mov  edx, OFFSET msgPlay
    call WriteString
    call Crlf
    mov  edx, OFFSET msgInputPrompt
    call WriteString
    call Crlf
    call Crlf
    INVOKE DebugPrintBoard
    INVOKE PrintStatus

    call ENDGAME
    cmp eax, 0
    jne PlayWaitInput

    mov  edx, OFFSET msgEndPrompt
    call WriteString
    call Crlf
PlayEndWait:
    INVOKE GetInput
    cmp  eax, KEY_QUIT
    je   PlayEnd
    cmp  eax, KEY_RESTART
    je   PlayRestart
    jmp  PlayEndWait

PlayWaitInput:
    INVOKE GetInput
    cmp  eax, KEY_QUIT
    je   PlayEnd
    cmp  eax, KEY_RESTART
    jne  PlayMove
PlayRestart:
    INVOKE ClearBoard                   ; R：重新開始
    INVOKE RandomSetCell
    INVOKE RandomSetCell
    jmp  PlayLoop
PlayMove:
    INVOKE MoveTiles, eax               ; 方向鍵：移動
    cmp  moved, 0
    je   PlayLoop                       ; 沒有方塊移動就不產生新方塊
    INVOKE RandomSetCell
    jmp  PlayLoop
PlayEnd:
    
; ************************************************************

    exit
main ENDP

; ------------------------------------------------------------
; ClearBoard
; 清空棋盤，分數、moved、移動紀錄歸零
; ------------------------------------------------------------
ClearBoard PROC USES ecx edi
    mov  edi, 0
    mov  ecx, CELL_COUNT
CB_Loop:
    mov  board[edi*4], 0
    inc  edi
    loop CB_Loop

    mov  score, 0
    mov  moved, 0
    mov  moveCount, 0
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
; 回傳：EAX = 空格數量（之後 SpawnTile、CanMove 會用到）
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

    ; 決定放 2 還是 4：RandomRange(10) 得到 0~9，只有 0 放 4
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
; GetCanMove
; 回傳：EAX = 1 表示能動，0表示不能動
; 有水平／垂直相鄰的相同數字即可移動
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

; ************************************************************
; 暫時測試用，之後刪除：以下全部是測試用程序
; ************************************************************

; ------------------------------------------------------------
; DebugPrintBoard：用數字印出 4x4 棋盤（之後被 DrawBoard 取代）
; ------------------------------------------------------------
DebugPrintBoard PROC USES eax ecx esi
    mov  esi, 0
    mov  ecx, BOARD_SIZE                ; 外層：4 列
DP_Row:
    push ecx
    mov  ecx, BOARD_SIZE                ; 內層：4 行
DP_Col:
    mov  eax, board[esi*4]
    call WriteDec
    mov  al, 9                          ; Tab 對齊
    call WriteChar
    inc  esi
    loop DP_Col
    call Crlf
    pop  ecx
    loop DP_Row
    ret
DebugPrintBoard ENDP

; ------------------------------------------------------------
; LoadBoard：把指定的 16 格資料複製進 board，分數歸零
; 輸入：srcPtr = 測試盤面的位址
; ------------------------------------------------------------
LoadBoard PROC USES eax ecx esi edi, srcPtr:DWORD
    mov  esi, srcPtr
    mov  edi, 0
    mov  ecx, CELL_COUNT
LB_Loop:
    mov  eax, [esi+edi*4]
    mov  board[edi*4], eax
    inc  edi
    loop LB_Loop

    mov  score, 0
    mov  moved, 0
    mov  moveCount, 0
    ret
LoadBoard ENDP

; ------------------------------------------------------------
; RunTest：載入盤面 -> 往指定方向移動 -> 印出結果
; ------------------------------------------------------------
RunTest PROC USES edx, msgPtr:DWORD, boardPtr:DWORD, dir:DWORD
    call Crlf
    mov  edx, msgPtr
    call WriteString
    call Crlf
    INVOKE LoadBoard, boardPtr
    INVOKE MoveTiles, dir
    INVOKE DebugPrintBoard
    INVOKE PrintStatus
    ret
RunTest ENDP

; ------------------------------------------------------------
; PrintStatus：印出分數、moved、移動紀錄筆數
; ------------------------------------------------------------
PrintStatus PROC USES eax edx
    mov  edx, OFFSET msgScore
    call WriteString
    mov  eax, score
    call WriteDec

    mov  edx, OFFSET msgMoved
    call WriteString
    movzx eax, moved
    call WriteDec

    mov  edx, OFFSET msgCount
    call WriteString
    mov  eax, moveCount
    call WriteDec
    call Crlf
    ret
PrintStatus ENDP

; ------------------------------------------------------------
; PrintMoves：印出每一筆移動紀錄
; ------------------------------------------------------------
PrintMoves PROC USES eax ecx edx
    mov  edx, OFFSET msgMoves
    call WriteString
    call Crlf

    mov  ecx, 0
PM_Loop:
    cmp  ecx, moveCount
    jae  PM_Done

    movzx eax, moveFrom[ecx]
    call WriteDec
    mov  edx, OFFSET msgArrow
    call WriteString
    movzx eax, moveTo[ecx]
    call WriteDec
    mov  edx, OFFSET msgValue
    call WriteString
    mov  eax, moveVal[ecx*4]
    call WriteDec

    cmp  moveMerge[ecx], 0
    je   PM_NoMerge
    mov  edx, OFFSET msgMerge
    call WriteString
PM_NoMerge:
    call Crlf
    inc  ecx
    jmp  PM_Loop
PM_Done:
    ret
PrintMoves ENDP
; ************************************************************

; ------------------------------------------------------------
; ENDGAME : 檢查遊戲是否結束（沒有空格且不能移動）
; ------------------------------------------------------------
ENDGAME PROC USES ecx edx
    mov ecx, 0

    ; 已經2048獲勝
Detect2048:
    mov eax, board[ecx*4]
    cmp eax, 2048
    je  EG_Win
    inc ecx
    cmp ecx, CELL_COUNT
    jb  Detect2048

    INVOKE CountEmpty
    cmp  eax, 0
    jne  EG_NotEnd                       ; 還有空格，遊戲沒結束

    ; 看能否移動
    INVOKE GetCanMove
    cmp  eax, 0
    jne  EG_NotEnd                       ; 還能移動，遊戲沒結束
    mov  edx, OFFSET msgGameOver
    call WriteString
    call Crlf
    mov  eax, 0
    ret
EG_NotEnd:
    mov  eax, 1
    ret
EG_Win:
    mov  edx, OFFSET msgWin
    call WriteString
    call Crlf
    mov  eax, 0
    ret
ENDGAME ENDP
END main
