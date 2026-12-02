INCLUDE Irvine32.inc

.data
    titleMsg    BYTE "=== MASM Lotto 6/45 Generator & Checker ===", 0dh, 0ah, 0
    inputMsg    BYTE "1~45 사이의 번호 6개를 입력하세요 (중복 없이):", 0dh, 0ah, 0
    promptNum   BYTE "번호 입력: ", 0
    errMsg      BYTE "[오류] 1~45 범위의 중복되지 않은 숫자를 입력하세요.", 0dh, 0ah, 0
    winMsg      BYTE 0dh, 0ah, "이번 주 당첨 번호: ", 0
    userMsg     BYTE "내 입력 번호     : ", 0
    matchMsg    BYTE 0dh, 0ah, "일치하는 개수: ", 0
    rank1Msg    BYTE " -> 1등 당첨! (6개 일치)", 0dh, 0ah, 0
    rank3Msg    BYTE " -> 3등 당첨! (5개 일치)", 0dh, 0ah, 0
    rank4Msg    BYTE " -> 4등 당첨! (4개 일치)", 0dh, 0ah, 0
    rank5Msg    BYTE " -> 5등 당첨! (3개 일치)", 0dh, 0ah, 0
    loseMsg     BYTE " -> 아쉽지만 꽝입니다.", 0dh, 0ah, 0

    winLotto    DWORD 6 DUP(?)      ; 컴퓨터가 뽑은 당첨 번호 6개
    userLotto   DWORD 6 DUP(?)      ; 사용자가 입력한 번호 6개
    matchCount  DWORD 0             ; 일치 개수

.code
main PROC
    call Randomize                  ; 난수 시드 초기화

    ; 1. 타이틀 출력
    mov eax, yellow + (black * 16)
    call SetTextColor
    mov edx, OFFSET titleMsg
    call WriteString
    mov eax, lightGray + (black * 16)
    call SetTextColor

    ; 2. 당첨 번호 생성 및 오름차순 정렬
    call GenerateLotto
    mov esi, OFFSET winLotto
    call SortArray

    ; 3. 사용자 번호 입력 및 오름차순 정렬
    call InputUserLotto
    mov esi, OFFSET userLotto
    call SortArray

    ; 4. 결과 출력 (당첨 번호 vs 내 번호)
    mov edx, OFFSET winMsg
    call WriteString
    mov esi, OFFSET winLotto
    call PrintArray

    mov edx, OFFSET userMsg
    call WriteString
    mov esi, OFFSET userLotto
    call PrintArray

    ; 5. 일치 개수 계산 및 등수 판정
    call CheckMatches
    call PrintResult

    exit
main ENDP

;---------------------------------------------------------
; GenerateLotto: 1~45 사이의 중복 없는 난수 6개 생성
;---------------------------------------------------------
GenerateLotto PROC
    mov ecx, 6                      ; 6개 생성
    mov edi, 0                      ; 배열 인덱스 (바이트 오프셋)

GenLoop:
    mov eax, 45
    call RandomRange                ; 0 ~ 44 생성
    inc eax                         ; 1 ~ 45로 보정

    ; 중복 검사 (현재까지 뽑힌 개수만큼 비교)
    push ecx
    mov ecx, edi
    shr ecx, 2                      ; 바이트 오프셋을 원소 개수로 변환 (edi / 4)
    cmp ecx, 0
    je StoreNum                     ; 첫 번째 숫자는 비교 생략

    mov esi, 0
DupCheck:
    cmp eax, winLotto[esi]
    je DuplicateFound               ; 중복이면 다시 뽑기
    add esi, 4
    loop DupCheck

StoreNum:
    pop ecx
    mov winLotto[edi], eax
    add edi, 4
    loop GenLoop
    ret

DuplicateFound:
    pop ecx
    jmp GenLoop
GenerateLotto ENDP

;---------------------------------------------------------
; InputUserLotto: 사용자에게 유효한 번호 6개 입력받기
;---------------------------------------------------------
InputUserLotto PROC
    mov edx, OFFSET inputMsg
    call WriteString

    mov ecx, 6
    mov edi, 0

