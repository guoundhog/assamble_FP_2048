; ============================================================
; 2048 - 組合語言期末專題
; 目前進度：棋盤資料結構 + 基本存取程序 + 暫時的測試輸出
; 棋盤資料結構完成，下一步做畫面繪製
; --------代表區塊
; ********代表之後刪除
; ========代表小功能

; ============================================================
INCLUDE Irvine32.inc

; ---------- 常數 ----------
BOARD_SIZE = 4                          ; 棋盤邊長
CELL_COUNT = BOARD_SIZE * BOARD_SIZE    ; 總格數 16

DIR_LEFT   = 0                          ; 方向代碼，對應 dirTable 的順序
DIR_RIGHT  = 1
DIR_UP     = 2
DIR_DOWN   = 3

; ---------- 程序宣告（給 INVOKE 用） ----------
ClearBoard      PROTO
GetCell         PROTO, idx:DWORD
SetCell         PROTO, idx:DWORD, val:DWORD
RandomSetCell   PROTO
RCToIndex       PROTO, row:DWORD, col:DWORD
CountEmpty      PROTO
GetLineIndex    PROTO, dir:DWORD, lineNo:DWORD, pos:DWORD
; ************************************************************
; 暫時測試用，之後刪除
DebugPrintBoard PROTO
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
board   DWORD CELL_COUNT DUP(0)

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

; ************************************************************
; 暫時測試用，之後刪除：測試訊息（英文避免主控台中文亂碼）
msgBoard  BYTE "Board:", 0
msgEmpty  BYTE "Empty cells: ", 0
msgLine   BYTE "Up direction, line 2 (column 2), top to bottom: ", 0
; ************************************************************

.code
main PROC
; ************************************************************
; 暫時測試用，之後刪除：main 裡的測試程式（之後換成遊戲迴圈）
    ; ===== 測試：建立一個盤面 =====
    INVOKE ClearBoard

    INVOKE SetCell, 0, 2                ; 左上角放 2

    INVOKE RCToIndex, 1, 2              ; 第 1 列第 2 行 -> 索引 6
    INVOKE SetCell, eax, 4              ; 放 4

    INVOKE SetCell, 15, 2048            ; 右下角放 2048

    ; ===== 測試：隨機數 =====
    call Randomize

    ; ===== 測試：印出棋盤 =====
    mov  edx, OFFSET msgBoard
    call WriteString
    call Crlf
    INVOKE DebugPrintBoard
    call Crlf

    ; ===== 測試：計算空格（應該是 13） =====
    mov  edx, OFFSET msgEmpty
    call WriteString
    INVOKE CountEmpty
    call WriteDec
    call Crlf
    call Crlf

    ; ===== 測試：方向索引表 =====
    ; 往上的第 2 條線 = 第 2 行，由上到下是索引 2, 6, 10, 14
    ; 盤面上應該印出 0 4 0 0
    mov  edx, OFFSET msgLine
    call WriteString
    mov  ecx, 0                         ; pos = 0..3
ShowLine:
    INVOKE GetLineIndex, DIR_UP, 2, ecx ; EAX = 棋盤索引
    INVOKE GetCell, eax                 ; EAX = 該格數值
    call WriteDec
    mov  al, ' '
    call WriteChar
    inc  ecx
    cmp  ecx, BOARD_SIZE
    jb   ShowLine
    call Crlf
; ************************************************************

    exit
main ENDP

; ------------------------------------------------------------
; ClearBoard
; 清空棋盤，分數與 moved 歸零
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
; 隨便選一個空格，放2或4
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
    mov eax, 2
    call RandomRange
    inc eax                             ; 0->1, 1->2
    shl eax, 1                          ; 1->2, 2->4
    INVOKE SetCell, esi, eax

    shl ebx, 2                          ; 還原執行時配置的 stack 空間
    add esp, ebx
RS_Exit:
    ret
RandomSetCell ENDP

; ************************************************************
; 暫時測試用，之後刪除：DebugPrintBoard（被 DrawBoard 取代）
; ------------------------------------------------------------
; DebugPrintBoard
; 暫時用的測試輸出：用數字印出 4x4 棋盤
; 之後會被正式的 DrawBoard 取代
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
; ************************************************************

END main
