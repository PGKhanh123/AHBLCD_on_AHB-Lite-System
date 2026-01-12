;------------------------------------------------------------------------------------------------------
; LCD ONLY
; Line 1: HELLO WORLD
; Line 2: NHOM 8
;------------------------------------------------------------------------------------------------------

                PRESERVE8
                THUMB

;-------------------------------------------------------
; VECTOR TABLE
;-------------------------------------------------------
        AREA    RESET, DATA, READONLY
        EXPORT  __Vectors

__Vectors
        DCD     0x00003FFC
        DCD     Reset_Handler
        DCD     0,0,0,0,0,0,0,0,0,0,0,0,0,0

;-------------------------------------------------------
; LCD ADDRESS MAP (base 0x58000000)
;-------------------------------------------------------

LCD_CMD_ADDR       EQU 0x58000000
LCD_DATA_ADDR      EQU 0x58000004
LCD_STATUS_ADDR    EQU 0x58000008
;-------------------------------------------------------
; CODE SECTION
;-------------------------------------------------------
        AREA    |.text|, CODE, READONLY

;-------------------------------------------------------
; Reset Handler
;-------------------------------------------------------
Reset_Handler PROC
        EXPORT Reset_Handler

        BL  LCD_Init

        ;-------------------------
        ; Line 1: HELLO WORLD
        ;-------------------------
        MOVS R0, #0x80
        BL   LCD_Cmd

        LDR  R1, =STR_LINE1
PRINT_L1
        LDRB R0, [R1]
        CMP  R0, #0
        BEQ  LINE2
        BL   LCD_Data
        ADDS R1, R1, #1
        B    PRINT_L1

LINE2
        ;-------------------------
        ; Line 2: NHOM 8
        ;-------------------------
        MOVS R0, #0xC0
        BL   LCD_Cmd

        LDR  R1, =STR_LINE2
PRINT_L2
        LDRB R0, [R1]
        CMP  R0, #0
        BEQ  DONE
        BL   LCD_Data
        ADDS R1, R1, #1
        B    PRINT_L2

DONE
        B    DONE        ; d?ng yên

        ENDP

;-------------------------------------------------------
; LCD ROUTINES
;-------------------------------------------------------

LCD_Init PROC
        PUSH {LR}

        BL  Delay_Long

        MOVS R0, #0x33
        BL   LCD_Cmd
        MOVS R0, #0x32
        BL   LCD_Cmd

        MOVS R0, #0x28
        BL   LCD_Cmd

        MOVS R0, #0x08
        BL   LCD_Cmd

        MOVS R0, #0x01
        BL   LCD_Cmd
        BL   Delay_Long

        MOVS R0, #0x06
        BL   LCD_Cmd

        MOVS R0, #0x0C
        BL   LCD_Cmd

        POP {PC}
        ENDP

LCD_Cmd PROC
        PUSH {R1, LR}
        BL   Wait_Busy
        LDR  R1, =0x58000000
        STR  R0, [R1]
        POP  {R1, PC}
        ENDP

LCD_Data PROC
        PUSH {R1, LR}
        BL   Wait_Busy
        LDR  R1, =0x58000004
        STR  R0, [R1]
        POP  {R1, PC}
        ENDP

Wait_Busy PROC
        PUSH {R0, R1, LR}
        LDR  R1, =0x58000008
WB_LOOP
        LDR  R0, [R1]
        MOVS R2, #1
        ANDS R0, R0, R2
        BNE  WB_LOOP
        BL   Delay_Short
        POP  {R0, R1, PC}
        ENDP

;-------------------------------------------------------
; DELAY
;-------------------------------------------------------

Delay_Short PROC
        PUSH {R0}
        LDR  R0, =0x2000
DS_LOOP
        SUBS R0, R0, #1
        BNE  DS_LOOP
        POP  {R0}
        BX   LR
        ENDP

Delay_Long PROC
        PUSH {R0}
        LDR  R0, =0x50000
DL_LOOP
        SUBS R0, R0, #1
        BNE  DL_LOOP
        POP  {R0}
        BX   LR
        ENDP

;-------------------------------------------------------
; STRINGS
;-------------------------------------------------------
        AREA |.rodata|, DATA, READONLY

STR_LINE1
        DCB "HELLO WORLD", 0
STR_LINE2
        DCB "NHOM 8", 0

        ALIGN 4
        END
