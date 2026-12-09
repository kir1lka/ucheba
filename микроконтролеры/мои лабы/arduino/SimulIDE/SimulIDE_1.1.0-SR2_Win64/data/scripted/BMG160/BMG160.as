IoPin@ SCL = component.getPin("SCL");
IoPin@ SDA = component.getPin("SDA");
IoPin@ GX = component.getPin("GX");
IoPin@ GY = component.getPin("GY");
IoPin@ GZ = component.getPin("GZ");
const int ESPERA     = 0;
const int RECIBIR    = 1;
const int ACK_ESCLAVO = 2;
const int TRANSMITIR = 3;
const int ACK_MASTER = 4;
const int FIN        = 5;
int fase = ESPERA;
int bits = 0;
uint recibido = 0;
uint puntero = 0;
uint txDato = 0;
int txBit = 7;
bool primerDato = true;
bool direccionCorrecta = false;
bool direccionLectura = false;
bool novenoAlto = false;
bool oldSCL = true;
bool oldSDA = true;
bool procesando = false;
bool sdaForzada = false;
bool iniciarTxTrasAck = false;
bool siguienteEsValor = false;
bool masterConfirmo = false;
array<uint> registros(128, 0);
void liberarSDA()
{
    sdaForzada = false;
    SDA.setStateZ(true);
}

void bajarSDA()
{
    sdaForzada = true;
    SDA.setOutState(false);
    SDA.setStateZ(false);
}


void defaults() {
    for (uint i=0; i<128; i++) registros[i]=0;
    registros[0]=0x0F;
    registros[0x0F]=0;
    registros[0x10]=0x07;
}
int sample(double v) {
    if(v<0) v=0;
    if(v>5) v=5;
    int r=int((v-2.5)*32768.0/2.5);
    if(r>32767) r=32767;
    if(r< -32768) r=-32768;
    return r;
}
void storeAxis(uint reg, int value) {
    uint raw=uint(value)&0xFFFF;
    registros[reg]=raw&0xFF;
    registros[reg+1]=(raw>>8)&0xFF;
}
void actualizarSensores() {
    storeAxis(2,sample(GX.getVoltage()));
    storeAxis(4,sample(GY.getVoltage()));
    storeAxis(6,sample(GZ.getVoltage()));
}
uint leerRegistro(uint dir) { return registros[dir&0x7F]; }
void escribirRegistro(uint dir,uint value) {
    dir &= 0x7F;
    value &= 0xFF;
    if(dir==0x14 && value==0xB6) { defaults(); return; }
    if(dir<0x0F) return;
    if(dir==0x0F && value>4) return;
    registros[dir]=value;
}
void ponerBitTx()
{
    bool uno = ((txDato >> txBit) & 1) != 0;
    if (uno) liberarSDA();
    else bajarSDA();
}

void comenzarTx()
{
    // Captura coherente al comenzar una lectura de los 14 bytes.
    
    txDato = leerRegistro(puntero);
    txBit = 7;
    bits = 0;
    fase = TRANSMITIR;
    ponerBitTx(); // SCL esta LOW tras terminar ACK de direccion.
}

void reposo()
{
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    novenoAlto = false;
    
    liberarSDA();
}

void comenzar()
{
    // Conserva puntero para START repetido.
    fase = RECIBIR;
    bits = 0;
    recibido = 0;
    direccionCorrecta = false;
    direccionLectura = false;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    novenoAlto = false;
    
    liberarSDA();
}

void procesarByte(uint valor)
{
    if (primerDato)
    {
        uint esperada = 0x69;
        direccionCorrecta = ((valor >> 1) == esperada);
        direccionLectura = ((valor & 1) != 0);
        iniciarTxTrasAck = direccionCorrecta && direccionLectura;
        primerDato = false;
    }
    else
    {
        // Primer byte de datos: puntero; siguientes bytes: valor(es).
        if (!siguienteEsValor)
        {
            puntero = valor & 0x7F;
            siguienteEsValor = true;
            if (puntero >= 0x02 && puntero <= 0x07)
                actualizarSensores();
        }
        else
        {
            escribirRegistro(puntero, valor);
            puntero = (puntero + 1) & 0x7F;
        }
        direccionCorrecta = true;
        iniciarTxTrasAck = false;
    }
}


