// VLS-01 / Arduino Stand v1.3
// DHT11 D2: температура и влажность каждые 2 секунды.
#include <DHT.h>
DHT dht(2,DHT11);
void setup(){ Serial.begin(9600); dht.begin(); }
void loop(){ float t=dht.readTemperature(), h=dht.readHumidity(); if(isnan(t)||isnan(h)) Serial.println(F("DHT error")); else {Serial.print(t);Serial.print(F(" C, "));Serial.print(h);Serial.println(F(" %"));} delay(2000); }
