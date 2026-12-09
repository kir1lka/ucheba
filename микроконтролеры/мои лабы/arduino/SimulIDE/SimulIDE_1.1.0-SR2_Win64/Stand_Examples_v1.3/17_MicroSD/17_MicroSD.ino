// VLS-01 / Arduino Stand v1.3
// MicroSD: запись и чтение test.txt; RFID CS держим HIGH.
#include <SPI.h>
#include <SD.h>
void setup(){Serial.begin(9600);digitalWrite(9,HIGH);pinMode(9,OUTPUT);digitalWrite(4,HIGH); pinMode(4,OUTPUT);if(!SD.begin(10)){Serial.println(F("SD error"));return;}File f=SD.open("test.txt",FILE_WRITE);if(!f){Serial.println(F("Write error"));return;}f.println(F("VLS-01 test"));f.close();f=SD.open("test.txt");if(!f){Serial.println(F("Read error"));return;}while(f.available())Serial.write(f.read());f.close();}
void loop(){}