void setup() {}
void reset() {
    SCL.setPinMode(1);
    GX.setPinMode(1); GY.setPinMode(1); GZ.setPinMode(1);
    SDA.setPinMode(3); SDA.setOutHighV(5.0); SDA.setOutState(false); SDA.setStateZ(true);
    defaults(); actualizarSensores();
    procesando=false; sdaForzada=false; puntero=0;
    primerDato=true; siguienteEsValor=false; iniciarTxTrasAck=false;
    masterConfirmo=false; fase=ESPERA; bits=0; recibido=0;
    direccionCorrecta=false; direccionLectura=false; novenoAlto=false;
    oldSCL=SCL.getInpState(); oldSDA=SDA.getInpState();
    SCL.changeCallBack(element,true); SDA.changeCallBack(element,true);
}
void voltChanged()
{
    if (procesando) return;
    procesando = true;
    bool scl = SCL.getInpState();
    bool sda = SDA.getInpState();
    bool subidaSCL = !oldSCL && scl;
    bool bajadaSCL = oldSCL && !scl;
    bool bajadaSDA = oldSDA && !sda;
    bool subidaSDA = !oldSDA && sda;
    // Preservar la tecnica que hizo funcionar el ACK.
    oldSCL = scl;
    oldSDA = sda;

    if (!subidaSCL && !bajadaSCL && scl && !sdaForzada)
    {
        if (bajadaSDA) comenzar();
        else if (subidaSDA) reposo();
    }

    if (fase == RECIBIR)
    {
        if (subidaSCL)
        {
                    recibido = ((recibido << 1) | (sda ? 1 : 0)) & 0xFF;
            bits++;
            if (bits == 8) procesarByte(recibido);
        }
        else if (bajadaSCL && bits == 8)
        {
            // Preparar ACK inmediatamente despues del octavo bit.
            if (direccionCorrecta)
            {
                fase = ACK_ESCLAVO;
                novenoAlto = false;
                
                bajarSDA();
            }
            else
            {
                fase = FIN;
            }
        }
    }
    else if (fase == ACK_ESCLAVO)
    {
        if (subidaSCL) novenoAlto = true;
        else if (bajadaSCL && novenoAlto)
        {
            novenoAlto = false;
            fase = FIN; // Antes de modificar SDA, igual que ACK probado.
            liberarSDA();
            
            if (iniciarTxTrasAck)
            {
                actualizarSensores();
                comenzarTx();
            }
            else
            {
                fase = RECIBIR;
                bits = 0;
                recibido = 0;
            }
        }
    }
    else if (fase == TRANSMITIR)
    {
        if (subidaSCL)
        {
            bits++;
        }
        else if (bajadaSCL)
        {
            if (bits == 8)
            {
                // Tras transmitir los 8 bits, liberar para ACK del master.
                liberarSDA();
                fase = ACK_MASTER;
                novenoAlto = false;
            }
            else if (bits > 0 && bits < 8)
            {
                txBit = 7 - bits;
                ponerBitTx();
            }
        }
    }
    else if (fase == ACK_MASTER)
    {
        if (subidaSCL)
        {
            novenoAlto = true;
            masterConfirmo = !sda; // ACK: LOW; NACK: HIGH
        }
        else if (bajadaSCL && novenoAlto)
        {
            fase = FIN;
            if (masterConfirmo)
            {
                puntero = (puntero + 1) & 0x7F;
                comenzarTx(); // SCL ya esta en LOW
            }
            else
            {
                liberarSDA();
            }
        }
    }

    // No actualizar oldSCL/oldSDA a partir de las salidas propias.
    procesando = false;
}
