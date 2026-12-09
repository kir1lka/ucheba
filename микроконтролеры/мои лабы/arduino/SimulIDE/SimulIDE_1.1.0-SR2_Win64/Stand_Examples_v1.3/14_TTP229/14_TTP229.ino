// VLS-01 / Arduino Stand v1.3
// Клавиатура 16 клавиш: SDO D7, SCL D8; вывод номера при нажатии.
uint16_t keys(){uint16_t k=0;for(byte i=0;i<16;i++){digitalWrite(8,LOW);delayMicroseconds(5);if(!digitalRead(7))k|=1U<<i;digitalWrite(8,HIGH);delayMicroseconds(5);}return k;}
void setup(){Serial.begin(9600);pinMode(7,INPUT);digitalWrite(8,HIGH);pinMode(8,OUTPUT);}
void loop(){static uint16_t old=0;uint16_t k=keys(),p=k&~old;old=k;for(byte i=0;i<16;i++)if(p&(1U<<i))Serial.println(i+1);delay(50);}
