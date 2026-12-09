// VLS-01 / Arduino Stand v1.3
// ESP-01: включить только пару ESP-01. Отправка AT; ответ OK наблюдать на UART.
void setup(){Serial.begin(115200);delay(1000);}
void loop(){Serial.print("AT\r\n");delay(1000);bool ok=false;while(Serial.available())if(Serial.read()=='K')ok=true;digitalWrite(LED_BUILTIN,ok);pinMode(LED_BUILTIN,OUTPUT);delay(1500);}
