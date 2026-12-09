// VLS-01 / Arduino Stand v1.3
// LCD 0x3F: текст и пользовательский символ.
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
LiquidCrystal_I2C lcd(0x3F,16,2);
byte heart[8]={0,10,31,31,14,4,0,0};
void setup(){ lcd.init(); lcd.backlight(); lcd.createChar(0,heart); lcd.setCursor(0,0); lcd.print(F("VLS-01 LCD")); lcd.setCursor(0,1); lcd.write(byte(0)); }
void loop(){}
