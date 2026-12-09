// BMP180s SCRIPT. DEFRAN26A
// Direccion I2C fija: 0x77 (escritura 0xEE, lectura 0xEF)
// VP: 0..5 V = 300..1100 hPa; VT: 0..5 V = -20..60 C
// SDA open-drain; ACK sobre el noveno pulso SCL.

IoPin@ SDA = component.getPin("SDA");
IoPin@ SCL = component.getPin("SCL");
IoPin@ VP  = component.getPin("VP");
IoPin@ VT  = component.getPin("VT");
const int ESPERA = 0;
const int RECIBIR = 1;
const int ACK_ESCLAVO = 2;
const int TRANSMITIR = 3;
const int ACK_MASTER = 4;
const int FIN = 5;
array<uint> reg(256, 0);
int fase = ESPERA;
int bits = 0;
uint recibido = 0;
uint pointer = 0;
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

void releaseSDA()
{
    sdaForzada = false;
    SDA.setStateZ(true);
}

void pullSDA()
{
    sdaForzada = true;
    SDA.setOutState(false);
    SDA.setStateZ(false);
}

void set16(uint a, int v)
{
    uint w = uint(v) & 0xFFFF;
    reg[a] = (w >> 8) & 255;
    reg[a+1] = w & 255;
}

void loadCalibration()
{
    set16(0xAA, 408);   // AC1
    set16(0xAC, -72);   // AC2
    set16(0xAE, -14383);// AC3
    set16(0xB0, 32741); // AC4
    set16(0xB2, 32757); // AC5
    set16(0xB4, 23153); // AC6
    set16(0xB6, 6190);  // B1
    set16(0xB8, 4);     // B2
    set16(0xBA, -32768);// MB
    set16(0xBC, -8711); // MC
    set16(0xBE, 2868);  // MD
}

// Explicit signed floor division: avoid signed right-shift semantics.
int shrSigned(int v, int n)
{
    int d = 1 << n;
    if (v < 0) return -((-v + d - 1) / d);
    return v / d;
}
int compensatedB5(int ut)
{
    int x1 = shrSigned((ut - 23153) * 32757, 15);
    int x2 = (-8711 * 2048) / (x1 + 2868);
    return x1 + x2;
}
int compensatedTemp(int ut)
{
    return shrSigned(compensatedB5(ut) + 8, 4);
}
int findUT(int target)
{
    int lo = 23500, hi = 40000;
    while (lo < hi)
    {
        int mid = (lo + hi) / 2;
        if (compensatedTemp(mid) < target) lo = mid + 1;
        else hi = mid;
    }
    return lo;
}

// Match the integer compensation used by Adafruit BMP085.
int lastUT = 28525;
int compensatedPressure(int up, int oss)
{
    int b6 = compensatedB5(lastUT) - 4000;
    int sq = shrSigned(b6*b6, 12);
    int x1 = shrSigned(4*sq, 11);
    int x2 = shrSigned(-72*b6, 11);
    int x3 = x1+x2;
    int b3 = shrSigned((408*4+x3)*(1 << oss)+2, 2);
    x1 = shrSigned(-14383*b6, 13);
    x2 = shrSigned(6190*sq, 16);
    x3 = shrSigned(x1+x2+2, 2);
    uint b4 = (uint(32741)*uint(x3+32768)) >> 15;
    if (up <= b3) return 0;
    uint b7 = uint(up-b3)*uint(50000 >> oss);
    int p;
    if (b7 < 0x80000000) p = int((b7*2)/b4);
    else p = int((b7/b4)*2);
    x1 = shrSigned(p, 8);
    x1 = shrSigned(x1*x1*3038, 16);
    x2 = shrSigned(-7357*p, 16);
    return p+shrSigned(x1+x2+3791, 4);
}
int findUP(int target, int oss)
{
    int lo = 0, hi = 45000*(1 << oss);
    while (lo < hi)
    {
        int mid = (lo+hi)/2;
        if (compensatedPressure(mid, oss) < target) lo = mid+1;
        else hi = mid;
    }
    return lo;
}

