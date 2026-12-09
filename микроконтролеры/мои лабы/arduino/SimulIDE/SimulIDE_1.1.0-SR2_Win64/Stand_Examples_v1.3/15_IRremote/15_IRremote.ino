// VLS-01 / Arduino Stand v1.3
// ИК-пульт NEC: вывод команды HEX через IRremote 4.x.
#include <IRremote.hpp>
void setup(){Serial.begin(9600);IrReceiver.begin(6,DISABLE_LED_FEEDBACK);}
void loop(){if(IrReceiver.decode()){Serial.println(IrReceiver.decodedIRData.command,HEX);IrReceiver.resume();}}
