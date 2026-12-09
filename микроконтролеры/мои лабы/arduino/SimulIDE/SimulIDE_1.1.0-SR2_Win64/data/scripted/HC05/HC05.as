// HC-05 - BLUETOOTH SCRIPT. DEFRAN26A
//
// RXD -> T
// R   -> TXD
//
// KEY LOW  = FUNCIONAMIENTO NORMAL
// KEY HIGH = MODO AT
//
// STATE HIGH = NORMAL
// STATE LOW  = AT
//
// MODO AT
// Velocidad AT = 38400 baudios
//
// Comandos:
// AT
// AT+NAME?
// AT+NAME=xxxxx
// AT+ROLE?
// AT+ROLE=0
// AT+ROLE=1
// AT+UART?
// AT+UART=9600,0,0
// AT+PSWD?
// AT+PSWD=1234
// AT+STATE?
// AT+RESET

IoPin@ pinRXD   = component.getPin("RXD");
IoPin@ pinTXD   = component.getPin("TXD");
IoPin@ pinR     = component.getPin("R");
IoPin@ pinT     = component.getPin("T");
IoPin@ pinKEY   = component.getPin("KEY");
IoPin@ pinSTATE = component.getPin("STATE");
const uint TICK_PS = 1000000;   // TEMPORIZACION 1 us
const uint BIT_TICKS = 26;      // Aproximadamente 38400 baudios
const uint FIRST_SAMPLE = 39;   // 1,5 bits
bool keyAnterior = false;  // CONTROL KEY
bool rxActivo = false;     // RECEPCION UART AT
uint rxContador = 0;
uint rxBit = 0;
uint rxDato = 0;
bool txActivo = false;  // TRANSMISION UART AT
uint txContador = 0;
uint txBit = 0;
uint txDato = 0;
string colaTX = "";
uint indiceTX = 0;
string comando = "";      // COMANDO RECIBIDO
string hcName = "HC-05";  // CONFIGURACION INTERNA HC-05
uint hcRole = 0;
string hcUART = "9600,0,0";
string hcPassword = "1234";

void setup()
{
  print("HC05 READY");
}

void limpiarAT()  // LIMPIAR ESTADO AT
{
  rxActivo = false;
  rxContador = 0;
  rxBit = 0;
  rxDato = 0;
  txActivo = false;
  txContador = 0;
  txBit = 0;
  txDato = 0;
  colaTX = "";
  indiceTX = 0;
  comando = "";
}

void reset()
{
  component.cancelEvents();
  pinRXD.setPinMode(1);  // ENTRADAS
  pinR.setPinMode(1);
  pinKEY.setPinMode(1);
  pinTXD.setPinMode(3);    // SALIDAS
  pinT.setPinMode(3);
  pinSTATE.setPinMode(3);
  pinTXD.setStateZ(false);    // Salidas activas
  pinT.setStateZ(false);
  pinSTATE.setStateZ(false);
  pinTXD.setVoltage(5.0);    // UART reposo HIGH
  pinT.setVoltage(5.0);
  limpiarAT();
  keyAnterior = pinKEY.getInpState();  // Estado inicial KEY
  if (keyAnterior)
  {
    pinSTATE.setVoltage(0.0);
    print("HC05 AT MODE 38400");
  }
  else
  {
    pinSTATE.setVoltage(5.0);
    print("HC05 NORMAL MODE");
  }
  component.addEvent(TICK_PS);
}

void enviarTexto(string texto)  // AÑADIR TEXTO A LA COLA AT
{
  colaTX += texto;
}

void responderOK()  // RESPUESTA OK
{
  enviarTexto("OK\r\n");
}

void responderERROR()  // RESPUESTA ERROR
{
  enviarTexto("ERROR\r\n");
}

void procesarComando()  // PROCESAR COMANDO AT
{
  print("HC05 RX: " + comando);
  if (comando == "AT") {responderOK();}  // AT
  else if (comando == "AT+NAME?")        // AT+NAME?
  {
    enviarTexto("+NAME:" + hcName + "\r\n");
    responderOK();
  }
  else if (comando.length() > 8 && comando.substr(0, 8) == "AT+NAME=")    // AT+NAME=
  {
    hcName = comando.substr(8);
    responderOK();
  }
  else if (comando == "AT+ROLE?")    // AT+ROLE?
  {
    if (hcRole == 0) {enviarTexto("+ROLE:0\r\n");}
    else {enviarTexto("+ROLE:1\r\n");}
    responderOK();
  }
  else if (comando == "AT+ROLE=0")    // AT+ROLE=0
  {
    hcRole = 0;
    responderOK();
  }
  else if (comando == "AT+ROLE=1")    // AT+ROLE=1
  {
    hcRole = 1;
    responderOK();
  }
  else if (comando == "AT+UART?")    // AT+UART?
  {
    enviarTexto("+UART:" + hcUART + "\r\n");
    responderOK();
  }
  else if (comando.length() > 8 && comando.substr(0, 8) == "AT+UART=")  // AT+UART=
  {
    hcUART = comando.substr(8);
    responderOK();
  }
  else if (comando == "AT+PSWD?")    // AT+PSWD?
  {
    enviarTexto("+PSWD:" + hcPassword + "\r\n");
    responderOK();
  }
  else if (comando.length() > 8 && comando.substr(0, 8) == "AT+PSWD=")  // AT+PSWD=
  {
    hcPassword = comando.substr(8);
    responderOK();
  }
  else if (comando == "AT+STATE?")  // AT+STATE?
  {
    enviarTexto("+STATE:INIT.\r\n");
    responderOK();
  }
  else if (comando == "AT+RESET") {responderOK();}   // AT+RESET
  else {responderERROR();}  // COMANDO DESCONOCIDO
  comando = "";
}