void updateMeasurement(uint cmd)
{
    double vP = VP.getVoltage();
    double vT = VT.getVoltage();
    if (vP < 0) vP = 0;
    if (vP > 5) vP = 5;
    if (vT < 0) vT = 0;
    if (vT > 5) vT = 5;
    double pressurePa = 30000.0 + vP*16000.0;
    double tempC = -20.0 + vT*16.0;
    if (cmd == 0x2E)
    {
        // UT aproximado: 28525 corresponde a unos 20 C con esta calibracion
        int ut = findUT(int(tempC*10.0));
        if (ut < 0) ut = 0;
        if (ut > 65535) ut = 65535;
        lastUT = ut;
        reg[0xF6] = (uint(ut) >> 8) & 255;
        reg[0xF7] = uint(ut) & 255;
        reg[0xF8] = 0;
    }
    else if ((cmd & 0x3F) == 0x34)
    {
        uint oss = (cmd >> 6) & 3;
        uint up = uint(findUP(int(pressurePa), int(oss)));
        uint adc = up << (8-oss);
        reg[0xF6] = (adc >> 16) & 255;
        reg[0xF7] = (adc >> 8) & 255;
        reg[0xF8] = adc & 255;
    }
    reg[0xF4] = cmd & 0xDF; // SCO=0: conversion inmediata
}

void resetRegisters()
{
    for (uint i=0; i<256; i++) reg[i] = 0;
    loadCalibration();
    lastUT = 28525;
    reg[0xD0] = 0x55;
    reg[0xD1] = 0x01;
    reg[0xF6] = 0x80;
    pointer = 0;
}

void escribirRegistro(uint direccion, uint valor)
{
    direccion &= 0xFF;
    if (direccion == 0xE0 && valor == 0xB6)
    {
        resetRegisters();
        return;
    }
    if (direccion == 0xF4)
    {
        updateMeasurement(valor);
        return;
    }
    if (direccion == 0xD0 || direccion == 0xD1) return;
    if (direccion >= 0xAA && direccion <= 0xBF) return;
    reg[direccion] = valor & 0xFF;
}

void ponerBitTx()
{
    if (((txDato >> txBit) & 1) != 0) releaseSDA();
    else pullSDA();
}

void comenzarTx()
{
    txDato = reg[pointer & 0xFF];
    txBit = 7;
    bits = 0;
    fase = TRANSMITIR;
    ponerBitTx();
}

void reposo()
{
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    novenoAlto = false;
    releaseSDA();
}

void comenzar()
{
    // El puntero se conserva ante un START repetido.
    fase = RECIBIR;
    bits = 0;
    recibido = 0;
    direccionCorrecta = false;
    direccionLectura = false;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    novenoAlto = false;
    releaseSDA();
}

void procesarByte(uint valor)
{
    if (primerDato)
    {
        direccionCorrecta = ((valor >> 1) == 0x77);
        direccionLectura = (valor & 1) != 0;
        iniciarTxTrasAck = direccionCorrecta && direccionLectura;
        primerDato = false;
        siguienteEsValor = false;
    }
    else if (direccionCorrecta && !direccionLectura)
    {
        if (!siguienteEsValor)
        {
            pointer = valor & 0xFF;
            siguienteEsValor = true;
        }
        else
        {
            escribirRegistro(pointer, valor);
            pointer = (pointer + 1) & 0xFF;
        }
        iniciarTxTrasAck = false;
    }
    else direccionCorrecta = false;
}

void setup()
{
    // inicializacion en reset().
}

void reset()
{
    SCL.setPinMode(1);
    VP.setPinMode(1);
    VT.setPinMode(1);
    SDA.setPinMode(3);
    SDA.setOutHighV(5.0);
    SDA.setOutState(false);
    SDA.setStateZ(true);
    procesando = false;
    sdaForzada = false;
    resetRegisters();
    fase = ESPERA;
    bits = 0;
    recibido = 0;
    primerDato = true;
    siguienteEsValor = false;
    iniciarTxTrasAck = false;
    masterConfirmo = false;
    direccionCorrecta = false;
    direccionLectura = false;
    novenoAlto = false;
    oldSCL = SCL.getInpState();
    oldSDA = SDA.getInpState();
    SCL.changeCallBack(element, true);
    SDA.changeCallBack(element, true);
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
    oldSCL = scl;  // actualizar ANTES de cambiar SDA.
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
            if (direccionCorrecta)
            {
                fase = ACK_ESCLAVO;
                novenoAlto = false;
                pullSDA();
            }
            else fase = FIN;
        }
    }
    else if (fase == ACK_ESCLAVO)
    {
        if (subidaSCL) novenoAlto = true;
        else if (bajadaSCL && novenoAlto)
        {
            novenoAlto = false;
            fase = FIN;
            releaseSDA();
            if (iniciarTxTrasAck) comenzarTx();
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
        if (subidaSCL) bits++;
        else if (bajadaSCL)
        {
            if (bits == 8)
            {
                releaseSDA();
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
            masterConfirmo = !sda;
        }
        else if (bajadaSCL && novenoAlto)
        {
            fase = FIN;
            if (masterConfirmo)
            {
                pointer = (pointer + 1) & 0xFF;
                comenzarTx();
            }
            else releaseSDA();
        }
    }
    procesando = false;
}
