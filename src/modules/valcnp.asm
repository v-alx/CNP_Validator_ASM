; Name: Vulcu Radu-Alexandru 
; Group: 30413

INCLUDE macros.asm 

EXTRN SYS_YEAR:                 WORD 
EXTRN SYS_MONTH:                BYTE
EXTRN SYS_DAY:                  BYTE
EXTRN CNP_CENTURY:              WORD
EXTRN CNP_YEAR:                 WORD 
EXTRN CNP_MONTH:                BYTE
EXTRN CNP_DAY:                  BYTE
EXTRN SEX:                      BYTE 
EXTRN AGE:                      BYTE
EXTRN IS_LEAP_YEAR:             BYTE
EXTRN CURRENT_STATUS:           BYTE
EXTRN BUFFER:                   BYTE 
EXTRN MONTH_LENGTHS:            BYTE 
EXTRN CHECK_WEIGHTS:            BYTE

CODE SEGMENT PARA PUBLIC 'CODE' USE16 

    ASSUME CS: CODE 

        PUBLIC Validate

;******************************************************************************
;  Procedure : Validate
;  Purpose   : Validate a CNP record buffer for correct format and checksum
;  Entry     : BUFFER+1 = length, BUFFER+2.. = digits
;  Exit      : AL=1 if valid, AL=0 if invalid
;  Preserves : SI, Stack
;  Modifies  : AL, AH, registers on calls
;  Notes     : Chains calls to sub-validators
;******************************************************************************
        Validate PROC 

            ;Check correct length 
            MOV AL, [BUFFER+1]          
            CMP AL, 13 
            JNE bad 

            ;Check if all characters are digits 
            CALL ValidateDigits 

            CMP AL, 0                   ; if AL=0 then there are non digit numbers
            JE bad

            ;Check if the birthday in the cnp is a valid date
            CALL ValidateBirthday 

            CMP AL, 0                   ; if AL=0 then the birthday is invalid 
            JE bad 

            ;Check if county number is valid 
            CALL ValidateCounty

            CMP AL, 0                   ; if AL=0 then the county number is invalid
            JE bad
            
            ;Calculate the weighted sum with the digits and the check digit 
            CALL CalculateWeightedSum
            CALL CalculateCheckDigit

            CMP AL, 0                   ; if AL=0 then the check digits don't match 
            JE bad
            
            MOV AL, 1                   ; if passed all check, returns 1 in AL 
            RET

        bad:

            MOV AL, 0                   ; else, returns 0 in AL 
            RET 

        Validate ENDP 

;******************************************************************************
;  Procedure : ValidateDigits
;  Purpose   : Ensure all 13 characters in buffer are numeric digits
;  Entry     : BUFFER+2 contains the read characters
;  Exit      : AL=1 if all digits, AL=0 if any non-digit
;  Preserves : BX, DX, DI 
;  Modifies  : AL, CX, SI
;******************************************************************************
        ValidateDigits PROC 

            MOV CX, 13                  ; copy into CX the normal length of a CNP 
            LEA SI, BUFFER+2            ; point SI to the memory location of the characters 
        
        check_digits_loop: 

            MOV AL, [SI]                ; copy digit into AL 
            CMP AL, '0'                 ; compare with '0', if below it is not a digit 
            JB not_digit
            CMP AL, '9'                 ; compare with '9', if above it is not a digit 
            JA not_digit
            INC SI                      ; point SI to the next digit 
            LOOP check_digits_loop      ; loop unitl CX is 0 
            MOV AL, 1                   ; if all checks are passed, copy 1 into AL 
            RET

        not_digit: 

            MOV AL, 0                   ; if a non numeric digit is detected copy 0 into AL 
            RET

        ValidateDigits ENDP

