; ============================================================
; 2048 - 組合語言期末專題
; 目前進度：遊戲本體完成（移動合併、隨機方塊、分數、勝負判斷、重新開始）
;           畫面暫時用數字顯示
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

WIN_VALUE     = 2048                    ; 合出這個數字就勝利
STATE_PLAYING = 0                       ; 遊戲狀態：進行中
STATE_WON     = 1                       ; 遊戲狀態：勝利
STATE_LOST    = 2                       ; 遊戲狀態：失敗（不能再動）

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
; ************************************************************
; 暫時顯示用，做好 DrawBoard 後刪除
DebugPrintBoard PROTO
PrintScore      PROTO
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

score     DWORD 0                       ; 目前分數（在 SlideLine 合併時累加）
moved     BYTE  0                       ; 這回合是否有方塊移動（1 = 有）
gameState BYTE  STATE_PLAYING           ; 遊戲狀態，由 CheckState 設定
stepCount DWORD 0                       ; 移動次數（只算有方塊真的移動的回合）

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
; 暫時顯示用，做好 DrawBoard 後刪除：畫面訊息（英文避免主控台中文亂碼）
msgTitle       BYTE "2048", 0
msgInputPrompt BYTE "Arrow keys: move   R: restart   Q: quit", 0
msgScore       BYTE "Score: ", 0
msgSteps       BYTE "   Moves: ", 0
msgGameOver    BYTE "GAME OVER! There are no more moves!", 0
msgWin         BYTE "CONGRATULATIONS! You reached 2048!", 0
msgEndPrompt   BYTE "Press R to restart, or Q to quit:", 0
; ************************************************************

.code
; ------------------------------------------------------------
; main：遊戲迴圈（對應 docs/flowchart.jpg）
; ------------------------------------------------------------
main PROC
    call Randomize                      ; 亂數種子，整個程式只需要呼叫一次
    INVOKE InitGame

GameLoop:
    ; ===== 畫面（暫時版，之後換成 DrawBoard） =====
    call Clrscr
    mov  edx, OFFSET msgTitle
    call WriteString
    call Crlf
    mov  edx, OFFSET msgInputPrompt
    call WriteString
    call Crlf
    call Crlf
    INVOKE DebugPrintBoard
    INVOKE PrintScore

    ; ===== 讀取按鍵 =====
    INVOKE GetInput
    cmp  eax, KEY_QUIT
    je   GameEnd
    cmp  eax, KEY_RESTART
    jne  DoMove
    INVOKE InitGame                     ; R：重新開始
    jmp  GameLoop

    ; ===== 移動 =====
DoMove:
    INVOKE MoveTiles, eax
    cmp  moved, 0
    je   GameLoop                       ; 沒有方塊移動就不產生新方塊、不算步數
    inc  stepCount                      ; 移動次數 +1
    INVOKE RandomSetCell

    ; ===== 檢查勝負 =====
    INVOKE CheckState
    cmp  eax, STATE_PLAYING
    je   GameLoop

    ; ===== 結束畫面：只接受 R / Q =====
    call Clrscr
    INVOKE DebugPrintBoard
    INVOKE PrintScore
    call Crlf
    mov  edx, OFFSET msgWin
    cmp  gameState, STATE_WON
    je   ShowResult
    mov  edx, OFFSET msgGameOver
ShowResult:
    call WriteString
    call Crlf
    mov  edx, OFFSET msgEndPrompt
    call WriteString
    call Crlf
WaitRestart:
    INVOKE GetInput
    cmp  eax, KEY_QUIT
    je   GameEnd
    cmp  eax, KEY_RESTART
    jne  WaitRestart                    ; 方向鍵在結束畫面無效
    INVOKE InitGame
    jmp  GameLoop

GameEnd:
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

; ************************************************************
; 暫時顯示用，做好 DrawBoard 後刪除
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
; PrintScore：印出分數與移動次數
; ------------------------------------------------------------
PrintScore PROC USES eax edx
    call Crlf
    mov  edx, OFFSET msgScore
    call WriteString
    mov  eax, score
    call WriteDec
    mov  edx, OFFSET msgSteps
    call WriteString
    mov  eax, stepCount
    call WriteDec
    call Crlf
    ret
PrintScore ENDP
; ************************************************************

END main
