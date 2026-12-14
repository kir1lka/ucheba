
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

const int POT_PIN = A0;
LiquidCrystal_I2C lcd(0x3F, 16, 2);

void setup() {
  Wire.begin();
  lcd.init();
  lcd.backlight();
  lcd.clear();

  lcd.setCursor(0, 0);
  lcd.print("Blinov Kirill");
}

void loop() {
  int adcValue = analogRead(POT_PIN);
  int percent = (long)adcValue * 100 / 1023;

  lcd.setCursor(0, 1);
  lcd.print("Pot: ");
  if (percent < 100) {
    lcd.print(' ');
  }
  if (percent < 10) {
    lcd.print(' ');
  }
  lcd.print(percent);
  lcd.print("%      ");

  delay(100);
}