;******************************************************************************
;  Procedure : ValidateBirthday
;  Purpose   : Verify birth date extracted from CNP is a valid calendar date
;  Entry     : BUFFER+2 contains the read CNP 
;  Exit      : AL=1 if valid, AL=0 if invalid
;  Preserves : Stack 
;  Modifies  : AX, BX, CX, DX, status registers
;  Notes     : CNP fields set by ComputeBirthCentury, ComputeYear,
;              ComputeMonth, ComputeDay, leap-year flag
;              Compares against system date from GET_TIME
;******************************************************************************
        ValidateBirthday PROC 

            ;Compute birth century 
            CALL ComputeBirthCentury

            CMP AL, 0                   ; if AL is 0, birth century is invalid 
            JB bad_birthday

            CALL ComputeGender          ; check the gender
            CALL ComputeYear            ; check the birth year 
            CALL CheckIfLeapYear        ; check if the birth year is a leap year 
            CALL ComputeMonth           ; check the birth month 
            CALL ComputeDay             ; check the birth day 
            GET_TIME SYS_DAY, SYS_MONTH, SYS_YEAR
                                        ; get the current system time using macro 
            MOV AX, [CNP_YEAR]          ; compare the system year with the CNP year 
            CMP AX, [SYS_YEAR]
            JA bad_birthday             ; if CNP year > system year, the CNP is invalid 
            JB ok_year                  ; if it is below check the month 
                                        ; if it is equal compare cnp month to system month
            XOR AX, AX 
            MOV AL, [CNP_MONTH]     
            CMP AL, [SYS_MONTH] 
            JA bad_birthday             ; if CNP month > system month, the CNP is invalid 
            JB ok_year                  ; if it is below check the month 
                                        ; if it is equal compare CNP day to system day 
            MOV AL, [CNP_DAY]
            CMP AL, [SYS_DAY]
            JA bad_birthday             ; if CNP day > system day, the CNP is invalid 

        ok_year:

            MOV AL, [CNP_MONTH]
            CMP AL, 1                   ; if CNP month is below 1, the birthday is invalid 
            JB bad_birthday             
            CMP AL, 12                  ; if CNP month is above 12, the birthday is invalid 
            JA bad_birthday

            LEA SI, MONTH_LENGTHS       ; point SI to the memory address of MONTH_LENGTHS 
            XOR BH, BH                  ; to check if the days in the month are correct 
            MOV BL, [CNP_MONTH]         ; copy into BX the month number of the CNP 
            DEC BL                      ; decrement BX (since indexing in memory starts from 0)
            MOV CL, BYTE PTR [SI+BX]    ; copy into CL the number of days of the month from the lookup
                                        ; table using appropriate offset  
            CMP AL, 2                   ; if the month is february check if year is leap year  
            JNE skip_feb                ; else jump to skip_feb 
            CMP [IS_LEAP_YEAR], 1   
            JNE skip_feb 
            MOV CL, 29                  ; if it is a leap year, change number of days to 29 for feb

        skip_feb:

            MOV AL, [CNP_DAY]           ; if it is not a leap year 
            CMP AL, 1                   ; if CNP Day is below 1, birthday is invaid 
            JB bad_birthday
            CMP AL, CL                  ; if CNP Day is above the month days, it is invalid 
            JA bad_birthday 

        good_birthday:

            MOV AL, 1                   ; if it passed all check, load 1 into AL 
            RET

        bad_birthday: 

            MOV AL, 0                   ; else, load 0 into AL 
            RET 

        ValidateBirthday ENDP 

