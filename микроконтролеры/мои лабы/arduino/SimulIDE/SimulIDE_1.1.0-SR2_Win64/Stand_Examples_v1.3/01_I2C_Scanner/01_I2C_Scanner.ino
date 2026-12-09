// VLS-01 / Arduino Stand v1.3
// Сканер: ожидаются 10,18,3C,3F,68,69,70,73,77 (HEX).
#include <Wire.h>
void setup(){ digitalWrite(4,HIGH); pinMode(4,OUTPUT); Serial.begin(9600); Wire.begin(); }
void loop(){ byte count=0; for(byte a=1;a<127;a++){ Wire.beginTransmission(a); if(Wire.endTransmission()==0){ Serial.print(F("0x")); Serial.println(a,HEX); count++; }} Serial.print(F("Count: ")); Serial.println(count); delay(2000); }
