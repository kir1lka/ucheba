// VLS-01 / Arduino Stand v1.3
// Потенциометр A0, джойстик A1/A2, A3 в режиме кнопки или WaveGen.
void setup(){ Serial.begin(9600); }
void loop(){ for(byte i=0;i<4;i++){ Serial.print(analogRead(A0+i)); Serial.print(' '); } Serial.println(); delay(200); }