;******************************************************************************
;  Procedure : ComputeBirthCentury
;  Purpose   : Determine century offset from first CNP digit
;  Entry     : BUFFER+2 contains the read CNP 
;  Exit      : CNP_CENTURY set, AL=1 if recognized, AL=0 otherwise
;  Preserves : BX, CX, DX, DI 
;  Modifies  : AL, CNP_CENTURY
;  Notes     : The first digit of the CNP signifies the birht century 
;              '7' and '8' signify that it is a foreigner, since how the birth 
;              century is handled in these cases, 1900 is assumed 
;******************************************************************************
        ComputeBirthCentury PROC 

            LEA SI, BUFFER+2            ; point SI to the start of the digit buffer 
            MOV AL, [SI]                ; load first digit in AL 
            SUB AL, '0'                 ; subtract '0' so it AL hold the true numeric value 
            CMP AL, 1                   ; if AL is below 1 century is invalid 
            JB skip 
            CMP AL, 2                   ; if AL is 1 or 2, the century is 1900 
            JBE set_century_1900 
            CMP AL, 4                   ; if AL is 3 or 4, the century is 1800 
            JBE set_century_1800 
            CMP AL, 6                   ; if AL is 5 or 6, the century is 2000 
            JBE set_century_2000 
            CMP AL, 8                   ; if AL is 7 or 8, the citizen is a foreigner, assume 1900 
            JBE set_century_1900
       
        skip: 

            MOV AL, 0                   ; load into AL the value 0 to signal invalid 
            MOV WORD PTR [CNP_CENTURY], 0
            RET                         ; load into CNP_CENTURY the value 0 

        set_century_1800: 
            ; if century is 1800 load into CNP_CENTURY, and 1 into AL 
            MOV WORD PTR [CNP_CENTURY], 1800 
            MOV AL, 1
            RET
    
        set_century_1900: 
            ; if century is 1900 load into CNP_CENTURY, and 1 into AL 
            MOV WORD PTR [CNP_CENTURY], 1900D 
            MOV AL, 1
            RET

        set_century_2000:
            ; if century is 2000 load into CNP_CENTURY, and 1 into AL 
            MOV WORD PTR [CNP_CENTURY], 2000D 
            MOV AL, 1
            RET
            
        ComputeBirthCentury ENDP 

;******************************************************************************
;  Procedure : ComputeGender
;  Purpose   : Determine gender from CNP first digit
;  Entry     : SI points to BUFFER+2
;  Exit      : SEX=1 if male, 0 if female
;  Preserves : CX, DX, Stack, DI, SI 
;  Modifies  : AL, AH, BL, SEX
;******************************************************************************
        ComputeGender PROC 
 
            MOV AH, 0                   ; clear AH 
            MOV AL, [SI]                ; load into AL the first digit of BUFFER+2
            SUB AL, '0'                 ; convert from char into numeric value 
            MOV BL, 2                   ; load 2 into BL 
            DIV BL                      ; AH:AL=AL/BL, AH contains remainder 
            CMP AH, 1                   ; compare AH with 1, with AH equals 1, then digit is uneven 
            JE is_male                  ; if digit is uneven, sex is male 
            MOV [SEX], 0                ; else sex is female, load 0 to signal this 
            RET

        is_male: 

            MOV [SEX], 1                ; if sex is male, load 1 
            RET

        ComputeGender ENDP

;******************************************************************************
;  Procedure : ComputeYear
;  Purpose   : Assemble full birth year from CNP
;  Entry     : SI -> BUFFER+2
;  Exit      : CNP_YEAR = full 16-bit year
;  Preserves : CX, DX, SI, DI, Stack 
;  Modifies  : AX, BX, DX, CNP_YEAR
;******************************************************************************
        ComputeYear PROC 

            MOV AH, 0                   ; clear AH 
            MOV AL, [SI+1]              ; load into AL the 2nd digit of the CNP 
            SUB AL, '0'                 ; transform from character into true numeric value 
            MOV BL, 10                  ; load into BL the value 10 
            MUL BL                      ; multiply AL with 10 
            MOV DL, [SI+2]              ; load into DL the 3rd digit of the CNP 
            SUB DL, '0'                 ; transform DL into numeric value 
            ADD AL, DL                  ; add DL to AL so last 2 digits of the year are computed 
            ADD AX, [CNP_CENTURY]       ; add to AX the century so full year is computed 
            MOV [CNP_YEAR], AX          ; save computed year to CNP_YEAR 
            RET

        ComputeYear ENDP

