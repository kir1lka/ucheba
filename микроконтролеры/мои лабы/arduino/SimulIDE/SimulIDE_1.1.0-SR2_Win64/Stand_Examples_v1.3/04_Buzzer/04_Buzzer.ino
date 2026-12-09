// VLS-01 / Arduino Stand v1.3
// Пьезоизлучатель D5: два тона.
void setup(){ pinMode(5,OUTPUT); }
void loop(){ tone(5,440); delay(400); tone(5,880); delay(400); noTone(5); delay(600); }