InputLoop:
    mov edx, OFFSET promptNum
    call WriteString
    call ReadInt                    ; EAX에 정수 입력

    ; 범위 검사 (1 <= EAX <= 45)
    cmp eax, 1
    jl InvalidInput
    cmp eax, 45
    jg InvalidInput

    ; 중복 검사
    push ecx
    mov ecx, edi
    shr ecx, 2
    cmp ecx, 0
    je SaveUserNum

    mov esi, 0
UserDupCheck:
    cmp eax, userLotto[esi]
    je UserDupFound
    add esi, 4
    loop UserDupCheck

SaveUserNum:
    pop ecx
    mov userLotto[edi], eax
    add edi, 4
    loop InputLoop
    ret

UserDupFound:
    pop ecx
InvalidInput:
    mov eax, lightRed + (black * 16)
    call SetTextColor
    mov edx, OFFSET errMsg
    call WriteString
    mov eax, lightGray + (black * 16)
    call SetTextColor
    jmp InputLoop
InputUserLotto ENDP

;---------------------------------------------------------
; SortArray: ESI가 가리키는 크기 6 DWORD 배열 오름차순 버블 정렬
;---------------------------------------------------------
SortArray PROC
    mov ecx, 5                      ; 외부 루프 (N - 1)
OuterLoop:
    push ecx                        ; 외부 루프 카운터 스택 보존
    mov edi, esi                    ; 배열 시작 주소 복사

InnerLoop:
    mov eax, [edi]
    cmp eax, [edi + 4]
    jle NoSwap                      ; 앞의 값이 작거나 같으면 통과

    ; 두 값 교환 (Swap)
    mov ebx, [edi + 4]
    mov [edi + 4], eax
    mov [edi], ebx

NoSwap:
    add edi, 4
    loop InnerLoop

    pop ecx                         ; 외부 루프 카운터 복원
    loop OuterLoop
    ret
SortArray ENDP

;---------------------------------------------------------
; PrintArray: ESI가 가리키는 크기 6 DWORD 배열 출력
;---------------------------------------------------------
PrintArray PROC
    mov ecx, 6
PrintLoop:
    mov eax, [esi]
    call WriteDec
    mov al, ' '
    call WriteChar
    add esi, 4
    loop PrintLoop
    call Crlf
    ret
PrintArray ENDP

;---------------------------------------------------------
; CheckMatches: winLotto와 userLotto 비교하여 일치 개수 카운트
;---------------------------------------------------------
CheckMatches PROC
    mov matchCount, 0
    mov ecx, 6
    mov esi, 0                      ; userLotto 인덱스

OuterCompare:
    push ecx
    mov eax, userLotto[esi]
    mov ecx, 6
    mov edi, 0                      ; winLotto 인덱스

InnerCompare:
    cmp eax, winLotto[edi]
    jne NextWin
    inc matchCount                  ; 일치하면 카운트 증가
NextWin:
    add edi, 4
    loop InnerCompare

    pop ecx
    add esi, 4
    loop OuterCompare
    ret
CheckMatches ENDP

;---------------------------------------------------------
; PrintResult: 일치 개수 및 당첨 등수 출력
;---------------------------------------------------------
PrintResult PROC
    mov edx, OFFSET matchMsg
    call WriteString
    mov eax, matchCount
    call WriteDec

    cmp eax, 6
    je Rank1
    cmp eax, 5
    je Rank3
    cmp eax, 4
    je Rank4
    cmp eax, 3
    je Rank5

    mov edx, OFFSET loseMsg
    jmp ShowRank
Rank1:
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    mov edx, OFFSET rank1Msg
    jmp ShowRank
Rank3:
    mov edx, OFFSET rank3Msg
    jmp ShowRank
Rank4:
    mov edx, OFFSET rank4Msg
    jmp ShowRank
Rank5:
    mov edx, OFFSET rank5Msg

ShowRank:
    call WriteString
    mov eax, lightGray + (black * 16)
    call SetTextColor
    ret
PrintResult ENDP

END main