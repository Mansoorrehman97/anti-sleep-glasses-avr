; ============================================================================
;  ANTI-SLEEP ALARM GLASSES  -  AVR assembly language
;  Board : Arduino Nano (ATmega328P, 16 MHz)
;
;  Connections
;    D2 = PD2 : eye sensor input   (LOW = eye closed, HIGH = eye open)
;    D7 = PD7 : second output, ON during the alarm
;    D8 = PB0 : buzzer output      (1000 Hz tone during the alarm)
;
;  Idea
;    Timer1 is a stopwatch. While the eye is open we keep resetting it to 0.
;    If the eye stays closed for 2 seconds, Timer1 reaches its limit and the
;    alarm starts. Opening the eye stops the alarm at once.
;    Timer2 makes the buzzer sound by interrupting 2000 times per second.
; ============================================================================

#define __SFR_OFFSET 0          // lets IN, OUT, SBI and CBI use register names
#include <avr/io.h>

; ---------------------------- Settings --------------------------------------
; Timer1 speed: 16,000,000 / 1024 = 15,625 counts per second
; 2 seconds   : 2 x 15,625 = 31,250 counts   (maximum here is 65,535 = 4.19 s)
#define CLOSED_LIMIT  31250

; Timer2 speed: 16,000,000 / 32 = 500,000 counts per second
; 500,000 / 250 = 2000 pin changes per second = 1000 Hz tone
#define TONE_LIMIT    249       // counts 0 to 249 = 250 counts

#define SENSOR_BIT    2         // D2 = port D, bit 2
#define LIGHT_BIT     7         // D7 = port D, bit 7
#define BUZZER_BIT    0         // D8 = port B, bit 0

.section .text

; ---------------------------- Program start ---------------------------------
.global main
main:
    cli                             ; interrupts off during setup

    ; --- pins ---
    cbi  DDRD,  SENSOR_BIT          ; D2 = input
    cbi  PORTD, SENSOR_BIT          ; no pull-up resistor on D2
    cbi  PORTD, LIGHT_BIT           ; D7 starts OFF
    sbi  DDRD,  LIGHT_BIT           ; D7 = output
    cbi  PORTB, BUZZER_BIT          ; D8 starts OFF
    sbi  DDRB,  BUZZER_BIT          ; D8 = output

    ; --- Timer1: the 2-second stopwatch ---
    ldi  r16, 0
    sts  TCCR1A, r16                ; normal counting mode
    ldi  r16, hi8(CLOSED_LIMIT)     ; 16-bit register: write HIGH byte first
    sts  OCR1AH, r16
    ldi  r16, lo8(CLOSED_LIMIT)
    sts  OCR1AL, r16
    ldi  r16, (1<<CS12)|(1<<CS10)   ; start Timer1, clock / 1024
    sts  TCCR1B, r16

    ; --- Timer2: the buzzer tone ---
    ldi  r16, (1<<WGM21)            ; restart from 0 at the limit (CTC mode)
    sts  TCCR2A, r16
    ldi  r16, TONE_LIMIT
    sts  OCR2A, r16
    ldi  r16, (1<<CS21)|(1<<CS20)   ; start Timer2, clock / 32
    sts  TCCR2B, r16

    rcall alarm_off
    rcall reset_stopwatch
    sei                             ; interrupts on

; ---------------------------- Main loop -------------------------------------
main_loop:
    sbic PIND, SENSOR_BIT           ; skip next line if D2 is LOW (closed)
    rjmp eye_open

eye_closed:
    sbis TIFR1, OCF1A               ; skip next line if 2 seconds have passed
    rjmp main_loop                  ; not yet: check the eye again
    rcall alarm_on
    rjmp main_loop

eye_open:
    rcall alarm_off
    rcall reset_stopwatch
    rjmp main_loop

; ---------------------------- Subroutines -----------------------------------
; Set Timer1 back to 0 and clear its "2 seconds passed" flag.
reset_stopwatch:
    ldi  r16, 0
    sts  TCNT1H, r16                ; HIGH byte first
    sts  TCNT1L, r16
    ldi  r16, (1<<OCF1A)            ; this flag is cleared by writing a 1
    out  TIFR1, r16
    ret

; Turn on D7 and let Timer2 interrupts drive the buzzer.
alarm_on:
    sbi  PORTD, LIGHT_BIT
    ldi  r16, (1<<OCIE2A)
    sts  TIMSK2, r16
    ret

; Stop the buzzer interrupts and turn both outputs off.
alarm_off:
    ldi  r16, 0
    sts  TIMSK2, r16
    cbi  PORTB, BUZZER_BIT
    cbi  PORTD, LIGHT_BIT
    ret

; ---------------------------- Interrupt -------------------------------------
; Runs 2000 times per second during the alarm.
; Writing 1 to a PINB bit flips that output pin. SBI changes no registers or
; flags, so nothing needs to be saved with PUSH and POP.
.global TIMER2_COMPA_vect
TIMER2_COMPA_vect:
    sbi  PINB, BUZZER_BIT
    reti
