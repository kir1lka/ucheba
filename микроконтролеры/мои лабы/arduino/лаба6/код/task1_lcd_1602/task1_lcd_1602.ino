#include <Wire.h>
#include <LiquidCrystal_I2C.h>

LiquidCrystal_I2C lcd(0x3F, 16, 2);

// Пользовательские русские символы для слова группа
byte charG[8] = { 0b11111, 0b10000, 0b10000, 0b10000, 0b10000, 0b10000, 0b10000, 0b00000 };
byte charR[8] = { 0b00000, 0b00000, 0b11110, 0b10001, 0b11110, 0b10000, 0b10000, 0b00000 };
byte charU[8] = { 0b00000, 0b00000, 0b10001, 0b10001, 0b01111, 0b00001, 0b01110, 0b00000 };
byte charP[8] = { 0b00000, 0b00000, 0b11111, 0b10001, 0b10001, 0b10001, 0b10001, 0b00000 };

void setup() {
  lcd.init();      // Инициализация дисплея 1602
  lcd.backlight(); // Включение подсветки

  // Запись русских букв в память знакогенератора CGRAM (ячейки 0..3)
  lcd.createChar(0, charG); 
  lcd.createChar(1, charR); 
  lcd.createChar(2, charU);
  lcd.createChar(3, charP); 

  // Первая строка
  lcd.setCursor(0, 0);
  lcd.print("Blinov Kirill");

  // Вторая строка
  lcd.setCursor(0, 1);
  lcd.write(byte(0)); // Г
  lcd.write(byte(1)); // р
  lcd.write(byte(2)); // у
  lcd.write(byte(3)); // п
  lcd.write(byte(3)); // п
  lcd.print("a 12002408");
}

void loop() {
  // Статическое отображение текста на экране
}
