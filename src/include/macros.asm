; Name: Vulcu Radu-Alexandru 
; Group: 30413

;— Char I/O ————————————————————————————————————————————————————————————————————————————————————————
; GETC: Read single character from standard input (no echo) 
GETC MACRO
    MOV AH, 08H             ; DOS function 08H: read character without echo 
    INT 21H                 ; call DOS interrupt 
ENDM

; PUTC: Write a single character to standard input 
PUTC MACRO CHAR 
    MOV DL, CHAR            ; load character into DL 
    MOV AH, 02H             ; DOS function 02H: write character to stdout 
    INT 21H                 ; call DOS interrupt 
ENDM

;— String I/O ———————————————————————————————————————————————————————————————————————————————————————
; PUTS: Print a $-terminated string
PUTS MACRO STRING
    LEA DX, STRING          ; point DX to the offset of the string 
    MOV AH, 09H             ; DOS function 09H: display string until '$'
    INT 21H                 ; call DOS interrupt 
    PUTC 0DH                ; print CR 
    PUTC 0AH                ; print LF 
ENDM

; READ_LINE: Read a line of text into a buffer, then append a '$' terminator 
READ_LINE MACRO BUFFER
    LEA DX, BUFFER          ; point DX to the offset of the string 
    MOV AH, 0AH             ; DOS function 0AH: buffered input
    INT 21H                 ; call DOS interrupt 

    XOR CX, CX              ; clear CX        
    MOV CL, [BUFFER+1]      ; load into CL the value of bytes read 
    LEA DI, BUFFER+2        ; point DI to the start of the read input
    ADD DI, CX              ; point DI to the end of the buffer 
    MOV BYTE PTR [DI], '$'  ; load into the memory location of the end of the buffer the char '$'
ENDM

;— File I/O —————————————————————————————————————————————————————————————————————————————————————————
; CREATE_FILE: Create a new file
CREATE_FILE MACRO FILE_NAME, ATTRIBUTES, HANDLE, ERR_MES 
    LOCAL no_error          
    LEA DX, FILE_NAME       ; DX point to FILE_NAME
    MOV CX, ATTRIBUTES      ; loads into CX the file attributes
    MOV AH, 3CH             ; DOS function 3CH: create file 
    XOR AL, AL              ; clear AL 
    INT 21H                 ; call DOS interrupt
    JNC no_error            ; if CF is clear, success
    PUTS ERR_MES            ; else, print ERR_MES
    JMP start               ; then, jump to start(abort)
no_error: 
    MOV [HANDLE], AX        ; save returned file handle
ENDM 

; OPEN_FILE: Open an existing file 
OPEN_FILE MACRO FILE_NAME, MODE, HANDLE, ERR_MES
    LOCAL no_error
    LEA DX, FILE_NAME+2     ; DX points to the start of the char buffer 
    MOV AL, MODE            ; AL = mode
    MOV AH, 3DH             ; DOS function 3DH: open file
    INT 21H                 ; call DOS interrupt
    JNC no_error            
    PUTS ERR_MES
    JMP start
no_error: 
    MOV [HANDLE], AX        ; save the returned file handle
ENDM

; CLOSE_FILE: Close an open file handle
CLOSE_FILE MACRO HANDLE
    MOV BX, [HANDLE]        ; BX = file handle 
    MOV AH, 3EH             ; DOS function 3EH: close file
    INT 21H
ENDM

; READ_FILE: Read up to COUNT bytes from file into BUFFEr 
READ_FILE MACRO HANDLE, BUFFER, COUNT, BYTES_READ
    LOCAL read_err, done
    MOV BX, HANDLE          
    MOV CX, COUNT           ; CX = byte count 
    LEA DX, BUFFER          ; point DX to the buffer
    MOV AH, 3FH             ; DOS function 3FH: read file
    INT 21H
    JC read_err
    MOV WORD PTR [BYTES_READ], AX   ; save number of byte actually read
    JMP done
read_err: 
    RET

ENDM

; WRITE_FILE: Write COUNT bytes from BUFFER to file HANDLE
WRITE_FILE MACRO HANDLE, BUFFER, COUNT
    LOCAL write_err, done
    MOV BX, HANDLE          
    MOV CX, COUNT
    LEA DX, BUFFER
    MOV AH, 40H             ; DOS function 40H: write file 
    INT 21H
    JC write_err
    JMP done 
write_err: 
    RET
done:
ENDM

; RENAME_FILE: Rename(move) a file
RENAME_FILE MACRO OLD_NAME, NEW_NAME, ERR_MES 
    LOCAL ok 
    
    LEA DX, OLD_NAME        ; DS:DX points to the old name 
    LEA DI, NEW_NAME        ; ES:DI points to the new name
    MOV CL, 0               ; file type (0) 
    MOV AH, 56H             ; DOS function 56H: rename file
    INT 21H                 
    JNC ok 

    PUTS ERR_MES            ; if CF is set, print the error message
    JMP start               ; abort
ok: 
ENDM 

; DELETE_FILE: Delete a file
DELETE_FILE MACRO FILE_NAME, ERR_MES
    LOCAL ok 
    LEA DX, FILE_NAME 
    MOV AH, 41H             ; DOS function 41H: delete file
    INT 21H 
    JNC ok                  
    PUTS ERR_MES            ; if CF is set, print the error message
    JMP start 
ok: 
ENDM

;— Time —————————————————————————————————————————————————————————————————————————————————————————————
; GET_TIME: Get current system date
GET_TIME MACRO DAY, MONTH, YEAR
    MOV AH, 2AH             ; DOS function 2AH: get date
    INT 21H 
    MOV [DAY], DL           ; DL = day of month
    MOV [MONTH], DH         ; DH = month 
    MOV [YEAR], CX          ; CX = year
ENDM  

;— Auxiliary ————————————————————————————————————————————————————————————————————————————————————————

CLEAR_SCREEN MACRO 
    MOV AH, 00H             ; BIOS function 00h: set video mode
    MOV AL, 03H             ; mode 3 = 80x25 text
    INT 10H                 ; call BIOS function
ENDM
