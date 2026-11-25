$MOD51
; Laboratory 2 / handbook laboratory 3 (section 2.3) / Option 4.
; MCU: 8051, Clock = 12 MHz (1 machine cycle = 1 us).
; Output pin: P2.1 (active-HIGH: P2.1 -> R1 270 Ohm -> LED1 -> GND).
; LED ON  time S = 0.5 s  (10 overflows x 50 ms).
; LED OFF time K = 1.0 s  (20 overflows x 50 ms).
; Total run time T = 1 min = 60 s (40 full cycles x 1.5 s).
; Timer T/C0 Mode 1 (16-bit timer): 65536 - 50000 = 15536 = 3CB0H -> 50 ms.
; Internal flag PSW.5 (F0) tracks LED state to avoid pin-load readback issues.

ORG 0000H
    LJMP START

ORG 000BH                ; Timer/Counter 0 overflow interrupt vector.
    LJMP TIMER0_ISR

ORG 0030H
START:
    MOV P2,#00H          ; Clear port P2 latches (LED initially OFF).
    MOV TMOD,#01H        ; T/C0: Mode 1 (16-bit timer), GATE=0, C/T=0.
    MOV TH0,#3CH         ; High byte of 15536 (3CB0H) for 50 ms tick.
    MOV TL0,#0B0H        ; Low  byte of 15536 (3CB0H) for 50 ms tick.
    MOV R6,#40           ; Total full cycles: 40 x (0.5 s + 1.0 s) = 60 s.
    MOV R7,#10           ; First ON interval: 10 x 50 ms = 0.5 s.
    SETB P2.1            ; Turn LED ON (P2.1 = 1).
    SETB PSW.5           ; Software LED state flag F0 = 1 (ON).
    SETB IE.1            ; Enable Timer 0 interrupt (ET0 = 1).
    SETB IE.7            ; Enable global interrupts (EA = 1).
    SETB TCON.4          ; Start Timer 0 (TR0 = 1).

MAIN_LOOP:
    SJMP MAIN_LOOP       ; Wait in idle loop; work happens in TIMER0_ISR.

TIMER0_ISR:
    MOV TH0,#3CH         ; Reload T/C0 high byte for next 50 ms.
    MOV TL0,#0B0H        ; Reload T/C0 low  byte for next 50 ms.
    DJNZ R7,ISR_EXIT     ; Count 50 ms ticks in current phase.

    JB PSW.5,LED_OFF     ; If LED was ON (F0 = 1), switch to OFF phase.

; OFF phase (1.0 s) finished -> one full 1.5 s cycle is complete.
    DJNZ R6,NEXT_CYCLE   ; Repeat until all 40 cycles (60 s) finish.
    CLR TCON.4           ; Stop Timer 0 (TR0 = 0).
    CLR IE.1             ; Disable Timer 0 interrupt (ET0 = 0).
    CLR P2.1             ; Keep LED OFF after 1 minute.
    SJMP ISR_EXIT

NEXT_CYCLE:
    SETB P2.1            ; Turn LED ON for next 0.5 s.
    SETB PSW.5           ; Set state flag F0 = 1 (ON).
    MOV R7,#10           ; Reload 10 x 50 ms = 0.5 s.
    SJMP ISR_EXIT

LED_OFF:
    CLR P2.1             ; Turn LED OFF for 1.0 s.
    CLR PSW.5            ; Clear state flag F0 = 0 (OFF).
    MOV R7,#20           ; Reload 20 x 50 ms = 1.0 s.

ISR_EXIT:
    RETI                 ; Return from interrupt (TF0 cleared by hardware).
END
