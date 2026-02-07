; Name: Vulcu Radu-Alexandru 
; Group: 30413

INCLUDE macros.asm

EXTRN BUFFER:                   BYTE
EXTRN OUTPUT_FILE_HANDLE:       WORD
EXTRN INPUT_FILE_HANDLE:        WORD
EXTRN DCNT:                     WORD
EXTRN DIGIT_BUFFER:             BYTE
EXTRN WRITE_V:                  BYTE
EXTRN WRITE_N:                  BYTE
EXTRN NEWLINE:                  BYTE
EXTRN MES_EOF_INVALID:          BYTE
EXTRN CURRENT_STATUS:           BYTE
EXTRN INVALID_COUNT:            BYTE

EXTRN Validate: NEAR 
EXTRN UpdateCounter: NEAR 
EXTRN CleanStatus: NEAR


CODE SEGMENT PARA PUBLIC 'CODE' USE16 

    ASSUME CS: CODE 

        PUBLIC ProcessFile

;******************************************************************************
;  Procedure : ProcessFile
;  Purpose   : Read input file line-by-line, validate, update counters, write 
;               output
;  Entry     : INPUT_FILE_HANDLE, OUTPUT_FILE_HANDLE open
;  Exit      : Files closed, EOF summary appended
;  Preserves : AX, BX, CX, DX
;  Modifies  : BUFFER, count and status variables
;  Notes     : Loop until EOF or read error
;******************************************************************************
        ProcessFile PROC 
    
        read_line_loop: 

            MOV AH, 3FH                 ; AH=3FH DOS function: read from file 
            MOV CX, 14                  ; read maximum 14 bytes (13 bytes data + 1 newline) 
            MOV BX, INPUT_FILE_HANDLE   ; file handle for input 
            LEA DX, BUFFER+2            ; load into DX the address of BUFFER+2 
            INT 21H                     ; DOS interrupt 
            JC read_error               ; if CF is set, jump to error handling 
            CMP AX, 0                   ; AX = the number of bytes read, if AX = 0, eof is reached 
            JE eof_reached
            
            DEC AL                      ; AL = actual bytes read, decrement to get rid of newline 
            MOV [BUFFER+1], AL          ; load the value of actual bytes read into BUFFER+1 
            CALL Validate               ; call the Validate procedure, returns AL=1 if valid, 0 if 
                                        ; otherwise 
            MOV [CURRENT_STATUS], AL    ; move into CURRENT_STATUS the value of AL 
            
            CALL UpdateCounter          ; increment the appropriate counters 
            CALL WriteToFile            ; write the original record + " V"/" N"+newline for each line 
            CALL CleanStatus            ; resets per-record fields 

            JMP read_line_loop          ; back to read the next record, until eof is reached

        eof_reached: 

            CALL AppendToEOF            ; write the summary of invalid count 
            ; close the input and the output files 
            CLOSE_FILE INPUT_FILE_HANDLE
            CLOSE_FILE OUTPUT_FILE_HANDLE
            
            RET

        read_error: 
            ;if read error is encountered, exit to DOS with exit code 1 
            MOV AH, 4CH 
            MOV AL, 01H 
            INT 21H 

            RET
        
        ProcessFile ENDP

;******************************************************************************
;  Procedure : WriteToFile
;  Purpose   : Write a record plus its " V/ N" marker and newline to the 
;               output file 
;  Entry     : BUFFER+1, BUFFER+2 contains read input, CURRENT_STATUS is set 
;               OUTPUT_FILE_HANDLE is set
;  Exit      : Files closed, EOF summary appended
;  Preserves : DI, SI, Stack
;  Modifies  : BUFFER, count and status variables, AX, BX, CX, DX
;  Notes     : Loop until EOF or read error, on read error, simply returns
;******************************************************************************

        WriteToFile PROC 

            MOV AH, 40H                 ; DOS write-file function 
            MOV BX, OUTPUT_FILE_HANDLE  ; handle of the open output file 
            XOR CX, CX                  ; clean CX 
            MOV CL, [BUFFER+1]          ; number of data bytes to write 
            LEA DX, BUFFER+2            ; DX points to the address of BUFFER+2 
            INT 21H                     ; interrupt to write 
            JC write_error              ; if CF is set, jump to error return 

            MOV AL, [CURRENT_STATUS]    ; load into AL the current status 
            CMP AL, 1                   
            JE append_v                 ; if valid, go to append " V" 
            JMP append_n                ; if invalid, go to append " N" 

        append_v: 

            MOV AH, 40H                 
            MOV BX, OUTPUT_FILE_HANDLE
            XOR CX, CX
            MOV CL, 2                   ; two characters to write: " V" 
            LEA DX, WRITE_V             ; point DX to the WRITE_V memory constant 
            INT 21H
            JC write_error              ; if CF is set, jump to error return 
            JMP done_append             ; skip appending " N" 
        
        append_n: 

            MOV AH, 40H 
            MOV BX, OUTPUT_FILE_HANDLE
            XOR CX, CX
            MOV CL, 2                   ; two characters to write: " N" 
            LEA DX, WRITE_N             ; point DX to the WRITE_N memory constant 
            INT 21H
            JC write_error
            JMP done_append             

        done_append: 

            MOV AH, 40H 
            MOV BX, OUTPUT_FILE_HANDLE
            XOR CX, CX
            MOV CL, 2                   ; two characters to write: "CR+LF" 
            LEA DX, NEWLINE             ; point DX to the NEWLINE memory constant
            INT 21H
            JC write_error

        write_error: 

            RET

        WriteToFile ENDP 

