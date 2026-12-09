void setup() {
  pinMode(LED_BUILTIN, OUTPUT); // Настройка порта D13 на вывод
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH); // Включаем светодиод (5 В)
  delay(1000);                     // Задержка 1000 мс = 1 с
  digitalWrite(LED_BUILTIN, LOW);  // Гасим светодиод (0 В)
  delay(1000);                     // Задержка 1000 мс = 1 с
}