;******************************************************************************
;  Procedure : CheckIfLeapYear
;  Purpose   : Set IS_LEAP_YEAR flag based on CNP_YEAR
;  Entry     : CNP_YEAR contains the computed year 
;  Exit      : IS_LEAP_YEAR=1 if leap year, 0 otherwise
;  Preserves : CX, DI, Stack 
;  Modifies  : AX, BX, DX, IS_LEAP_YEAR
;  Notes     : Implements Gregorian leap rules 
;               if      (year % 400 == 0) is_leap = true;
;               else if (year % 100 == 0) is_leap = false;
;               else if (year % 4   == 0) is_leap = true;
;               else                      is_leap = false;
;               https://www.scaler.com/topics/leap-year-program-in-c
;******************************************************************************
        CheckIfLeapYear PROC 

            MOV AX, [CNP_YEAR]          ; load the year into AX 
            MOV BX, 400                 ; load 400 into BX 
            XOR DX, DX                  ; clear DX 
            DIV BX                      ; DX:AX=AX/BX, DX contains the remainder 
            CMP DX, 0                   ; if DX is 0, year is leap 
            JE is_leap

            MOV AX, [CNP_YEAR]          ; load year into AX again 
            MOV BX, 100                 ; load 100 into BX 
            XOR DX, DX                  ; clear DX 
            DIV BX                      ; DX:AX=AX/BX, DX contains the remainder 
            CMP DX, 0                   ; if DX is 0, year is not leap 
            JE not_leap 
            
            MOV AX, [CNP_YEAR]          ; load year into AX again 
            MOV BX, 4                   ; load 4 into BX 
            XOR DX, DX                  ; clear DX 
            DIV BX                      ; DX:AX=AX/BX, DX contains the remainder 
            CMP DX, 0                   ; if DX is 0, year is leap 
            JNE not_leap 

        is_leap: 

            LEA SI, IS_LEAP_YEAR        ; point SI to location of memory of IS_LEAP_YEAR 
            MOV BYTE PTR [SI], 1        ; load into IS_LEAP_YEAR value 1 if it is leap year 
            RET 
        
        not_leap: 

            LEA SI, IS_LEAP_YEAR        ; point SI to location of memory of IS_LEAP_YEAR 
            MOV BYTE PTR [SI],0         ; load into IS_LEAP_YEAR value 0 if it is not a leap year 
            RET

        CheckIfLeapYear ENDP

;******************************************************************************
;  Procedure : ComputeMonth
;  Purpose   : Extract birth month from CNP
;  Entry     : BUFFER+2 contains the read buffer 
;  Exit      : CNP_MONTH set
;  Preserves : CX, DI, Stack 
;  Modifies  : AX, BX, SI 
;******************************************************************************
        ComputeMonth PROC 

            LEA SI, BUFFER+2            ; point SI to the start of BUFFER+2 
            MOV AL, [SI+3]              ; load into AL the 4th digit of the CNP 
            SUB AL, '0'                 ; turn AL into numeric value 
            MOV AH, 0                   ; clear AH 
            MOV BL, 10                  ; load into BL the value 10 
            MUL BL                      ; multiply AL with BL 
            MOV DL, [SI+4]              ; load into DL the 5th digit of the CNP 
            SUB DL, '0'                 ; turn DL into numeric value 
            ADD AL, DL                  ; add the 4th and 5th digits 
            MOV [CNP_MONTH], AL         ; save the computed value into CNP_MONTH 
            RET

        ComputeMonth ENDP 

;******************************************************************************
;  Procedure : ComputeDay
;  Purpose   : Extract birth day from CNP
;  Entry     : BUFFER+2 contains the read buffer
;  Exit      : CNP_DAY set
;  Preserves : CX, DI, Stack 
;  Modifies  : AX, BX, DX, SI, CNP_DAY
;******************************************************************************
        ComputeDay PROC 
            
            LEA SI, BUFFER+2            ; point SI to the start of BUFFER+2 
            MOV BL, 10                  ; load into BL the value 10 
            MOV AL, [SI+5]              ; load the 6th digit into AL 
            SUB AL, '0'                 ; turn AL into a numeric value 
            MUL BL                      ; multiply AL with 10 
            MOV DL, [SI+6]              ; load the 7th digit into DL 
            SUB DL, '0'                 ; turn AL into a numeric value 
            ADD AL, DL                  ; add the 6th and the 7th digit 
            MOV [CNP_DAY], AL           ; save the computed value into CNP_DAY 
            RET     

        ComputeDay ENDP

