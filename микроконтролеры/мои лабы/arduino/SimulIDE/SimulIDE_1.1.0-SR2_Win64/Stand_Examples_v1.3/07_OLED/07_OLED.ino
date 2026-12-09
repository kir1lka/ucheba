// VLS-01 / Arduino Stand v1.3
// OLED 0x3C: текст, рамка и значение A0.
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
Adafruit_SSD1306 oled(128,64,&Wire,-1);
void setup(){ if(!oled.begin(SSD1306_SWITCHCAPVCC,0x3C)) while(1){} }
void loop(){ oled.clearDisplay(); oled.drawRect(0,0,128,64,SSD1306_WHITE); oled.setTextColor(SSD1306_WHITE); oled.setTextSize(2); oled.setCursor(8,12); oled.print(F("ADC:")); oled.setCursor(8,34); oled.print(analogRead(A0)); oled.display(); delay(200); }
