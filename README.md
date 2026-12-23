# Anti-Sleep Alarm Glasses in AVR Assembly

Glasses that sound an alarm when the wearer's eye stays closed for 2 seconds. The program is written in AVR assembly language for an Arduino Nano (ATmega328P, 16 MHz).

Made as a project for the Computer Organization and Assembly Language course.

## How it works

1. A sensor on the glasses reports whether the eye is open or closed.
2. While the eye is open, the program keeps resetting Timer1, which works as a stopwatch.
3. If the eye stays closed for 2 seconds, Timer1 reaches its limit and the alarm starts.
4. Timer2 interrupts flip the buzzer pin 2000 times per second, which makes a 1000 Hz tone.
5. The alarm stops as soon as the eye opens. Normal blinks are too short to start it.

## Hardware

| Part | Job |
|---|---|
| Arduino Nano-style board (ATmega328P) | Reads the sensor and controls the alarm |
| Eye sensor on the frame (likely infrared) | Detects whether the eye is open or closed |
| Buzzer | Makes the alarm sound |
| Indicator beside the buzzer (likely a red LED) | Alarm output |
| Perfboard and wires | Hold and connect the parts |
| Glasses frame | Holds the sensor near the eye |
| USB cable | Gives 5 V power and uploads the program |

The ATmega328P is an 8-bit AVR microcontroller with 32 KB flash, 2 KB SRAM and 1 KB EEPROM.

An infrared eye sensor shines invisible light at the eye and measures the reflection. A closed eyelid usually reflects more light than an open eye, and the sensor turns the difference into a HIGH or LOW signal.

## Connections

| Nano pin | Use |
|---|---|
| D2 | Eye sensor input (LOW = closed, HIGH = open) |
| D7 | Second output, on during the alarm |
| D8 | Buzzer (1000 Hz tone) |

## Assembly concepts used

- Direct control of port registers (`DDRx`, `PORTx`, `PINx`)
- Bit instructions (`sbi`, `cbi`, `sbic`, `sbis`)
- Subroutines and the stack (`rcall`, `ret`)
- 16-bit timer as a stopwatch (Timer1)
- Timer interrupt for sound (Timer2, `reti`)

## Files

| File | Use |
|---|---|
| `AntiSleepGlasses/alarm.S` | The full program, with comments |
| `AntiSleepGlasses/AntiSleepGlasses.ino` | Empty file the Arduino IDE needs to open the project |
| `build/alarm.hex` | Built program, 254 bytes |

## Build and upload

With `avr-gcc` and `avrdude` installed, replace `COM8` with your board's port:

```
avr-gcc -mmcu=atmega328p -x assembler-with-cpp AntiSleepGlasses/alarm.S -o build/alarm.elf
avr-objcopy -O ihex -R .eeprom build/alarm.elf build/alarm.hex
avrdude -c arduino -p m328p -P COM8 -b 57600 -D -U flash:w:build/alarm.hex:i
```

Newer Nano boards use `-b 115200`.

## Settings

Change these at the top of `alarm.S`:

- `CLOSED_LIMIT`: seconds x 15625 (31250 = 2 seconds, maximum 65535)
- `TONE_LIMIT`: 250000 / frequency - 1 (249 = 1000 Hz)

## Testing

Tested on the real glasses, and in a simulation: closing the eye for 0.3 s and 1.9 s gave no alarm, and longer closures started it at 2.0 s.

## Safety

This is a student demonstration. Do not rely on it to stay awake while driving.
