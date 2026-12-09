// VLS-01 / Arduino Stand v1.3
// Десять активных LOW светодиодов и два RGB с активным HIGH.
#include <Wire.h>
// Запись и чтение регистров I2C.
bool wr(byte a, byte r, byte v){ Wire.beginTransmission(a); Wire.write(r); Wire.write(v); return Wire.endTransmission()==0; }
bool rd(byte a, byte r, byte* b, byte n){ Wire.beginTransmission(a); Wire.write(r); if(Wire.endTransmission(false)) return false; if(Wire.requestFrom(a,n)!=n) return false; for(byte i=0;i<n;i++) b[i]=Wire.read(); return true; }
// mask: биты 0..9; RGB: B=1,R=2,G=4.
void leds(uint16_t mask,byte rgb){ wr(0x73,1,byte(~mask)); wr(0x70,1, ((~(mask>>8))&3)|((rgb&7)<<2)|((rgb&7)<<5)); }
void setup(){ digitalWrite(4,HIGH); pinMode(4,OUTPUT); Wire.begin(); leds(0,0); wr(0x73,3,0); wr(0x70,3,0); }
void loop(){ for(byte i=0;i<10;i++){leds(1U<<i,0);delay(250);} for(byte c=1;c<=4;c*=2){leds(0x3FF,c);delay(500);} leds(0,0);delay(500); }
