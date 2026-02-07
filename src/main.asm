; Name: Vulcu Radu-Alexandru 
; Group: 30413

; Note: I did this project on a Linux machine which uses UNIX filetypes, which treat the end of 
; line as one character (0AH), the program doesn't address the 0DH character found on Windows. 

DATA SEGMENT PARA PUBLIC 'DATA' USE16 
;— Equates ————————————————————————————————————————————————————————————————————————————————————————

    MAXLEN                  EQU 255
    MAXSIZE                 EQU 15

;— Buffers and File Names——————————————————————————————————————————————————————————————————————————
; Buffers for user input 
    BUFFER                  DB MAXSIZE                      ; maximum characters
                            DB ?                            ; will receive actual read length
                            DB MAXSIZE DUP(?)
    INPUT_FILE_NAME         DB MAXLEN
                            DB ?
                            DB MAXLEN DUP(?) 
    OUTPUT_FILE_NAME        DB "pout.txt", 0

;— CNP parsing variables ———————————————————————————————————————————————————————————————————————————
; Variables to keep track of information about the cnp entry being processed
    SEX                     DB 0 
    AGE                     DB 0 
    CNP_CENTURY             DW 0
    CNP_YEAR                DW 0
    CNP_MONTH               DB 0
    CNP_DAY                 DB 0
    IS_LEAP_YEAR            DB 0

;— System date (filled via GET_TIME) ———————————————————————————————————————————————————————————————

    SYS_YEAR                DW 0
    SYS_MONTH               DB 0 
    SYS_DAY                 DB 0

;— Static lookup tables —————————————————————————————————————————————————————————————————————————————
; Lookup for values used thorughout the program 
    CHECK_WEIGHTS           DB 2, 7, 9, 1, 4, 6, 3, 5, 8, 2, 7, 9
    MONTH_LENGTHS           DB 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31

;— Status & temp number buffer ——————————————————————————————————————————————————————————————————————
; Auxiliary memory 
    CURRENT_STATUS          DB 0 
    DCNT                    DW 0
    DIGIT_BUFFER            DB 0

;— Interactive/Batch prompts & errors ————————————————————————————————————————————————————————————————
; Prompts and messages provided to the user throughout the program or used in file processing
    PROMPT_MENU             DB  0DH, 0AH, "CHOOSE THE PROCESSING TYPE:"
                            DB  0DH, 0AH, "1 - INTERACTIVE MODE"
                            DB  0DH, 0AH, "2 - BATCH MODE"
                            DB  0DH, 0AH, "ANYTHING ELSE FOR EXIT $"
    PROMPT_INTERACTIVE      DB 0DH, 0AH, "INTERACTIVE MODE - INPUT A 13 DIGIT CNP ('q' to exit): $"
    PROMPT_BATCH            DB 0DH, 0AH, "BATCH MODE - PRESS 'q' TO EXIT, ANYTHING ELSE TO CONTINUE $"
    PROMPT_INPUT_FILE       DB 0DH, 0AH, "INPUT FILE NAME: $"
    PROMPT_OUTPUT_FILE      DB 0DH, 0AH, "OUTPUT FILE NAME: $"

    MES_INT_VALID           DB 0DH, 0AH, "THE INTRODUCED CNP IS VALID $"
    MES_INT_INVALID         DB 0DH, 0AH, "THE INTRODUCED CNP IS INVALID $"
    MES_SUCC_BATCH          DB 0DH, 0AH, "BATCH PROCESSED, CHECK OUTPUT FILE $"
    MES_CONT                DB 0DH, 0AH, "PRESS ANYTHING TO CONTINUE $"

    ERR_INOPEN              DB 0DH, 0AH, "ERROR: FAILED TO OPEN INPUT FILE $" 
    ERR_OUTOPEN             DB 0DH, 0AH, "ERROR: FAILED TO OPEN OUTPUT FILE $"
    ERR_RENAME              DB 0DH, 0AH, "ERROR: FAILED OUTPUT FILE RENAME $"
    ERR_DEL                 DB 0DH, 0AH, "ERROR: FAILED INPUT FILE DELETION $"

    MES_INOPEN_SUC          DB 0DH, 0AH, "Input File openned successfully $"
    MES_OUTOPEN_SUC         DB 0DH, 0AH, "Output File openned successfully $"

    MES_EOF_INVALID         DB 0DH, 0AH, "INVALID:           "
    MES_EOF_VALID           DB 0DH, 0AH, "VALID:             "
    MES_EOF_MALE            DB 0DH, 0AH, "MALE:              "
    MES_EOF_FEMALE          DB 0DH, 0AH, "FEMALE:            "
    MES_EOF_UNDER_18        DB 0DH, 0AH, "UNDER 18:          "
    MES_EOF_BET18_65        DB 0DH, 0AH, "BETWEEN 18 AND 65: "
    MES_EOF_OVER_65         DB 0DH, 0AH, "OVER 65:           "

    WRITE_V                 DB " V"
    WRITE_N                 DB " N"
    NEWLINE                 DB 0DH, 0AH, '$'

;— Counters ——————————————————————————————————————————————————————————————————————————————————————————
; for keeping count of the stats that have to be displayed at the end of the file
    INVALID_COUNT           DW 0 
    VALID_COUNT             DW 0
    MALE_COUNT              DW 0 
    FEMALE_COUNT            DW 0 
    UNDER_18_COUNT          DW 0 
    BETWEEN_18AND65_COUNT   DW 0
    OVER65_COUNT            DW 0

;— File handles (shared with macros.asm)——————————————————————————————————————————————————————————————
; the file handles used by the DOS functions to interract with files
    INPUT_FILE_HANDLE       DW ?
    OUTPUT_FILE_HANDLE      DW ?
    
