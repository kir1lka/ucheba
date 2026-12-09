VLS-01 — примеры для Arduino_Stand_v1.3
SimulIDE 1.1.0-SR2 Win64 / Arduino Uno

1. Установите Arduino AVR Boards и библиотеки из даташита через Library Manager.
2. Откройте один .ino из отдельной папки, выберите Arduino Uno.
3. Sketch → Export Compiled Binary; загрузите обычный .hex (не with_bootloader) в Arduino в SimulIDE.
4. Перед сменой прошивки остановите симуляцию. Для Serial 9600 отключите обе пары UART-переключателей. Для AT включайте только нужную пару; ответ смотрите на линиях UART, не вводите команды в общий порт одновременно.
5. A3: выберите кнопку или WaveGen. D4 — общий активный LOW RESET RFID/PCA; в примерах с этими устройствами удерживается HIGH.
6. Примеры составлены по ранее проверенным интерфейсам, но именно эти файлы ещё не компилировались и не прогонялись в SimulIDE. Проверяйте каждый отдельно перед выдачей студентам.

01_I2C_Scanner — Сканер: ожидаются 10,18,3C,3F,68,69,70,73,77 (HEX).
02_Analog — Потенциометр A0, джойстик A1/A2, A3 в режиме кнопки или WaveGen.
03_Servo — Потенциометр задаёт угол сервопривода D3.
04_Buzzer — Пьезоизлучатель D5: два тона.
05_LED_RGB — Десять активных LOW светодиодов и два RGB с активным HIGH.
06_LCD1602 — LCD 0x3F: текст и пользовательский символ.
07_OLED — OLED 0x3C: текст, рамка и значение A0.
08_DHT11 — DHT11 D2: температура и влажность каждые 2 секунды.
09_BMP280 — BMP280 0x77: температура и давление в гПа.
10_DS3231 — DS3231 0x68: дата, время и температура. Установка времени при потере питания.
11_BMA280 — Три оси через регистры Wire; вращайте соответствующие потенциометры.
12_BMG160 — Три оси через регистры Wire; вращайте соответствующие потенциометры.
13_BMM150 — BMM150 0x10: три оси магнитного поля в мкТл.
14_TTP229 — Клавиатура 16 клавиш: SDO D7, SCL D8; вывод номера при нажатии.
15_IRremote — ИК-пульт NEC: вывод команды HEX через IRremote 4.x.
16_RC522 — RC522: чтение UID трёх виртуальных карт. SD CS держим HIGH.
17_MicroSD — MicroSD: запись и чтение test.txt; RFID CS держим HIGH.
18_HC05_AT — HC-05: KEY HIGH, включить только пару HC-05. Отправка AT; ответ OK наблюдать на UART.
19_ESP01_AT — ESP-01: включить только пару ESP-01. Отправка AT; ответ OK наблюдать на UART.

Библиотеки:
Wire | Wire.h | Arduino AVR core | I2C, PCA9538, BMX055, LCD, RTC
SPI | SPI.h | Arduino AVR core | RC522, SD
Servo | Servo.h | Arduino | Сервопривод
LiquidCrystal I2C | LiquidCrystal_I2C.h | Frank de Brabander; 1.1.2 | LCD1602
Adafruit GFX Library | Adafruit_GFX.h | Adafruit | Графика OLED
Adafruit SSD1306 | Adafruit_SSD1306.h | Adafruit | OLED
Adafruit BMP280 Library | Adafruit_BMP280.h | Adafruit | Барометр
Adafruit Unified Sensor | Adafruit_Sensor.h | Adafruit | Зависимость BMP280/DHT
Adafruit BusIO | Adafruit_I2CDevice.h | Adafruit | Зависимость библиотек Adafruit
DHT sensor library | DHT.h | Adafruit | DHT11
RTClib | RTClib.h | Adafruit | DS3231
DFRobot_BMM150 | DFRobot_BMM150.h | DFRobot | Магнитометр
MFRC522 | MFRC522.h | Miguel Balboa / community | RFID
SD | SD.h | Arduino | MicroSD
IRremote | IRremote.hpp | Armin Joachimsmeyer; 4.x | ИК-пульт
