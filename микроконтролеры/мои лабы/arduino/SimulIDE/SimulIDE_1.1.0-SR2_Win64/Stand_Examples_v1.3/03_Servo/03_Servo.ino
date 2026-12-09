// VLS-01 / Arduino Stand v1.3
// Потенциометр задаёт угол сервопривода D3.
#include <Servo.h>
Servo servo;
void setup(){ servo.attach(3); }
void loop(){ servo.write(map(analogRead(A0),0,1023,0,180)); delay(20); }
