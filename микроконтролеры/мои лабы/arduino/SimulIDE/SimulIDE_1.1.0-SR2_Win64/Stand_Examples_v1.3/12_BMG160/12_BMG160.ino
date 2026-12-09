// VLS-01 / Arduino Stand v1.3
// Три оси через регистры Wire; вращайте соответствующие потенциометры.
#include <Wire.h>
// Запись и чтение регистров I2C.
bool wr(byte a, byte r, byte v){ Wire.beginTransmission(a); Wire.write(r); Wire.write(v); return Wire.endTransmission()==0; }
bool rd(byte a, byte r, byte* b, byte n){ Wire.beginTransmission(a); Wire.write(r); if(Wire.endTransmission(false)) return false; if(Wire.requestFrom(a,n)!=n) return false; for(byte i=0;i<n;i++) b[i]=Wire.read(); return true; }
const byte ADDR=0x69;
void setup(){Serial.begin(9600);Wire.begin();byte id;if(!rd(ADDR,0,&id,1)||id!=0x0F){Serial.println(F("ID error"));while(1){}} wr(ADDR,0x0F,0);}
void loop(){byte b[6];if(rd(ADDR,2,b,6)){for(byte i=0;i<3;i++){int16_t raw=(int16_t)((uint16_t)b[2*i+1]<<8|b[2*i]);raw >>= 0;Serial.print(raw/16.384,3);Serial.print(' ');}Serial.println(F("deg/s"));}else Serial.println(F("I2C error"));delay(300);}
