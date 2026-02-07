; Name: Vulcu Radu-Alexandru 
; Group: 30413

INCLUDE macros.asm

EXTRN SYS_YEAR:                 WORD 
EXTRN SYS_MONTH:                BYTE
EXTRN SYS_DAY:                  BYTE
EXTRN PROMPT_MENU:              BYTE
EXTRN INVALID_COUNT:            BYTE
EXTRN VALID_COUNT:              BYTE
EXTRN MALE_COUNT:               BYTE
EXTRN FEMALE_COUNT:             BYTE
EXTRN UNDER_18_COUNT:           BYTE
EXTRN BETWEEN_18AND65_COUNT:    BYTE
EXTRN OVER65_COUNT:             BYTE
EXTRN CNP_CENTURY:              WORD
EXTRN CNP_YEAR:                 WORD 
EXTRN CNP_MONTH:                BYTE
EXTRN CNP_DAY:                  BYTE
EXTRN SEX:                      BYTE 
EXTRN AGE:                      BYTE
EXTRN IS_LEAP_YEAR:             BYTE
EXTRN CURRENT_STATUS:           BYTE

CODE SEGMENT PARA PUBLIC 'CODE' USE16 

    ASSUME CS: CODE 

        PUBLIC SelectMode
        PUBLIC InitCounters 
        PUBLIC UpdateCounter
        PUBLIC CleanStatus
;******************************************************************************
;  Procedure : SelectMode
;  Purpose   : Display menu prompt and read user selection
;  Entry     : None
;  Exit      : AL = ASCII code of user input
;  Preserves : None
;  Modifies  : AL, AH
;  Notes     : Uses PUTS and GETC for console I/O
;******************************************************************************       
        SelectMode PROC
            
            PUTS PROMPT_MENU
            GETC
            RET

        SelectMode ENDP

;******************************************************************************
;  Procedure : InitCounters
;  Purpose   : Reset the counters before counting
;  Entry     : None
;  Exit      : None
;  Preserves : All registers and other memory fields
;  Modifies  : Counter and status fields reset
;  Notes     : Copies 0 into the memory location of each counter and aux variable
;******************************************************************************
        InitCounters PROC 

            MOV [VALID_COUNT], 0 
            MOV [INVALID_COUNT], 0 
            MOV [MALE_COUNT], 0 
            MOV [FEMALE_COUNT], 0 
            MOV [UNDER_18_COUNT], 0
            MOV [BETWEEN_18AND65_COUNT], 0
            MOV [OVER65_COUNT], 0
            MOV [SEX], 0 
            MOV [AGE], 0                     
            MOV [CNP_CENTURY], 0            
            MOV [CNP_YEAR], 0               
            MOV [CNP_MONTH], 0               
            MOV [CNP_DAY], 0                 
            MOV [IS_LEAP_YEAR], 0                   
            RET

        InitCounters ENDP 

;******************************************************************************
;  Procedure : CleanStatus
;  Purpose   : Reset status auxiliary memory before processing
;  Entry     : None
;  Exit      : Status fields cleared
;  Preserves : All registers and other memory fields
;  Modifies  : Counter memory 
;  Notes     : Copies 0 into the memory location of aux variable 
;******************************************************************************       
        CleanStatus PROC 

            MOV [CURRENT_STATUS], 0
            MOV [SEX], 0
            MOV [AGE], 0                      
            MOV [CNP_CENTURY], 0            
            MOV [CNP_YEAR], 0                
            MOV [CNP_MONTH], 0               
            MOV [CNP_DAY], 0                 
            MOV [IS_LEAP_YEAR], 0          
            RET  

        CleanStatus ENDP
