// VLS-01 / Arduino Stand v1.3
// BMM150 0x10: три оси магнитного поля в мкТл.
#include <Wire.h>
#include <DFRobot_BMM150.h>
DFRobot_BMM150_I2C mag(&Wire,I2C_ADDRESS_1);
void setup(){Serial.begin(9600);Wire.begin();if(mag.begin()!=0){Serial.println(F("MAG error"));while(1){}}mag.setOperationMode(BMM150_POWERMODE_NORMAL);mag.setPresetMode(BMM150_PRESETMODE_HIGHACCURACY);mag.setRate(BMM150_DATA_RATE_10HZ);mag.setMeasurementXYZ();}
void loop(){auto m=mag.getGeomagneticData();Serial.print(m.x);Serial.print(' ');Serial.print(m.y);Serial.print(' ');Serial.println(m.z);delay(300);}
