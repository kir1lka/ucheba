// Лабораторная работа № 4 (AVR / Arduino Uno), Вариант 4
// Задание 1: мигание встроенным светодиодом на выводе D13 (LED_BUILTIN)

void setup() {
  pinMode(LED_BUILTIN, OUTPUT); // Настройка порта D13 на вывод
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH); // Включаем светодиод (высокий уровень +5 В)
  delay(1000);                     // Задержка 1000 мс = 1 с
  digitalWrite(LED_BUILTIN, LOW);  // Гасим светодиод (низкий уровень 0 В)
  delay(1000);                     // Задержка 1000 мс = 1 с
}
