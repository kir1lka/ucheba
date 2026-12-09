// VLS-01 / Arduino Stand v1.3
// RC522: чтение UID трёх виртуальных карт. SD CS держим HIGH.
#include <SPI.h>
#include <MFRC522.h>
MFRC522 rfid(9,4);
void setup(){Serial.begin(9600);digitalWrite(10,HIGH);pinMode(10,OUTPUT);digitalWrite(4,HIGH); pinMode(4,OUTPUT);SPI.begin();rfid.PCD_Init();}
void loop(){if(!rfid.PICC_IsNewCardPresent()||!rfid.PICC_ReadCardSerial())return;for(byte i=0;i<rfid.uid.size;i++){if(rfid.uid.uidByte[i]<16)Serial.print('0');Serial.print(rfid.uid.uidByte[i],HEX);Serial.print(' ');}Serial.println();rfid.PICC_HaltA();rfid.PCD_StopCrypto1();delay(300);}
