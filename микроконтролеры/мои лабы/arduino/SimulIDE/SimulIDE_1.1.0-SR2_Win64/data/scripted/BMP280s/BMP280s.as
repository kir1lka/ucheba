// BMP280s stage 1, I2C transport adapted from DEFRAN26A BMP180s.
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

// Invert Bosch compensation to generate raw ADC values from analog inputs.
double lastVP = -1.0;
double lastVT = -1.0;
int shrSigned(int v, int n)
{
    int d = 1 << n;
    if (v < 0) return -((-v + d - 1) / d);
    return v / d;
}
int fineTemperature(int adc)
{
    int a = shrSigned(((adc >> 3) - (27504 << 1)) * 26435, 11);
    int d = (adc >> 4) - 27504;
    int b = shrSigned(((d*d) >> 12) * (-1000), 14);
    return a+b;
}
double compensatedPressure(int adc, int fine)
{
    double a = double(fine)/2.0 - 64000.0;
    double b = a*a*(-7.0)/32768.0;
    b = b + a*140.0*2.0;
    b = b/4.0 + 2855.0*65536.0;
    a = (3024.0*a*a/524288.0 + (-10685.0)*a)/524288.0;
    a = (1.0+a/32768.0)*36477.0;
    double pressure = (1048576.0-double(adc)-b/4096.0)*6250.0/a;
    a = 6000.0*pressure*pressure/2147483648.0;
    b = -14600.0*pressure/32768.0;
    return pressure+(a+b+15500.0)/16.0;
}
void updateMeasurement()
{
    double vp = VP.getVoltage();
    double vt = VT.getVoltage();
    if (vp < 0.0) vp = 0.0;
    if (vp > 5.0) vp = 5.0;
    if (vt < 0.0) vt = 0.0;
    if (vt > 5.0) vt = 5.0;
    if (vp == lastVP && vt == lastVT) return;
    lastVP = vp;
    lastVT = vt;
    double targetT = -40.0+25.0*vt;
    double targetP = 30000.0+16000.0*vp;
    int lo = 0, hi = 1048575;
    while (lo < hi)
    {
        int mid = (lo+hi)/2;
        int centi = shrSigned(fineTemperature(mid)*5+128, 8);
        if (double(centi) < targetT*100.0) lo = mid+1;
        else hi = mid;
    }
    uint rawT = uint(lo);
    int fine = fineTemperature(lo);
    lo = 0; hi = 1048575;
    while (lo < hi)
    {
        int mid = (lo+hi)/2;
        if (compensatedPressure(mid,fine) > targetP) lo = mid+1;
        else hi = mid;
    }
    uint rawP = uint(lo);
    reg[0xF7] = (rawP >> 12) & 255;
    reg[0xF8] = (rawP >> 4) & 255;
    reg[0xF9] = (rawP << 4) & 255;
    reg[0xFA] = (rawT >> 12) & 255;
    reg[0xFB] = (rawT >> 4) & 255;
    reg[0xFC] = (rawT << 4) & 255;
}

// BMP280 stage 3: calibrated analog inputs.
void resetRegisters()
{
    for (uint i=0; i<256; i++) reg[i] = 0;
    reg[0xD0] = 0x58;
    reg[0x88] = 0x70;
    reg[0x89] = 0x6B;
    reg[0x8A] = 0x43;
    reg[0x8B] = 0x67;
    reg[0x8C] = 0x18;
    reg[0x8D] = 0xFC;
    reg[0x8E] = 0x7D;
    reg[0x8F] = 0x8E;
    reg[0x90] = 0x43;
    reg[0x91] = 0xD6;
    reg[0x92] = 0xD0;
    reg[0x93] = 0x0B;
    reg[0x94] = 0x27;
    reg[0x95] = 0x0B;
    reg[0x96] = 0x8C;
    reg[0x97] = 0x00;
    reg[0x98] = 0xF9;
    reg[0x99] = 0xFF;
    reg[0x9A] = 0x8C;
    reg[0x9B] = 0x3C;
    reg[0x9C] = 0xF8;
    reg[0x9D] = 0xC6;
    reg[0x9E] = 0x70;
    reg[0x9F] = 0x17;
    reg[0xF7] = 0x65;
    reg[0xF8] = 0x5A;
    reg[0xF9] = 0xC0;
    reg[0xFA] = 0x7E;
    reg[0xFB] = 0xED;
    reg[0xFC] = 0x00;
    lastVP = -1.0;
    lastVT = -1.0;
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
    if (direccion == 0xF4 || direccion == 0xF5)
        reg[direccion] = valor & 0xFF;
    // Forced conversion completes immediately; fixed sample remains available.
    if (direccion == 0xF4 && ((valor & 3) == 1 || (valor & 3) == 2))
        reg[0xF4] &= 0xFC;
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
            if (iniciarTxTrasAck)
            {
                if (pointer >= 0xF7 && pointer <= 0xFC) updateMeasurement();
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