void byteRecibido(uint dato)  // BYTE AT RECIBIDO
{
  if (dato == 13) {return;}  // CR
  if (dato == 10)            // LF = FINAL DEL COMANDO
  {
    if (comando.length() > 0) {procesarComando();}
    return;
  }
  if (dato >= 32 && dato <= 126)  // CARACTER ASCII
  {
    // No admite: string(1, dato) Por eso cadena de 1 caracter y modificar directamente su byte [0].
    string caracter = " ";
    caracter[0] = uint8(dato);
    comando += caracter;
  }
}

void recibirUART()  // RECEPCION UART AT
{
  bool nivel = pinRXD.getVoltage() > 2.5;
  if (!rxActivo)    // ESPERAR START
  {
    if (!nivel)
    {
      rxActivo = true;
      rxContador = 0;
      rxBit = 0;
      rxDato = 0;
    }
    return;
  }
  rxContador++;
  if (rxBit == 0)    // PRIMER BIT DE DATOS
  {
    if (rxContador >= FIRST_SAMPLE)
    {
      if (nivel) {rxDato |= 1;}
      rxBit = 1;
      rxContador = 0;
    }
    return;
  }
  if (rxBit < 8)  // BITS 1..7
  {
    if (rxContador >= BIT_TICKS)
    {
      if (nivel) {rxDato |= (1 << rxBit);}
      rxBit++;
      rxContador = 0;
    }
    return;
  }
  if (rxContador >= BIT_TICKS)  // STOP
  {
    rxActivo = false;
    byteRecibido(rxDato);
    rxContador = 0;
    rxBit = 0;
    rxDato = 0;
  }
}

void iniciarByteTX(uint dato)  // INICIAR TRANSMISION DE UN BYTE AT
{
  txDato = dato;
  txActivo = true;
  txBit = 0;
  txContador = 0;
  pinTXD.setVoltage(0.0);  // START BIT
}

void transmitirUART()  // TRANSMISION UART AT
{
  if (!txActivo)  // BUSCAR SIGUIENTE CARACTER
  {
    if (indiceTX < colaTX.length())
    {
      uint dato = colaTX[indiceTX];
      indiceTX++;
      iniciarByteTX(dato);
    }
    else
    {
      colaTX = "";
      indiceTX = 0;
      pinTXD.setVoltage(5.0);
    }
    return;
  }
  txContador++;
  if (txContador < BIT_TICKS) {return;}
  txContador = 0;
  if (txBit < 8)    // BITS DE DATOS
  {
    bool nivel = (txDato & (1 << txBit)) != 0;
    if (nivel){pinTXD.setVoltage(5.0);}
    else {pinTXD.setVoltage(0.0);}
    txBit++;
    return;
  }
  if (txBit == 8)  // STOP BIT
  {
    pinTXD.setVoltage(5.0);
    txBit++;
    return;
  }
  txActivo = false;  // FIN DEL BYTE
  txBit = 0;
}

void runEvent()  // EVENTO PRINCIPAL
{
  bool key = pinKEY.getInpState();
  if (key != keyAnterior)    // CAMBIO DE KEY
  {
    limpiarAT();
    pinTXD.setVoltage(5.0);  // Reposo UART
    pinT.setVoltage(5.0);
    if (key)
    {
      pinSTATE.setVoltage(0.0);
      print("HC05 AT MODE 38400");
    }
    else
    {
      pinSTATE.setVoltage(5.0);
      print("HC05 NORMAL MODE");
    }
    keyAnterior = key;
  }
  if (!key)  // KEY LOW, FUNCIONAMIENTO NORMAL
  {
    pinSTATE.setVoltage(5.0);
    double vrxd = pinRXD.getVoltage();  // RXD -> T BLOQUE COMPROBADO QUE FUNCIONA EN SIMULIDE
    if (vrxd > 2.5) {pinT.setVoltage(5.0);}
    else {pinT.setVoltage(0.0);}
    double vr = pinR.getVoltage();  // R -> TXD
    if (vr > 2.5) {pinTXD.setVoltage(5.0);}
    else {pinTXD.setVoltage(0.0);}
    component.addEvent(TICK_PS);
    return;
  }
  pinSTATE.setVoltage(0.0);  // MODO AT. KEY HIGH
  pinT.setVoltage(5.0);      // Desconectar enlace R/T
  recibirUART();
  transmitirUART();
  component.addEvent(TICK_PS);
}

void voltChanged()  // CALLBACK
{
}