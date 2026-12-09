void setup() {
  pinMode(13, OUTPUT); // Настройка вывода D13 на вывод
}

void loop() {
  // Плавное нарастание от 0 до 255 с шагом 4
  for (int i = 0; i <= 255; i += 4) {
    analogWrite(13, i);
    delay(100);
  }

  // Плавное уменьшение от 255 до 128 с шагом 4
  for (int i = 255; i >= 128; i -= 4) {
    analogWrite(13, i);
    delay(100);
  }
}
