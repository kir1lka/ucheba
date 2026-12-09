// VLS-01 / Arduino Stand v1.3
// BMP280 0x77: температура и давление в гПа.
#include <Wire.h>
#include <Adafruit_BMP280.h>
Adafruit_BMP280 bmp;
void setup(){ Serial.begin(9600); if(!bmp.begin(0x77)){Serial.println(F("BMP error"));while(1){}} }
void loop(){Serial.print(bmp.readTemperature());Serial.print(F(" C, "));Serial.print(bmp.readPressure()/100.0);Serial.println(F(" hPa"));delay(500);}