;******************************************************************************
;  Procedure : AppendToEOF
;  Purpose   : Append summary of counts at the end of the output file
;  Entry     : Counter variables contain the records
;  Exit      : Summary lines written to output file
;  Preserves : None of the registers
;  Modifies  : CX, DX, SI, DI, AX, BX
;  Notes     : Uses WriteMessage and AppendNumber for I/O 
;******************************************************************************        
        AppendToEOF PROC 
            
            XOR CX, CX 
            MOV CX, 7                   ; copy into CX the nr 7 since 7 summary lines need appending
            LEA SI, MES_EOF_INVALID     ; load into SI the memory address of the first message
            LEA DI, INVALID_COUNT       ; load into DI the memory address of the first counter

        appending_loop:

            PUSH CX                     ; push the value of CX to the stack to save the current
            MOV DX, SI                  ; position of the loop 
            MOV CL, 21                  ; copy into DX the address of the message and load into 
            CALL WriteMessage           ; CX 21 so WriteMessages writes 21 characters to the file
                                        ; (21 charactes so all messages are padded)
            ADD SI, 21                  ; add 21 to SI after message is printed so SI points to the 
                                        ; next message
            MOV BX, 10                  ; prepare for processing the digits of each counter variable
            XOR CX, CX                  ; reset CX, copy into BX the value 10 and into AX the value 
            MOV AX, [DI]                ; DI points to 

        break_down_number: 

            CMP AX, 0                   ; if the counter variable is 0, exit the loop
            JBE print_digits
            
            XOR DX, DX                  ; clear DX
            DIV BX                      ; DX:AX=AX/BX, DX holds the remainder
            PUSH DX                     ; push the digit to the stack 
            INC CX                      ; increment CX, keeping count of the number of digits
            JMP break_down_number       ; loop again unitl AX is 0

        print_digits: 
        
            CMP CX, 0                   ; if the number is 0 (no digits were registered), print zero
            JE print_zero
            
            MOV [DCNT], CX              ; save the digit count 

            POP DX                      ; pop the last digit from the stack
            ADD DX, '0'                 ; transform into char
            MOV [DIGIT_BUFFER], DL      ; copy into an auxiliary variable the char

            CALL AppendNumber           ; append the digit to the file 
            
            MOV CX, [DCNT]              ; copy into CX the digit count (AppendNumber modifies CX) 
            LOOP print_digits           ; jump back to print_digits label until all digits 
            JMP done_print              ; appended 

        print_zero:                     ; if the counter variable is 0 then print zero and go further
            
            MOV [DIGIT_BUFFER], '0' 
            CALL AppendNumber

        done_print:
            
            ADD DI, 2                   ; if the counter variable is processed, move to the memory 
                                        ; location of the next one 
            POP CX                      ; pop the current position in the loop back to CX
            LOOP appending_loop         ; loop again until all 7 summaries are appended

            RET

        AppendToEOF ENDP 

;******************************************************************************
;  Procedure : WriteMessage
;  Purpose   : Write a string of length CX from DS:DX to output file
;  Entry     : DX=OFFSET of message, CL = Length of message (bytes)
;  Exit      : Writes data or sets carry on error
;  Preserves : All memory, DI, SI, Stack 
;  Modifies  : AX, BX, CX, DX, CF
;****************************************************************************** 
        WriteMessage PROC

            MOV AH, 40H                 ; AH=40H DOS function: Write to File
            MOV BX, OUTPUT_FILE_HANDLE  ; BX=output file handle 
            XOR CH, CH                  ; clear high part of CX 
            INT 21H                     ; intrerrupt program 
            RET

        WriteMessage ENDP

;******************************************************************************
;  Procedure : AppendNumber
;  Purpose   : Write single digit in DIGIT_BUFFER to output file
;  Entry     : DIGIT_BUFFER contains the char that should be printed
;  Exit      : Digit written or error flagged by setting carry
;  Preserves : All memory, DI, SI, Stack
;  Modifies  : AX, BX, CX, DX, CF 
;******************************************************************************
        AppendNumber PROC 
        
            MOV AH, 40H                 ; AH=40H DOS function: Write to File 
            MOV BX, OUTPUT_FILE_HANDLE  ; BX=output file handle 
            XOR CX, CX                  ; clear CX 
            MOV CL, 1                   ; CX=1=write 1 byte
            LEA DX, DIGIT_BUFFER        ; DX=offset of DIGIT_BUFFER
            INT 21H                     ; intrerrupt program
            RET

        AppendNumber ENDP 

CODE ENDS 
END