DATA ENDS 

;— External/public symbols ———————————————————————————————————————————————————————————————————————————
; symbols used in the procedure library

PUBLIC SYS_YEAR, SYS_MONTH, SYS_DAY
PUBLIC CNP_CENTURY, CNP_YEAR, CNP_MONTH, CNP_DAY
PUBLIC SEX, AGE, IS_LEAP_YEAR, CURRENT_STATUS
PUBLIC WRITE_V, WRITE_N, NEWLINE
PUBLIC INVALID_COUNT, VALID_COUNT, MALE_COUNT, FEMALE_COUNT, UNDER_18_COUNT 
PUBLIC BETWEEN_18AND65_COUNT, OVER65_COUNT
PUBLIC DCNT, DIGIT_BUFFER
PUBLIC MONTH_LENGTHS, CHECK_WEIGHTS
PUBLIC MES_EOF_INVALID
PUBLIC OUTPUT_FILE_HANDLE
PUBLIC INPUT_FILE_HANDLE
PUBLIC MAXSIZE
PUBLIC PROMPT_MENU
PUBLIC BUFFER

INCLUDE macros.asm                          ;include the macro module

EXTRN SelectMode:NEAR                       ;procedures called from main
EXTRN Validate:NEAR
EXTRN InitCounters:NEAR
EXTRN ProcessFile:NEAR

STCK SEGMENT STACK 'STACK' USE16            ; stack segment
    DB 64 DUP(?)
    stack_top LABEL WORD 
STCK ENDS

CODE SEGMENT PARA PUBLIC 'CODE' USE16

    MAIN PROC FAR

        ASSUME DS:DATA, CS:CODE, SS:STCK
        
        MOV AX, STCK                        ; initialize the stack segment
        MOV SS, AX 
        MOV SP, OFFSET stack_top 

        PUSH DS                             ; initialize the data segment
        XOR AX, AX 
        PUSH AX 
        MOV AX, DATA
        MOV DS, AX
        MOV ES, AX

    start:                                  ; start of the program
        
        CLEAR_SCREEN                        ; clear the DOS shell screen for a TUI type program

        CALL SelectMode                     ; call the SelectMode procedure which prompts the user to introduce 
        CMP AL, '1'                         ; which mode is being used: '1' - interactive, '2'- batch
        JE interactive_mode 
        CMP AL, '2' 
        JNE exit_program                    ; if user introduces char different than '1' and '2', program exits
        JMP batch_mode
    
    exit_program:
    
        CLEAR_SCREEN
        MOV AH, 4CH                         ; return to DOS
        INT 21H 
        
    interactive_mode:
        
        CLEAR_SCREEN                        ; when interactive mode is entered, screen clears

        PUTS PROMPT_INTERACTIVE             ; program prompts user to introduce a cnp for validation, 'q' for exit
        READ_LINE BUFFER                    ; program reads user input

        LEA DI, BUFFER+2                    ; load into DI the start of the read buffer
        CMP BYTE PTR [DI], 'q'              ; compare the first digit with 'q'
        JE start                            ; if equal jump back to menu

        CALL Validate                       ; else call the Validate procedure to process the read cnp
        CMP AL, 0                           ; if the procedure returns 0 in AL then program prints invalid message
        JE print_invalid 
        
        PUTS MES_INT_VALID                  ; else prints valid message
        JMP interactive_loop                ; jump to interactive_loop label
        
    print_invalid: 

        PUTS MES_INT_INVALID
    
    interactive_loop: 

        PUTS MES_CONT                       ; prompts the user to press a key to continue, then reads it and loops back
        GETC                                ; to the interactive mode procedure
        JMP interactive_mode
        
    batch_mode:                             ; batch mode selected

        CLEAR_SCREEN                        ; clears screen after mode is selected

        PUTS PROMPT_BATCH                   ; prompts the user to press a key to continue, 'q' to go back to menu
        GETC 
        CMP AL, 'q' 
        JNE continue_batch_mode
        JMP start

    continue_batch_mode:                    ; if user didn't press 'q', the program initializes all the counters to 0

        CALL InitCounters

        PUTS PROMPT_INPUT_FILE              ; and prompts the user to input the name of the Input File
        READ_LINE INPUT_FILE_NAME
                                            ; after the file name is read, the program opens it in read mode using a macro 
        OPEN_FILE INPUT_FILE_NAME, 0, INPUT_FILE_HANDLE, ERR_INOPEN
        CREATE_FILE OUTPUT_FILE_NAME, 0, OUTPUT_FILE_HANDLE, ERR_OUTOPEN
                                            ; and creates an output file with the name "pout.txt" that will contain the output
        CALL ProcessFile                    ; if these processes succeed ProcessFile procedure is called 
        
        XOR CX, CX                          ; after the output file is written, the program replaces the last byte of the INPUT_FILE_NAME
        MOV CL, [INPUT_FILE_NAME+1]         ; buffer from '$' to the zero byte 0 so the DOS function to delete file works properly
        LEA DI, INPUT_FILE_NAME+2
        ADD DI, CX 
        MOV BYTE PTR [DI], 0
                                            ; after processing the program deletes the input file specified by the user 
        DELETE_FILE INPUT_FILE_NAME+2, ERR_DEL
                                            ; and renames the output file to the input file name specified by the user, so the output is in the input file
        RENAME_FILE OUTPUT_FILE_NAME, INPUT_FILE_NAME+2, ERR_RENAME

        PUTS MES_SUCC_BATCH                 ; if the program executes this it messages the user that the process succeded 
        PUTS MES_CONT                       ; and it prompts the user to press a key to continue
        GETC 
        JMP batch_mode                      ; before looping back to the start of the batch mode process

        RET

    MAIN ENDP

CODE ENDS
END MAIN
