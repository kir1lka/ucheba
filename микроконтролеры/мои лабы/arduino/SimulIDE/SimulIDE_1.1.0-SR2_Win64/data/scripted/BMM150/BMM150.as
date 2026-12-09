IoPin@ SCL = component.getPin("SCL");
IoPin@ SDA = component.getPin("SDA");
IoPin@ MX = component.getPin("MX");
IoPin@ MY = component.getPin("MY");
IoPin@ MZ = component.getPin("MZ");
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
    registros[0x40]=0x32;
    registros[0x4C]=0x06;
    // Synthetic trim coefficients for deterministic compensation.
    registros[0x5D]=0; registros[0x5E]=0;
    registros[0x62]=0; registros[0x63]=0;
    registros[0x64]=0xE0; registros[0x65]=0xE0;
    registros[0x68]=0x00; registros[0x69]=0x18;
    registros[0x6A]=0x00; registros[0x6B]=0x40;
    registros[0x6C]=0x00; registros[0x6D]=0x10;
    registros[0x6E]=0; registros[0x6F]=0;
    registros[0x70]=0; registros[0x71]=0;
}
int sample(double v, int limit) {
    if(v<0) v=0;
    if(v>5) v=5;
    return int((v-2.5)*limit/2.5);
}
void storeAxis(uint reg, int value, uint mask, uint shift) {
    uint raw=(uint(value)&mask)<<shift;
    registros[reg]=raw&0xFF;
    registros[reg+1]=(raw>>8)&0xFF;
}
void actualizarSensores() {
    if((registros[0x4B]&1)==0) return;
    if((registros[0x4C]&6)==6) return;
    storeAxis(0x42,sample(MX.getVoltage(),4095),0x1FFF,3);
    storeAxis(0x44,sample(MY.getVoltage(),4095),0x1FFF,3);
    storeAxis(0x46,sample(MZ.getVoltage(),16383),0x7FFF,1);
    registros[0x48]=1;
    registros[0x49]=0x40;
    if((registros[0x4C]&6)==2) registros[0x4C]=(registros[0x4C]&0xF9)|6;
}
uint leerRegistro(uint dir) {
    dir &= 0x7F;
    if(dir!=0x4B && (registros[0x4B]&1)==0) return 0;
    return registros[dir];
}
void escribirRegistro(uint dir,uint value) {
    dir &= 0x7F;
    value &= 0xFF;
    if(dir==0x4B) {
        if((value&0x82)==0x82) defaults();
        registros[0x4B]=value&1;
        return;
    }
    if((registros[0x4B]&1)==0) return;
    if(dir>=0x4C && dir<=0x52) registros[dir]=value;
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
        uint esperada = 0x10;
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
    MX.setPinMode(1); MY.setPinMode(1); MZ.setPinMode(1);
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
