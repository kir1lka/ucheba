
//  4 % 6 + 1 = 5 — отклоняя джойстик вверх/вниз, отклонять сервопривод влево/вправо

#include <Servo.h>

Servo servo1;

const int PIN_SERVO = 3;   // Вывод сервопривода на стенде stend.sim1
const int PIN_JOY_Y = A1;  // Вертикальная ось джойстика 

int joyValue = 0;
int servoAngle = 90;

void setup() {
  servo1.attach(PIN_SERVO); // Привязываем сервопривод к выводу D3
  servo1.write(90);         // Исходное центральное положение 90 градусов
}

void loop() {
  joyValue = analogRead(PIN_JOY_Y);           // Считывание оси джойстика (0..1023)
  servoAngle = map(joyValue, 0, 1023, 0, 180); // Перевод в угол поворота (0..180 град.)
  servo1.write(servoAngle);                   // Поворот вала сервопривода
  delay(20);                                  // Небольшая задержка для стабильной работы
}
