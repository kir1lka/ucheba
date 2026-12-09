// VLS-01 / Arduino Stand v1.3
// DS3231 0x68: дата, время и температура. Установка времени при потере питания.
#include <Wire.h>
#include <RTClib.h>
RTC_DS3231 rtc;
void setup(){ Serial.begin(9600); if(!rtc.begin()){Serial.println(F("RTC error"));while(1){}} if(rtc.lostPower())rtc.adjust(DateTime(2026,12,2,12,0,0)); }
void loop(){DateTime n=rtc.now(); Serial.print(n.year());Serial.print('-');Serial.print(n.month());Serial.print('-');Serial.print(n.day());Serial.print(' ');Serial.print(n.hour());Serial.print(':');Serial.print(n.minute());Serial.print(':');Serial.print(n.second());Serial.print(F(" T="));float t=rtc.getTemperature();if(t>=128)t-=256;Serial.println(t);delay(1000);}