;******************************************************************************
;  Procedure : ValidateCounty
;  Purpose   : Check Romanian county code validity
;  Entry     : BUFFER+2 contains the read buffer 
;  Exit      : AL=1 if valid, AL=0 if invalid
;  Preserves : CX, DX, DI, Stack 
;  Modifies  : AX, BX, SI
;******************************************************************************
        ValidateCounty PROC 

            LEA SI, BUFFER+2            ; point SI to the start of BUFFER+2 
            MOV AL, [SI+7]              ; load into AL the 8th digit of the CNP buffer 
            SUB AL, '0'                 ; turn AL into a numeric value 
            MOV BL, 10                  ; load into BL the value 10 
            MUL BL                      ; multiply AL with 10 
            MOV DL, [SI+8]              ; load into DL the 9th digit of the CNP buffer 
            SUB DL, '0'                 ; turn DL into a numeric value 
            ADD AL, DL                  ; add the 8th and 9th digits together 

            CMP AL, 1                   ; compare the computed county with 1 
            JB bad_county               ; if AL is below 1, it is invalid 
            CMP AL, 48                  ; if AL is above 48, check edge cases 
            JA check_fifties            
            JMP ok_county               ; else, it is ok 

        check_fifties: 

            CMP AL, 51                  
            JE ok_county
            CMP AL, 52 
            JE ok_county 
            CMP AL, 70 
            JE ok_county                ; if AL is not 51, 52 or 70, the conty is invalid 
            JMP bad_county

        ok_county:

            MOV AL, 1                   ; if all tests are passed, load into AL the value 1 
            RET

        bad_county:

            MOV AL, 0                   ; if one of the tests failed, load 0 into AL 
            RET

        ValidateCounty ENDP 

;******************************************************************************
;  Procedure : CalculateWeightedSum
;  Purpose   : Sum product of first 12 digits and weights
;  Entry     : BUFFER+2 contains the read characters 
;  Exit      : DX holds weighted sum
;  Preserves : Stack 
;  Modifies  : AX, BX, CX, DX, SI, DI 
;******************************************************************************
        CalculateWeightedSum PROC 

            XOR AX, AX                  ; clear AX, BX and DX
            XOR BX, BX 
            XOR DX, DX
            LEA SI, BUFFER+2            ; point SI to the start of BUFFER+2 
            MOV CX, 12                  ; load 12 into CX (the CNP should contain 12 digits) 
            LEA DI, CHECK_WEIGHTS       ; point DI to the start of CHECK_WEIGHTS 

        sum_loop: 

            MOV AL, [SI]                ; load digit into AL 
            SUB AL, '0'                 ; turn value in AL into numeric value 
            MOV BL, [DI]                ; load weight value into BL 
            MUL BL                      ; multiply AL with BL 
            ADD DX, AX                  ; add into DX the value of AX 
            INC SI                      ; point SI to the next digit 
            INC DI                      ; point DI to the next weight 
            LOOP sum_loop               ; loop again until CX is 0 
            RET

        CalculateWeightedSum ENDP 

;******************************************************************************
;  Procedure : CalculateCheckDigit
;  Purpose   : Compute and verify check digit of CNP
;  Entry     : DX from weighted sum, SI points to BUFFER+2
;  Exit      : AL=1 if correct, AL=0 if invalid
;  Preserves : CX, DX, SI, DI, Stack
;  Modifies  : AX, BX 
;******************************************************************************
        CalculateCheckDigit PROC 

            MOV BL, 0BH                 ; load 11 into BL 
            MOV AX, DX                  ; load the weighted sum into AX 
            DIV BL                      ; AH:AL=AL/BL 
            CMP AH, 0AH                 ; compare the remainder with 10 
            JNE check_control           ; if AL equals 10 check the control digit 
            MOV AH, 1                   ; else load 1 into AH before checking the control digit 
        
        check_control: 

            LEA SI, BUFFER+2            ; point SI to the start of BUFFER+2 
            MOV DL, [SI+12]             ; load the 13th digit into DL 
            SUB DL, '0'                 ; turn DL into numeric value 
            CMP AH, DL                  ; compare the check digit and the computed check digit 
            JNE bad_check_digit         ; if they aren't equal, the check digit is bad 
            MOV AL, 1                   ; if they are equal, load 1 into AL and return 
            RET 

        bad_check_digit: 
            
            MOV AL, 0                   ; if the check digits don't match, load 0 into AL and return
            RET

        CalculateCheckDigit ENDP

CODE ENDS 
END