;******************************************************************************
;  Procedure : UpdateCounter
;  Purpose   : Increment valid/invalid, gender, and age counters
;  Entry     : CURRENT_STATUS, SEX, AGE computed
;  Exit      : Counters updated
;  Preserves : CX, SI, DI, Stack 
;  Modifies  : AX, BX, DX, VALID_COUNT, INVALID_COUNT, MALE_COUNT, FEMALE_COUNT,
;              UNDER_18_COUNT, BETWEEN_18AND65_COUNT, OVER65_COUNT
;******************************************************************************
        UpdateCounter PROC 

            XOR AX, AX                  ; clean AX 
            XOR BX, BX                  ; clean BX 
            MOV BL, [CURRENT_STATUS]    ; load into BL the CURRENT_STATUS 
            CMP BL, 1                   ; if the CNP is valid, increment the counters for valid CNPs 
            JE inc_valid                 

            INC [INVALID_COUNT]         ; if the CNP is invalid, increment the invalid counter 
            RET                         ; and return 

        inc_valid: 

            INC [VALID_COUNT]           ; if the CNP is valid, increment the valid counter 
        
        handle_gender: 

            MOV BL, [SEX]               ; load into BL the current SEX status 
            CMP BL, 1                   ; if the value is 1, increment the male counter 
            JE inc_male 
            INC [FEMALE_COUNT]          ; else increment the female counter 
            JMP handle_age              ; jump to handle the age counters 

        inc_male: 

            INC [MALE_COUNT]
        
        handle_age: 

            CALL ComputeAge             ; call the ComputeAge procedure, which computes AGE 
            MOV AL, [AGE]               ; load into AL the value of AGE 
            CMP AL, 18                  ; compare AL with 18, if it is below, increment the 18 counter
            JB inc_18 
            CMP AL, 65D                 ; if AL is between 18 and 65, increment the 18and65 counter 
            JB inc_18and65
            
            INC [OVER65_COUNT]          ; else increment the over 65 counter 
            RET

        inc_18: 

            INC [UNDER_18_COUNT]        
            RET

        inc_18and65:

            INC [BETWEEN_18AND65_COUNT]
            RET

        UpdateCounter ENDP 

;******************************************************************************
;  Procedure : ComputeAge
;  Purpose   : Calculate age based on system date and CNP date
;  Entry     : SYS_YEAR, SYS_MONTH, SYS_DAY, CNP_YEAR, CNP_MONTH, CNP_DAY
;  Exit      : AGE in memory
;  Preserves : CX, SI, DI, Stack 
;  Modifies  : AX, BX, DX, AGE
;******************************************************************************
        ComputeAge PROC 

            XOR AX, AX                  ; clear AX 
            XOR BX, BX                  ; clear BX 
            XOR DX, DX                  ; clear DX 

            MOV AX, [SYS_YEAR]          ; load SYS_YEAR into AX 
            MOV BX, [CNP_YEAR]          ; load CNP_YEAR into BX 
            SUB AX, BX                  ; subtract CNP_YEAR from SYS_YEAR
            MOV DL, AL                  ; save the difference into DL 

            XOR AX, AX                  ; clear AX 
            XOR BX, BX                  ; clear BX 
            MOV AL, [SYS_MONTH]         ; load SYS_MONTH into AL 
            MOV BL, [CNP_MONTH]         ; load CNP_MONTH into BL 
            CMP AL, BL                  ; compare the system month with the cnp month 
            JB decrement                ; if system month < birth month, birthday hasn't occured yet 
            JE check_day                ; if months are equal, need to compare days 

        check_day: 

            MOV AL, [SYS_DAY]           ; load into AL the current day 
            MOV BL, [CNP_DAY]           ; load into BL the CNP day 
            CMP AL, BL                  ; compare them 
            JB decrement                ; if system day < birth day, birthday is upcoming 
            JMP return_age              ; otherwisem birthday has happened, keep raw difference 

        decrement:

            DEC DL                      ; subtract one year 

        return_age: 

            MOV [AGE], DL               ; write final age into memory 
            RET

        ComputeAge ENDP 
CODE ENDS 
END
