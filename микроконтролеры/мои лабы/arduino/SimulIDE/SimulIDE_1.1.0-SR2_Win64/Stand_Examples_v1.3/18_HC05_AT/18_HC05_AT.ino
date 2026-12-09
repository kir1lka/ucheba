// VLS-01 / Arduino Stand v1.3
// HC-05: KEY HIGH, включить только пару HC-05. Отправка AT; ответ OK наблюдать на UART.
void setup(){Serial.begin(38400);delay(1000);}
void loop(){Serial.print("AT\r\n");delay(1000);bool ok=false;while(Serial.available())if(Serial.read()=='K')ok=true;digitalWrite(LED_BUILTIN,ok);pinMode(LED_BUILTIN,OUTPUT);delay(1500);}
