;------------------------------------------------------------------------------------------------------
; AHB TIMER + GPIO + LCD
; Display counter 0-9 on LCD
; SW1 -> STOP, SW2 -> RUN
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
; AHB ADDRESS MAP
;-------------------------------------------------------

; TIMER (base 0x52000000)
TIMER_LOAD_ADDR    EQU 0x52000000
TIMER_VALUE_ADDR   EQU 0x52000004
TIMER_CTRL_ADDR    EQU 0x52000008
TIMER_CLR_ADDR     EQU 0x5200000C

; LCD (base 0x58000000)
LCD_CMD_ADDR    EQU 0x58000000
LCD_DATA_ADDR       EQU 0x58000004
LCD_STATUS_ADDR      EQU 0x58000008

; GPIO (base 0x53000000)
GPIO_DATA_ADDR     EQU 0x53000000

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

        MOVS R4, #0          ; counter = 0
        MOVS R5, #1          ; run_flag = 1 (RUN)

MAIN_LOOP
        ;-----------------------------------
        ; Read GPIO buttons
        ;-----------------------------------
        LDR  R0, =GPIO_DATA_ADDR
        LDR  R1, [R0]

        ; SW1 (bit0) -> STOP
        MOVS R2, #1
        ANDS R2, R1
        BEQ  CHECK_RUN
        MOVS R5, #0

CHECK_RUN
        ; SW2 (bit1) -> RUN
        MOVS R2, #2
        ANDS R2, R1
        BEQ  CHECK_STATE
        MOVS R5, #1

CHECK_STATE
        ; If STOP -> stay here
        CMP  R5, #0
        BEQ  MAIN_LOOP

        ;-----------------------------------
        ; Display counter
        ;-----------------------------------
        MOVS R0, #0x80
        BL   LCD_Cmd

        MOV  R0, R4
        ADDS R0, #'0'
        BL   LCD_Data

        ;-----------------------------------
        ; Delay using TIMER
        ;-----------------------------------
        BL   Timer_Start
WAIT_TIMER
        BL   Timer_Wait
        BL   Timer_Clear

        ;-----------------------------------
        ; Increase counter
        ;-----------------------------------
        ADDS R4, R4, #1
        CMP  R4, #10
        BLT  MAIN_LOOP
        MOVS R4, #0
        B    MAIN_LOOP

        ENDP

;-------------------------------------------------------
; TIMER ROUTINES
;-------------------------------------------------------

Timer_Start PROC
        PUSH {R0, R1, LR}

        LDR  R1, =TIMER_LOAD_ADDR
        LDR  R0, =0x00200000
        STR  R0, [R1]

        LDR  R1, =TIMER_CTRL_ADDR
        MOVS R0, #0x07
        STR  R0, [R1]

        POP  {R0, R1, PC}
        ENDP

Timer_Wait PROC
        PUSH {R0, R1, LR}
        LDR  R1, =TIMER_VALUE_ADDR
TW_LOOP
        LDR  R0, [R1]
        CMP  R0, #0
        BNE  TW_LOOP
        POP  {R0, R1, PC}
        ENDP

Timer_Clear PROC
        PUSH {R0, R1, LR}
        LDR  R1, =TIMER_CLR_ADDR
        MOVS R0, #1
        STR  R0, [R1]
        POP  {R0, R1, PC}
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
        LDR  R1, =LCD_CMD_ADDR
        STR  R0, [R1]
        POP  {R1, PC}
        ENDP

LCD_Data PROC
        PUSH {R1, LR}
        BL   Wait_Busy
        LDR  R1, =LCD_DATA_ADDR
        STR  R0, [R1]
        POP  {R1, PC}
        ENDP

Wait_Busy PROC
        PUSH {R0, R1, LR}
        LDR  R1, =LCD_STATUS_ADDR
WB_LOOP
        LDR  R0, [R1]
        MOVS R2, #1
        ANDS R0, R0, R2
        BNE  WB_LOOP
        BL   Delay_Short
        POP  {R0, R1, PC}
        ENDP

;-------------------------------------------------------
; DELAY ROUTINES
;-------------------------------------------------------

Delay_Short PROC
        PUSH {R0}
        LDR  R0, =0x1000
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

        ALIGN 4
        END
