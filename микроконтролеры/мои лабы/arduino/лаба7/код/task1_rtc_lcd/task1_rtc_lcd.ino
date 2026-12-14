
#include <Wire.h>
#include <RTClib.h>
#include <LiquidCrystal_I2C.h>

RTC_DS3231 rtc;
LiquidCrystal_I2C lcd(0x3F, 16, 2);

// Сокращённые названия месяцев словом
const char* MONTHS[12] = {
  "Jan", "Feb", "Mar", "Apr", "May", "Jun",
  "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
};

void printTwoDigits(int value) {
  if (value < 10) {
    lcd.print('0');
  }
  lcd.print(value);
}

void setup() {
  Wire.begin();
  lcd.init();
  lcd.backlight();
  lcd.clear();

  if (!rtc.begin()) {
    lcd.setCursor(0, 0);
    lcd.print("RTC DS3231 ERR");
    while (true) {
      delay(500);
    }
  }

  // Если питание часов сбрасывалось, установить время компиляции
  if (rtc.lostPower()) {
    rtc.adjust(DateTime(F(__DATE__), F(__TIME__)));
  }
}

void loop() {
  DateTime now = rtc.now();

  // Первая строка: ЧЧ:ММ:СС и фамилия 
  lcd.setCursor(0, 0);
  printTwoDigits(now.hour());
  lcd.print(':');
  printTwoDigits(now.minute());
  lcd.print(':');
  printTwoDigits(now.second());
  lcd.print("  Blinov");

  // Вторая строка: число, месяц словом, год и сокращённое имя 
  lcd.setCursor(0, 1);
  printTwoDigits(now.day());
  lcd.print(' ');
  int m = now.month();
  if (m >= 1 && m <= 12) {
    lcd.print(MONTHS[m - 1]);
  } else {
    lcd.print("???");
  }
  lcd.print(' ');
  lcd.print(now.year());
  lcd.print(" Kir.");

  delay(250);
}
